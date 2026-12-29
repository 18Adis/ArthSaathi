import sys

import httpx

from rag.retriever import Retriever, rank_diverse
from rag.translator import translate_to_english


def retrieve_multilingual(
    retriever,
    question,
    top_k=3
):

    # Detect non-ASCII letters as an initial
    # heuristic for translation.
    needs_translation = any(
        char.isalpha() and not char.isascii()
        for char in question
    )

    # Mayura supports up to 1000 characters.
    if not needs_translation or len(question) > 1000:
        return retriever.retrieve(
            question,
            top_k=top_k
        ), None

    try:
        translated_query = translate_to_english(question)

    except (
        httpx.HTTPError,
        RuntimeError,
        KeyError,
        ValueError
    ):
        # Fall back to multilingual retrieval
        return retriever.retrieve(
            question,
            top_k=top_k
        ), None

    if (
        not translated_query
        or translated_query.strip() == question.strip()
    ):
        return retriever.retrieve(
            question,
            top_k=top_k
        ), None

    # Retrieve candidates using original query.
    original_results = retriever.retrieve(
        question,
        top_k=6,
        strategy="hybrid"
    )

    # Retrieve candidates using English query.
    translated_results = retriever.retrieve(
        translated_query,
        top_k=6,
        strategy="hybrid"
    )

    # Merge and deduplicate.
    unique_documents = {}

    for document in original_results + translated_results:

        key = (
            document["source"],
            document["page"],
            document["text"]
        )

        unique_documents[key] = document

    documents = list(unique_documents.values())

    # Rerank using the normalized English query.
    pairs = [
        (translated_query, document["text"])
        for document in documents
    ]

    scores = retriever.reranker.predict(
        pairs,
        batch_size=8,
        show_progress_bar=False
    )

    ranked_documents = []

    for document, score in zip(documents, scores):

        result = document.copy()

        result["rerank_score"] = float(score)
        result["score"] = float(score)

        ranked_documents.append(result)

    ranked_documents.sort(
        key=lambda doc: doc["score"],
        reverse=True
    )

    return rank_diverse(ranked_documents, translated_query, top_k), translated_query


if __name__ == "__main__":

    retriever = Retriever()

    question = " ".join(sys.argv[1:])

    if not question:
        question = "चक्रवाढ व्याज म्हणजे काय?"

    results, translated = retrieve_multilingual(
        retriever,
        question
    )

    print("Original:", question)
    print("Translation:", translated or "Not used")

    for document in results:
        print("\nPage:", document["page"])
        print("Score:", document["score"])
        print("Content:", document["text"])
