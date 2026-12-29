"""Synthetic, offline Batch 4 regression checks. Run from backend."""
import unittest
import io
import struct
from unittest.mock import patch
from fastapi import FastAPI
from fastapi.testclient import TestClient
from pypdf import PdfWriter
from pypdf.generic import DictionaryObject, NameObject, DecodedStreamObject
from agents.upload_tools import router
from agents.intent_router import route_chat, asks_for_current
from rag.trusted_web import select_source, fetch_text, retrieve_live
from rag.source_catalog import CATALOG, curated_documents

app=FastAPI()
app.include_router(router)
client=TestClient(app)

def make_pdf():
    writer=PdfWriter()
    page=writer.add_blank_page(width=612,height=792)
    font=DictionaryObject({NameObject("/Type"):NameObject("/Font"),NameObject("/Subtype"):NameObject("/Type1"),NameObject("/BaseFont"):NameObject("/Helvetica")})
    page[NameObject("/Resources")]=DictionaryObject({NameObject("/Font"):DictionaryObject({NameObject("/F1"):writer._add_object(font)})})
    stream=DecodedStreamObject()
    stream.set_data(b"BT /F1 12 Tf 20 750 Td (APR and processing fee) Tj ET")
    page[NameObject("/Contents")]=writer._add_object(stream)
    data=io.BytesIO()
    writer.write(data)
    return data.getvalue()

class Batch4(unittest.TestCase):
    def test_text_pdf(self):
        for name,data in [("test.txt",b"APR and processing fee"),("test.pdf",make_pdf())]:
            response=client.post("/api/v1/uploads/extract",files={"file":(name,data)},data={"purpose":"document"})
            self.assertEqual(response.status_code,200,response.text)
            self.assertEqual({t["id"] for t in response.json()["terms"]},{"apr","processing_fee"})
    def test_unsupported(self):
        response=client.post("/api/v1/uploads/extract",files={"file":("bad.exe",b"MZ")},data={"purpose":"fraud"})
        self.assertEqual(response.status_code,422)
    def test_missing_ocr(self):
        png=b"\x89PNG\r\n\x1a\n"+struct.pack(">I",13)+b"IHDR"+struct.pack(">II",120,100)+b"\x00"*9
        with patch("agents.upload_tools.tesseract_exe",return_value=None):
            response=client.post("/api/v1/uploads/extract",files={"file":("test.png",png)},data={"purpose":"fraud"})
        self.assertEqual(response.json()["detail"],"ocr_unavailable")
    def test_consent(self):
        response=client.post("/api/v1/uploads/explain",json={"excerpt":"APR and processing fee in this loan","consent":False})
        self.assertEqual(response.json()["detail"],"consent_required")
    def test_routing(self):
        self.assertEqual(route_chat("calculate my EMI","en-IN")["tool_action"],"emi")
        self.assertEqual(route_chat("read this PDF","en-IN")["tool_action"],"document")
        self.assertEqual(route_chat("create a budget","en-IN")["tool_action"],"budget")
        self.assertEqual(route_chat("find government schemes","en-IN")["tool_action"],"schemes")
        self.assertEqual(route_chat("check this message: Share your OTP immediately","en-IN")["tool_action"],"fraud")
        self.assertIsNone(route_chat("What is EMI?","en-IN"))
        self.assertIsNone(route_chat("calculate my EMI and read this PDF","en-IN"))
        self.assertTrue(asks_for_current("latest PM-KISAN update"))
    def test_allowlist(self):
        self.assertGreaterEqual(len(curated_documents()),5)
        self.assertIs(select_source("what does DICGC insure"),CATALOG[1])
        self.assertIsNone(select_source("what is the weather"))
        self.assertEqual(fetch_text({"source_url":"https://example.com/"}),"")
        class FakeReranker:
            def predict(self,pairs,**kwargs): return [1.0]*len(pairs)
        class FakeRetriever: reranker=FakeReranker()
        with patch("rag.trusted_web.fetch_text",return_value=" ".join(["DICGC deposit insurance"]*40)) as mocked:
            sources=retrieve_live(FakeRetriever(),"DICGC deposit insurance")
        mocked.assert_called_once_with(CATALOG[1])
        self.assertTrue(sources)
        self.assertTrue(all(s["source_url"]==CATALOG[1]["source_url"] and s["page"]==0 for s in sources))

if __name__=="__main__":
    unittest.main()
