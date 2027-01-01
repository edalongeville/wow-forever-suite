#!/usr/bin/env python3
"""Draws the eyes that the icon beside the chat can have: our own art, 64 x 64 TGA with transparency.

Usage: tools/make_eyes.py <output-dir> [preview.png]   (needs Pillow and numpy)
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

S, K = 64, 8  # the texture's side, and how much larger it is drawn
N = S * K
Y, X = np.mgrid[0:N, 0:N] / N * 2 - 1  # -1 to 1, y downwards


def smooth(d, soft=0.012):
    """1 inside (d < 0), 0 outside, with a soft edge."""
    return np.clip(0.5 - d / (2 * soft), 0, 1)


def almond(cy, half, height):
    """Distance, more or less, to an eye's outline: where two circles meet."""
    r = (half**2 + height**2) / (2 * height)
    up = np.hypot(X, Y - cy - (r - height)) - r
    down = np.hypot(X, Y - cy + (r - height)) - r
    return np.maximum(up, down)


def mix(a, b, t):
    return [x + (y - x) * t for x, y in zip(a, b)]


class Canvas:
    def __init__(self):
        self.rgb, self.a = np.zeros((N, N, 3)), np.zeros((N, N))

    def put(self, mask, color):
        color = np.stack([np.broadcast_to(c, (N, N)) for c in color], -1)
        out = mask + self.a * (1 - mask)
        safe = np.where(out > 0, out, 1)[..., None]
        self.rgb = (color * mask[..., None] + self.rgb * (self.a * (1 - mask))[..., None]) / safe
        self.a = out

    def image(self):
        rgba = np.dstack([self.rgb, self.a]).clip(0, 1)
        pre = rgba.copy()
        pre[..., :3] *= pre[..., 3:]  # no dark fringe when made smaller
        small = pre.reshape(S, K, S, K, 4).mean((1, 3))
        small[..., :3] /= np.where(small[..., 3:] > 0, small[..., 3:], 1)
        return Image.fromarray((small * 255).round().astype("uint8"), "RGBA")


GOLD_LIGHT, GOLD_DARK = (1.0, 0.86, 0.45), (0.62, 0.38, 0.10)
DARK = (0.07, 0.04, 0.03)


def gold():
    return mix(GOLD_LIGHT, GOLD_DARK, np.clip((Y + 0.55) / 1.1, 0, 1))


def eye(c, cy, half, height, iris, pupil="round", white=(0.10, 0.09, 0.14), rim=0.10):
    """A gold almond, a dark or light inside, a glowing iris."""
    d = almond(cy, half, height)
    c.put(smooth(d - 0.05), DARK)
    c.put(smooth(d), gold())
    inside = smooth(d + rim)
    c.put(smooth(d + rim - 0.035), DARK)
    c.put(inside, white)
    r = np.hypot(X, Y - cy)
    size = height * 0.80
    angle = np.arctan2(Y - cy, X)
    light, dark = iris
    rays = 0.5 + 0.5 * np.cos(angle * 14)
    c.put(inside * smooth(r - size), mix(light, dark, np.clip(r / size, 0, 1) ** 1.4 * (0.75 + 0.25 * rays)))
    c.put(inside * smooth(np.abs(r - size) - 0.022), DARK)
    if pupil == "slit":
        p = np.hypot(X / 0.30, (Y - cy) / 0.95) * size - size * 0.72
    else:
        p = r - size * 0.42
    c.put(inside * smooth(p), (0.02, 0.02, 0.05))
    c.put(inside * smooth(np.hypot(X + size * 0.34, Y - cy + size * 0.38) - size * 0.19), (1, 1, 1))


def rays(c, cy, count, inner, outer, width, spread):
    """Gold rays above the eye."""
    for i in range(count):
        t = 0 if count == 1 else (i / (count - 1) - 0.5) * spread
        ux, uy = np.sin(t), -np.cos(t)
        along = X * ux + (Y - cy) * uy
        across = np.abs(-X * uy + (Y - cy) * ux)
        long = outer if i % 2 == 0 else outer - 0.10
        w = width * np.clip((long - along) / (long - inner), 0, 1)
        ends = np.maximum(inner - along, along - long)
        c.put(smooth(np.maximum(across - w - 0.035, ends - 0.03)), DARK)
        c.put(smooth(np.maximum(across - w, ends)), gold())


BLUE = ((0.62, 0.95, 1.0), (0.05, 0.30, 0.78))
PURPLE = ((0.96, 0.70, 1.0), (0.40, 0.08, 0.66))
AMBER = ((1.0, 0.92, 0.45), (0.78, 0.30, 0.02))
GREEN = ((0.80, 1.0, 0.55), (0.08, 0.45, 0.14))
IVORY = (0.93, 0.89, 0.80)


def simple(iris, **how):
    c = Canvas()
    eye(c, 0, 0.93, 0.60, iris, **how)
    return c.image()


def radiant(iris, **how):
    c = Canvas()
    rays(c, 0.34, 5, 0.50, 1.24, 0.085, 2.0)
    eye(c, 0.34, 0.93, 0.56, iris, **how)
    return c.image()


EYES = {
    "EyeBlue": simple(BLUE),
    "EyePurple": simple(PURPLE),
    "EyeCat": simple(AMBER, pupil="slit"),
    "EyeLight": simple(BLUE, white=IVORY),
    "EyeRaysBlue": radiant(BLUE),
    "EyeRaysPurple": radiant(PURPLE),
    "EyeRaysGreen": radiant(GREEN, pupil="slit"),
    "EyeRaysLight": radiant(BLUE, white=IVORY),
}


def preview(path):
    from PIL import ImageDraw, ImageFont
    font = ImageFont.load_default(22)
    w, h = 190, 250
    sheet = Image.new("RGBA", (w * 4, h * 2), (22, 20, 24, 255))
    draw = ImageDraw.Draw(sheet)
    for i, im in enumerate(EYES.values()):
        x, y = i % 4 * w, i // 4 * h
        big = im.resize((128, 128), Image.LANCZOS)
        sheet.alpha_composite(big, (x + 31, y + 14))
        small = im.resize((33, 33), Image.LANCZOS)  # 22 units at Eric's scale
        sheet.alpha_composite(small, (x + 100, y + 176))
        draw.text((x + 50, y + 180), "ABCDEFGH"[i], font=font, fill=(255, 209, 0))
    sheet.convert("RGB").save(path)


if __name__ == "__main__":
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for name, im in EYES.items():
        im.save(out / f"{name}.tga")
    if len(sys.argv) > 2:
        preview(sys.argv[2])
