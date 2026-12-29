"""Offline retrieval benchmark. No translation, chat generation, or external requests."""
import argparse
import json
import statistics
import time
from pathlib import Path
import numpy as np
from rag.retriever import Retriever, DATA_DIR, evidence_key

NEW = [
    ("My bank hasn't resolved my complaint. Which RBI scheme applies from July 2026?", "rbi-ombudsman-2026"),
    ("How can I obtain a full annual credit history report without paying?", "credit-report"),
    ("Can a person without a bank account open a basic Jan Dhan account?", "pmjdy"),
    ("Which voluntary pension scheme covers unorganised workers aged 18 to 40?", "pmsym"),
    ("What is the standard annual premium for PMJJBY?", "pmjjby"),
    ("What does PMSBY cover?", "pmsby"),
    ("What does per-unit net asset value of a mutual fund mean?", "sebi-nav"),
    ("What is investing a fixed amount regularly through a SIP?", "sebi-sip"),
    ("Where can I see the risk level label of a mutual fund?", "sebi-riskometer"),
    ("Which official grievance portal handles insurance complaints?", "irdai-grievance"),
    ("What is the official helpline for reporting financial cyber fraud?", "cyber-fraud"),
    ("जन धन खाते में न्यूनतम बैलेंस जरूरी है?", "pmjdy"),
    ("म्यूचुअल फंड का NAV क्या है?", "sebi-nav"),
    ("વીમાની ફરિયાદ માટે બિમા ભરોસા શું છે?", "irdai-grievance"),
    ("PM-SYM योजनेसाठी कोण पात्र आहे?", "pmsym"),
    ("நிதி இணைய மோசடியைப் புகாரளிக்க 1930 எதற்கு?", "cyber-fraud"),
    ("SIP വഴി സ്ഥിരമായി നിക്ഷേപിക്കുക എന്നാൽ എന്താണ്?", "sebi-sip"),
]


def dataset(path):
    base = json.loads(Path(path).read_text(encoding="utf-8-sig"))
    alternatives = {53: "rbi-kfs", 11: "credit-report", 29: "npci-upi",
                    41: "dicgc", 45: "rbi-ombudsman-2026", 46: "rbi-ombudsman-2026"}
    cases = []
    for index, row in enumerate(base):
        pages = row["relevant_pages"]
        expected = {f"fame:p{p}" for p in pages}
        expected |= {f"catalog:{alternatives[p]}" for p in pages if p in alternatives}
        cases.append({"id": f"core-{index+1}", "group": "existing", "question": row["question"],
                      "expected": sorted(expected)})
    cases.extend({"id": f"new-{i+1}", "group": "expanded", "question": q, "expected": ["catalog:"+doc]}
                 for i, (q, doc) in enumerate(NEW))
    return cases


def summarize(rows):
    return {"questions": len(rows),
            "hit_at_3": round(statistics.mean(row["hit"] for row in rows), 3),
            "recall_at_3": round(statistics.mean(row["recall"] for row in rows), 3),
            "mrr_at_3": round(statistics.mean(row["rr"] for row in rows), 3),
            "mean_ms": round(statistics.mean(row["latency_ms"] for row in rows), 1),
            "p95_ms": round(float(np.percentile([row["latency_ms"] for row in rows], 95)), 1)}


def evaluate(retriever, cases, strategy):
    retriever.retrieve("What is a bank account?", strategy=strategy)
    rows = []
    for case in cases:
        start = time.perf_counter()
        found = retriever.retrieve(case["question"], top_k=3, strategy=strategy)
        latency = (time.perf_counter() - start) * 1000
        ids = [evidence_key(doc) for doc in found]
        golden = set(case["expected"])
        relevant = golden.intersection(ids)
        rank = next((i for i, ref in enumerate(ids, 1) if ref in golden), None)
        rows.append({**case, "retrieved": ids, "hit": int(bool(relevant)),
                     "recall": len(relevant)/len(golden), "rr": 1/rank if rank else 0, "latency_ms": latency})
        print(f"{strategy} {case['id']}: hit={int(bool(relevant))} latency={latency:.0f}ms", flush=True)
    return {"strategy": strategy, "overall": summarize(rows),
            "existing": summarize([r for r in rows if r["group"] == "existing"]),
            "expanded": summarize([r for r in rows if r["group"] == "expanded"]),
            "cases": rows}


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--data-dir", type=Path, default=DATA_DIR)
    parser.add_argument("--output", type=Path, default=Path("batch6_retrieval_report.json"))
    parser.add_argument("--dataset", type=Path, default=Path(__file__).with_name("dataset.json"))
    args = parser.parse_args()
    cases = dataset(args.dataset)
    retriever = Retriever(data_dir=args.data_dir)
    results = [evaluate(retriever, cases, mode) for mode in ("legacy_hybrid_rerank", "hybrid_rerank")]
    report = {"note": "Small synthetic offline set; new-source questions test coverage, not generalization. No live translation or answer-generation accuracy measured.",
              "base_chunks": retriever.base_count, "catalog_notes": len(retriever.documents)-retriever.base_count,
              "results": results}
    args.output.write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding="utf-8")
    for row in results:
        print(json.dumps({key: value for key, value in row.items() if key != "cases"}, indent=2))
