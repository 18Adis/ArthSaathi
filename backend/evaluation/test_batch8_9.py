"""Local synthetic profile tests. No live database or Sarvam calls."""
import unittest
from uuid import uuid4
from fastapi import FastAPI
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import Session
from sqlalchemy.pool import StaticPool
from agents.personalization import recommend, router
from agents.education_coach import LESSONS
from auth import get_current_user
from database import get_db
from models import FinancialProfile, LearningProgress, User


class PersonalizationTests(unittest.TestCase):
    def setUp(self):
        self.engine = create_engine("sqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool)
        for model in (User, FinancialProfile, LearningProgress):
            model.__table__.create(self.engine)
        self.a, self.b = uuid4(), uuid4()
        with Session(self.engine) as db:
            for owner in (self.a, self.b):
                db.add(User(id=owner, name="Synthetic", email=f"{owner}@example.invalid", password_hash="unused"))
            db.commit()
        self.owner = self.a
        app = FastAPI()
        app.include_router(router)
        def db_override():
            with Session(self.engine) as db:
                yield db
        app.dependency_overrides[get_db] = db_override
        app.dependency_overrides[get_current_user] = lambda: User(id=self.owner)
        self.client = TestClient(app)
        self.path = "/api/v1/account/personalization"

    def tearDown(self):
        self.client.close()
        self.engine.dispose()

    def test_optional_profile_and_account_isolation(self):
        self.assertIsNone(self.client.get(self.path).json()["profile"])
        resp = self.client.patch(self.path, json={"life_stage": "farmer", "focus": "schemes"})
        self.assertEqual(resp.status_code, 200, resp.text)
        data = resp.json()
        self.assertEqual(data["lesson"]["id"], "verify_scheme")
        self.assertIn("pm_kisan", [item["id"] for item in data["schemes"]])
        self.assertNotIn("eligible", data["schemes"][0])
        self.owner = self.b
        self.assertIsNone(self.client.get(self.path).json()["profile"])
        self.client.patch(self.path, json={"life_stage": "student", "focus": "basics"})
        self.client.delete(self.path)
        self.owner = self.a
        self.assertEqual(self.client.get(self.path).json()["profile"]["life_stage"], "farmer")
        self.assertIsNone(self.client.delete(self.path).json()["profile"])
        self.assertIsNone(self.client.delete(self.path).json()["profile"])

    def test_reject_extra_or_invalid_values(self):
        for payload in [
            {"life_stage": "farmer", "focus": "schemes", "user_id": str(self.b)},
            {"life_stage": "unknown", "focus": "basics"},
            {"life_stage": "farmer", "focus": None},
            {"focus": "budget"},
        ]:
            self.assertEqual(self.client.patch(self.path, json=payload).status_code, 422)

    def test_uses_only_current_account_progress(self):
        with Session(self.engine) as db:
            db.add(LearningProgress(user_id=self.a, lesson_id="budget_basics", completed=True))
            db.add(LearningProgress(user_id=self.b, lesson_id="needs_wants", completed=True))
            db.commit()
        response = self.client.patch(self.path, json={"life_stage": "student", "focus": "budget"})
        self.assertEqual(response.json()["lesson"]["id"], "needs_wants")
        self.owner = self.b
        response = self.client.patch(self.path, json={"life_stage": "student", "focus": "budget"})
        self.assertEqual(response.json()["lesson"]["id"], "budget_basics")

    def test_review_only_after_all_completed(self):
        completed = {item["id"] for item in LESSONS}
        result = recommend("farmer", "saving", completed)
        self.assertTrue(result["lesson"]["review"])
        completed.remove("inflation")
        result = recommend("farmer", "saving", completed)
        self.assertEqual(result["lesson"]["id"], "inflation")
        self.assertFalse(result["lesson"]["review"])
        self.assertIn("schemes", result["topics"])


if __name__ == "__main__":
    unittest.main()
