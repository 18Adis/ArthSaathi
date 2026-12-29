import json
import time
from pathlib import Path

import numpy as np

from rag.retriever import Retriever


DATASET_PATH = (
    Path(__file__).resolve().parent / "dataset.json"
)


def evaluate(retriever, dataset, strategy):

    hits = []
    recalls = []
    reciprocal_ranks = []
    latencies = []

    # Warm up before measuring latency
    retriever.retrieve(
        "What is a bank account?",
        strategy=strategy
    )

    for sample in dataset:

        question = sample["question"]

        relevant_pages = set(
            sample["relevant_pages"]
        )

        start = time.perf_counter()

        results = retriever.retrieve(
            question,
            top_k=3,
            strategy=strategy
        )

        latency = (
            time.perf_counter() - start
        ) * 1000

        retrieved_pages = [
            result["page"]
            for result in results
        ]

        matched_pages = (
            set(retrieved_pages) & relevant_pages
        )

        hit = int(bool(matched_pages))

        recall = (
            len(matched_pages)
            / len(relevant_pages)
        )

        reciprocal_rank = 0.0

        for rank, page in enumerate(
            retrieved_pages,
            start=1
        ):
            if page in relevant_pages:
                reciprocal_rank = 1 / rank
                break

        hits.append(hit)
        recalls.append(recall)
        reciprocal_ranks.append(reciprocal_rank)
        latencies.append(latency)

        print(f"\nQuestion: {question}")
        print(f"Expected: {sorted(relevant_pages)}")
        print(f"Retrieved: {retrieved_pages}")
        print(f"Hit: {hit}")

    return {
        "strategy": strategy,
        "hit_at_3": round(float(np.mean(hits)), 3),
        "recall_at_3": round(float(np.mean(recalls)), 3),
        "mrr_at_3": round(
            float(np.mean(reciprocal_ranks)), 3
        ),
        "average_latency_ms": round(
            float(np.mean(latencies)), 2
        ),
        "p95_latency_ms": round(
            float(np.percentile(latencies, 95)), 2
        )
    }


if __name__ == "__main__":

    with open(
        DATASET_PATH,
        encoding="utf-8"
    ) as file:
        dataset = json.load(file)

    retriever = Retriever()

    strategies = [
        "semantic",
        "hybrid",
        "hybrid_rerank"
    ]

    all_results = []

    for strategy in strategies:

        print(f"\nEvaluating: {strategy}")

        result = evaluate(
            retriever,
            dataset,
            strategy
        )

        all_results.append(result)

    print("\nFINAL RESULTS")

    print(
        json.dumps(
            all_results,
            indent=2,
            ensure_ascii=False
        )
    )