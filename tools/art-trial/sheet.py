"""Puts an enlarged detail of each picture side by side, scaled by whole numbers only.

python3 sheet.py <out.png> <times> <left> <top> <width> <height> <columns> <picture>...
"""
import sys
from PIL import Image

out, times, left, top, width, height, columns = sys.argv[1], *map(int, sys.argv[2:8])
parts = [Image.open(name).convert("RGB").crop((left, top, left + width, top + height))
         .resize((width * times, height * times), Image.NEAREST) for name in sys.argv[8:]]
gap = 12
rows = -(-len(parts) // columns)
sheet = Image.new("RGB", (columns * (width * times + gap) - gap, rows * (height * times + gap) - gap), "white")
for i, part in enumerate(parts):
    sheet.paste(part, (i % columns * (width * times + gap), i // columns * (height * times + gap)))
sheet.save(out, optimize=True)
