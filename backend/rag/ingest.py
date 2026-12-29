import json
from pathlib import Path

import numpy as np
from pypdf import PdfReader
from sentence_transformers import SentenceTransformer


BASE_DIR = Path(__file__).resolve().parent.parent
KNOWLEDGE_DIR = BASE_DIR / "knowledge_base"
DATA_DIR = BASE_DIR / "data"

MODEL_NAME = "intfloat/multilingual-e5-small"

SOURCE_URL = (
    "https://rbi.org.in/CommonPerson/images/FAME202426022024.pdf"
)


def chunk_text(text, chunk_size=180, overlap=30):
    words = text.split()

    chunks = []

    for start in range(0, len(words), chunk_size - overlap):
        chunk = " ".join(words[start:start + chunk_size])

        if chunk:
            chunks.append(chunk)

    return chunks


def ingest():
    documents = []

    pdf_path = KNOWLEDGE_DIR / "financial_awareness.pdf"

    reader = PdfReader(pdf_path)

    for page_number, page in enumerate(reader.pages, start=1):
        text = page.extract_text() or ""

        for chunk in chunk_text(text):
            documents.append({
                "text": chunk,
                "source": pdf_path.name,
                "source_url": SOURCE_URL,
                "page": page_number
            })

    if not documents:
        raise ValueError("No text could be extracted from the PDF.")

    print(f"Total chunks: {len(documents)}")

    model = SentenceTransformer(MODEL_NAME)

    passages = [
        "passage: " + document["text"]
        for document in documents
    ]

    embeddings = model.encode(
        passages,
        normalize_embeddings=True,
        convert_to_numpy=True
    )

    DATA_DIR.mkdir(exist_ok=True)

    np.save(DATA_DIR / "embeddings.npy", embeddings)

    with open(
        DATA_DIR / "documents.json",
        "w",
        encoding="utf-8"
    ) as file:
        json.dump(
            documents,
            file,
            ensure_ascii=False,
            indent=2
        )

    print("Knowledge base indexed successfully.")
    print(f"Embedding shape: {embeddings.shape}")


if __name__ == "__main__":
    ingest()