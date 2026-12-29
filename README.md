# Arth Saathi 2.0

A multilingual, accessible financial literacy and everyday money-management application built with **Flutter, FastAPI, Sarvam AI, hybrid RAG, PostgreSQL and Redis**. Designed for students, workers, farmers and anyone who wants to understand everyday financial concepts in simple language.

> Status: working local web and Android debug prototype. Public cloud deployment and production acceptance testing remain pending. The app is educational, not a bank, lender, financial adviser or government approval service.

## Features

- **Ask Saathi:** grounded financial education using multilingual retrieval, BM25, reciprocal rank fusion, a cross-encoder reranker, source citations and a bounded official-source fallback.
- **Voice and accessibility:** Sarvam speech-to-text, translation and text-to-speech; English, Hindi, Gujarati, Marathi, Tamil and Malayalam UI localizations, text scaling and contrast options.
- **Fraud Guard and Document Reader:** explainable text risk indicators; screenshot OCR; reviewed PDF, text and image extraction with consented explanation.
- **Money:** account-backed manual expense records, monthly dashboard, savings goals, budget planning and local fixed-rate EMI estimates.
- **Find schemes and learn:** preliminary profile-based scheme discovery, quizzes, persistent learning progress, recommendations and filtered official-source financial updates.
- **Backend fundamentals:** Argon2 password hashing, JWT sessions, relational constraints, Alembic migrations, shared Redis rate limits and public caching, bounded uploads and Docker Compose.

## Architecture

```text
Flutter (Web / Android)
        |
        | HTTP JSON, multipart audio/documents
        v
FastAPI + authentication + runtime security
        |
        +-- Intent router --> deterministic finance/education tools
        +-- RAG --> multilingual E5 + BM25 + reranker --> Sarvam LLM
        +-- Voice --> Sarvam STT / TTS
        +-- Document intake --> pypdf / Poppler / Tesseract
        |
        +-- PostgreSQL (durable account records)
        +-- Redis (limits and temporary public cache)
```

See `docs/Arth_Saathi_2.0_Complete_Project_Handbook.pdf` for the detailed architecture, technology choices, evaluation, code walkthroughs and release checklist.

## Repository structure

```text
backend/                 FastAPI, data models, authentication, configuration
  agents/                Domain tools, uploads, routing and personalization
  rag/                   Ingestion, semantic/lexical retrieval and generation
  voice/                 Speech services
  alembic/               Database migrations
  evaluation/            Synthetic tests and benchmark scripts
  knowledge_base/        RBI FAME source material
  data/                  Generated index of official educational text
mobile_app/              Flutter UI and platform projects
docker/                  PostgreSQL initialization
docs/                    Technical handbook
compose.yaml              Local container orchestration
```

## Prerequisites

- Git, Python 3.12+ and [uv](https://docs.astral.sh/uv/)
- Flutter SDK compatible with the project's `pubspec.yaml` (tested with Flutter 3.50.4 / Dart 3.14.4)
- PostgreSQL and Redis for a manual backend, or Docker Desktop with Compose
- Sarvam AI API key for live AI/speech calls; do not commit credentials
- Tesseract and language packs (English, Hindi, Gujarati, Marathi, Tamil, Malayalam), plus Poppler for local extraction; included in the Docker backend image

## Option A — local containers

From the project root PowerShell:

```powershell
Copy-Item .env.docker.example .env.docker
# Edit .env.docker: replace placeholders with unique secrets and your own API key.
docker compose --env-file .env.docker config --quiet
docker compose --env-file .env.docker build api
docker compose --env-file .env.docker up -d
```

The backend is available at `http://127.0.0.1:8002`, with API documentation at `/docs` and readiness at `/health/ready`. Model downloads may make the first startup slower. The containers are development infrastructure, not a public deployment.

In a separate terminal:

```powershell
cd mobile_app
flutter pub get
flutter gen-l10n
flutter run -d chrome --web-port=8081 --dart-define=API_BASE_URL=http://127.0.0.1:8002
```

## Option B — manual local services

Create a local PostgreSQL database `arthsaathi` and an application role `arthsaathi_app` with a secure password. Start Redis. From the project root:

```powershell
cd backend
Copy-Item .env.example .env
# Edit database settings, JWT secret (random, 32+ characters), and Sarvam key.
uv sync
uv run alembic upgrade head
uv run uvicorn main:app --reload --port 8000
```

Open `http://127.0.0.1:8000/docs`. In another terminal, run Flutter as above with `API_BASE_URL=http://127.0.0.1:8000`.

## Android development

Install Android Studio, the Android SDK (including required NDK), and run `flutter doctor`. With USB debugging enabled on your device:

```powershell
adb devices
adb reverse tcp:8000 tcp:8000
cd mobile_app
flutter devices
flutter run -d <device-id> --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

If using Docker on port 8002, forward that port and adjust the API URL. The committed Gradle wrapper uses the official checksum-pinned distribution URL; the developer's machine-specific local ZIP path is intentionally not committed. Use HTTPS and a signed release build for distribution.

## Knowledge base and evaluation

The local source is the Reserve Bank of India's [Financial Awareness Messages (FAME) PDF](https://rbi.org.in/CommonPerson/images/FAME202426022024.pdf), and the additional source catalog lives in `backend/rag/source_catalog.py`. The bundled PDF and generated index are official-source educational reference material, not user documents. Verify source freshness and applicable terms before redistribution outside the private project.

From `backend/`:

```powershell
uv run python -m rag.ingest
uv run python -m rag.retriever "What is compound interest?"
uv run python -m evaluation.evaluate_retrieval
```

Ingestion regenerates the local reference index. Live provider benchmarks consume API quota; use synthetic data and appropriate cost controls. The development evaluation recorded 100% hit@3 on 29 expanded questions (98.9% recall@3), which is a small offline retrieval result, not a guarantee of answer accuracy. The earlier 60-user Locust run hit configured HTTP 429 rate limits, not a proven production-capacity threshold.

## Safety and privacy

The application does not execute loans, payments or investments, certify lender legitimacy, or provide official scheme approval. OCR and risk indicators can be wrong. Only use synthetic or redacted documents during testing. Secrets, signing keys, local databases, backups, audio recordings, SDKs and generated builds are excluded. Do not share API keys or database credentials in issues or commit history. No open-source license is assigned here; respect project ownership and third-party source terms.

## Next steps

Complete end-to-end feature and accessibility checks on real devices, larger multilingual grounded-answer evaluation, security/privacy review, load and provider-quota testing, secure HTTPS staging, database backups and signed release builds before public launch.
