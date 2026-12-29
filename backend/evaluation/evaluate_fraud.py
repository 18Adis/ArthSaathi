"""Synthetic regression tests only; not a measured real-world fraud detection rate."""
from collections import defaultdict
from pathlib import Path
import json
from agents.fraud_guard import analyze_fraud


def evaluate():
    cases = json.loads(Path(__file__).with_name('fraud_regression_cases.json').read_text(encoding='utf-8'))
    by_lang = defaultdict(lambda: [0, 0])
    tp = fp = fn = exact = risk_correct = 0
    high_ids = {'credential_request', 'advance_payment', 'unsafe_download'}
    for row in cases:
        expected = set(row['expected_indicators'])
        result = analyze_fraud(row['message'])
        actual = {i['id'] for i in result['indicators']}
        expected_risk = 'HIGH_RISK_INDICATORS' if expected & high_ids else ('CAUTION' if expected else 'UNVERIFIED')
        matched = actual == expected
        by_lang[row['language']][0] += int(matched)
        by_lang[row['language']][1] += 1
        exact += int(matched)
        risk_correct += int(result['risk_level'] == expected_risk)
        tp += len(expected & actual); fp += len(actual - expected); fn += len(expected - actual)
        if not matched:
            print(f"MISS {row['id']} ({row['language']}): expected={sorted(expected)} actual={sorted(actual)}")
    precision = tp/(tp+fp) if tp+fp else 0.0
    recall = tp/(tp+fn) if tp+fn else 0.0
    f1 = 2*precision*recall/(precision+recall) if precision+recall else 0.0
    metrics = {'cases': len(cases), 'exact_match': round(exact/len(cases),4),
               'risk_level_match': round(risk_correct/len(cases),4),
               'indicator_precision': round(precision,4),'indicator_recall':round(recall,4),
               'indicator_f1':round(f1,4),'by_language':{k: {'passed':v[0],'total':v[1]} for k,v in by_lang.items()}}
    print(json.dumps(metrics, indent=2, ensure_ascii=False))
    print('Synthetic regression only; use independent reviewed messages before production.')
    return exact == len(cases)


if __name__ == '__main__':
    raise SystemExit(0 if evaluate() else 1)
