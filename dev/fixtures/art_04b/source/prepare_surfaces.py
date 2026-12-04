"""Register flat artwork and borrowed ART-04 cutouts for the spatial fixture."""

from hashlib import sha256
import json
from pathlib import Path

from PIL import Image, ImageOps


SOURCE = Path(__file__).resolve().parent
ART = SOURCE.parent / "art"
OLDER = SOURCE.parent.parent / "art_04"


def clean_cutout(image):
    image = image.convert("RGBA")
    image.putalpha(image.getchannel("A").point(lambda alpha: 0 if alpha < 12 else alpha))
    box = image.getchannel("A").getbbox()
    return image.crop(box), box


def main():
    ART.mkdir(exist_ok=True)
    road, road_crop = clean_cutout(Image.open(SOURCE / "paved-road.png"))
    road.save(ART / "paved-road.png")
    tree, tree_crop = clean_cutout(Image.open(OLDER / "source/originals/alder.png"))
    tree = tree.crop((0, 0, tree.width, 1018 - tree_crop[1]))
    tree.save(ART / "alder.png")
    meadow, _ = clean_cutout(Image.open(SOURCE / "meadow.png"))
    meadow.thumbnail((1240, 650), Image.Resampling.LANCZOS)
    meadow.save(ART / "meadow.png")

    grounds = Image.open(SOURCE / "grounds-atlas.png")
    x_mid, y_mid = grounds.width // 2, grounds.height // 2
    ground_cells = {
        "worn-track": (0, 0, x_mid, y_mid),
        "chalk-scree": (x_mid, 0, grounds.width, y_mid),
        "field-thyme": (0, y_mid, x_mid, grounds.height),
        "forecourt": (x_mid, y_mid, grounds.width, grounds.height),
    }
    for name, rect in ground_cells.items():
        image, _ = clean_cutout(grounds.crop(rect))
        image.save(ART / f"{name}.png")

    atlas = Image.open(SOURCE / "surface-atlas.png").convert("RGB")
    half = atlas.width // 2
    assert atlas.width == atlas.height and half * 2 == atlas.width
    for index, name in enumerate(("limewash", "slate", "boards", "ashlar")):
        x, y = half * (index % 2), half * (index // 2)
        inset = 4
        atlas.crop((x + inset, y + inset, x + half - inset, y + half - inset)).save(ART / f"{name}.png")

    terrain = Image.open(OLDER / "runtime/terrain.png").convert("RGB")
    swatch = terrain.crop((398, 738, 526, 866))
    paper = Image.new("RGB", (256, 256))
    paper.paste(swatch, (0, 0))
    paper.paste(ImageOps.mirror(swatch), (128, 0))
    paper.paste(ImageOps.flip(swatch), (0, 128))
    paper.paste(ImageOps.flip(ImageOps.mirror(swatch)), (128, 128))
    paper.save(ART / "paper.png")

    metadata = {
        "road_crop": road_crop,
        "road_clear_paving_source_texels": 550,
        "alder_crop": tree_crop,
        "alder_crown_end_source_y": 1018,
        "alder_foot_px": [645 - tree_crop[0], 1087 - tree_crop[1]],
        "ground_atlas_cells": ground_cells,
        "sources": {path.name: sha256(path.read_bytes()).hexdigest() for path in (
            SOURCE / "paved-road.png", SOURCE / "surface-atlas.png", SOURCE / "meadow.png",
            SOURCE / "grounds-atlas.png",
            OLDER / "source/originals/alder.png", OLDER / "runtime/terrain.png",
        )},
    }
    (ART / "registration.json").write_text(json.dumps(metadata, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
