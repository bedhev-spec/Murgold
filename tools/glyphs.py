"""Draw the small white icons of the window into Murgold/Media/Glyphs.tga: 4 x 8 cells of 64 px, coloured in the game."""

import math
from pathlib import Path

from PIL import Image, ImageDraw

CELL, OVER = 64, 8
BIG = CELL * OVER


def arc(cx, cy, r, start, end):
    return [(cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a))) for a in range(start, end + 1, 5)]


def coin(left, y, right):
    """A coin seen from its side, 9 high."""
    return arc(left + 4.5, y + 4.5, 4.5, 90, 270) + arc(right - 4.5, y + 4.5, 4.5, 270, 450)


def blade(start):
    """A quarter of a turning portal: between two curved gaps of 1.35, from the hole (2.5) to an edge that grows from 6.5 to a tip at 7.9."""
    def side(r, way):  # an edge along a gap: way 1 is the first one, -1 the second
        return r, start + (0 if way > 0 else 90) + 75 * (r - 2.5) / 5.4 + way * math.degrees(.675 / r)
    inner, outer = [side(2.5 + 4 * i / 16, 1) for i in range(17)], [side(2.5 + 5.4 * i / 16, -1) for i in range(17)]
    first, last = inner[-1][1], outer[-1][1]
    edge = [(6.5 + 1.4 * i / 16, first + (last - first) * i / 16) for i in range(17)]
    return [(9 + r * math.cos(math.radians(a)), 9 + r * math.sin(math.radians(a))) for r, a in inner + edge + outer[::-1]]


# Each icon: size of its drawing, pen width (None: filled), lines.
ICONS = [
    (18, 1.6, [[(2, 15), (16, 15)], [(2, 12), (6, 8), (9, 10), (15, 3)]]),  # sessions
    (18, 1.6, [[(3, 4), (15, 4)], [(3, 9), (15, 9)], [(3, 14), (15, 14)]]),  # all farms
    (18, None, [blade(0), blade(90), blade(180), blade(270)]),  # dungeon: a portal, as on the world map
    (18, None, [arc(9, 9, 8.55, 0, 360) + arc(9, 9, 7.2, 0, 360)[::-1], [(4, 5.9), (7, 4.6), (7, 12.3), (4, 13.5)],
                [(7.6, 4.6), (10.4, 5.9), (10.4, 13.5), (7.6, 12.3)], [(11, 5.9), (14, 4.6), (14, 12.3), (11, 13.5)]]),  # open world: a folded map in a ring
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
    (64, None, [*(coin(6, y, 38) for y in (8, 20, 32, 44)), coin(42, 32, 58), coin(42, 44, 58)]),  # gold: two piles of coins
    (16, 1.6, [[(1.8, 4), (14, 4)], [(11.4, 1.5), (14, 4), (11.4, 6.5)], [(14.2, 12), (2, 12)], [(4.6, 9.5), (2, 12), (4.6, 14.5)]]),  # swap: two arrows, one each way
    (18, None, [[(9, 1), (17.5, 16.5), (.5, 16.5), (9, 1), (7.6, 6), (8, 11.2), (10, 11.2), (10.4, 6), (7.6, 6), (9, 1), *arc(9, 13.7, 1.3, 0, 360), (9, 1)]]),  # warn: a triangle, its mark is cut out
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


sheet = Image.new('RGBA', (CELL * 4, CELL * 8), (255, 255, 255, 0))
for index, icon in enumerate(ICONS):
    cell = Image.new('RGBA', (CELL, CELL), (255, 255, 255, 0))
    cell.putalpha(draw(*icon))
    sheet.paste(cell, (index % 4 * CELL, index // 4 * CELL))
sheet.save(Path(__file__).resolve().parents[1] / 'Murgold' / 'Media' / 'Glyphs.tga')
