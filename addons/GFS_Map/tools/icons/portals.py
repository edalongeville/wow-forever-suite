# Ten more portal candidates, all spirals.
import math
from PIL import Image, ImageDraw
from glyphs import new, poly_ring


def spiral(d, turns, r0, r1, width, arms=1, phase=0.0, taper=False, cx=256, cy=256):
    for arm in range(arms):
        off = phase + arm * 2 * math.pi / arms
        steps = 500
        prev = None
        for i in range(steps + 1):
            f = i / steps
            t = f * turns * 2 * math.pi
            r = r0 + (r1 - r0) * f
            p = (cx + r * math.cos(t + off), cy + r * math.sin(t + off))
            if prev:
                w = int(width * (0.35 + 0.65 * f)) if taper else width
                d.line([prev, p], fill=255, width=max(w, 4))
                d.ellipse([p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2], fill=255)
            prev = p


def p1():  # thick single spiral, 2 turns
    im, d = new(); spiral(d, 2, 20, 210, 44); return im


def p2():  # two arms
    im, d = new(); spiral(d, 1.2, 20, 220, 40, arms=2); return im


def p3():  # three-arm vortex, tapered
    im, d = new(); spiral(d, 0.9, 30, 225, 56, arms=3, taper=True); d.ellipse([216, 216, 296, 296], fill=255); return im


def p4():  # spiral with a solid centre
    im, d = new(); spiral(d, 1.6, 70, 215, 38); d.ellipse([196, 196, 316, 316], fill=255); return im


def p5():  # loose spiral, 1.5 turns, very thick
    im, d = new(); spiral(d, 1.5, 30, 200, 60); return im


def p6():  # spiral inside a ring
    im, d = new(); poly_ring(d, 256, 256, 235, 36); spiral(d, 1.6, 15, 160, 34); return im


def p7():  # galaxy: two tapered arms + core
    im, d = new(); spiral(d, 0.8, 50, 230, 64, arms=2, taper=True); d.ellipse([196, 196, 316, 316], fill=255); return im


def p8():  # four thin tapered arms (whirlpool)
    im, d = new(); spiral(d, 0.7, 40, 230, 48, arms=4, taper=True); d.ellipse([221, 221, 291, 291], fill=255); return im


def p9():  # oval (portal-shaped) spiral
    im, d = new()
    tmp = Image.new("L", (512, 512), 0)
    spiral(ImageDraw.Draw(tmp), 2, 20, 220, 46)
    im.paste(tmp.resize((340, 512), Image.LANCZOS), (86, 0))
    return im


def p10():  # tight spiral, 3 turns
    im, d = new(); spiral(d, 3, 10, 215, 30); return im


PORTALS = [p1, p2, p3, p4, p5, p6, p7, p8, p9, p10]
