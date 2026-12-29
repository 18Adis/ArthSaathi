"""Shared Redis controls for Arth Saathi. No chat or credential caching."""
import hashlib
import hmac
import json
import math
import os
from datetime import datetime, timedelta, timezone
from pathlib import Path
from uuid import UUID

import jwt
from dotenv import load_dotenv
from redis.asyncio import Redis
from redis.asyncio.retry import Retry
from redis.backoff import NoBackoff
from redis.exceptions import RedisError
from starlette.datastructures import Headers, MutableHeaders
from starlette.responses import JSONResponse

from auth import ALGORITHM, AUDIENCE, ISSUER, SECRET_KEY

load_dotenv(Path(__file__).resolve().parent / ".env")

APP_ENV = os.getenv("ARTHSAATHI_ENV", "development").casefold()
REDIS_URL = os.getenv("REDIS_URL") or "redis://127.0.0.1:6379/0"
NAMESPACE = os.getenv("ARTHSAATHI_REDIS_NAMESPACE", "arthsaathi")
CACHE_VERSION = os.getenv("ARTHSAATHI_CACHE_VERSION", "v2")
ORIGINS = os.getenv("ARTHSAATHI_ALLOWED_ORIGINS", "http://localhost:8081,http://127.0.0.1:8081")
HOSTS = os.getenv("ARTHSAATHI_ALLOWED_HOSTS", "localhost,127.0.0.1,10.0.2.2")
ALLOWED_ORIGINS = [value.strip() for value in ORIGINS.split(",") if value.strip()]
ALLOWED_HOSTS = [value.strip() for value in HOSTS.split(",") if value.strip()]
if APP_ENV == "production":
    if not os.getenv("REDIS_URL") or not os.getenv("ARTHSAATHI_ALLOWED_ORIGINS") or not os.getenv("ARTHSAATHI_ALLOWED_HOSTS"):
        raise RuntimeError("Production Redis URL, allowed origins and allowed hosts must be configured")
    if "*" in ALLOWED_ORIGINS or "*" in ALLOWED_HOSTS:
        raise RuntimeError("Wildcard production origins or hosts are not permitted")

# All keys expire. One Lua operation checks all relevant counters before incrementing.
# This fixed window is anchored at its first accepted request, not the wall clock.
# The common hash tag allows the script on a Redis cluster, but concentrates this
# project's counters in one slot. Start with a dedicated Redis primary.
RATE_SCRIPT = """
local retry = 0
for i = 1, #KEYS do
    local cap = tonumber(ARGV[2*i-1])
    local window = tonumber(ARGV[2*i])
    local count = tonumber(redis.call('GET', KEYS[i]) or '0')
    local ttl = redis.call('PTTL', KEYS[i])
    if ttl == -1 then
        redis.call('PEXPIRE', KEYS[i], window)
        ttl = window
    end
    if count >= cap and ttl > retry then retry = ttl end
end
if retry > 0 then return {0, retry} end
for i = 1, #KEYS do
    local window = tonumber(ARGV[2*i])
    local count = redis.call('INCR', KEYS[i])
    if count == 1 or redis.call('PTTL', KEYS[i]) < 0 then
        redis.call('PEXPIRE', KEYS[i], window)
    end
end
return {1, 0}
"""


def make_redis():
    return Redis.from_url(REDIS_URL, decode_responses=True,
                          socket_connect_timeout=0.7, socket_timeout=0.7,
                          max_connections=100, health_check_interval=30,
                          retry=Retry(NoBackoff(), 0))


def identity(value: str):
    # HMAC avoids storing raw client IP addresses or user UUIDs in Redis keys.
    # Domain separation means this is not a JWT signing operation.
    return hmac.new(SECRET_KEY.encode(), ("arthsaathi-rate-v1:" + value).encode(),
                    hashlib.sha256).hexdigest()[:32]


def authenticated_principal(headers):
    auth = headers.get("authorization", "")
    scheme, _, token = auth.partition(" ")
    if scheme.casefold() != "bearer" or not token or len(token) > 8192:
        return None
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM], issuer=ISSUER,
                             audience=AUDIENCE, options={"require": ["sub", "iat", "exp"]})
        return str(UUID(payload["sub"]))
    except (jwt.InvalidTokenError, ValueError, TypeError, KeyError):
        return None


