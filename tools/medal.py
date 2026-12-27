"""Murgold medallion: the disc behind the icon of a plant or an ore. Grey, as Nodes.lua gives it the colour of the theme.
Run: python tools/medal.py (needs Pillow)"""
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFilter

SIDE, SCALE = 128, 8  # pixels of the file; drawn larger, then reduced
UNIT = SIDE * SCALE / 64  # one pixel on the screen
X, Y = 32, 28  # middle of the disc


def shape(radius, tip=0):
    """A disc, with a tip below it when it has a height."""
    mask = Image.new('L', (SIDE * SCALE,) * 2)
    draw = ImageDraw.Draw(mask)
    draw.ellipse([(X - radius) * UNIT, (Y - radius) * UNIT, (X + radius) * UNIT, (Y + radius) * UNIT], fill=255)
    if tip:
        half = tip * .8
        draw.polygon([((X - half) * UNIT, (Y + 21) * UNIT), ((X + half) * UNIT, (Y + 21) * UNIT), (X * UNIT, (Y + 21 + tip) * UNIT)], fill=255)
    return mask


def ramp(top, bottom):
    """From one grey to another, down the disc."""
    column = Image.new('L', (1, 47))
    column.putdata([round(top + (bottom - top) * i / 46) for i in range(47)])
    grey = Image.new('L', (SIDE * SCALE,) * 2, bottom)
    grey.paste(column.resize((SIDE * SCALE, round(46 * UNIT))), (0, round((Y - 23) * UNIT)))
    return grey


edge, rim, core = shape(24, 11), shape(23, 9), shape(20)
glow = ImageChops.multiply(Image.radial_gradient('L').resize((round(56 * UNIT),) * 2), Image.new('L', (round(56 * UNIT),) * 2, 60))
dark = Image.new('L', edge.size, 22)
dark.paste(glow.point(lambda n: 80 - n), (round((X - 28) * UNIT), round((Y - 28) * UNIT)))

grey = Image.new('L', edge.size, 12)
grey.paste(ramp(255, 140), mask=rim)
grey.paste(dark, mask=core)
shadow = ImageChops.offset(edge, 0, round(2 * UNIT)).filter(ImageFilter.GaussianBlur(2.5 * UNIT)).point(lambda n: n * 6 // 10)
grey.paste(0, mask=ImageChops.invert(edge))
image = Image.merge('RGBA', (grey, grey, grey, ImageChops.lighter(edge, shadow)))
image.resize((SIDE, SIDE), Image.LANCZOS).save(Path(__file__).resolve().parents[1] / 'Murgold/Media/Medal.tga')
