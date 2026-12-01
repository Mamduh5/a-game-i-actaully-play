"""Recompute WP18 paired timing evidence from saved traces and samples."""

import argparse
import csv
from hashlib import sha256
import json
from pathlib import Path
from statistics import median

GROUP_LABELS = {
    "warmup": ("base", "candidate"),
    "comparison": ("base", "candidate"),
    "same-binary": ("control-a", "control-b"),
    "cross-check": ("base", "candidate"),
}


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8"))


def audit_runs(batch, reference):
    runs = {}
    with (batch / "paired.csv").open(newline="", encoding="utf-8") as table:
        for row in csv.DictReader(table):
            group, load, mode, label = (row[key] for key in ("group", "load", "mode", "label"))
            index, order = int(row["index"]), int(row["order"])
            if (label not in GROUP_LABELS.get(group, ()) or load not in ("quiet", "dense")
                    or mode not in ("headless", "rendered") or index < 0):
                raise ValueError(f"invalid run fields in {row}")
            key = group, index, load, mode
            pair = runs.setdefault(key, {})
            if label in pair:
                raise ValueError(f"duplicate run in {key} for {label}")
            directory = batch / "runs" / f"{group}-{index}-{load}-{mode}-{label}"
            expected = reference["receipts"][load]
            digest = sha256((directory / "trace.json").read_bytes()).hexdigest()
            if digest != expected["trace_sha256"] or row["trace"] != digest:
                raise ValueError(f"authority trace mismatch in {directory.name}")
            samples = read_json(directory / "timing.json")["step_usec"]
            if (len(samples) != expected["ticks"] or not samples
                    or any(type(sample) is not int or sample <= 0 for sample in samples)):
                raise ValueError(f"invalid step samples in {directory.name}")
            values = sorted(samples)
            count = len(values)
            for percentile, column in ((50, "p50"), (95, "p95"), (99, "p99"), (100, "max")):
                observed = values[(count * percentile + 99) // 100 - 1]
                if observed != int(row[f"step_{column}_usec"]):
                    raise ValueError(f"{column} disagrees with samples in {directory.name}")
            if count != int(row["step_count"]):
                raise ValueError(f"sample count disagrees in {directory.name}")
            pair[label] = (order, values[(count * 95 + 99) // 100 - 1])
    for key, pair in runs.items():
        group = key[0]
        expected_orders = [0, 0] if group == "warmup" else [1, 2]
        if set(pair) != set(GROUP_LABELS[group]) or sorted(row[0] for row in pair.values()) != expected_orders:
            raise ValueError(f"incomplete or misordered pair {key}")
    return runs


def summarize(runs, group):
    labels = GROUP_LABELS[group]
    selected = sorted((key, pair) for key, pair in runs.items() if key[0] == group)
    if not selected or any(key[2:] != ("dense", "headless") for key, _ in selected):
        raise ValueError(f"{group} requires dense headless pairs")
    first, second = ([pair[label][1] for _, pair in selected] for label in labels)
    deltas = [after - before for before, after in zip(first, second, strict=True)]
    summary = {"indices": [key[1] for key, _ in selected], "p95_usec_by_arm": dict(zip(labels, (first, second))),
               "p95_delta_usec": deltas, "median_p95_delta_usec": median(deltas),
               "median_absolute_p95_delta_usec": median(map(abs, deltas))}
    return summary


def audit(batch, reference_path):
    reference = read_json(reference_path)
    environment = read_json(batch / "environment.json")
    if environment["prior_conditions"] != reference:
        raise ValueError("paired evidence used a different workload reference")
    runs = audit_runs(batch, reference)
    comparison = summarize(runs, "comparison")
    same_binary = summarize(runs, "same-binary")
    if comparison["indices"] != same_binary["indices"]:
        raise ValueError("candidate and same-binary pairs cover different repetitions")
    return {"base": environment["base_production"], "candidate": environment["candidate"],
            "verified_runs": sum(map(len, runs.values())), "comparison": comparison, "same_binary": same_binary}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("batch", type=Path)
    parser.add_argument("reference", type=Path, help="original expanded-load conditions.json")
    args = parser.parse_args()
    try:
        report = audit(args.batch, args.reference)
    except (OSError, ValueError, KeyError, TypeError) as error:
        parser.exit(1, f"{error}\n")
    print(json.dumps(report, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