def rate_rules(path, method, ip, principal):
    """(bucket, cap, duration_seconds). Thresholds are initial pilot values."""
    ip_id = identity("ip:" + ip)
    actor = identity("user:" + principal) if principal else ip_id
    # Never derive the bucket from arbitrary input, a request body, or a header IP.
    rules = [("all:ip:" + ip_id, 180, 60)]
    if method == "POST" and path == "/api/v1/auth/login":
        rules.extend([("login:ip:" + ip_id, 8, 60), ("login:global", 150, 60)])
    elif method == "POST" and path == "/api/v1/auth/register":
        rules.extend([("register:ip:" + ip_id, 5, 600), ("register:global", 40, 60)])
    elif method == "POST" and path == "/api/v1/chat":
        rules.extend([("chat:actor:" + actor, 12, 60), ("ai:ip:" + ip_id, 40, 60),
                      ("chat:global", 120, 60)])
    elif method == "POST" and path in ("/api/v1/voice/stt", "/api/v1/voice/tts"):
        rules.extend([("voice:actor:" + actor, 10, 60), ("ai:ip:" + ip_id, 40, 60),
                      ("voice:global", 120, 60)])
    elif method == "POST" and path == "/api/v1/fraud/check":
        rules.append(("fraud:actor:" + actor, 30, 60))
    elif method == "POST" and path in ("/api/v1/uploads/extract", "/api/v1/uploads/explain"):
        rules.extend([("uploads:actor:" + actor, 5, 60), ("uploads:global", 30, 60)])
    elif method == "GET" and path == "/api/v1/updates":
        rules.append(("updates:actor:" + actor, 12, 60))
    return rules


async def take_budget(client, rules):
    keys = [f"{{{NAMESPACE}:rate}}:v1:{bucket}" for bucket, _, _ in rules]
    args = [value for _, cap, seconds in rules for value in (cap, seconds * 1000)]
    result = await client.eval(RATE_SCRIPT, len(keys), *keys, *args)
    return bool(result[0]), max(1, math.ceil(int(result[1]) / 1000))


# Permit only explicitly reviewed, unauthenticated public catalogue responses.
# No learners' progress, preferences, quiz answers, RAG prompts, chat, audio,
# fraud messages, scheme-matching queries or budget plans can enter this cache.
PUBLIC_CATALOGUES = {
    "/api/v1/learning/today": ("today", 60),
    "/api/v1/learning/lessons": ("lessons", 300),
    "/api/v1/schemes": ("schemes", 300),
}
MAX_CACHE_BYTES = 256 * 1024
MAX_JSON_BODY = 64 * 1024
# Existing STT route enforces 10 MiB on the audio file itself. Allow multipart overhead.
MAX_STT_BODY = 11 * 1024 * 1024
MAX_UPLOAD_BODY = 6 * 1024 * 1024


def cache_parameters(scope, headers):
    path = scope["path"]
    if (scope["method"] != "GET" or path not in PUBLIC_CATALOGUES or scope.get("query_string")
            or "authorization" in headers or "cookie" in headers):
        return None
    name, ttl = PUBLIC_CATALOGUES[path]
    if name == "today":
        name += ":" + datetime.now(timezone(timedelta(hours=5, minutes=30))).date().isoformat()
    return f"{NAMESPACE}:public:{CACHE_VERSION}:{name}", ttl


