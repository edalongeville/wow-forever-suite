#!/usr/bin/env python3
"""Draws GFS_Map/Media/flight.tga: a white wing, the art of the flight masters' icons."""
import os

from PIL import Image, ImageDraw

S = 512  # drawn large, scaled down for smooth edges
img = Image.new("RGBA", (S, S), (255, 255, 255, 0))
d = ImageDraw.Draw(img)
white = (255, 255, 255, 255)

def bezier(p0, p1, p2, steps=40):
    pts = []
    for i in range(steps + 1):
        t = i / steps
        pts.append(tuple((1 - t) ** 2 * p0[k] + 2 * (1 - t) * t * p1[k] + t * t * p2[k] for k in (0, 1)))
    return pts


# the arched leading edge from the shoulder to the wing tip, then back along four pointed feathers
outline = bezier((50, 400), (90, 60), (482, 64))
for start, bulge, tip, notch in (
        ((482, 64), (455, 150), (392, 190), (330, 190)),
        ((330, 190), (420, 205), (360, 290), (285, 270)),
        ((285, 270), (355, 300), (300, 372), (225, 340)),
        ((225, 340), (280, 385), (215, 440), (50, 400))):
    outline += bezier(start, bulge, tip) + [notch]
d.polygon(outline, fill=white)

out = os.path.join(os.path.dirname(__file__), "..", "GFS_Map", "Media", "flight.tga")
img.resize((64, 64), Image.LANCZOS).save(out)
