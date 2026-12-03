"""Build owner-facing ART-04 comparison plates from the native captures."""

import argparse
from hashlib import sha256
from pathlib import Path
import sys

from PIL import Image, ImageDraw

SOURCE = Path(__file__).resolve().parent
sys.path.insert(0, str(SOURCE.parent.parent / "art_03/source"))
from compose_review import INK, PAPER, font, heading, png

LANCZOS = Image.Resampling.LANCZOS
REFERENCE_SHA = "9dc61f29a0188eaac9f51ed8e5fc5809f32d2a5ed884654181fbd8333bf0280b"


def rgb(path):
    with Image.open(path) as image:
        return image.convert("RGB")


def plate(title, note, panels, output, panel_size):
    width, height = panel_size
    sheet = Image.new("RGB", ((width + 30) * len(panels) + 30, height + 182), PAPER)
    draw = ImageDraw.Draw(sheet)
    heading(draw, title, note)
    for index, (label, image) in enumerate(panels):
        x = 30 + index * (width + 30)
        draw.text((x, 124), label, fill=INK, font=font(21, "segoeuib"))
        image.thumbnail(panel_size, LANCZOS)
        sheet.paste(image, (x, 159))
    png(output, sheet)


def compare(reference, earlier, current, output):
    rows = [
        ("Workshop and materials", "Door, lintel, masonry, timber and plaster at comparable adult scale",
         (260, 181, 820, 674), "mill-cutaway-75.png", (560, 232), "mill-interior.png", (681, 343),
         "architecture"),
        ("Water and stone", "Comparable water, bank rock, vegetation, and bridge or road edges",
         (559, 499, 1119, 992), "dense-woodland-75.png", (627, 231), "bridge-deck.png", (834, 465),
         "terrain"),
        ("Ordinary ground", "Paper reserves and detail density around the adult reference",
         (550, 425, 1110, 918), "open-wilderness-75.png", (744, 518), "explore-75.png", (744, 532),
         "ground"),
    ]
    panel_size = (500, 440)
    for title, note, reference_box, prior, (ax, ay), candidate, (bx, by), stem in rows:
        width, height = panel_size
        plate(title, note, [
            ("Owner reference", reference.crop(reference_box).resize(panel_size, LANCZOS)),
            ("ART-03 · nominal 75 px", rgb(earlier / prior).crop((ax, ay, ax + width, ay + height))),
            ("ART-04 · nominal 75 px", rgb(current / candidate).crop((bx, by, bx + width, by + height))),
        ], output / f"compare-{stem}.png", panel_size)

    plate("Unfinished terrain", "Pencil edges and violet wash at comparable local scale", [
        ("Owner reference", reference.crop((973, 0, 1533, 493)).resize(panel_size, LANCZOS)),
        ("ART-03 · nominal 75 px", rgb(earlier / "unfinished-rim-75.png").crop((54, 100, 554, 540))),
        ("ART-04 · 60 px view scaled to 75", rgb(current / "unfinished-rim.png")
         .crop((1520, 0, 1920, 352)).resize(panel_size, LANCZOS)),
    ], output / "compare-edges.png", panel_size)

    plate("Connected environment", "Complete frames at original aspect ratio",
          [("Owner reference", reference.copy()), ("ART-03 · tidal mill", rgb(earlier / "mill-cutaway-75.png")),
           ("ART-04 · mill bend", rgb(current / "mill-approach.png"))],
          output / "compare-compositions.png", (640, 427))
    plate("ART-02 zoom in the playable scene", "Native camera views of the same start point",
          [(f"{nominal} px nominal", rgb(current / f"explore-{nominal}.png")) for nominal in (60, 75, 90)],
          output / "camera-range.png", (640, 360))
    plate("Combat readability sample", "Temporary silhouettes, attack warnings and hazard marks",
          [(label, rgb(current / filename)) for label, filename in [
              ("Normal · six silhouettes", "combat-normal.png"),
              ("Crowded · 28 silhouettes", "combat-crowded.png")]],
          output / "combat-readability.png", (896, 504))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--reference", type=Path, required=True)
    parser.add_argument("--art03", type=Path, required=True)
    parser.add_argument("--review", type=Path, required=True)
    args = parser.parse_args()
    if sha256(args.reference.read_bytes()).hexdigest() != REFERENCE_SHA:
        raise ValueError("Owner reference does not match the checked ART-03 reference")
    compare(rgb(args.reference), args.art03, args.review / "native", args.review / "comparisons")


if __name__ == "__main__":
    main()
