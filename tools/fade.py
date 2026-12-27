"""Murgold fade: how much of a picture shows behind the top of a card. Less at the left, under the words, and nothing at the bottom.
Run: python tools/fade.py (needs Pillow)"""
from pathlib import Path
from PIL import Image

WIDE, HIGH = 128, 64


def shown(x, y):
    """0 to 1, at a place from 0 to 1."""
    return (1 - .6 * (1 - x)) * (1 - max(0, y * 2 - 1) ** 1.3)


alpha = Image.new('L', (WIDE, HIGH))
alpha.putdata([round(255 * shown(x / (WIDE - 1), y / (HIGH - 1))) for y in range(HIGH) for x in range(WIDE)])
white = Image.new('L', alpha.size, 255)
Image.merge('RGBA', (white, white, white, alpha)).save(Path(__file__).resolve().parents[1] / 'Murgold/Media/Fade.tga')
