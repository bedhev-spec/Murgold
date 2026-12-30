"""Murgold shine: the light around the widget the first time it shows. White, the addon colours it.
Halo: a line with light on both sides, for a frame 24 px larger than the widget, cut in nine at 40 px. Spark: a round light. Sheen: a slanted band.
Run: python tools/shine.py (needs Pillow)"""
from math import exp, hypot
from pathlib import Path
from PIL import Image

MEDIA = Path(__file__).resolve().parents[1] / 'Murgold/Media'
OUT = 24  # of the halo, around the widget


def save(name, side, shown):
    """shown(x, y): 0 to 1, at the middle of a pixel."""
    alpha = Image.new('L', (side, side))
    alpha.putdata([round(255 * max(0, min(1, shown(x + .5, y + .5)))) for y in range(side) for x in range(side)])
    white = Image.new('L', alpha.size, 255)
    Image.merge('RGBA', (white, white, white, alpha)).save(MEDIA / f'{name}.tga')


def halo(x, y):
    across, down = max(OUT - x, x - (128 - OUT)), max(OUT - y, y - (128 - OUT))
    far = hypot(max(across, 0), max(down, 0)) if max(across, down) > 0 else max(across, down)  # from the edge of the widget, less than 0 inside
    if far <= 0:
        return 1 if far > -1 else .35 * exp(-(far / 5) ** 2)
    return (.45 * exp(-(far / 3) ** 2) + .4 * exp(-(far / 11) ** 2)) * min(1, (OUT - far) / 6)


def spark(x, y):
    far = hypot(x - 32, y - 32) / 32
    return (1 - far) ** 2 * (1 + 2 * far) if far < 1 else 0


def sheen(x, y):
    middle = 46 - 28 * y / 64  # to the left on its way down
    return .65 * exp(-((x - middle) / 7) ** 2)


save('Halo', 128, halo)
save('Spark', 64, spark)
save('Sheen', 64, sheen)
