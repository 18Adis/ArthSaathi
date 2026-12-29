import os
import base64
import binascii
from pathlib import Path

import httpx

from dotenv import load_dotenv
from fastapi import APIRouter, HTTPException, UploadFile, File, Form
from fastapi.responses import Response
from pydantic import BaseModel, Field


load_dotenv(
    Path(__file__).resolve().parents[1] / ".env"
)


router = APIRouter(
    prefix="/api/v1/voice",
    tags=["Voice Assistant"]
)


SARVAM_BASE_URL = "https://api.sarvam.ai"

SUPPORTED_LANGUAGES = {
    "en-IN",
    "hi-IN",
    "gu-IN",
    "mr-IN",
    "ta-IN",
    "ml-IN"
}

MAX_AUDIO_BYTES = 10 * 1024 * 1024


class TTSRequest(BaseModel):

    text: str = Field(
        min_length=1,
        max_length=2500
    )

    language: str = "en-IN"


def get_headers():

    api_key = os.getenv("SARVAM_API_KEY")

    if not api_key:
        raise HTTPException(
            status_code=503,
            detail="Sarvam API key is not configured."
        )

    return {
        "api-subscription-key": api_key
    }


async def sarvam_request(endpoint, **kwargs):

    try:
        async with httpx.AsyncClient(
            timeout=httpx.Timeout(45.0, connect=10.0)
        ) as client:

            response = await client.post(
                f"{SARVAM_BASE_URL}/{endpoint}",
                headers=get_headers(),
                **kwargs
            )

    except httpx.TimeoutException:
        raise HTTPException(
            status_code=504,
            detail="Voice service timed out."
        )

    except httpx.RequestError:
        raise HTTPException(
            status_code=502,
            detail="Unable to connect to Sarvam AI."
        )

    if response.status_code == 429:
        raise HTTPException(
            status_code=503,
            detail="Voice service rate limit reached."
        )

    if not response.is_success:
        raise HTTPException(
            status_code=502,
            detail="Sarvam AI could not process the request."
        )

    try:
        result = response.json()

        if not isinstance(result, dict):
            raise ValueError("Invalid response")

        return result

    except ValueError:
        raise HTTPException(
            status_code=502,
            detail="Invalid response from voice service."
        )


@router.post("/stt")
async def speech_to_text(
    file: UploadFile = File(...),
    language: str = Form("unknown")
):

    if language not in SUPPORTED_LANGUAGES | {"unknown"}:
        raise HTTPException(
            status_code=400,
            detail="Unsupported language."
        )

    try:
        audio_data = await file.read(MAX_AUDIO_BYTES + 1)
    finally:
        await file.close()

    if not audio_data:
        raise HTTPException(
            status_code=400,
            detail="Audio file is empty."
        )

    if len(audio_data) > MAX_AUDIO_BYTES:
        raise HTTPException(
            status_code=413,
            detail="Audio file is too large."
        )

    files = {
        "file": (
            file.filename or "recording.wav",
            audio_data,
            file.content_type or "application/octet-stream"
        )
    }

    data = {
        "model": "saaras:v4",
        "mode": "transcribe",
        "language_code": language
    }

    result = await sarvam_request(
        "speech-to-text",
        files=files,
        data=data
    )

    transcript = result.get("transcript")

    if not isinstance(transcript, str) or not transcript.strip():
        raise HTTPException(
            status_code=422,
            detail="No speech detected."
        )

    return {
        "transcript": transcript,
        "language": result.get("language_code") or language,
        "model": "saaras:v4"
    }


@router.post(
    "/tts",
    response_class=Response,
    responses={
        200: {
            "content": {"audio/wav": {}},
            "description": "Generated WAV audio"
        }
    }
)
async def text_to_speech(payload: TTSRequest):

    if payload.language not in SUPPORTED_LANGUAGES:
        raise HTTPException(
            status_code=400,
            detail="Unsupported language."
        )

    if not payload.text.strip():
        raise HTTPException(
            status_code=400,
            detail="Text cannot be empty."
        )

    data = {
        "text": payload.text,
        "language_code": payload.language,
        "model": "bulbul:v4-flash",
        "speaker": "simran_en_customer"
    }

    result = await sarvam_request(
        "text-to-speech",
        json=data
    )

    try:
        audio = base64.b64decode(
            result["audios"][0],
            validate=True
        )

        if not audio:
            raise ValueError("Empty audio")

    except (KeyError, IndexError, TypeError, ValueError, binascii.Error):
        raise HTTPException(
            status_code=502,
            detail="Unable to decode generated audio."
        )

    return Response(
        content=audio,
        media_type="audio/wav",
        headers={
            "Cache-Control": "no-store"
        }
    )
