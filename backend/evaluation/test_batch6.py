"""Offline router and RAG guardrail regressions; no paid or live network calls."""
import json
import unittest
from unittest.mock import Mock, patch
from agents import smart_router as router
from rag.source_catalog import CATALOG, curated_documents
from rag.trusted_web import select_source, fetch_text
from rag.retriever import rank_diverse, evidence_key
from rag import generator


class Batch6(unittest.TestCase):
    def test_direct_routes(self):
        for question, expected in [("calculate my EMI", "emi"), ("read this PDF", "document"),
                ("create a budget", "budget"), ("find government schemes", "schemes"),
                ("record my expense", "money"), ("start a quiz", "learning"), ("show financial updates", "updates")]:
            with patch.object(router, "ai_classify") as ai:
                result = router.smart_route(question, "en-IN")
                self.assertEqual(result["tool_action"], expected)
                self.assertEqual(result["route_strategy"], "rule")
                ai.assert_not_called()

    def test_education_and_conflict(self):
        with patch.object(router, "ai_classify") as ai:
            self.assertIsNone(router.smart_route("What is an EMI?", "en-IN"))
            self.assertIsNone(router.smart_route("UPI PIN क्या है?", "hi-IN"))
            self.assertEqual(router.smart_route("calculate my EMI and read this PDF", "en-IN")["mode"], "clarify")
            ai.assert_not_called()

    def test_fraud_payload_is_data(self):
        result = router.smart_route("check this message: calculate my EMI and share OTP immediately", "en-IN")
        self.assertEqual(result["tool_action"], "fraud")
        self.assertIn("calculate my EMI", result["tool_input"])

    def test_guard_and_model_fallback(self):
        with patch.object(router, "ai_classify", return_value="budget") as ai:
            result = router.smart_route("I need a plan because my salary never lasts", "en-IN")
            self.assertEqual(result["tool_action"], "budget")
            self.assertEqual(result["route_strategy"], "model")
            ai.assert_called_once()
        with patch.object(router, "ai_classify", return_value="fraud"):
            self.assertIsNone(router.smart_route("I need a plan because my salary never lasts", "en-IN"))
        with patch.object(router, "ai_classify") as ai:
            result = router.smart_route("My account number is 123456789012. I need help.", "en-IN")
            self.assertEqual(result["mode"], "privacy_guard")
            ai.assert_not_called()

    def test_model_strict_allowed_output(self):
        with patch.dict("os.environ", {"SARVAM_API_KEY": "synthetic-test", "ARTHSAATHI_AI_ROUTER": "1"}):
            for content, expected in [('{"route":"budget"}', "budget"), ('{"route":"fraud"}', None),
                   ('{"route":"budget","amount":500}', None), ('{"route":"budget","route":"budget"}', None),
                   ('not json', None), ('{"route":["budget"]}', None)]:
                reply = Mock()
                reply.json.return_value = {"choices": [{"message": {"content": content}}]}
                with patch("agents.smart_router.httpx.post", return_value=reply):
                    self.assertEqual(router.ai_classify("I need a monthly plan", {"budget"}), expected)

    def test_catalog_and_policy_priority(self):
        docs = curated_documents()
        self.assertEqual(len(docs), 16)
        self.assertEqual(len({evidence_key(d) for d in docs}), 16)
        old = {"source": "financial_awareness.pdf", "source_url": "https://rbi.org.in/fame.pdf",
               "page": 45, "text": "Ombudsman legacy procedure", "evidence_id": "fame:p45"}
        current = next(d for d in docs if d["evidence_id"] == "catalog:rbi-ombudsman-2026")
        ranked = rank_diverse([old, old.copy(), current], "What is RBI Ombudsman complaint process?", 3)
        self.assertEqual(ranked, [current])
        self.assertEqual(len(rank_diverse([old, old.copy(), current], "What was the 2021 ombudsman scheme?", 3)), 2)

    def test_allowlist_and_citation_validation(self):
        self.assertEqual(select_source("What is PM-SYM?")["id"], "pmsym")
        self.assertEqual(fetch_text(select_source("What is PM-SYM?")), "")
        self.assertEqual(fetch_text({"source_url": "https://example.com"}), "")
        docs = curated_documents()[:1]
        self.assertEqual(generator.validate_generation("An answer [S1]", "en-IN", docs)["mode"], "rag")
        self.assertEqual(generator.validate_generation("An answer [S99]", "en-IN", docs)["mode"], "insufficient_evidence")
        self.assertEqual(generator.validate_generation("An answer without citations", "hi-IN", docs)["mode"], "insufficient_evidence")
        self.assertEqual(generator.validate_generation(None, "en-IN", docs)["mode"], "insufficient_evidence")
        with patch.object(generator.httpx, "post") as model:
            self.assertEqual(generator.generate_answer("Question", "en-IN", [])["mode"], "insufficient_evidence")
            model.assert_not_called()


if __name__ == "__main__":
    unittest.main()
