"""Arth Saathi: local, read-only/synthetic functional load profile.

No credentials, personal data, chat/LLM calls, voice calls, or writes.
Run against your own development or isolated staging backend only.
"""
from locust import HttpUser, between, task

API = "/api/v1"

class ArthSaathiUser(HttpUser):
    host = "http://127.0.0.1:8000"
    wait_time = between(12, 18)

    def check(self, response, required, *, cached=False, expected=None):
        if response.status_code == 429:
            response.failure("429: rate limit reached")
            return
        if response.status_code != 200:
            response.failure(f"HTTP {response.status_code}")
            return
        try:
            body = response.json()
        except ValueError:
            response.failure("Invalid JSON")
            return
        if not isinstance(body, dict) or not all(key in body for key in required):
            response.failure("Unexpected response schema")
            return
        if expected and any(body.get(key) != value for key, value in expected.items()):
            response.failure("Unexpected calculated result")
            return
        if cached and response.headers.get("X-ArthSaathi-Cache") not in ("HIT", "MISS"):
            response.failure("Missing or invalid Redis cache status")
            return
        response.success()

    @task(3)
    def lessons(self):
        with self.client.get(f"{API}/learning/lessons", timeout=10, catch_response=True) as response:
            self.check(response, ("total", "lessons"), cached=True)

    @task(2)
    def today(self):
        with self.client.get(f"{API}/learning/today", timeout=10, catch_response=True) as response:
            self.check(response, ("date", "lesson"), cached=True)

    @task(2)
    def schemes(self):
        with self.client.get(f"{API}/schemes", timeout=10, catch_response=True) as response:
            self.check(response, ("total", "schemes"), cached=True)

    @task(2)
    def budget(self):
        payload = {
            "monthly_income": 25000,
            "essential_expenses": 12000,
            "discretionary_expenses": 4000,
            "debt_payments": 2000,
            "savings_target": 5000,
        }
        with self.client.post(f"{API}/budget/plan", json=payload, timeout=10, catch_response=True) as response:
            self.check(response, ("remaining_balance", "savings"), expected={"remaining_balance": 7000})

    @task(1)
    def fraud(self):
        payload = {"message": "Guaranteed loan. Pay Rs 999 to release your loan. Send your OTP immediately."}
        with self.client.post(f"{API}/fraud/check", json=payload, timeout=10, catch_response=True) as response:
            self.check(response, ("risk_level", "indicators", "verification_status"),
                       expected={"verification_status": "NOT_VERIFIED"})
