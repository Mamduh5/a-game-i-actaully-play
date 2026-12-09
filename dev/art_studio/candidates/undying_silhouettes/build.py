"""Register ImageGen sheets and package their six editable panels as OpenRaster."""

import argparse
import hashlib
from io import BytesIO
import json
from pathlib import Path
import subprocess
import xml.etree.ElementTree as ET
from zipfile import ZIP_DEFLATED, ZIP_STORED, ZipFile, ZipInfo

from PIL import Image


ROOT = Path(__file__).resolve().parent
PROJECT = ROOT.parents[3]
REGISTRY = PROJECT / "dev/art_studio/registry/H01_silhouettes.json"
CONCEPTS = {
    "seamless": "The Seamless",
    "chrysalis": "The Chrysalis",
    "weave": "The Living Weave",
}
FAMILIES = (
    "Stylized realism", "Heroic stylization", "Compact stylized",
    "Chibi / super-deformed", "Graphic exaggeration",
)
VIEWS = (
    "Front", "Rear", "Gameplay oblique", "Combat pose",
    "Life Harvest — persistent", "Siphon Pulse — temporary + Life Harvest",
)
OPAQUE = [0] * 112 + [255] * 144


def png(image):
    buffer = BytesIO()
    image.save(buffer, "PNG")
    return buffer.getvalue()


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def resource(path):
    return "res://" + path.relative_to(PROJECT).as_posix()


def gutter(projection, target):
    radius = len(projection) // 14
    clear = [at for at in range(target - radius, target + radius + 1)
             if not any(projection[at - 3:at + 4])]
    if not clear:
        raise ValueError(f"No transparent gutter near {target}")
    return min(clear, key=lambda at: abs(at - target))


