"""Murgold icon: logo/c.png (the murloc as a gold farmer, drawn by logo/c.js) in the sizes the addon uses.
Run: python tools/icon.py (needs Pillow)"""
from pathlib import Path
from PIL import Image

HERE = Path(__file__).resolve().parents[1]
logo = Image.open(HERE / "logo/c.png").convert("RGBA")
for size, path in ((256, HERE / "Murgold/Media/Icon.tga"), (64, HERE / "Murgold/Media/Minimap.tga")):
    logo.resize((size, size), Image.LANCZOS).save(path)
