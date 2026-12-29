"""Arth Saathi AI benchmark. Default mode is local-only, without Sarvam calls."""
import argparse
import json
import os
import re
import statistics
import time
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
QUESTION = "What is a budget?"
HINDI = "\u092c\u091c\u091f \u0915\u094d\u092f\u093e \u0939\u0948?"
BASE_URL = "http://127.0.0.1:8000"


def ms(start):
    return round((time.perf_counter() - start) * 1000, 2)


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8-sig"))


def retrieval_benchmark(report):
    # Use only already downloaded model weights; never call translation or LLM.
    os.environ["HF_HUB_OFFLINE"] = "1"
    from rag.retriever import Retriever
    from evaluation.evaluate_retrieval import evaluate

    dataset = read_json(ROOT / "evaluation" / "dataset.json")
    if not dataset:
        raise ValueError("Empty retrieval evaluation dataset")
    start = time.perf_counter()
    retriever = Retriever()
    report["model_initialization_ms"] = ms(start)
    print(f"Model initialization: {report['model_initialization_ms']} ms")
    report["dataset_questions"] = len(dataset)
    report["retrieval"] = []
    for strategy in ("semantic", "hybrid", "hybrid_rerank"):
        print(f"\n--- {strategy} ---")
        report["retrieval"].append(evaluate(retriever, dataset, strategy))


def checked_json(response):
    response.raise_for_status()
    value = response.json()
    if not isinstance(value, dict):
        raise ValueError("Unexpected JSON shape")
    return value


def require(condition):
    if not condition:
        raise ValueError("Response validation failed")


def checked_audio(response):
    response.raise_for_status()
    content = response.content
    require(len(content) > 44 and content[:4] == b"RIFF" and content[8:12] == b"WAVE")
    return content


def live_benchmark(report, client=None):
    import httpx
    from rag.generator import generate_answer
    from rag.translator import translate_to_english

    stages = report["live_stages"] = []

    def measure(name, action, describe=lambda _: {}):
        start = time.perf_counter()
        try:
            value = action()
            details = describe(value)
            row = {"stage": name, "status": "ok", "latency_ms": ms(start), **details}
        except Exception as exc:
            row = {"stage": name, "status": "failed", "latency_ms": ms(start),
                   "error_type": type(exc).__name__}
            if isinstance(exc, httpx.HTTPStatusError):
                row["http_status"] = exc.response.status_code
            value = None
        stages.append(row)
        # Only sanitized metadata; never print raw API errors or API keys.
        print(json.dumps(row, ensure_ascii=True), flush=True)
        return value

    def run(c):
        def ready():
            state = checked_json(c.get("/health/ready"))
            require(state.get("status") == "ready")
            return state

        if measure("backend_readiness", ready) is None:
            return

        def translation():
            result = translate_to_english(HINDI)
            require(isinstance(result, str) and bool(result.strip()))
            return result

        measure("sarvam_translation_hi_en", translation,
                lambda value: {"output_chars": len(value)})

        documents = [
            doc for doc in read_json(ROOT / "data" / "documents.json")
            if doc.get("page") == 7 and "budget" in doc.get("text", "").casefold()
        ][:3]

        def generation():
            require(bool(documents))
            result = generate_answer(QUESTION, "en-IN", documents)
            require(isinstance(result, dict) and bool(result.get("response")))
            return result

        def describe_answer(value):
            return {"mode": value.get("mode"), "source_count": len(value.get("sources", [])),
                    "answer_chars": len(value.get("response", ""))}

        measure("sarvam_llm_generation_with_fixed_context", generation, describe_answer)

        def tts(text):
            return checked_audio(c.post("/api/v1/voice/tts", json={"text": text, "language": "en-IN"}))

        fixture = measure("tts_synthetic_question_setup", lambda: tts(QUESTION),
                          lambda audio: {"audio_bytes": len(audio)})
        if fixture is None:
            return

        voice_start = time.perf_counter()

        def stt():
            result = checked_json(c.post(
                "/api/v1/voice/stt",
                files={"file": ("benchmark.wav", fixture, "audio/wav")},
                data={"language": "en-IN"}
            ))
            require(isinstance(result.get("transcript"), str) and bool(result["transcript"].strip()))
            return result["transcript"]

        def normalized(text):
            return " ".join(re.findall(r"[a-z0-9]+", text.casefold()))

        transcript = measure("speech_to_text", stt,
                             lambda value: {"matches_reference": normalized(value) == normalized(QUESTION)})
        if transcript is None:
            return

        # Do not send unexpected content to the chatbot or incur extra translation calls.
        if normalized(transcript) != normalized(QUESTION) or not transcript.isascii():
            report["voice_pipeline_status"] = "stopped_transcript_mismatch"
            print("Transcript differs from the synthetic reference; chat/TTS skipped.")
            return

        def chat():
            result = checked_json(c.post("/api/v1/chat", json={
                "message": transcript, "language": "en-IN"
            }))
            require(bool(result.get("response")) and result.get("mode") in ("rag", "insufficient_evidence"))
            return result

        answer = measure("chat_api_end_to_end", chat, describe_answer)
        if answer is None:
            return

        audio = measure("answer_text_to_speech", lambda: tts(answer["response"][:2500]),
                        lambda value: {"audio_bytes": len(value),
                                       "answer_truncated": len(answer["response"]) > 2500})
        if audio is not None:
            report["voice_pipeline_status"] = "completed"
            report["voice_pipeline_total_ms"] = ms(voice_start)
            print(f"Voice pipeline total (STT + chat + TTS): {report['voice_pipeline_total_ms']} ms")

    if client is not None:
        run(client)
    else:
        with httpx.Client(base_url=BASE_URL, timeout=httpx.Timeout(90.0, connect=5.0),
                          trust_env=False, follow_redirects=False) as local_client:
            run(local_client)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--phase", choices=("retrieval", "live"), default="retrieval")
    args = parser.parse_args()
    report = {"phase": args.phase, "timestamp_utc": datetime.now(timezone.utc).isoformat()}
    failed = False
    try:
        if args.phase == "retrieval":
            retrieval_benchmark(report)
        else:
            print("Live phase: up to six Sarvam requests, synthetic data only, no retries.")
            live_benchmark(report)
            failed = (report.get("voice_pipeline_status") != "completed" or
                      any(stage["status"] != "ok" for stage in report.get("live_stages", [])))
    except Exception as exc:
        report["benchmark_error"] = type(exc).__name__
        failed = True
    finally:
        print("\n=== BENCHMARK SUMMARY ===")
        print(json.dumps(report, indent=2, ensure_ascii=True))
        timestamp = datetime.now(timezone.utc).strftime("%Y%m%d_%H%M%S_%f")
        output = ROOT / "evaluation" / f"ai_benchmark_{args.phase}_{timestamp}.json"
        output.write_text(json.dumps(report, indent=2, ensure_ascii=True), encoding="utf-8")
        print(f"Report saved: {output.name}")
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
