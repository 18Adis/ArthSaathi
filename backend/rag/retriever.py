import argparse
import json
import unicodedata
from pathlib import Path

import numpy as np
import regex
from rag.source_catalog import curated_documents
from rag.trusted_web import select_source
from rag.query_glossary import enrich_question
from rank_bm25 import BM25Okapi
from sentence_transformers import (
    SentenceTransformer,
    CrossEncoder
)


BASE_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = BASE_DIR / "data"

EMBEDDING_MODEL = "intfloat/multilingual-e5-small"

RERANKER_MODEL = (
    "cross-encoder/mmarco-mMiniLMv2-L12-H384-v1"
)


def tokenize(text):
    text = unicodedata.normalize("NFKC", text).casefold()

    return regex.findall(
        r"[\p{L}\p{M}\p{N}]+",
        text
    )


def evidence_key(document):
    """Page-level citation identity, not a page number shared by unrelated sources."""
    return document.get("evidence_id") or f"{document['source_url']}#page={document['page']}"


def rank_diverse(documents, question, top_k):
    chosen = select_source(question)
    updated_ombudsman = (chosen is not None and chosen["id"] == "rbi-ombudsman-2026"
                          and "2021" not in question)
    if updated_ombudsman:
        # The legacy 2024 FAME pages discuss the superseded 2021 procedure.
        # Keep the newer verified source first; do not mingle obsolete procedure.
        documents = [doc for doc in documents if not (
            doc["source"] == "financial_awareness.pdf" and (
                doc["page"] in (45, 46) or "ombudsman" in doc["text"].casefold()
            )
        )]
        documents = sorted(documents, key=lambda doc: doc.get("evidence_id") == "catalog:rbi-ombudsman-2026",
                           reverse=True)
    seen, results = set(), []
    for doc in documents:
        key = evidence_key(doc)
        if key not in seen:
            seen.add(key)
            results.append(doc)
            if len(results) >= top_k:
                break
    return results


class Retriever:

    def __init__(self, data_dir=DATA_DIR):

        print("Loading embedding model...")

        self.model = SentenceTransformer(
            EMBEDDING_MODEL
        )

        self.embeddings = np.load(
            Path(data_dir) / "embeddings.npy"
        )

        with open(
            Path(data_dir) / "documents.json",
            encoding="utf-8"
        ) as file:
            self.documents = json.load(file)

        if len(self.documents) != len(self.embeddings):
            raise ValueError("Document and embedding counts differ")
        self.base_count = len(self.documents)
        for document in self.documents:
            document["evidence_id"] = f"fame:p{document['page']}"

        # Keep the existing RBI PDF index and embed reviewed official web notes.
        extra = curated_documents()
        if extra:
            extra_embeddings = self.model.encode(
                ["passage: " + document["text"] for document in extra],
                normalize_embeddings=True, convert_to_numpy=True
            )
            self.embeddings = np.concatenate([self.embeddings, extra_embeddings], axis=0)
            self.documents.extend(extra)

        # Build BM25 index
        tokenized_documents = [
            tokenize(document["text"])
            for document in self.documents
        ]

        self.bm25 = BM25Okapi(tokenized_documents)
        self.legacy_count = self.base_count + 5
        self.legacy_bm25 = BM25Okapi(tokenized_documents[:self.legacy_count])
        self.by_evidence = {doc["evidence_id"]: i for i, doc in enumerate(self.documents)
                            if doc["evidence_id"].startswith("catalog:")}

        # Load reranking model
        print("Loading reranker...")

        self.reranker = CrossEncoder(
            RERANKER_MODEL,
            max_length=512
        )

    def retrieve(
        self,
        question,
        top_k=3,
        strategy="hybrid_rerank"
    ):

        legacy = strategy == "legacy_hybrid_rerank"
        search_question = question if legacy else enrich_question(question)
        # 1. Semantic search
        query_embedding = self.model.encode(
            "query: " + search_question,
            normalize_embeddings=True
        )

        embeddings = self.embeddings[:self.legacy_count] if legacy else self.embeddings
        semantic_scores = embeddings @ query_embedding

        semantic_indices = np.argsort(
            semantic_scores
        )[::-1]

        # Baseline for evaluation
        if strategy == "semantic":
            results = []

            for index in semantic_indices[:max(top_k * 3, 12)]:
                document = self.documents[int(index)].copy()

                document["score"] = float(
                    semantic_scores[index]
                )

                results.append(document)

            return rank_diverse(results, question, top_k)

        # 2. BM25 keyword search
        bm25_scores = (self.legacy_bm25 if legacy else self.bm25).get_scores(
            tokenize(search_question)
        )

        keyword_indices = [
            int(index)
            for index in np.argsort(bm25_scores)[::-1]
            if bm25_scores[index] > 0
        ][:12]

        # 3. Reciprocal Rank Fusion
        fused_scores = {}

        for rank, index in enumerate(
            semantic_indices[:12],
            start=1
        ):
            index = int(index)

            fused_scores[index] = (
                fused_scores.get(index, 0)
                + 1 / (60 + rank)
            )

        for rank, index in enumerate(
            keyword_indices,
            start=1
        ):
            fused_scores[index] = (
                fused_scores.get(index, 0)
                + 1 / (60 + rank)
            )

        candidates = sorted(
            fused_scores,
            key=fused_scores.get,
            reverse=True
        )[:max(8 if legacy else 12, top_k)]
        if not legacy:
            # A recognised exact official topic may enter the candidate pool,
            # but the cross-encoder still scores the passage against the question.
            selected = select_source(question)
            if selected:
                index = self.by_evidence.get("catalog:" + selected["id"])
                if index is not None and index not in candidates:
                    candidates.append(index)
                    fused_scores.setdefault(index, 0.0)

        # 4. Cross-encoder reranking
        rerank_scores = {}

        if strategy in ("hybrid_rerank", "legacy_hybrid_rerank"):
            pairs = [
                (
                    search_question,
                    self.documents[index]["text"]
                )
                for index in candidates
            ]

            scores = self.reranker.predict(
                pairs,
                batch_size=8,
                show_progress_bar=False
            )

            rerank_scores = {
                index: float(score)
                for index, score in zip(candidates, scores)
            }

            candidates = sorted(
                candidates,
                key=rerank_scores.get,
                reverse=True
            )

        # 5. Return best passages
        results = []

        for index in (candidates[:top_k] if legacy else candidates):

            document = self.documents[index].copy()

            document["semantic_score"] = float(
                semantic_scores[index]
            )

            document["bm25_score"] = float(
                bm25_scores[index]
            )

            document["rrf_score"] = fused_scores[index]

            document["rerank_score"] = (
                rerank_scores.get(index)
            )

            document["score"] = rerank_scores.get(
                index,
                fused_scores[index]
            )

            results.append(document)

        return results if legacy else rank_diverse(results, question, top_k)


if __name__ == "__main__":

    parser = argparse.ArgumentParser()

    parser.add_argument("question")

    parser.add_argument(
        "--strategy",
        choices=[
            "semantic",
            "hybrid",
            "hybrid_rerank",
            "legacy_hybrid_rerank"
        ],
        default="hybrid_rerank"
    )

    args = parser.parse_args()

    retriever = Retriever()

    results = retriever.retrieve(
        args.question,
        strategy=args.strategy
    )

    for result in results:
        print("\nScore:", result["score"])
        print("Page:", result["page"])
        print("Content:", result["text"])
