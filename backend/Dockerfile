FROM python:3.14-slim
COPY --from=ghcr.io/astral-sh/uv:0.12.5 /uv /usr/local/bin/uv
ENV PYTHONUNBUFFERED=1 PYTHONDONTWRITEBYTECODE=1 HF_HOME=/home/app/.cache/huggingface TOKENIZERS_PARALLELISM=false OMP_NUM_THREADS=2 MKL_NUM_THREADS=2
WORKDIR /app
RUN apt-get update && apt-get install -y --no-install-recommends libgomp1 ca-certificates poppler-utils tesseract-ocr tesseract-ocr-eng tesseract-ocr-hin tesseract-ocr-guj tesseract-ocr-mar tesseract-ocr-tam tesseract-ocr-mal && rm -rf /var/lib/apt/lists/*
COPY requirements.docker.txt constraints.docker.txt ./
RUN uv pip install --system --no-cache --torch-backend=cpu -r requirements.docker.txt -c constraints.docker.txt && uv pip check --system
RUN groupadd --gid 10001 app && useradd --uid 10001 --gid 10001 --create-home app && mkdir -p /home/app/.cache/huggingface && chown -R app:app /home/app
COPY --chown=app:app main.py database.py models.py auth.py account_data.py runtime_security.py alembic.ini ./
COPY --chown=app:app agents/ ./agents/
COPY --chown=app:app rag/ ./rag/
COPY --chown=app:app voice/ ./voice/
COPY --chown=app:app data/ ./data/
COPY --chown=app:app alembic/ ./alembic/
USER app
EXPOSE 8000
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000", "--no-proxy-headers"]
