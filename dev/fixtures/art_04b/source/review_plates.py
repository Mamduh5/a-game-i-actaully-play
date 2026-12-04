"""Lay out native ART-04 and ART-04B screenshots at the same reproduction scale."""

import argparse
import json
from pathlib import Path
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art_03" / "source"))
from compose_review import INK, MUTED, PAPER, font, heading, png


THUMBNAIL = (1056, 594)
MARGIN = 32
GUTTER = 24
FIRST_ROW = 120
ROW_HEIGHT = 681


def make_plate(output, title, detail, rows):
    width = 2 * THUMBNAIL[0] + 2 * MARGIN + GUTTER
    sheet = Image.new("RGB", (width, FIRST_ROW + len(rows) * ROW_HEIGHT + 6), PAPER)
    draw = ImageDraw.Draw(sheet)
    heading(draw, title, detail)
    for row, panels in enumerate(rows):
        for column, (label, caption, screenshot) in enumerate(panels):
            x = MARGIN + column * (THUMBNAIL[0] + GUTTER)
            y = FIRST_ROW + row * ROW_HEIGHT
            draw.text((x, y), label, fill=INK, font=font(23, "segoeuib"))
            with Image.open(screenshot) as frame:
                graphic = frame.convert("RGB").resize(THUMBNAIL, Image.Resampling.LANCZOS)
            sheet.paste(graphic, (x, y + 34))
            draw.text((x, y + 641), caption, fill=MUTED, font=font(21))
    png(output, sheet)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("art_04", type=Path, help="ART-04 native capture directory")
    parser.add_argument("native", type=Path, help="ART-04B native verification output")
    parser.add_argument("output", type=Path, help="Comparison image directory")
    args = parser.parse_args()
    receipt = json.loads((args.native / "verify.json").read_text(encoding="utf-8"))
    if not receipt["passed"]:
        raise ValueError("The ART-04B native receipt must pass before composing review plates")
    dimensions = {item["label"]: item for item in receipt["measurements"]}
    make_plate(args.output / "terrain-before-after.png", "Painted terrain and assembled terrain",
               "Both are native 75 px views reproduced at the same scale. Each scene uses its own site layout.",
               [[("ART-04 · Mill bend",
                  "The visible road shape and ground perspective travel with the painting.",
                  args.art_04 / "explore-75.png"),
                 ("ART-04B · Two workshops",
                  "Roads, walls and terrace are placed in metres and projected by the camera.",
                  args.native / "orthographic-75-pixel.png")]])

    overview = []
    arrivals = []
    for mode in ("orthographic", "perspective"):
        near, far = dimensions[f"{mode} overview"]["road_widths_px"]
        overview.append((mode.title(),
                         f"Road widths in the 1920 × 1080 frame   Near {near:.1f} px   ·   Far {far:.1f} px",
                         args.native / f"{mode}-overview.png"))
        panels = []
        for location, index in (("near", 0), ("far", 1)):
            arrival = dimensions[f"{mode} {location} arrival"]
            road = arrival["road_widths_px"][index]
            adult = arrival["upright_height_px"]
            panels.append((f"{mode.title()} · {location} road arrival",
                           f"3.20 m road   {road:.1f} px   ·   1.80 m upright   {adult:.1f} px",
                           args.native / f"{mode}-{location}-road.png"))
        arrivals.append(panels)
    make_plate(args.output / "projection-overview.png", "One assembled site, two lenses",
               "The camera tracks the same start position at 45°. The marked widths are measured on the surface.",
               [overview])
    make_plate(args.output / "equal-road-arrivals.png", "Arrival at the two roads",
               "The character occupies the same position relative to each road. Read across each projection.",
               arrivals)


if __name__ == "__main__":
    main()
