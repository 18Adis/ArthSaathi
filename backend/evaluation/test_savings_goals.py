"""Synthetic savings-goal API tests. No actual database or account is used."""
import os
import unittest
from uuid import uuid4

os.environ["DB_USER"] = "synthetic_test"
os.environ["DB_PASSWORD"] = "synthetic_test"
os.environ["JWT_SECRET_KEY"] = "synthetic-only-secret-not-for-production-123456789"
from auth import create_access_token
from database import Base, get_db
from models import User
from agents.savings_goals import router, MAX_GOALS
from fastapi import FastAPI
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool


class GoalTest(unittest.TestCase):
    def setUp(self):
        self.engine = create_engine("sqlite://", connect_args={"check_same_thread": False},
                                    poolclass=StaticPool)
        Base.metadata.create_all(self.engine)
        self.sessions = sessionmaker(bind=self.engine)
        self.a, self.b = uuid4(), uuid4()
        with self.sessions() as db:
            db.add_all([User(id=self.a, name="Synthetic A", email="a@example.invalid", password_hash="unused"),
                        User(id=self.b, name="Synthetic B", email="b@example.invalid", password_hash="unused")])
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
        self.path = "/api/v1/money/goals"
        self.payload = {"id": str(uuid4()), "name": "Emergency fund", "target_paise": 3000000,
                        "saved_paise": 1860000}
        self.detail = self.path + "/" + self.payload["id"]

    def tearDown(self):
        self.client.close()
        self.engine.dispose()

    def post(self, payload, headers=None):
        return self.client.post(self.path, json=payload, headers=headers or self.headers)

    def get(self, headers=None):
        result = self.client.get(self.path, headers=headers or self.headers)
        self.assertEqual(result.status_code, 200)
        return result.json()["goals"]

    def patch(self, amount, version, headers=None):
        return self.client.patch(self.detail, json={"saved_paise": amount, "expected_version": version},
                                 headers=headers or self.headers)

    def test_access_retry_and_progress(self):
        self.assertEqual(self.client.get(self.path).status_code, 401)
        self.assertEqual(self.post(self.payload).status_code, 201)
        self.assertEqual(self.post(self.payload).status_code, 201)
        self.assertEqual(len(self.get()), 1)
        self.assertEqual(self.get(self.other), [])
        self.assertEqual(self.patch(2000000, 1, self.other).status_code, 404)
        self.assertEqual(self.client.delete(self.detail, headers=self.other).status_code, 404)
        self.assertEqual(self.patch(2000000, 1).status_code, 200)
        self.assertEqual(self.patch(2000000, 1).status_code, 200)
        self.assertEqual(self.get()[0]["version"], 2)
        self.assertEqual(self.patch(1000000, 1).status_code, 409)
        self.assertEqual(self.patch(3000001, 2).status_code, 422)
        self.assertEqual(self.patch(3000000, 2).status_code, 200)
        self.assertEqual(self.get()[0]["saved_paise"], 3000000)
        self.assertEqual(self.patch(0, 3).status_code, 200)
        self.assertEqual(self.get()[0]["saved_paise"], 0)
        self.assertEqual(self.client.delete(self.detail, headers=self.headers).status_code, 200)
        self.assertEqual(self.get(), [])

    def test_validation(self):
        for changes in [{"name": "   "}, {"name": "x"*81}, {"target_paise": 0},
                        {"target_paise": 1000000001}, {"target_paise": 50},
                        {"saved_paise": -1}, {"saved_paise": 1.2},
                        {"user_id": str(self.b)}]:
            self.assertEqual(self.post({**self.payload, **changes}).status_code, 422)
        self.assertEqual(self.get(), [])

    def test_limit(self):
        for _ in range(MAX_GOALS):
            self.assertEqual(self.post({**self.payload, "id": str(uuid4())}).status_code, 201)
        self.assertEqual(len(self.get()), MAX_GOALS)
        self.assertEqual(self.post(self.payload).status_code, 409)
        self.assertEqual(self.post(self.payload, self.other).status_code, 201)


if __name__ == "__main__":
    unittest.main(verbosity=2)
