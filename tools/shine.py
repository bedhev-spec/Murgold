"""Murgold spark: a round light, stretched into the arms of the stars on the widget. White, the addon colours it.
Run: python tools/shine.py (needs Pillow)"""
from math import hypot
from pathlib import Path
from PIL import Image

SIDE = 64


def shown(x, y):
    """0 to 1, at the middle of a pixel."""
    far = hypot(x + .5 - SIDE / 2, y + .5 - SIDE / 2) / (SIDE / 2)
    return (1 - far) ** 2 * (1 + 2 * far) if far < 1 else 0


alpha = Image.new('L', (SIDE, SIDE))
alpha.putdata([round(255 * shown(x, y)) for y in range(SIDE) for x in range(SIDE)])
white = Image.new('L', alpha.size, 255)
Image.merge('RGBA', (white, white, white, alpha)).save(Path(__file__).resolve().parents[1] / 'Murgold/Media/Spark.tga')
