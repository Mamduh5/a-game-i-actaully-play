"""Compare native frame observations with identical full-step authority traces."""

import argparse
import csv
from hashlib import sha256
import json
from math import ceil
import os
from pathlib import Path
import platform
import subprocess
import sys
from zlib import crc32

sys.dont_write_bytecode = True
from verify_wp06_link import peer_env

LOADS = {"quiet": 14, "dense": 50}
MODES = ("headless", "rendered")
TICKS = 120
RESOLUTION = "960x540"
MARKER = "WP18_EXPANDED_LOAD "
REALMS = ("overworld", "silent_garden", "inverted_archive")
PRODUCERS = {"W05", "W09", "P02", "P04"}


def has_png_header(path):
    if not path.is_file():
        return False
    with path.open("rb") as capture:
        header = capture.read(33)
    return (
        len(header) == 33 and header[:16] == b"\x89PNG\r\n\x1a\n\x00\x00\x00\x0dIHDR"
        and int.from_bytes(header[16:20], "big") > 0 and int.from_bytes(header[20:24], "big") > 0
        and crc32(header[12:29]) == int.from_bytes(header[29:33], "big")
        and path.stat().st_size > len(header)
    )


def companion_pack(executable):
    return executable.with_name(executable.stem.removesuffix(".console") + ".pck")


def exercise(executable, output, load, mode):
    output.mkdir()
    rendered = mode == "rendered"
    options = ["--resolution", RESOLUTION] if rendered else ["--headless", "--fixed-fps", "60"]
    log = output / "runtime.log"
    with log.open("wb") as write:
        result = subprocess.run([executable, *options, "--", load, str(output)], stdout=write,
                                stderr=subprocess.STDOUT, env=peer_env(output / "profile"), timeout=65)
    lines = log.read_text(encoding="utf-8", errors="replace").splitlines()
    errors = [line for line in lines if line.lstrip().startswith(("ERROR:", "SCRIPT ERROR:"))]
    receipts = [json.loads(line[len(MARKER):]) for line in lines if line.startswith(MARKER)]
    if result.returncode or errors or len(receipts) != 1:
        raise RuntimeError(f"WP18 fixture failed in {output}")
    receipt, = receipts
    trace = (output / "trace.json").read_bytes()
    timeline, checkpoints = json.loads(trace)
    if (not receipt["passed"] or receipt["load"] != load or receipt["ticks"] != TICKS
            or receipt["bodies"] != LOADS[load] or receipt["accepted"] != 8 or len(timeline) != TICKS
            or any(receipt["damage_by_realm"].get(realm, 0) <= 0 for realm in REALMS)
            or not PRODUCERS <= receipt["player_families"].keys()
            or sha256(trace).hexdigest() != receipt["trace_sha256"]
            or [state["tick"] for state in checkpoints] != [1, 30, 60, 90, TICKS]
            or any(len(state["actors"]) != LOADS[load] for state in checkpoints)):
        raise RuntimeError(f"WP18 authority evidence failed in {output}")
    timing = json.loads((output / "timing.json").read_text(encoding="utf-8"))
    if (len(timing["step_usec"]) != TICKS or not all(t > 0 for t in timing["step_usec"])
            or len(timing["view_usec"]) != (TICKS if rendered else 0)
            or any(t <= 0 for t in timing["view_usec"]) or bool(timing["frame_usec"]) != rendered
            or any(t <= 0 for t in timing["frame_usec"])
            or (rendered and not has_png_header(output / "party.png"))):
        raise RuntimeError(f"WP18 timing evidence failed in {output}")
    return receipt, timing


def summarize(values, label):
    ordered = sorted(values)
    result = {f"{label}_count": len(ordered)}
    for percentile in (50, 95, 99, 100):
        key = f"{label}_{'max' if percentile == 100 else f'p{percentile}'}_usec"
        result[key] = ordered[ceil(percentile * len(ordered) / 100) - 1] if ordered else ""
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("executable", type=Path)
    parser.add_argument("evidence", type=Path)
    parser.add_argument("--repeats", type=int, default=3)
    args = parser.parse_args()
    if args.repeats < 1:
        parser.error("--repeats must be positive")
    executable = args.executable.absolute()
    pack = companion_pack(executable)
    if not executable.is_file() or not pack.is_file():
        parser.error("The native executable and its companion .pck must both exist")
    evidence = args.evidence.resolve()
    evidence.mkdir()
    rows = []
    expected = {}
    for index in range(args.repeats + 1):
        order = MODES if index % 2 == 0 else MODES[::-1]
        for load in LOADS:
            for mode in order:
                label = f"{index or 'warmup'}-{load}-{mode}"
                receipt, timing = exercise(executable, evidence / label, load, mode)
                if receipt != expected.setdefault(load, receipt):
                    raise RuntimeError(f"Presentation or repetition changed the closed trace in {label}")
                if index:
                    row = {"pair": index, "order": order.index(mode) + 1, "load": load, "mode": mode,
                           "digest": receipt["trace_sha256"]}
                    for name in ("step", "view", "frame"):
                        row.update(summarize(timing[f"{name}_usec"], name))
                    rows.append(row)
                print(f"{label}: {receipt['trace_sha256']}", flush=True)
    with (evidence / "timing.csv").open("w", newline="", encoding="utf-8") as table:
        writer = csv.DictWriter(table, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)
    conditions = {"os": platform.platform(), "processor": platform.processor(), "logical_cpus": os.cpu_count(),
                  "renderer": "gl_compatibility", "resolution": RESOLUTION, "godot": "4.7.stable",
                  "headless_fixed_fps": 60, "rendered_fixed_fps": None, "warmups_per_condition": 1,
                  "pairs_per_load": args.repeats, "export_sha256": sha256(executable.read_bytes()).hexdigest(),
                  "pack_sha256": sha256(pack.read_bytes()).hexdigest(),
                  "receipts": expected}
    (evidence / "conditions.json").write_text(json.dumps(conditions, indent=2, sort_keys=True) + "\n",
                                             encoding="utf-8")


if __name__ == "__main__":
    main()