def cells(image):
    painted = image.getchannel("A").point(OPAQUE)
    middle = gutter(painted.getprojection()[1], image.height // 2)
    for top, bottom in ((0, middle), (middle, image.height)):
        columns = painted.crop((0, top, image.width, bottom)).getprojection()[0]
        edges = [0, gutter(columns, image.width // 3),
                 gutter(columns, 2 * image.width // 3), image.width]
        for index in range(3):
            yield edges[index], top, edges[index + 1], bottom


def register(image, box):
    """Locate the painted figure inside its transparent cell."""
    alpha = image.crop(box).getchannel("A")
    painted = alpha.point(OPAQUE).getbbox()
    if painted is None:
        raise ValueError(f"Empty figure in sheet cell {box}")
    left, top, right, bottom = painted
    if right - left < 50 or bottom - top < 160:
        raise ValueError(f"Unexpected painted extent in sheet cell {box}: {painted}")
    if min(left, top, alpha.width - right, alpha.height - bottom) < 1:
        raise ValueError(f"Paint touches the cell border {box}: {painted}")
    return (box[0] + left, box[1] + top, right - left, bottom - top)


def master(sheet, image):
    document = ET.Element("image", {
        "version": "0.0.3", "w": str(image.width), "h": str(image.height),
        "name": "Undying silhouette study", "xres": "72", "yres": "72",
    })
    stack = ET.SubElement(document, "stack")
    thumb = image.copy()
    thumb.thumbnail((256, 256), Image.Resampling.LANCZOS)
    buffer = BytesIO()
    with ZipFile(buffer, "w") as archive:
        archive.writestr(ZipInfo("mimetype"), b"image/openraster", ZIP_STORED)
        for index, (view, box) in enumerate(zip(VIEWS, cells(image), strict=True)):
            path = f"data/{index:02}.png"
            ET.SubElement(stack, "layer", {
                "name": view, "src": path, "x": str(box[0]), "y": str(box[1]),
                "opacity": "1.0", "visibility": "visible", "composite-op": "svg:src-over",
            })
            archive.writestr(ZipInfo(path), png(image.crop(box)), ZIP_DEFLATED)
        archive.writestr(ZipInfo("stack.xml"), ET.tostring(document, encoding="utf-8"), ZIP_DEFLATED)
        archive.writestr(ZipInfo("mergedimage.png"), sheet, ZIP_STORED)
        archive.writestr(ZipInfo("Thumbnails/thumbnail.png"), png(thumb), ZIP_STORED)
    return buffer.getvalue()


def git_blob(revision, path):
    return subprocess.check_output(
        ["git", "cat-file", "blob", f"{revision}:{path.relative_to(PROJECT).as_posix()}"],
        cwd=PROJECT,
    )


def confirm_blob(revision, path):
    blob = git_blob(revision, path)
    data = path.read_bytes()
    digest = sha256(data)
    if path.suffix == ".ora":
        if f"oid sha256:{digest}\nsize {len(data)}\n".encode() not in blob:
            raise ValueError(f"LFS object differs from {revision}: {path}")
    elif data != blob:
        raise ValueError(f"Working source differs from {revision}: {path}")
    return digest


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--check", action="store_true", help="check the layered masters and region data")
    mode.add_argument("--bind", metavar="GIT_REV", help="register a committed source revision")
    args = parser.parse_args()
    if args.bind:
        revision = subprocess.check_output(
            ["git", "rev-parse", "--verify", f"{args.bind}^{{commit}}"], cwd=PROJECT, text=True,
        ).strip()
    registry = {
        "asset": "H01.silhouettes", "title": "The Undying · Silhouette exploration",
        "category": "Explorations", "stage": "study",
        "matrix": {"concept": list(CONCEPTS.values()),
                   "family": [f"S{i} · {name}" for i, name in enumerate(FAMILIES, 1)]},
        "candidates": [],
    }
    for concept, (slug, label) in enumerate(CONCEPTS.items()):
        for family in range(len(FAMILIES)):
            key = f"s{family + 1}"
            directory = ROOT / slug / key
            sheet_path = directory / "original.png"
            prompt_path = directory / "prompt.txt"
            provenance_path = directory / "provenance.json"
            master_path = directory / "study.ora"
            sheet = sheet_path.read_bytes()
            provenance = json.loads(provenance_path.read_bytes())
            if provenance["original_sha256"] != sha256(sheet) or provenance["prompt_sha256"] != sha256(prompt_path.read_bytes()):
                raise ValueError(f"Provenance bytes changed: {slug}/{key}")
            image = Image.open(BytesIO(sheet))
            if image.mode != "RGBA" or image.getchannel("A").getextrema()[0] != 0:
                raise ValueError(f"Expected transparent work: {slug}/{key}")
            regions = [register(image, box) for box in cells(image)]
            if args.bind:
                inputs = [sheet_path, sheet_path.with_suffix(".png.import")]
                for path in (prompt_path, provenance_path, master_path):
                    confirm_blob(revision, path)
                registry["candidates"].append({
                    "id": f"H01.{slug}.{key}", "label": f"{label} · {key.upper()}",
                    "revision": revision, "resource": resource(sheet_path), "adapter": "texture",
                    "concept": concept, "family": family, "views": regions,
                    "inputs": {resource(path): confirm_blob(revision, path) for path in inputs},
                })
            else:
                ora = master(sheet, image)
                if args.check:
                    if master_path.read_bytes() != ora:
                        raise ValueError(f"Layered master differs: {slug}/{key}")
                else:
                    master_path.write_bytes(ora)
    if args.bind:
        REGISTRY.write_text(json.dumps(registry, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    if args.check and REGISTRY.exists():
        binding = json.loads(REGISTRY.read_bytes())
        for item in binding["candidates"]:
            path = PROJECT / item["resource"].removeprefix("res://")
            image = Image.open(path)
            assert item["views"] == [list(register(image, box)) for box in cells(image)]
            for name, digest in item["inputs"].items():
                assert sha256((PROJECT / name.removeprefix("res://")).read_bytes()) == digest, name
    print("Checked 15 illustrations, 90 view registrations and 15 editable masters.")


if __name__ == "__main__":
    main()
