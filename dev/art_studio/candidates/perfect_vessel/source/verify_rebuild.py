"""Rebuild the H01 motion sheets in managed scratch and compare them to the shipped study."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

from PIL import __version__ as pillow_version


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def run(script, *args):
    subprocess.run([sys.executable, "-B", str(TOOLS / script), *map(str, args)], check=True)


TOOLS = Path(__file__).resolve().parent
SOURCES = TOOLS.parent


def verify():
    if len(sys.argv) != 2 or not os.environ.get("AGIP_JOB_SCRATCH"):
        raise SystemExit("Use the managed batch command in the Perfect Vessel source README.")
    receipt = Path(sys.argv[1])
    if receipt.exists():
        raise SystemExit(f"Choose a new receipt path. Already exists: {receipt}")
    target = Path(os.environ["AGIP_JOB_SCRATCH"]) / "vessel-rebuild"
    target.mkdir()
    cuts = ("graft", "molt", "nacre")
    tags_by_cut = {}
    for cut in cuts:
        original = SOURCES / cut
        # Preserve the checked-in serialization order while rebuilding all values.
        tags = list(json.loads((original / "sockets.json").read_text(encoding="utf8")))
        tags_by_cut[cut] = tags
        raw = target / cut / "source"
        raw.mkdir(parents=True)
        for tag in tags:
            shutil.copyfile(original / "source" / (tag + ".png"), raw / (tag + ".png"))
            run("pack.py", target, cut, tag)

    for script in ("manual-landmarks.py", "support_soles.py", "stride_bases.py"):
        run(script, target)

    compared = {}
    for cut in cuts:
        folder = target / cut
        for path in sorted(folder.glob("*.png")) + [folder / "sockets.json"]:
            relative = path.relative_to(target)
            compared[relative.as_posix()] = digest(path) == digest(SOURCES / relative)
    errors = [name for name, matches in compared.items() if not matches]
    receipt.parent.mkdir(parents=True, exist_ok=True)
    receipt.write_text(json.dumps({"matched": len(compared) - len(errors),
        "total": len(compared), "mismatches": errors, "pillow": pillow_version,
        "generated_keys": tags_by_cut}, indent=2) + "\n", encoding="utf8")
    print(f"Matched {len(compared)-len(errors)}/{len(compared)} files. Receipt: {receipt}")
    return bool(errors)


if __name__ == "__main__":
    raise SystemExit(verify())
