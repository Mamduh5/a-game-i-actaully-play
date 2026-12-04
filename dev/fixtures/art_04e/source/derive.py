"""Register selected artwork as editable layers and filtered runtime textures."""

import argparse
import importlib.util
from pathlib import Path

from PIL import Image, ImageChops, ImageFilter


HERE = Path(__file__).resolve().parent
ART = HERE.parent / "art"
COMMON = HERE.parents[1] / "art_04d" / "source" / "derive.py"
SPEC = importlib.util.spec_from_file_location("art_openraster", COMMON)
registration = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(registration)
SHEETS = {
    "wood": (2, 1, ("quartered-bark", "mossed-bark")),
    "earth": (2, 2, ("worn-paper", "leaf-duff", "ground-moss", "schist")),
    "plants": (2, 2, ("sword-fern", "long-frond", "forest-broadleaf", "leaf-fragments")),
}


def tile(cell):
    # Wrap only edge pixels. The pencil pressure and directional fibres stay
    # intact over the interior of each source swatch.
    gutter_x = round(cell.width * 0.025)
    gutter_y = round(cell.height * 0.025)
    cell = cell.convert("RGB").crop((gutter_x, gutter_y, cell.width - gutter_x, cell.height - gutter_y))
    side = min(cell.width, cell.height)
    left, top = (cell.width - side) // 2, (cell.height - side) // 2
    cell = cell.crop((left, top, left + side, top + side))
    extent = 768
    overlap = 52
    period = extent - overlap
    cell = cell.resize((extent, extent), Image.Resampling.LANCZOS)
    ramp = Image.new("L", (overlap, 1))
    ramp.putdata([round(255 * (1.0 - (x / (overlap - 1)) ** 2 * (3.0 - 2.0 * x / (overlap - 1))))
                  for x in range(overlap)])
    columns = cell.crop((0, 0, period, extent))
    columns.paste(cell.crop((period, 0, extent, extent)), (0, 0), ramp.resize((overlap, extent), Image.Resampling.NEAREST))
    result = columns.crop((0, 0, period, period))
    result.paste(columns.crop((0, period, period, extent)), (0, 0),
                 ramp.transpose(Image.Transpose.TRANSPOSE).resize((period, overlap), Image.Resampling.NEAREST))
    return result


def pigment_detail(cell):
    # A compact relief layer from the plate's pressure marks. It is registered
    # to the albedo and deliberately omits the broad baked values.
    grey = cell.convert("L")
    soft = grey.filter(ImageFilter.GaussianBlur(3.0))
    return ImageChops.subtract(grey, soft, scale=1.5, offset=127)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    options = parser.parse_args()
    for tag, (columns, rows, names) in SHEETS.items():
        master = HERE / f"{tag}.ora"
        if not options.check and not master.exists():
            with Image.open(HERE / "plates" / f"{tag}.png") as sheet:
                cells = list(registration.crop_cells(sheet, columns, rows, names))
                registration.write(master, registration.ora(sheet, cells, tag), False)
        for name, cell in registration.master_cells(master, columns, rows, names):
            art = registration.transparent_asset(name, cell.convert("RGBA")) if tag == "plants" else tile(cell)
            registration.write(ART / f"{name}.png", registration.png(art), options.check)
            if name in {"quartered-bark", "schist"}:
                registration.write(ART / f"{name}-pressure.png", registration.png(pigment_detail(art)), options.check)
    print("ART-04E 12 derived textures and three editable masters " + ("match" if options.check else "ready"))


if __name__ == "__main__":
    main()
