# Draws the transport icons shown inside the map icon's ring: white shapes with a dark outline,
# 64x64 TGA (what the game loads), into GFS_Map/Media/<kind>.tga. Our own drawings; the
# candidates are in glyphs.py and portals.py, CHOSEN says which one each kind uses.
#
# Usage (needs Pillow), from the repository root: python3 tools/icons/make_icons.py
import os
import sys

from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(__file__))
import glyphs  # noqa: E402
import portals  # noqa: E402

CHOSEN = {
    "boat": glyphs.boat3,         # anchor
    "zeppelin": glyphs.zep5,      # blimp with a propeller
    "skycutter": glyphs.sky7,     # boat on a cloud
    "portal": portals.p8,         # whirlpool: four tapered spiral arms (candidate 18)
}
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "GFS_Map", "Media")


def render(mask, size=64):
    m = mask.resize((size, size), Image.LANCZOS)
    r = max(1, size // 14)
    outline = m.filter(ImageFilter.MaxFilter(2 * r + 1))
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out = Image.composite(Image.new("RGBA", (size, size), (15, 10, 5, 255)), out, outline)
    return Image.composite(Image.new("RGBA", (size, size), (255, 250, 235, 255)), out, m)


for kind, draw in CHOSEN.items():
    render(draw()).save(os.path.join(OUT, kind + ".tga"))
    print("wrote", kind)
