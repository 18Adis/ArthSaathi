"""Batch 7 regression tests: synthetic documents, no paid calls or private data."""
import io
import shutil
import subprocess
import unittest
import zlib
from unittest.mock import patch

from fastapi import FastAPI, HTTPException
from fastapi.testclient import TestClient
from pypdf import PdfWriter
from pypdf.generic import (ArrayObject, DictionaryObject, NameObject, NumberObject,
                           DecodedStreamObject, EncodedStreamObject)
from agents import upload_tools as uploads
from agents import smart_router
from rag.query_glossary import enrich_question

app = FastAPI()
app.include_router(uploads.router)
client = TestClient(app)


def text_pdf():
    writer = PdfWriter()
    page = writer.add_blank_page(width=400, height=220)
    font = DictionaryObject({NameObject('/Type'): NameObject('/Font'),
        NameObject('/Subtype'): NameObject('/Type1'), NameObject('/BaseFont'): NameObject('/Helvetica')})
    page[NameObject('/Resources')] = DictionaryObject({NameObject('/Font'): DictionaryObject({NameObject('/F1'): font})})
    contents = DecodedStreamObject()
    contents.set_data(b'BT /F1 20 Tf 25 160 Td (APR 12 percent.) Tj 0 -35 Td (Processing fee 500 rupees.) Tj ET')
    page[NameObject('/Contents')] = writer._add_object(contents)
    f = io.BytesIO(); writer.write(f); return f.getvalue()


def scanned_pdf():
    """Rasterize our synthetic text PDF, then embed ONLY its image in a new PDF."""
    exe = uploads.pdftoppm_exe()
    ppm = subprocess.run([exe, '-f', '1', '-l', '1', '-scale-to', '1300', '-singlefile', '-'],
                         input=text_pdf(), capture_output=True, timeout=8, check=True).stdout
    magic, dimensions, depth, pixels = ppm.split(b'\n', 3)
    assert magic == b'P6' and depth == b'255'
    width, height = map(int, dimensions.split())
    writer = PdfWriter(); page = writer.add_blank_page(width=400, height=220)
    image = EncodedStreamObject(); image._data = zlib.compress(pixels)
    image.update({NameObject('/Type'): NameObject('/XObject'), NameObject('/Subtype'): NameObject('/Image'),
                  NameObject('/Width'): NumberObject(width), NameObject('/Height'): NumberObject(height),
                  NameObject('/ColorSpace'): NameObject('/DeviceRGB'), NameObject('/BitsPerComponent'): NumberObject(8),
                  NameObject('/Filter'): NameObject('/FlateDecode')})
    page[NameObject('/Resources')] = DictionaryObject({NameObject('/XObject'): DictionaryObject({NameObject('/Im0'): writer._add_object(image)})})
    stream = DecodedStreamObject(); stream.set_data(b'q 400 0 0 220 0 0 cm /Im0 Do Q')
    page[NameObject('/Contents')] = writer._add_object(stream)
    f = io.BytesIO(); writer.write(f); return f.getvalue()


class Batch7(unittest.TestCase):
    def test_digitally_generated_pdf_still_works(self):
        with patch.object(uploads, 'render_pdf_page') as raster:
            data = uploads.extract_content(text_pdf(), 'document', 'en-IN', 'sample.pdf')
            self.assertEqual(data['pages'][0]['method'], 'text')
            self.assertIn('APR', data['pages'][0]['text'])
            raster.assert_not_called()

    def test_scan_integration(self):
        if not uploads.pdftoppm_exe() or not uploads.tesseract_exe():
            self.skipTest('Poppler and Tesseract required for real integration test')
        raw = scanned_pdf()
        response = client.post('/api/v1/uploads/extract', files={'file': ('scan.pdf', raw)}, data={'purpose': 'document'})
        self.assertEqual(response.status_code, 200, response.text)
        data = response.json()
        self.assertEqual(data['pages'][0]['method'], 'ocr')
        self.assertIn('APR', data['pages'][0]['text'])
        self.assertIn('processing_fee', [term['id'] for term in data['terms']])

    def test_screenshot_integration(self):
        if not uploads.pdftoppm_exe() or not uploads.tesseract_exe():
            self.skipTest('Poppler and Tesseract required for real integration test')
        import time
        raster = uploads.render_pdf_page(text_pdf(), 1, time.monotonic() + 10)
        response = client.post('/api/v1/uploads/extract', files={'file': ('example.png', raster)}, data={'purpose': 'fraud'})
        self.assertEqual(response.status_code, 200, response.text)
        self.assertIn('APR', response.json()['pages'][0]['text'])

    def test_missing_renderer_error(self):
        writer = PdfWriter(); writer.add_blank_page(width=300, height=300)
        out = io.BytesIO(); writer.write(out)
        with patch.object(uploads, 'pdftoppm_exe', return_value=None):
            with self.assertRaises(HTTPException) as exc:
                uploads.extract_content(out.getvalue(), 'document', 'en-IN', 'blank.pdf')
        self.assertEqual(exc.exception.detail, 'pdf_renderer_unavailable')

    def test_ocr_page_limit_and_partial(self):
        data = {'pages': [{'page': i, 'text': ''} for i in range(1, 6)], 'page_count': 5, 'truncated': False}
        with patch.object(uploads.subprocess, 'run') as worker, patch.object(uploads, 'render_pdf_page', return_value=b'fake') as render, patch.object(uploads, 'ocr_image', return_value={'pages': [{'text': 'Example text about APR'}]}):
            import json
            worker.return_value.stdout = json.dumps(data).encode()
            result = uploads.extract_pdf(b'%PDF-test', 'en-IN')
        self.assertEqual(render.call_count, 3)
        self.assertTrue(result['truncated'])
        self.assertIn('ocr_page_limit', result['warnings'])
        self.assertEqual(result['pages'][-1]['method'], 'unread')

    def test_sensitive_excerpt_blocked_before_network(self):
        with patch.object(uploads.httpx, 'post') as external:
            response = client.post('/api/v1/uploads/explain', json={'excerpt': 'Synthetic account number 123456789012', 'consent': True})
            self.assertEqual(response.status_code, 422)
            self.assertEqual(response.json()['detail'], 'sensitive_excerpt')
            external.assert_not_called()

    def test_glossary(self):
        self.assertIn('compound interest', enrich_question('चक्रवाढ व्याज म्हणजे काय?'))
        self.assertIn('dormant', enrich_question('બેંક ખાતું નિષ્ક્રિય ક્યારે ગણાય?'))
        self.assertEqual(enrich_question('What is a budget?'), 'What is a budget?')

    def test_reporting_not_classifier(self):
        with patch.object(smart_router, 'ai_classify') as classify:
            self.assertIsNone(smart_router.smart_route('I need to report financial cyber fraud', 'en-IN'))
            classify.assert_not_called()


if __name__ == '__main__':
    unittest.main()
