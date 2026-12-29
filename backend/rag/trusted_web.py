"""Restricted live lookup only on a fixed, reviewed official URL catalog."""
import re
import time
from html.parser import HTMLParser

import httpx

from rag.source_catalog import CATALOG

MAX_BYTES = 512 * 1024
MAX_CHUNKS = 30
BLOCK = {"script", "style", "noscript", "nav", "footer", "header", "svg", "form", "iframe"}
BOUNDARIES = {"p", "div", "li", "td", "tr", "h1", "h2", "h3", "h4", "br", "section", "article"}


class PlainHTML(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.skip = []
        self.parts = []

    def handle_starttag(self, tag, attrs):
        if tag in BLOCK:
            self.skip.append(tag)
        if not self.skip and tag in BOUNDARIES:
            self.parts.append("\n")

    def handle_endtag(self, tag):
        if self.skip:
            if tag == self.skip[-1]:
                self.skip.pop()
        elif tag in BOUNDARIES:
            self.parts.append("\n")

    def handle_data(self, data):
        if not self.skip:
            self.parts.append(data + " ")


def select_source(question):
    query = question.casefold()
    ranked = [(sum(len(keyword) for keyword in item["keywords"]
                   if re.search(r"(?<!\w)" + re.escape(keyword) + r"(?!\w)", query)),
               index, item) for index, item in enumerate(CATALOG)]
    score, _, selected = max(ranked, key=lambda candidate: (candidate[0], -candidate[1]))
    return selected if score > 0 else None


def fetch_text(selected):
    # No arbitrary user URLs, user query, authentication or redirects are sent.
    if not any(selected is item for item in CATALOG) or selected.get("live_lookup") is False:
        return ""
    body = bytearray()
    try:
        start = time.monotonic()
        with httpx.Client(timeout=httpx.Timeout(5.0), follow_redirects=False, trust_env=False) as client:
            with client.stream("GET", selected["source_url"], headers={"Accept": "text/html",
                              "Accept-Encoding": "identity",
                              "User-Agent": "ArthSaathi-Education/2.0"}) as response:
                if (response.status_code != 200 or "text/html" not in response.headers.get("content-type", "")
                    or response.headers.get("content-encoding", "identity").lower() != "identity"):
                    return ""
                for chunk in response.iter_bytes(chunk_size=16384):
                    if time.monotonic() - start > 7 or len(body) + len(chunk) > MAX_BYTES:
                        return ""
                    body.extend(chunk)
                content = body.decode(response.encoding or "utf-8", "replace")
        parser = PlainHTML()
        parser.feed(content)
        return " ".join("".join(parser.parts).split())
    except (httpx.HTTPError, UnicodeError, ValueError):
        return ""


def retrieve_live(retriever, question, translated=None):
    query = translated or question
    selected = select_source(query)
    if selected is None or selected.get("live_lookup") is False:
        return []
    words = fetch_text(selected).split()
    if len(words) < 25:
        return []
    chunks = [" ".join(words[start:start + 150]) for start in range(0, len(words), 120)]
    terms = set(re.findall(r"[a-z0-9]+", query.casefold()))
    candidates = sorted(chunks, key=lambda text: len(terms & set(re.findall(r"[a-z0-9]+", text.casefold()))),
                        reverse=True)[:MAX_CHUNKS]
    if not candidates:
        return []
    scores = retriever.reranker.predict([(query, text) for text in candidates], batch_size=8,
                                      show_progress_bar=False)
    ranked = sorted(zip(candidates, scores), key=lambda row: float(row[1]), reverse=True)[:3]
    return [{"source": selected["source"] + " (live official page)", "source_url": selected["source_url"],
             "page": 0, "text": text} for text, _ in ranked]
