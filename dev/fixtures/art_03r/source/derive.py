"""Register runtime textures and lay out unaltered concept comparisons."""

import argparse
from io import BytesIO
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageOps


SOURCE = Path(__file__).resolve().parent
ART = SOURCE.parent / "art"
CONCEPTS = (
    ("A", "Graphite-dominant reality", "a-graphite.png"),
    ("B", "Expressive living reality", "b-gesture.png"),
    ("C", "Synthesis", "c-synthesis.png"),
)
DETAILS = (
    ("Exposed traversable paper", (402, 719, 926, 925)),
    ("Graphite under load", (210, 253, 734, 459)),
    ("Lifted fibres and iron-oxide pigment", (948, 443, 1472, 649)),
)
CELL = (160, 288)
FOOT = (80, 270)
VISIBLE_HEIGHT = 253
RESAMPLE = Image.Resampling.LANCZOS
BACKGROUND = "#232422"
TEXT = "#f4eee4"
SECONDARY = "#d0c5b7"


def mirrored_tile(sample):
    sample = sample.resize((512, 512), RESAMPLE)
    strip = Image.new("RGB", (1024, 512))
    strip.paste(sample)
    strip.paste(ImageOps.mirror(sample), (512, 0))
    tile = Image.new("RGB", (1024, 1024))
    tile.paste(strip)
    tile.paste(ImageOps.flip(strip), (0, 512))
    return tile


def traveler_atlas(sheet):
    sheet = sheet.convert("RGBA")
    cell_w, cell_h = sheet.width // 3, sheet.height // 2
    atlas = Image.new("RGBA", (CELL[0] * 3, CELL[1] * 2))
    for row in range(2):
        for column in range(3):
            x, y = column * cell_w, row * cell_h
            sprite = sheet.crop((x, y, x + cell_w, y + cell_h))
            alpha = sprite.getchannel("A")
            left, top, right, bottom = alpha.point(lambda value: 255 if value >= 128 else 0).getbbox()
            margin = 5
            sprite = sprite.crop((left - margin, top - margin, right + margin, bottom + margin))
            ratio = VISIBLE_HEIGHT / (bottom - top)
            sprite = sprite.resize((round(sprite.width * ratio), round(sprite.height * ratio)), RESAMPLE)
            offset = (round(FOOT[0] - sprite.width / 2), FOOT[1] - VISIBLE_HEIGHT - round(margin * ratio))
            assert offset[0] >= 0 and offset[0] + sprite.width <= CELL[0], (row, column)
            atlas.alpha_composite(sprite, (column * CELL[0] + offset[0], row * CELL[1] + offset[1]))
    return atlas


def runtime_images():
    with Image.open(SOURCE / "plates" / "material-atlas.png") as atlas:
        middle = atlas.width // 2
        for name, left in (("paper", 0), ("graphite", middle)):
            sample = atlas.crop((left + 48, 48, left + middle - 48, atlas.height - 48))
            yield name + ".png", mirrored_tile(sample.convert("RGB"))
    with Image.open(SOURCE / "plates" / "traveler-poses.png") as sheet:
        yield "traveler.png", traveler_atlas(sheet)
    with Image.open(SOURCE / "plates" / "impression.png") as raw:
        impression = raw.convert("RGBA")
        left, top, right, bottom = impression.getchannel("A").point(lambda value: 255 if value >= 20 else 0).getbbox()
        margin = 20
        impression = impression.crop((left - margin, top - margin, right + margin, bottom + margin))
        impression.thumbnail((1024, 512), RESAMPLE)
        yield "impression.png", impression


def font(size, bold=False):
    try:
        return ImageFont.truetype("arialbd.ttf" if bold else "arial.ttf", size)
    except OSError:
        return ImageFont.load_default(size=size)


def labels(draw, origins, y):
    for origin, (letter, name, _) in zip(origins, CONCEPTS):
        draw.text((origin, y), f"{letter}   {name}", fill=TEXT, font=font(23, True))


def overview(images):
    width, gap, margin = 760, 18, 26
    height = round(width * images[0].height / images[0].width)
    origins = [margin + index * (width + gap) for index in range(3)]
    board = Image.new("RGB", (origins[-1] + width + margin, height + 167), BACKGROUND)
    draw = ImageDraw.Draw(board)
    draw.text((margin, 18), "The Blind Impression", fill=TEXT, font=font(40, True))
    draw.text((margin, 68), "ART-03R  |  Gameplay-view concepts", fill=SECONDARY, font=font(22))
    labels(draw, origins, 106)
    for x, image in zip(origins, images):
        board.paste(image.resize((width, height), RESAMPLE), (x, 139))
    return board


def details(images):
    width, height, gap, margin = 524, 206, 18, 26
    origins = [margin + index * (width + gap) for index in range(3)]
    board = Image.new("RGB", (origins[-1] + width + margin, 110 + 3 * (height + 42)), BACKGROUND)
    draw = ImageDraw.Draw(board)
    draw.text((margin, 15), "The Blind Impression  |  Matched material details", fill=TEXT, font=font(34, True))
    labels(draw, origins, 69)
    y = 110
    for label, bounds in DETAILS:
        draw.text((margin, y), label, fill=SECONDARY, font=font(20))
        for x, image in zip(origins, images):
            board.paste(image.crop(bounds), (x, y + 27))
        y += height + 42
    return board


def save(path, image, check):
    stream = BytesIO()
    image.save(stream, format="PNG", optimize=True)
    expected = stream.getvalue()
    if check:
        assert path.read_bytes() == expected, f"Derived bytes differ: {path}"
    elif not path.exists() or path.read_bytes() != expected:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(expected)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--comparison", type=Path)
    args = parser.parse_args()
    for name, image in runtime_images():
        save(ART / name, image, args.check)
    if args.comparison:
        images = [Image.open(SOURCE / "concepts" / filename).convert("RGB") for _, _, filename in CONCEPTS]
        assert {image.size for image in images} == {(1672, 941)}
        save(args.comparison / "gameplay-views.png", overview(images), args.check)
        save(args.comparison / "material-details.png", details(images), args.check)


if __name__ == "__main__":
    main()
