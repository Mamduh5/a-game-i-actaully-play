"""Assemble matched native witness plates and compare small registered texture regions."""

import argparse
import json
import os
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageStat


NAMES = ("A  ART-04F", "B  Artwork", "C  Graphite shading", "D  Hybrid")
IDS = "ABCD"
BACKGROUND = "#24231f"
TEXT = "#f3ebd9"
PAD = 20


def font(size, bold=False):
    windows = Path(os.environ["WINDIR"]) / "Fonts"
    return ImageFont.truetype(windows / ("segoeuib.ttf" if bold else "segoeui.ttf"), size)


def rgb(path):
    with Image.open(path) as photo:
        return photo.convert("RGB")


def board(title, names, panels, columns, size):
    width, height = size
    rows = (len(panels) + columns - 1) // columns
    output = Image.new("RGB", (width * columns + PAD * (columns + 1), (height + 35) * rows + 75 + PAD * rows), BACKGROUND)
    labels = ImageDraw.Draw(output)
    labels.text((PAD, 16), title, fill=TEXT, font=font(30, True))
    for i, panel in enumerate(panels):
        x = PAD + (i % columns) * (width + PAD)
        y = 67 + (i // columns) * (height + 35 + PAD)
        labels.text((x, y), names[i], fill=TEXT, font=font(21))
        output.paste(panel, (x, y + 33))
    return output


def ensemble(stills, name):
    return [rgb(stills / f"{name}-{label}.png") for label in IDS]


def gameplay(stills, output):
    views = {
        "clearing-day-default": "Root Vault | Daylight, default zoom",
        "rehearsal-night-rain": "Root Vault | Warning rehearsal, night rain",
        "shelf-day-distant": "Root Vault | Shelf overlook, distant zoom",
        "rehearsal-night-rain-reduced": "Root Vault | Reduced preset, night rain",
    }
    size = (1280, 720)
    for name, title in views.items():
        panels = [photo.resize(size, Image.Resampling.BILINEAR) for photo in ensemble(stills, name)]
        board(title, NAMES, panels, 2, size).save(output / f"{name}.jpg", quality=93, subsampling=0)


def materials(stills, output):
    photos = ensemble(stills, "clearing-day-default")
    boxes = {
        "Wood and root": (245, 313),
        "Stone and leaf": (359, 647),
        "Paper and deposit edge": (1012, 713),
    }
    size = (398, 260)
    crops = [photo.crop((x, y, x + size[0], y + size[1])) for x, y in boxes.values() for photo in photos]
    names = [f"{name} · {surface}" for surface in boxes for name in NAMES]
    board("Root Vault | Material crops at 1:1", names, crops, 4, size).save(output / "materials-1to1.png")


def diagnostics(stills, output):
    names = ("Pigment before runtime lighting", "Directional light on neutral surfaces", "Material masks", "World normals")
    size = (960, 540)
    panels = [rgb(stills / f"diagnostic-{name}.png").resize(size, Image.Resampling.BILINEAR)
              for name in ("pigment", "lighting", "materials", "normals")]
    board("ART-04F | Rendering diagnostics", names, panels, 2, size).save(output / "diagnostics.jpg", quality=93)


def measure(stills, output):
    # Interior patches away from the actor, cutaway and animated foliage.
    boxes = {"paper": (807, 651, 1022, 793), "bank": (1678, 805, 1795, 975), "oak": (170, 204, 342, 352)}
    results = {}
    for label, image in zip(IDS, ensemble(stills, "clearing-day-default")):
        results[label] = {}
        for name, box in boxes.items():
            patch = image.crop(box).convert("L")
            high_pass = ImageChops.difference(patch, patch.filter(ImageFilter.GaussianBlur(1.5)))
            results[label][name] = {
                "mean_value_8bit": round(ImageStat.Stat(patch).mean[0], 2),
                "mean_abs_high_pass_8bit": round(ImageStat.Stat(high_pass).mean[0], 2),
            }
    reference = rgb(stills / "standalone-art-04f.png")
    frame = rgb(stills / "clearing-day-default-A.png")
    red, green, blue = ImageChops.difference(reference, frame).split()
    channels = ImageChops.lighter(ImageChops.lighter(red, green), blue)
    histogram = channels.histogram()
    control = {"rgb_pixels_changed": sum(histogram[1:]), "total_pixels": sum(histogram),
               "maximum_channel_delta_8bit": channels.getextrema()[1], "changed_box_ltrb": channels.getbbox()}
    receipt = {"boxes_ltrb": boxes, "blur_px": 1.5, "view": "clearing-day-default", "results": results,
               "standalone_control_vs_a": control}
    (output / "texture-samples.json").write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("stills", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    gameplay(args.stills, args.output)
    materials(args.stills, args.output)
    diagnostics(args.stills, args.output)
    measure(args.stills, args.output)


if __name__ == "__main__":
    main()
