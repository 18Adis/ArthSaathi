import os
from pathlib import Path

import httpx
from dotenv import load_dotenv


BASE_DIR = Path(__file__).resolve().parent.parent

load_dotenv(BASE_DIR / ".env")


def translate_to_english(question):

    api_key = os.getenv("SARVAM_API_KEY")

    if not api_key:
        raise RuntimeError("Sarvam API key not configured")

    response = httpx.post(
        "https://api.sarvam.ai/translate",

        headers={
            "api-subscription-key": api_key,
            "Content-Type": "application/json"
        },

        json={
            "input": question,
            "source_language_code": "auto",
            "target_language_code": "en-IN",
            "model": "mayura:v1",
            "mode": "formal"
        },

        timeout=10.0
    )

    response.raise_for_status()

    return response.json()["translated_text"]


if __name__ == "__main__":

    question = "चक्रवाढ व्याज म्हणजे काय?"

    translated = translate_to_english(question)

    print("Original:", question)
    print("Translated:", translated)