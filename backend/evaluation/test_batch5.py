"""Offline regression tests. No network, DB access or paid AI calls."""
import unittest
from datetime import datetime, timedelta, timezone
from email.utils import format_datetime
from unittest.mock import patch
from fastapi import FastAPI
from fastapi.testclient import TestClient
from agents import scheme_navigator as schemes
from agents import daily_updates as updates
from agents import education_coach as education

app = FastAPI()
app.include_router(schemes.router)
app.include_router(updates.router)
app.include_router(education.router)
client = TestClient(app)


def match(payload, scheme_id):
    response = client.post("/api/v1/schemes/match", json=payload)
    assert response.status_code == 200, response.text
    return next(row for row in response.json()["schemes"] if row["id"] == scheme_id)


class Batch5(unittest.TestCase):
    def test_scheme_unknown_and_no(self):
        self.assertEqual(match({}, "pmjdy")["match_status"], "NEEDS_INFORMATION")
        self.assertEqual(match({"any_bank_account": False}, "pmjdy")["match_status"], "MATCHES_BASIC_CRITERIA")
        self.assertEqual(match({"any_bank_account": True}, "pmjdy")["match_status"], "DOES_NOT_MATCH_BASIC_CRITERIA")
        # A participating bank/post-office account answer is not a substitute for any-bank-account.
        self.assertEqual(match({"bank_account": False}, "pmjdy")["match_status"], "NEEDS_INFORMATION")

    def test_pension_criteria(self):
        payload = {"age": 40, "unorganised_worker": True, "income_at_most_15000": True,
                   "covered_epfo_esic_nps": False, "pays_income_tax": False}
        self.assertEqual(match(payload, "pmsym")["match_status"], "MATCHES_BASIC_CRITERIA")
        self.assertEqual(match(dict(payload, age=41), "pmsym")["match_status"], "DOES_NOT_MATCH_BASIC_CRITERIA")
        self.assertEqual(match(dict(payload, pays_income_tax=None), "pmsym")["match_status"], "NEEDS_INFORMATION")
        self.assertEqual(match(dict(payload, covered_epfo_esic_nps=True), "pmsym")["match_status"], "DOES_NOT_MATCH_BASIC_CRITERIA")

    def test_scheme_counts_and_strict_bool(self):
        data = client.post("/api/v1/schemes/match", json={}).json()
        self.assertEqual(data["total_schemes"], data["basic_matches"] + data["needs_information"] + data["not_matches"])
        self.assertEqual(data["total_schemes"], 6)
        self.assertEqual(client.post("/api/v1/schemes/match", json={"income_at_most_15000": "true"}).status_code, 422)

    def test_catalog_quiz(self):
        data = client.get("/api/v1/learning/lessons").json()
        self.assertEqual(data["total"], 13)
        self.assertEqual(len({row["id"] for row in data["lessons"]}), 13)
        self.assertTrue(all("answer_index" not in row and "explanation" not in row for row in data["lessons"]))
        with patch.object(education, "record_quiz_attempt", return_value=False) as store:
            result = client.post("/api/v1/learning/lessons/loan_comparison/quiz", json={"answer_index": 0}).json()
            self.assertTrue(result["correct"])
            self.assertFalse(result["progress_saved"])
            store.assert_called_once_with(None, "loan_comparison", True)

    def test_parser_filters(self):
        now = datetime(2026, 12, 28, 12, tzinfo=timezone.utc)
        def item(title, url, date):
            return f"<item><title>{title}</title><link>{url}</link><pubDate>{format_datetime(date)}</pubDate></item>"
        host = "https://www.rbi.org.in/"
        xml = ("<rss><channel>" + item("Banking customer service", host + "a", now-timedelta(days=1))
               + item("Loan fraud", "https://evil.example/", now)
               + item("Loan fraud", host + "old", now-timedelta(days=15))
               + item("Loan fraud", host + "future", now+timedelta(days=1))
               + item("Weather forecast", host + "unrelated", now)
               + "</channel></rss>").encode()
        values = updates.parse_rss(xml, "RBI", {"www.rbi.org.in"}, now)
        self.assertEqual(len(values), 1)
        self.assertEqual(values[0]["url"], host+"a")
        self.assertIn("banking", values[0]["topics"])

    def test_bad_xml_and_link(self):
        now = datetime.now(timezone.utc)
        self.assertIsNone(updates.parse_rss(b"<!DOCTYPE rss [<!ENTITY x 'secret'>]><rss/>", "RBI", {}, now))
        self.assertIsNone(updates.parse_rss(b"<html>error</html>", "RBI", {}, now))
        self.assertIsNone(updates.parse_rss("<rss/>".encode("utf-16"), "RBI", {}, now))
        self.assertFalse(updates.accepted_link("https://www.rbi.org.in.evil.example/", {"www.rbi.org.in"}))
        self.assertFalse(updates.accepted_link("https://test@www.rbi.org.in/", {"www.rbi.org.in"}))

    def test_cache_and_partial(self):
        with patch.object(updates, "_cache", {"items": [], "status": "unavailable", "fetched_at": None, "expires": 0}), \
             patch.object(updates, "download", side_effect=[[], None]) as fetch:
            self.assertEqual(client.get("/api/v1/updates").json()["status"], "partial")
            self.assertEqual(client.get("/api/v1/updates").json()["items"], [])
            self.assertEqual(fetch.call_count, 2)

    def test_no_invented_news(self):
        with patch.object(updates, "_cache", {"items": [], "status": "unavailable", "fetched_at": None, "expires": 0}), \
             patch.object(updates, "download", return_value=None):
            data = client.get("/api/v1/updates").json()
            self.assertEqual(data["status"], "unavailable")
            self.assertEqual(data["items"], [])
            self.assertIsNone(data["fetched_at"])


if __name__ == "__main__":
    unittest.main()
