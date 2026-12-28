"""Murgold icons: logo/c.png (the murloc as a gold farmer, drawn by logo/c.js) for the window and the addon list,
logo/minimap.png (the murloc behind a coin, drawn by logo/minimap.js) for the minimap button.
Run: python tools/icon.py (needs Pillow)"""
from pathlib import Path
from PIL import Image

HERE = Path(__file__).resolve().parents[1]
Image.open(HERE / "logo/c.png").convert("RGBA").resize((256, 256), Image.LANCZOS).save(HERE / "Murgold/Media/Icon.tga")
# Softened through 40 px: the client draws it at about 30 px, one sample per pixel, and fine detail would turn to noise.
small = Image.open(HERE / "logo/minimap.png").convert("RGBA").resize((64, 64), Image.LANCZOS)
small.resize((40, 40), Image.LANCZOS).resize((64, 64), Image.BICUBIC).save(HERE / "Murgold/Media/Minimap.tga")
