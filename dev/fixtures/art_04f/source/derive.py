"""Assemble four separate oak paintovers, terrain swatches and alpha botanicals."""

import argparse
import importlib.util
from pathlib import Path

from PIL import Image, ImageOps


HERE = Path(__file__).resolve().parent
ART = HERE.parent / "art"
PREVIOUS = HERE.parents[1] / "art_04d" / "source" / "derive.py"
SPEC = importlib.util.spec_from_file_location("openraster", PREVIOUS)
ora = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(ora)
PLATES = {
    "hero": ("Split oak rising face", "Mossed buttress", "Silver fracture edge", "Hollow oak rib"),
    "terrain": ("paper-fibre", "peat-and-leaves", "pencil-moss", "schist-bedding"),
    "botany": ("maidenhair", "heartleaf", "moss-tassel", "leaf-fragments"),
}


def component_atlas(cells):
    atlas = Image.new("RGB", (1536, 1536))
    for i, (_, cell) in enumerate(cells):
        # The component chart is not a repeat tile. Let its length and
        # painted width track the original leaf/wood pressure marks.
        frame = cell.convert("RGB").crop((8, 7, cell.width - 8, cell.height - 7))
        frame = frame.resize((752, 752), Image.Resampling.LANCZOS)
        framed = ImageOps.expand(frame, border=8)
        framed.paste(frame.crop((0, 0, 752, 1)).resize((752, 8)), (8, 0))
        framed.paste(frame.crop((0, 751, 752, 752)).resize((752, 8)), (8, 760))
        framed.paste(framed.crop((8, 0, 9, 768)).resize((8, 768)), (0, 0))
        framed.paste(framed.crop((759, 0, 760, 768)).resize((8, 768)), (760, 0))
        atlas.paste(framed, (i % 2 * 768, i // 2 * 768))
    return atlas


def terrain_tile(cell):
    # Square before wrapping to preserve the drawn leaf and bedding ratios.
    trimmed = ImageOps.fit(cell.convert("RGB"), (768, 768), Image.Resampling.LANCZOS)
    return ora.material_tile(trimmed)


def cutout(name, cell):
    art = cell.convert("RGBA")
    # The top or bottom edge of the neighboring cell can show stray alpha
    # on a grid boundary. Clip the breathing room before registering roots.
    inset = {"maidenhair": 2, "heartleaf": 3, "moss-tassel": 3, "leaf-fragments": 3}[name]
    art = art.crop((inset, inset, art.width - inset, art.height - inset))
    return ora.transparent_asset(name, art)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    for tag, names in PLATES.items():
        master = HERE / f"{tag}.ora"
        if not args.check and not master.exists():
            with Image.open(HERE / "plates" / f"{tag}.png") as sheet:
                ora.write(master, ora.ora(sheet, list(ora.crop_cells(sheet, 2, 2, names)), tag), False)
        cells = list(ora.master_cells(master, 2, 2, names))
        if tag == "hero":
            ora.write(ART / "oak-components.png", ora.png(component_atlas(cells)), args.check)
            continue
        for name, cell in cells:
            art = terrain_tile(cell) if tag == "terrain" else cutout(name, cell)
            ora.write(ART / f"{name}.png", ora.png(art), args.check)
    print("ART-04F nine derived textures and three editable artwork masters " + ("match" if args.check else "ready"))


if __name__ == "__main__":
    main()
