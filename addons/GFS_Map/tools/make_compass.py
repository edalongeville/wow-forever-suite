# Draws Media/compass.tga, the world map button's icon: a gold four-pointed compass rose with a hole
# in its middle, 64x64 TGA. Drawn large, then scaled down for smooth edges.
#
# Usage (needs Pillow): python3 addons/GFS_Map/tools/make_compass.py addons/GFS_Map/GFS_Map/Media
import math
import os
import sys
from PIL import Image, ImageDraw

S = 512
GOLD = (255, 204, 40)

points = []
for i in range(8):
    radius = 244 if i % 2 == 0 else 74  # the four tips, and the hollows between them
    angle = math.radians(-90 + i * 45)
    points.append((S / 2 + radius * math.cos(angle), S / 2 + radius * math.sin(angle)))

alpha = Image.new("L", (S, S), 0)
draw = ImageDraw.Draw(alpha)
draw.polygon(points, fill=255)
draw.ellipse([S / 2 - 34, S / 2 - 34, S / 2 + 34, S / 2 + 34], fill=0)

icon = Image.new("RGBA", (S, S), GOLD + (0,))
icon.putalpha(alpha)

out = sys.argv[1]
os.makedirs(out, exist_ok=True)
icon.resize((64, 64), Image.LANCZOS).save(os.path.join(out, "compass.tga"))
