"""Small standalone PDF worker: bounded output; no network or persistent storage."""
import io
import json
import sys

MAX_FILE = 5 * 1024 * 1024
MAX_PAGES = 12
MAX_CHARS = 20000


def extract_pdf(raw):
    from pypdf import PdfReader
    reader = PdfReader(io.BytesIO(raw), strict=False)
    if reader.is_encrypted:
        raise ValueError("encrypted_pdf")
    page_count = len(reader.pages)
    pages, remaining = [], MAX_CHARS
    truncated = page_count > MAX_PAGES
    for index, page in enumerate(reader.pages[:MAX_PAGES], start=1):
        if remaining <= 0:
            truncated = True
            break
        text = (page.extract_text() or "").strip()
        if len(text) > remaining:
            truncated = True
        pages.append({"page": index, "text": text[:remaining]})
        remaining -= min(len(text), remaining)
    return {"pages": pages, "truncated": truncated, "page_count": page_count}


if __name__ == "__main__":
    # On Linux, constrain PDF parser memory/CPU. Windows has the parent timeout.
    try:
        import resource
        resource.setrlimit(resource.RLIMIT_AS, (450 * 1024 * 1024, 450 * 1024 * 1024))
        resource.setrlimit(resource.RLIMIT_CPU, (12, 14))
    except (ImportError, OSError, ValueError):
        pass
    try:
        raw = sys.stdin.buffer.read(MAX_FILE + 1)
        if len(raw) > MAX_FILE or not raw.startswith(b"%PDF-"):
            raise ValueError("invalid_pdf")
        print(json.dumps(extract_pdf(raw), ensure_ascii=True))
    except Exception:
        # Do not print document contents or parser internals.
        sys.exit(2)
