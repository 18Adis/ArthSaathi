"""Read narrowly selected official RSS feeds without sending user data."""
from datetime import datetime, timedelta, timezone
from email.utils import parsedate_to_datetime
import re
from threading import Lock
from time import monotonic
from urllib.parse import urlsplit
import xml.etree.ElementTree as ET

import httpx
from fastapi import APIRouter

router = APIRouter(prefix="/api/v1/updates", tags=["Daily financial updates"])
FEEDS = (
    ("RBI", "https://rbi.org.in/pressreleases_rss.xml", {"rbi.org.in", "www.rbi.org.in", "website.rbi.org.in"}),
    ("PIB", "https://pib.gov.in/RssMain.aspx?ModId=6&Lang=1&Regid=1", {"pib.gov.in", "www.pib.gov.in"}),
)
TOPICS = {
    "banking": ("bank account", "banking", "deposit", "customer service", "jan dhan", "kyc", "bank customers"),
    "loans": ("loan", "lending", "borrower", "credit", "interest rate", "microfinance"),
    "fraud": ("fraud", "scam", "cyber", "digital payment", "upi", "unauthorised transaction"),
    "schemes": ("pm-kisan", "pm kisan", "government scheme", "financial inclusion", "pension", "insurance scheme", "maandhan", "jan dhan", "farmers"),
}
MAX_BYTES = 512 * 1024
MAX_AGE = timedelta(days=14)
IST = timezone(timedelta(hours=5, minutes=30))
_lock = Lock()
_cache = {"items": [], "status": "unavailable", "fetched_at": None, "expires": 0.0}


def accepted_link(value, hosts):
    try:
        uri = urlsplit(value.strip())
        return (uri.scheme == "https" and uri.hostname in hosts and uri.port in (None, 443)
                and uri.username is None and uri.password is None and len(value) <= 1500)
    except (ValueError, AttributeError):
        return False


def matching_topics(title):
    text = title.casefold()
    return [topic for topic, terms in TOPICS.items()
            if any(re.search(r"(?<!\w)" + re.escape(term) + r"s?(?!\w)", text) for term in terms)]


def parse_rss(raw, source, hosts, now):
    # No DTD/entity expansion. Only RSS items; fail closed for unknown formats.
    if len(raw) > MAX_BYTES:
        return None
    try:
        xml = raw.decode("utf-8-sig")
        if "<!DOCTYPE" in xml.upper() or "<!ENTITY" in xml.upper():
            return None
        root = ET.fromstring(xml)
    except (ET.ParseError, ValueError, UnicodeError):
        return None
    if root.tag != "rss" or root.find("channel") is None:
        return None
    results = []
    for item in root.findall("./channel/item")[:150]:
        title = " ".join((item.findtext("title") or "").split())
        link = (item.findtext("link") or "").strip()
        try:
            published = parsedate_to_datetime(item.findtext("pubDate") or "")
            if published.tzinfo is None:
                continue
            published = published.astimezone(timezone.utc)
        except (ValueError, TypeError, OverflowError):
            continue
        if not title or not accepted_link(link, hosts) or published > now or now - published > MAX_AGE:
            continue
        topics = matching_topics(title)
        if topics:
            results.append({"title": title[:240], "url": link, "source": source,
                            "published_at": published.isoformat(), "topics": topics})
    return results


def download(feed):
    source, url, hosts = feed
    body = bytearray()
    start = monotonic()
    try:
        with httpx.Client(timeout=httpx.Timeout(4.0), follow_redirects=False, trust_env=False) as client:
            with client.stream("GET", url, headers={"Accept": "application/rss+xml, application/xml, text/xml",
                    "Accept-Encoding": "identity",
                    "User-Agent": "ArthSaathi-Education/2.0"}) as response:
                if response.status_code != 200 or response.headers.get("content-encoding", "identity").lower() != "identity":
                    return None
                for chunk in response.iter_bytes(chunk_size=16384):
                    if monotonic() - start > 5 or len(body) + len(chunk) > MAX_BYTES:
                        return None
                    body.extend(chunk)
        return parse_rss(bytes(body), source, hosts, datetime.now(timezone.utc))
    except (httpx.HTTPError, ValueError, OSError):
        return None


def get_updates():
    if monotonic() < _cache["expires"]:
        return dict(_cache)
    if not _lock.acquire(blocking=False):
        return {"items": [], "status": "refreshing", "fetched_at": None}
    try:
        if monotonic() < _cache["expires"]:
            return dict(_cache)
        items = {}
        success = 0
        for feed in FEEDS:
            result = download(feed)
            if result is not None:
                success += 1
                for row in result:
                    items.setdefault(row["url"], row)
        status = "available" if success == len(FEEDS) else ("partial" if success else "unavailable")
        _cache.update(items=sorted(items.values(), key=lambda row: row["published_at"], reverse=True)[:80],
                      status=status, fetched_at=datetime.now(timezone.utc).isoformat() if success else None,
                      expires=monotonic() + (900 if success else 120))
        return dict(_cache)
    finally:
        _lock.release()


@router.get("")
def daily_updates():
    data = get_updates()
    return {key: data.get(key) for key in ("items", "status", "fetched_at")} | {
        "date": datetime.now(IST).date().isoformat(),
        "sources": ["RBI", "PIB"],
        "window_days": 14,
    }
