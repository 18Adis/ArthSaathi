"""Isolated, synthetic Money API test. Never connects to the configured database."""
import os
import unittest
from datetime import timedelta
from uuid import uuid4

# Set explicit synthetic values before importing application modules.
os.environ["DB_USER"] = "synthetic_test"
os.environ["DB_PASSWORD"] = "synthetic_test"
os.environ["JWT_SECRET_KEY"] = "synthetic-only-secret-not-for-production-123456789"
from fastapi import FastAPI
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool
from database import Base, get_db
from auth import create_access_token
from models import User
from agents.money_tracker import router, today


class MoneyTest(unittest.TestCase):
    def setUp(self):
        self.engine = create_engine("sqlite://", connect_args={"check_same_thread": False},
                                    poolclass=StaticPool)
        Base.metadata.create_all(self.engine)
        self.sessions = sessionmaker(bind=self.engine)
        self.a, self.b = uuid4(), uuid4()
        with self.sessions() as db:
            db.add_all([User(id=self.a, name="Test A", email="a@example.invalid", password_hash="unused"),
                        User(id=self.b, name="Test B", email="b@example.invalid", password_hash="unused")])
            db.commit()
        app = FastAPI()
        app.include_router(router)

        def fake_db():
            with self.sessions() as db:
                yield db

        app.dependency_overrides[get_db] = fake_db
        self.client = TestClient(app)
        self.headers = {"Authorization": "Bearer " + create_access_token(self.a)}
        self.other = {"Authorization": "Bearer " + create_access_token(self.b)}
        self.base = "/api/v1/money"
        self.month = today().strftime("%Y-%m")
        self.payload = {"id": str(uuid4()), "category": "food", "amount_paise": 12550,
                        "spent_on": today().isoformat(), "note": "Synthetic expense"}

    def tearDown(self):
        self.client.close()
        self.engine.dispose()

    def post(self, payload, headers=None):
        return self.client.post(self.base + "/expenses", json=payload, headers=headers or self.headers)

    def summary(self, headers=None, month=None, offset=0):
        response = self.client.get(self.base + "/dashboard", params={"month": month or self.month,
                                   "offset": offset}, headers=headers or self.headers)
        self.assertEqual(response.status_code, 200)
        return response.json()

    def test_auth_totals_retries_and_isolation(self):
        self.assertEqual(self.client.get(self.base + "/dashboard", params={"month": self.month}).status_code, 401)
        self.assertEqual(self.post(self.payload).status_code, 201)
        self.assertEqual(self.post(self.payload).status_code, 201)
        self.assertEqual(self.post({**self.payload, "amount_paise": 100}).status_code, 409)
        self.assertEqual(self.post({**self.payload, "id": str(uuid4()), "category": "transport",
                                   "amount_paise": 200}).status_code, 201)
        last = today().replace(day=1) - timedelta(days=1)
        self.assertEqual(self.post({**self.payload, "id": str(uuid4()), "spent_on": last.isoformat(),
                                   "amount_paise": 500}).status_code, 201)
        result = self.summary()
        self.assertEqual(result["total_paise"], 12750)
        self.assertEqual(sum(result["daily_paise"]), 12750)
        self.assertEqual(result["previous_total_paise"], 500)
        self.assertEqual(result["count"], 2)
        self.assertEqual(result["categories"][0], {"category": "food", "amount_paise": 12550})
        self.assertEqual(self.summary(self.other)["total_paise"], 0)
        path = self.base + "/expenses/" + self.payload["id"]
        self.assertEqual(self.client.delete(path, headers=self.other).status_code, 404)
        self.assertEqual(self.client.delete(path, headers=self.headers).status_code, 200)
        self.assertEqual(self.summary()["total_paise"], 200)

    def test_validation(self):
        for changes in [{"amount_paise": -1}, {"amount_paise": 1.2}, {"amount_paise": 100000001},
                        {"category": "unknown"}, {"spent_on": (today()+timedelta(days=1)).isoformat()},
                        {"user_id": str(self.b)}, {"note": "x"*121}]:
            self.assertEqual(self.post({**self.payload, **changes}).status_code, 422)
        self.assertEqual(self.client.get(self.base+"/dashboard", params={"month":"2026-13"},
                                        headers=self.headers).status_code, 422)
        self.assertEqual(self.summary()["total_paise"], 0)

    def test_pagination(self):
        for _ in range(53):
            self.assertEqual(self.post({**self.payload, "id":str(uuid4())}).status_code, 201)
        first, second = self.summary(), self.summary(offset=50)
        self.assertEqual(len(first["expenses"]), 50)
        self.assertEqual(len(second["expenses"]), 3)
        self.assertEqual(first["total_paise"], second["total_paise"])
        self.assertFalse({row["id"] for row in first["expenses"]} &
                         {row["id"] for row in second["expenses"]})


if __name__ == "__main__":
    unittest.main(verbosity=2)
