# Draws the personal markers' icons, 64x64 TGA: Media/bubble.tga, a gold speech bubble with three
# dots and a dark outline, and Media/dot.tga, a gold dot with a black outline (continent maps). Drawn large, then scaled down for smooth edges.
#
# Usage (needs Pillow): python3 addons/GFS_Map/tools/make_bubble.py addons/GFS_Map/GFS_Map/Media
import os
import sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter

S = 512
GOLD_TOP, GOLD_BOTTOM = (255, 224, 90), (240, 170, 10)
DARK = (25, 15, 5)

shape = Image.new("L", (S, S), 0)
draw = ImageDraw.Draw(shape)
draw.ellipse([48, 64, 464, 400], fill=255)
draw.polygon([(120, 330), (84, 456), (240, 390)], fill=255)

# the outline: the shape grown by 30 pixels
outline = shape.filter(ImageFilter.GaussianBlur(20)).point(lambda v: 255 if v > 17 else 0)
alpha = ImageChops.lighter(outline, shape)

gradient = Image.new("RGB", (1, S))
for y in range(S):
    t = y / (S - 1)
    gradient.putpixel((0, y), tuple(round(a + (b - a) * t) for a, b in zip(GOLD_TOP, GOLD_BOTTOM)))

icon = Image.new("RGB", (S, S), DARK)
icon.paste(gradient.resize((S, S)), mask=shape)
draw = ImageDraw.Draw(icon)
for x in (150, 256, 362):
    draw.ellipse([x - 38, 194, x + 38, 270], fill=DARK)
icon.putalpha(alpha)

out = sys.argv[1]
os.makedirs(out, exist_ok=True)
icon.resize((64, 64), Image.LANCZOS).save(os.path.join(out, "bubble.tga"))

dot = Image.new("RGBA", (S, S), (0, 0, 0, 0))
draw = ImageDraw.Draw(dot)
draw.ellipse([16, 16, S - 16, S - 16], fill=(0, 0, 0, 255))
draw.ellipse([96, 96, S - 96, S - 96], fill=(255, 204, 40, 255))
dot.resize((64, 64), Image.LANCZOS).save(os.path.join(out, "dot.tga"))
