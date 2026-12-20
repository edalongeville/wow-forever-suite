# Draws Media/disc.tga: a plain white disc with soft edges, 64x64 TGA (what the game loads). The
# addon tints it in the faction's colour to fill the inside of the map icon's ring.
#
# Usage (needs Pillow): python3 addons/GFS_Map/tools/make_disc.py addons/GFS_Map/GFS_Map/Media
import os
import sys
from PIL import Image, ImageDraw

S = 512
mask = Image.new("L", (S, S), 0)
ImageDraw.Draw(mask).ellipse([8, 8, S - 8, S - 8], fill=255)
mask = mask.resize((64, 64), Image.LANCZOS)
disc = Image.new("RGBA", (64, 64), (255, 255, 255, 0))
disc.putalpha(mask)
out = sys.argv[1]
os.makedirs(out, exist_ok=True)
disc.save(os.path.join(out, "disc.tga"))
