"""Build the Root Vault value study and the two nested pencil stroke layers."""

import argparse
import io
import json
import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter


SOURCE = Path(__file__).resolve().parent
ART = SOURCE.parent / "art"
SIZE = 512


def underpainting():
    spec = json.loads((SOURCE / "underpainting.json").read_text(encoding="utf-8"))
    left, top = spec["origin_xz_m"]
    width, height = spec["size_xz_m"]
    channels = []
    for name in ("paperLight", "coolWash", "oliveGlaze"):
        pigment = Image.new("L", (SIZE, SIZE))
        for x, z, rx, rz, rotation, strength in spec[name]:
            # Each gesture is painted with a broad center and a soft tapered edge.
            px = round((x - left) * SIZE / width)
            py = round((z - top) * SIZE / height)
            rx_px = rx * SIZE / width
            rz_px = rz * SIZE / height
            margin = math.ceil(max(rx_px, rz_px) + 3)
            dab = Image.new("L", (margin * 2 + 1, margin * 2 + 1))
            brush = ImageDraw.Draw(dab)
            for step in range(30, 0, -1):
                radius = step / 30
                value = (1 - radius * radius) ** 1.45 * strength
                dx, dy = radius * rx_px, radius * rz_px
                brush.ellipse((margin - dx, margin - dy, margin + dx, margin + dy), fill=round(value * 255))
            patch = Image.new("L", (SIZE, SIZE))
            patch.paste(dab.rotate(-rotation, resample=Image.Resampling.BICUBIC), (px - margin, py - margin))
            pigment = ImageChops.screen(pigment, patch)
        channels.append(pigment.filter(ImageFilter.GaussianBlur(2)))
    return Image.merge("RGB", channels)


def pencil_layer(seed, count, lean, length, width):
    rng = random.Random(seed)
    wrap = Image.new("L", (SIZE * 3, SIZE * 3))
    brush = ImageDraw.Draw(wrap)
    for _ in range(count):
        span = rng.uniform(*length)
        stroke_width = rng.uniform(*width)
        x, y = rng.randrange(SIZE), rng.randrange(SIZE)
        heading = lean + rng.uniform(-0.19, 0.19)
        bend = rng.uniform(-0.075, 0.075) * span
        force = rng.randrange(114, 254)
        points = []
        # Two traced edges make a taper. The same stroke survives into darker tones.
        for step in range(9):
            t = step / 8
            run = (t - 0.5) * span
            bow = math.sin(t * math.pi) * bend
            edge = math.sin(t * math.pi) ** 0.58 * stroke_width * 0.5
            cx = x + math.sin(heading) * run + bow
            cy = y + math.cos(heading) * run
            points.append((cx - edge, cy, cx + edge, cy))
        ring = [(point[0], point[1]) for point in points]
        ring += [(point[2], point[3]) for point in reversed(points)]
        for tile_y in range(3):
            for tile_x in range(3):
                brush.polygon([(a + tile_x * SIZE, b + tile_y * SIZE) for a, b in ring], fill=force)
    return wrap.filter(ImageFilter.GaussianBlur(0.80)).crop((SIZE, SIZE, SIZE * 2, SIZE * 2))


def pencil():
    grain = pencil_layer(704, 154, 0.07, (28, 102), (2.6, 5.7))
    cross = pencil_layer(921, 115, -0.48, (17, 57), (2.4, 5.0))
    return Image.merge("RGB", (grain, cross, Image.new("L", (SIZE, SIZE))))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Compare the generated PNGs byte for byte.")
    args = parser.parse_args()
    ART.mkdir(exist_ok=True)
    for name, image in (("underpainting.png", underpainting()), ("pencil-pressure.png", pencil())):
        path = ART / name
        with io.BytesIO() as blob:
            image.save(blob, format="PNG", optimize=True)
            data = blob.getvalue()
        if args.check:
            if not path.exists() or path.read_bytes() != data:
                parser.exit(1, f"Rebuild differs for {path}\n")
        else:
            path.write_bytes(data)
        print(f"{name} {image.width}x{image.height} ({len(data):,} bytes)")


if __name__ == "__main__":
    main()
