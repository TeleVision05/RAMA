"""Tile images into one labelled sheet, so a set of renders can be judged in one look.

python3 contact_sheet.py <out.png> <cols> <cell_px> <img1> [img2 ...]
Transparent renders are flattened onto a warm grey studio backdrop.
"""
import pathlib
import sys

from PIL import Image, ImageDraw

out, cols, cell = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
paths = [p for p in sys.argv[4:] if pathlib.Path(p).exists()]
rows = (len(paths) + cols - 1) // cols
sheet = Image.new("RGB", (cols * cell, rows * cell), (150, 144, 132))
draw = ImageDraw.Draw(sheet)
for i, path in enumerate(paths):
    img = Image.open(path).convert("RGBA")
    img.thumbnail((cell, cell))
    x = (i % cols) * cell + (cell - img.width) // 2
    y = (i // cols) * cell + (cell - img.height) // 2
    sheet.paste(img, (x, y), img)
    label = pathlib.Path(path).stem
    draw.rectangle(((i % cols) * cell, (i // cols) * cell, (i % cols) * cell + 9 + 7 * len(label), (i // cols) * cell + 18),
                   fill=(30, 26, 22))
    draw.text(((i % cols) * cell + 5, (i // cols) * cell + 3), label, fill=(240, 232, 215))
sheet.save(out)
print("SHEET", out, f"{len(paths)} images")
