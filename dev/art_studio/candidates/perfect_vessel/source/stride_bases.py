"""Extract the continuous pelvis, costume and legs below the painted waist.
The travelling base is a separate costume layer for cross-step deliveries.
"""
from pathlib import Path
import json
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageChops

CELL_W, CELL_H = 320, 256
root = Path(sys.argv[1])
for cut in ("graft", "molt", "nacre"):
    folder = root / cut
    sockets = json.loads((folder / "sockets.json").read_text())
    for heading in range(8):
        name = "walk" + (str(heading) if heading != 1 else "")
        sheet = Image.open(folder / (name + ".png")).convert("RGBA")
        result = Image.new("RGBA", sheet.size)
        for index, marks in enumerate(sockets[name]):
            x, y = index % 4 * CELL_W, index // 4 * CELL_H
            waist = marks[6] - 3
            tile = sheet.crop((x, y + waist, x + CELL_W, y + CELL_H))
            alpha = tile.getchannel("A")
            binary = alpha.point(lambda a: 255 if a >= 88 else 0)
            # Close small gaps in a cloth fold or joint without jumping the
            # air gap between the lower body and a passing hand or trailing veil.
            closed = binary.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MinFilter(3))
            line = min(10, closed.height - 1)
            possible = [i for i in range(CELL_W) if closed.getpixel((i, line)) == 255]
            if not possible:
                raise ValueError((cut, name, index, "pelvis"))
            for seed in sorted(possible, key=lambda i: abs(i - marks[5])):
                if closed.getpixel((seed, line)) != 255:
                    continue
                ImageDraw.floodfill(closed, (seed, line), 128)
                mask = closed.point(lambda a: 255 if a == 128 else 0)
                if mask.getbbox()[3] >= tile.height * 0.83:
                    break
                closed = closed.point(lambda a: 0 if a == 128 else a)
            else:
                raise ValueError((cut, name, index, "no leg at pelvis"))
            mask = mask.filter(ImageFilter.MaxFilter(5))
            tile.putalpha(ImageChops.multiply(mask, alpha))
            result.paste(tile, (x, y + waist))
        result.save(folder / (name + "-legs.png"))
