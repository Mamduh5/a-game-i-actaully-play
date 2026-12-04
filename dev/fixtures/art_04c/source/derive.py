"""Register source samples, write editable OpenRaster layers and prepare Godot textures."""

import argparse
from io import BytesIO
from pathlib import Path
from xml.etree import ElementTree
from zipfile import ZIP_DEFLATED, ZIP_STORED, ZipFile, ZipInfo

from PIL import Image


ROOT = Path(__file__).resolve().parent
ART = ROOT.parent / "art"
RESAMPLE = Image.Resampling.LANCZOS
SHEETS = {
    "surfaces": (3, 2, ("paper", "slate-face", "slate-bed", "soil", "pigment", "wet-slate")),
    "pines": (2, 1, ("pine-bent", "pine-forked")),
    "plants": (3, 2, ("shore-reeds", "crevice-shrub", "fern", "bronze-grass", "juniper", "seed-rush")),
    "water": (2, 2, ("fall-strands", "fall-veil", "foam", "spray")),
    "marks": (3, 2, ("lichen-fracture", "scree", "moss-pocket", "pressure-lines", "paper-scuff", "slate-chips")),
}


def png(image):
    data = BytesIO()
    image.save(data, format="PNG", optimize=True)
    return data.getvalue()


def write(path, payload, check):
    if check:
        if path.read_bytes() != payload:
            raise ValueError(f"Derived bytes differ: {path}")
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    if not path.is_file() or path.read_bytes() != payload:
        path.write_bytes(payload)


def ora(image, cells, name):
    root = ElementTree.Element("image", {"w": str(image.width), "h": str(image.height), "name": name,
                                        "version": "0.0.3"})
    stack = ElementTree.SubElement(root, "stack")
    memory = BytesIO()
    with ZipFile(memory, "w") as archive:
        archive.writestr(ZipInfo("mimetype"), "image/openraster", compress_type=ZIP_STORED)
        for index, (label, plate, bounds) in enumerate(cells):
            entry = f"data/layer-{index:02}.png"
            archive.writestr(ZipInfo(entry), png(plate), compress_type=ZIP_DEFLATED)
            ElementTree.SubElement(stack, "layer", {"name": label, "src": entry, "opacity": "1.0",
                "x": str(bounds[0]), "y": str(bounds[1]), "visibility": "visible",
                "composite-op": "svg:src-over"})
        archive.writestr(ZipInfo("stack.xml"), ElementTree.tostring(root), compress_type=ZIP_DEFLATED)
        archive.writestr(ZipInfo("mergedimage.png"), png(image), compress_type=ZIP_DEFLATED)
        thumbnail = image.copy()
        thumbnail.thumbnail((256, 256), RESAMPLE)
        archive.writestr(ZipInfo("Thumbnails/thumbnail.png"), png(thumbnail), compress_type=ZIP_DEFLATED)
    return memory.getvalue()


def crop_cells(image, cols, rows, names):
    for index, label in enumerate(names):
        y, x = divmod(index, cols)
        bounds = (x * image.width // cols, y * image.height // rows,
                  (x + 1) * image.width // cols, (y + 1) * image.height // rows)
        yield label, image.crop(bounds), bounds


def master_cells(path, columns, rows, names):
    with ZipFile(path) as archive:
        root = ElementTree.fromstring(archive.read("stack.xml"))
        width, height = int(root.get("w")), int(root.get("h"))
        layers = {layer.get("name"): layer for layer in root.iter("layer")}
        for index, label in enumerate(names):
            y, x = divmod(index, columns)
            left, top = x * width // columns, y * height // rows
            size = ((x + 1) * width // columns - left, (y + 1) * height // rows - top)
            layer = layers[label]
            offset = (int(layer.get("x")) - left, int(layer.get("y")) - top)
            with Image.open(BytesIO(archive.read(layer.get("src")))) as raster:
                cell = Image.new(raster.mode, size)
                cell.paste(raster, offset)
                yield label, cell


def material_tile(cell):
    gutter = 10
    cell = cell.crop((gutter, gutter, cell.width - gutter, cell.height - gutter))
    cell = cell.resize((512, 512), RESAMPLE)
    overlap = 48
    period = cell.width - overlap
    ramp = Image.new("L", (overlap, 1))
    ramp.putdata([round(255 * (1 - (x / (overlap - 1)) ** 2 * (3 - 2 * x / (overlap - 1))))
                  for x in range(overlap)])
    columns = cell.crop((0, 0, period, cell.height))
    columns.paste(cell.crop((period, 0, cell.width, cell.height)), (0, 0),
                  ramp.resize((overlap, cell.height), Image.Resampling.NEAREST))
    result = columns.crop((0, 0, period, period))
    result.paste(columns.crop((0, period, period, cell.height)), (0, 0),
                 ramp.transpose(Image.Transpose.TRANSPOSE).resize((period, overlap), Image.Resampling.NEAREST))
    return result


def transparent_asset(name, cell):
    alpha = cell.getchannel("A")
    if name.startswith("fall-"):
        # Preserve the water fibres up to both ends of the wet mesh.
        mask = alpha.point(lambda value: 255 if value >= 90 else 0)
        left, _, right, _ = mask.getbbox()
        return cell.crop((max(0, left - 8), 0, min(cell.width, right + 8), cell.height))
    minimum = 33 if name in {"foam", "spray"} else 13
    alpha = alpha.point(lambda value: round(255 * max(0, value - minimum) / (255 - minimum)))
    cell.putalpha(alpha)
    left, top, right, bottom = alpha.point(lambda value: 255 if value >= 14 else 0).getbbox()
    if name in {"foam", "spray", *SHEETS["marks"][2]}:
        # The broad generated wash can touch the sheet seam. Taper its outer pixels.
        fade_width = 20
        faded = Image.new("L", alpha.size)
        faded.putdata([round(alpha.getpixel((x, y)) * min(1.0, x / fade_width, y / fade_width,
                        (cell.width - 1 - x) / fade_width, (cell.height - 1 - y) / fade_width))
                       for y in range(cell.height) for x in range(cell.width)])
        cell.putalpha(faded)
        return cell
    border = 8
    return cell.crop((left - border, top - border, right + border, bottom + border))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    for tag, (columns, rows, names) in SHEETS.items():
        master = ROOT / f"{tag}.ora"
        if not args.check and not master.exists():
            with Image.open(ROOT / "plates" / f"{tag}.png") as sheet:
                cells = list(crop_cells(sheet, columns, rows, names))
                write(master, ora(sheet, cells, tag), False)
        for label, cell in master_cells(master, columns, rows, names):
            asset = material_tile(cell.convert("RGB")) if tag == "surfaces" else transparent_asset(label, cell.convert("RGBA"))
            write(ART / f"{label}.png", png(asset), args.check)
    print("ART-04C 24 runtime textures and five OpenRaster masters " + ("match" if args.check else "ready"))


if __name__ == "__main__":
    main()