class SecurityMiddleware:
    """Pure ASGI middleware, with CORS installed outside it in main.py."""
    def __init__(self, app):
        self.app = app

    async def __call__(self, scope, receive, send):
        if scope["type"] != "http":
            return await self.app(scope, receive, send)
        path = scope["path"]
        method = scope["method"]
        headers = Headers(scope=scope)
        api = path.startswith("/api/v1/")
        cache_state = None

        async def guarded_send(message):
            if message["type"] == "http.response.start":
                out = MutableHeaders(scope=message)
                out["x-content-type-options"] = "nosniff"
                out["referrer-policy"] = "no-referrer"
                if api or path.startswith("/health"):
                    # Internal public catalogue cache does not enable intermediary
                    # or browser storage of API responses.
                    out["cache-control"] = "no-store"
                if cache_state is not None:
                    out["x-arthsaathi-cache"] = cache_state
            await send(message)

        async def error(status, detail, extra=None):
            await JSONResponse({"detail": detail}, status_code=status, headers=extra)(scope, receive, guarded_send)

        if not api or method == "OPTIONS":
            return await self.app(scope, receive, guarded_send)

        # CORS preflights and health probes are intentionally not rate-limited.
        # Use the peer IP supplied by ASGI, never a self-asserted forwarded header.
        # In production trust proxy-forwarded IPs only at the server/proxy layer.
        peer = scope.get("client")
        ip = str(peer[0]) if peer else "unknown"
        principal = authenticated_principal(headers)
        # For Redis outages, allow only low-cost public catalogue reads. Fail
        # closed for authentication, private endpoints and expensive AI requests.
        public_read = method == "GET" and path in PUBLIC_CATALOGUES
        client = getattr(scope.get("app").state, "redis", None) if scope.get("app") else None
        redis_available = client is not None
        if redis_available:
            try:
                allowed, retry = await take_budget(client, rate_rules(path, method, ip, principal))
                if not allowed:
                    return await error(429, "Too many requests. Please try again later.", {"Retry-After": str(retry)})
            except (RedisError, OSError, TimeoutError):
                redis_available = False
        if not redis_available and not public_read:
            return await error(503, "Service temporarily unavailable. Please try again later.", {"Retry-After": "5"})

        # Check actual incoming bytes rather than trusting Content-Length alone.
        # This also bounds chunked requests. Ingress size/concurrency limits remain
        # required for deployment because accepted uploads use bounded memory.
        if method in ("POST", "PATCH", "PUT"):
            limit = MAX_STT_BODY if path == "/api/v1/voice/stt" else (MAX_UPLOAD_BODY if path == "/api/v1/uploads/extract" else MAX_JSON_BODY)
            raw_length = headers.get("content-length")
            if raw_length is not None:
                try:
                    declared = int(raw_length)
                    if declared < 0: raise ValueError()
                except ValueError:
                    return await error(400, "Invalid request length")
                if declared > limit:
                    return await error(413, "Request is too large")
            chunks = []
            size = 0
            while True:
                message = await receive()
                if message["type"] == "http.disconnect":
                    return
                if message["type"] != "http.request":
                    continue
                size += len(message.get("body", b""))
                if size > limit:
                    return await error(413, "Request is too large")
                chunks.append(message)
                if not message.get("more_body", False): break
            iterator = iter(chunks)
            async def replay_receive():
                message = next(iterator, None)
                return message if message is not None else await receive()
            return await self.app(scope, replay_receive, guarded_send)

        cache = cache_parameters(scope, headers) if redis_available else None
        if cache is None:
            return await self.app(scope, receive, guarded_send)
        key, ttl = cache
        try:
            value = await client.get(key)
            if value is not None and len(value.encode("utf-8")) <= MAX_CACHE_BYTES:
                decoded = json.loads(value)
                if isinstance(decoded, (dict, list)):
                    cache_state = "HIT"
                    return await JSONResponse(decoded)(scope, receive, guarded_send)
        except (RedisError, OSError, TimeoutError, ValueError):
            pass
        cache_state = "MISS"
        capture = bytearray()
        eligible = False

        async def cache_send(message):
            nonlocal eligible
            if message["type"] == "http.response.start":
                out = Headers(scope=message)
                eligible = (message["status"] == 200 and out.get("content-type", "").startswith("application/json")
                            and "set-cookie" not in out)
            if message["type"] == "http.response.body" and eligible:
                body = message.get("body", b"")
                if len(capture) + len(body) <= MAX_CACHE_BYTES:
                    capture.extend(body)
                else:
                    eligible = False
            await guarded_send(message)

        await self.app(scope, receive, cache_send)
        if eligible and capture:
            try:
                text = capture.decode("utf-8")
                if isinstance(json.loads(text), (dict, list)):
                    await client.set(key, text, ex=ttl)
            except (RedisError, OSError, TimeoutError, ValueError, UnicodeError):
                pass
