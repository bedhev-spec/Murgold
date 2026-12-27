"""Draw the small white icons of the window into Murgold/Media/Glyphs.tga: 4 x 4 cells of 64 px, coloured in the game."""

import math
from pathlib import Path

from PIL import Image, ImageDraw

CELL, OVER = 64, 8
BIG = CELL * OVER


def arc(cx, cy, r, start, end):
    return [(cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a))) for a in range(start, end + 1, 5)]


# Each icon: size of its drawing, pen width (None: filled), lines.
ICONS = [
    (18, 1.6, [[(2, 15), (16, 15)], [(2, 12), (6, 8), (9, 10), (15, 3)]]),  # sessions
    (18, 1.6, [[(3, 4), (15, 4)], [(3, 9), (15, 9)], [(3, 14), (15, 14)]]),  # all farms
    (18, 1.6, [[(3, 16), *arc(9, 8, 6, 180, 360), (15, 16), (3, 16)], [(9, 16), (9, 3)], [(6, 16), (6, 10)], [(12, 16), (12, 10)]]),  # dungeon
    (18, 1.6, [[(2, 14), (6, 6), (9, 11), (11, 8), (16, 14), (2, 14)], arc(13, 4, 1.5, 0, 360)]),  # open world
    (15, 1.6, [[(2, 4), (13, 4)], [(5.5, 4), (5.5, 2), (9.5, 2), (9.5, 4)], [(3.5, 4), (4.2, 13), (10.8, 13), (11.5, 4)],
               [(6.2, 6.5), (6.2, 10.5)], [(8.8, 6.5), (8.8, 10.5)]]),  # delete
    (14, 1.5, [[(8.5, 2), (12, 2), (12, 5.5)], [(12, 2), (8, 6)], [(5.5, 12), (2, 12), (2, 8.5)], [(2, 12), (6, 8)]]),  # enlarge
    (8, None, [[(.6, .8), (7.4, .8), (4, 7)]]),  # down
    (8, None, [arc(4, 4, 3.8, 0, 360)]),  # dot
    (18, 1.6, [[(4, 11), *arc(9, 8, 5, 180, 360), (14, 11), (12, 12), (12, 15), (6, 15), (6, 12), (4, 11)], arc(7, 8.5, 1, 0, 360), arc(11, 8.5, 1, 0, 360)]),  # enemies
    (18, 1.6, [[(2, 4.5), (9, 4.5)], arc(11, 4.5, 2, 0, 360), [(13, 4.5), (16, 4.5)], [(2, 13.5), (5, 13.5)], arc(7, 13.5, 2, 0, 360), [(9, 13.5), (16, 13.5)]]),  # settings
    (16, 1.3, [arc(8, 8, 7, 0, 360)]),  # choice
    (18, None, [[(5.6, 1.6), (6.6, 3.8), (8.6, 4.9), (8.6, 11.6), (4.9, 11.6), (4.7, 7.6), (4.7, 2.2)],
                [(12.4, 1.6), (11.4, 3.8), (9.4, 4.9), (9.4, 11.6), (13.1, 11.6), (13.3, 7.6), (13.3, 2.2)],
                [(3.9, 2.5), (3.9, 7.4), (1.2, 8.6), (1.4, 4.4)], [(14.1, 2.5), (14.1, 7.4), (16.8, 8.6), (16.6, 4.4)],
                [(4.9, 12.4), (13.1, 12.4), (13.9, 16.4), (9, 15.4), (4.1, 16.4)]]),  # armor
    (14, 1.6, [arc(6, 6, 4.2, 0, 360), [(9.2, 9.2), (12.6, 12.6)]]),  # search
    (10, 1.6, [[(1.5, 1.5), (8.5, 8.5)], [(8.5, 1.5), (1.5, 8.5)]]),  # close
]


def draw(size, pen, lines):
    image = Image.new('L', (BIG, BIG))
    ink, scale = ImageDraw.Draw(image), BIG / size
    for line in lines:
        points = [(x * scale, y * scale) for x, y in line]
        if pen is None:
            ink.polygon(points, fill=255)
            continue
        ink.line(points, fill=255, width=round(pen * scale), joint='curve')
        half = pen * scale / 2
        for x, y in points:
            ink.ellipse((x - half, y - half, x + half, y + half), fill=255)
    return image.resize((CELL, CELL), Image.LANCZOS)


sheet = Image.new('RGBA', (CELL * 4, CELL * 4), (255, 255, 255, 0))
for index, icon in enumerate(ICONS):
    cell = Image.new('RGBA', (CELL, CELL), (255, 255, 255, 0))
    cell.putalpha(draw(*icon))
    sheet.paste(cell, (index % 4 * CELL, index // 4 * CELL))
sheet.save(Path(__file__).resolve().parents[1] / 'Murgold' / 'Media' / 'Glyphs.tga')
