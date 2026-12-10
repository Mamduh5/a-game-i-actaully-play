"""Run the real-time WP27 witness in a disposable native profile."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import struct
import subprocess
import sys
import time


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def read_result(output, mode, wall_seconds):
    rows = [json.loads(line) for line in (output / "timeline.jsonl").read_text(encoding="utf-8").splitlines()]
    starts = [row for row in rows if row["kind"] == "start"]
    assert len(starts) == 1 and starts[0]["tick"] == 0 and starts[0]["data"]["mode"] == mode
    opening = starts[0]["data"]
    assert opening["weapon"] == "Bow"
    assert rows[-1]["kind"] == "result", rows[-1]
    result = rows[-1]["data"]
    assert result["passed"] and result["returned"] and result["cells"] >= 2 and result["inputs"] > 10, result
    assert result["seconds"] >= result["tick"] / 60 - 1
    assert wall_seconds >= result["seconds"]
    assert all(a["tick"] <= b["tick"] and a["monotonic_usec"] <= b["monotonic_usec"]
               for a, b in zip(rows, rows[1:]))
    samples = [row["data"] for row in rows if row["kind"] == "sample"]
    if mode == "long":
        assert result["entry_tick"] >= (29 * 60 + 5) * 60
        assert result["tick"] >= result["entry_tick"] + 600
        assert {90_000, 97_200, 104_400}.issubset({row["tick"] for row in samples if row["epoch"] == 1})
        gates = [row["data"] for row in rows if row["kind"] == "gateway"]
        assert gates == [{"entered_at": result["entry_tick"], "epoch": 2,
                          "ready_at": result["entry_tick"] + 600, "remaining": 600}]
        confirmed = [row for row in rows if row["kind"] == "input" and row["data"]["interact"]]
        assert confirmed and confirmed[-1]["tick"] <= result["entry_tick"]
        entries = [sample for sample in samples if sample["epoch"] == 2]
        assert entries and entries[0]["tick"] == result["entry_tick"]
    else:
        assert result["tick"] >= 75 * 60 and result["entry_tick"] == -1
    images = sorted(output.glob("*.png"))
    assert len(images) >= (8 if mode == "long" else 3)
    for image in images:
        with image.open("rb") as stream:
            header = stream.read(24)
        assert header[:8] == bytes.fromhex("89504e470d0a1a0a")
        assert struct.unpack(">II", header[16:24]) == (1280, 720)
    return {"opening": opening, "result": result, "wall_seconds": wall_seconds, "samples": samples,
            "captures": {path.name: digest(path) for path in images}}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("executable", type=Path)
    parser.add_argument("policy", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("mode", choices=("smoke", "long"))
    parser.add_argument("--project", type=Path, help="Use the Dev scene with the pinned editor for a source smoke")
    parser.add_argument("--stamp", type=Path)
    args = parser.parse_args()
    executable = args.executable.resolve(strict=True)
    policy = args.policy.resolve(strict=True)
    output = args.output.resolve()
    if args.project is None and args.stamp is None:
        parser.error("Exported runs require a build stamp")
    if args.mode == "long" and args.project is not None:
        parser.error("Long runs use the audited Windows Dev export")
    if args.stamp is not None:
        stamp = json.loads(args.stamp.read_text(encoding="utf-8-sig"))
        assert executable.parent == Path(stamp["build"]).resolve(strict=True)
        for name, expected in stamp["outputs"].items():
            path = (executable.parent / name).resolve(strict=True)
            assert path.is_relative_to(executable.parent) and digest(path) == expected, path
        assert digest(policy) == stamp["policy_sha256"]
    else:
        stamp = {"commit": None}
    scratch = Path(os.environ["AGIP_JOB_SCRATCH"])
    output.mkdir(parents=True)
    profile = output / "profile" if args.mode == "long" else scratch / "native-profile"
    profile.mkdir()
    environment = dict(os.environ, APPDATA=str(profile), LOCALAPPDATA=str(profile), GODOT_MCP_RUNTIME="off")
    command = [str(executable), "--resolution", "1280x720", "--audio-driver", "Dummy",
               "--log-file", str(output / "game.log")]
    if args.project is not None:
        command += ["--path", str(args.project.resolve(strict=True)), "res://dev/fixtures/wp27_ordinary_endurance.tscn"]
    command += ["--", str(output), sys.executable, str(policy), args.mode]
    (output / "launch.json").write_text(json.dumps({"command": command, "commit": stamp["commit"],
                                                   "policy_sha256": digest(policy)}, indent=2), encoding="utf-8")
    print(f"Launching WP27 {args.mode} at native cadence", flush=True)
    started = time.monotonic()
    with (output / "process.log").open("wb") as stream:
        result = subprocess.run(command, cwd=executable.parent, env=environment, stdout=stream,
                                stderr=subprocess.STDOUT, timeout=150 if args.mode == "smoke" else 2550)
    wall_seconds = time.monotonic() - started
    log = (output / "game.log").read_text(encoding="utf-8")
    if result.returncode or any(line.lstrip().startswith(("ERROR:", "SCRIPT ERROR:")) for line in log.splitlines()):
        raise RuntimeError(f"Native run exited {result.returncode}. See {output / 'game.log'}")
    summary = read_result(output, args.mode, wall_seconds)
    if args.mode == "long":
        cold_log = output / "cold.log"
        cold = subprocess.run([str(executable), "--headless", "--log-file", str(cold_log), "--",
                               "cold-read", summary["result"]["profile"]], cwd=executable.parent, env=environment,
                              stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=30)
        lines = cold_log.read_text(encoding="utf-8").splitlines()
        assert cold.returncode == 0 and not any(line.lstrip().startswith(("ERROR:", "SCRIPT ERROR:")) for line in lines)
        observed = [json.loads(line.removeprefix("WP27_ENDURANCE_COLD "))
                    for line in lines if line.startswith("WP27_ENDURANCE_COLD ")]
        expected = {name: summary["result"][name] for name in ("profile", "currency", "generation")}
        assert observed == [{**expected, "clear": True}], observed
        summary["cold"] = observed[0]
    summary["commit"] = stamp["commit"]
    (output / "summary.json").write_text(json.dumps(summary, indent=2), encoding="utf-8")
    print(json.dumps(summary["result"]), flush=True)


if __name__ == "__main__":
    main()
