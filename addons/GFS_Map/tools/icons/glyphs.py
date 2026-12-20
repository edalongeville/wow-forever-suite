# Candidate icons for the transport kinds: simple white shapes drawn on a 512x512 mask (255 = shape).
import math
from PIL import Image, ImageDraw

S = 512


def new():
    im = Image.new("L", (S, S), 0)
    return im, ImageDraw.Draw(im)


def poly_ring(d, cx, cy, r, w, n=64, fill=255):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fill)
    d.ellipse([cx - r + w, cy - r + w, cx + r - w, cy + r - w], fill=0)


# ---------------------------------------------------------------- boat
def boat1():
    im, d = new()
    d.polygon([(70, 340), (442, 340), (380, 430), (132, 430)], fill=255)
    d.rectangle([246, 70, 266, 340], fill=255)
    d.polygon([(276, 80), (276, 310), (420, 310)], fill=255)
    d.polygon([(236, 110), (236, 310), (110, 310)], fill=255)
    return im


def boat2():
    im, d = new()
    d.polygon([(256, 60), (256, 330), (420, 330)], fill=255)
    d.polygon([(70, 360), (442, 360), (390, 440), (122, 440)], fill=255)
    return im


def boat3():  # anchor
    im, d = new()
    poly_ring(d, 256, 110, 50, 26)
    d.rectangle([241, 150, 271, 430], fill=255)
    d.rectangle([160, 200, 352, 228], fill=255)
    d.arc([90, 200, 422, 450], 20, 160, fill=255, width=30)
    d.polygon([(90, 300), (60, 360), (130, 340)], fill=255)
    d.polygon([(422, 300), (452, 360), (382, 340)], fill=255)
    return im


def boat4():  # ship wheel
    im, d = new()
    poly_ring(d, 256, 256, 150, 34)
    d.ellipse([216, 216, 296, 296], fill=255)
    for i in range(8):
        a = i * math.pi / 4
        x1, y1 = 256 + 40 * math.cos(a), 256 + 40 * math.sin(a)
        x2, y2 = 256 + 210 * math.cos(a), 256 + 210 * math.sin(a)
        d.line([(x1, y1), (x2, y2)], fill=255, width=30)
        d.ellipse([x2 - 24, y2 - 24, x2 + 24, y2 + 24], fill=255)
    return im


def boat5():  # hull + mast + pennant
    im, d = new()
    d.polygon([(60, 320), (452, 320), (392, 420), (120, 420)], fill=255)
    d.rectangle([241, 80, 271, 320], fill=255)
    d.polygon([(271, 85), (400, 125), (271, 165)], fill=255)
    return im


def boat6():  # three-masted ship
    im, d = new()
    d.polygon([(40, 330), (472, 330), (410, 420), (100, 420)], fill=255)
    for x, top in ((150, 160), (256, 90), (362, 150)):
        d.rectangle([x - 10, top, x + 10, 330], fill=255)
        d.rectangle([x - 60, top + 40, x + 60, top + 110], fill=255)
    return im


def boat7():  # hull on a wave
    im, d = new()
    d.polygon([(100, 250), (412, 250), (360, 330), (152, 330)], fill=255)
    d.polygon([(256, 80), (256, 240), (370, 240)], fill=255)
    for i in range(4):
        x = 40 + i * 110
        d.arc([x, 360, x + 110, 450], 180, 360, fill=255, width=30)
    return im


def boat8():  # big single sail
    im, d = new()
    d.polygon([(150, 60), (150, 380), (400, 380)], fill=255)
    d.polygon([(100, 400), (420, 400), (380, 450), (140, 450)], fill=255)
    return im


def boat9():  # rowboat with oars
    im, d = new()
    d.polygon([(60, 260), (452, 260), (380, 350), (132, 350)], fill=255)
    d.line([(150, 200), (90, 430)], fill=255, width=26)
    d.line([(362, 200), (422, 430)], fill=255, width=26)
    return im


def boat10():  # ship seen from the front
    im, d = new()
    d.polygon([(256, 470), (150, 330), (362, 330)], fill=255)
    d.rectangle([241, 60, 271, 330], fill=255)
    d.rectangle([120, 110, 392, 220], fill=255)
    d.rectangle([150, 240, 362, 310], fill=255)
    return im


# ---------------------------------------------------------------- zeppelin
def zep1():
    im, d = new()
    d.ellipse([50, 110, 462, 300], fill=255)
    d.polygon([(40, 150), (10, 110), (10, 300), (40, 260)], fill=255)
    d.rectangle([180, 300, 200, 350], fill=255)
    d.rectangle([312, 300, 332, 350], fill=255)
    d.rounded_rectangle([150, 345, 362, 410], radius=20, fill=255)
    return im


def zep2():  # balloon + fins only
    im, d = new()
    d.ellipse([70, 150, 470, 360], fill=255)
    d.polygon([(90, 210), (20, 120), (20, 200)], fill=255)
    d.polygon([(90, 300), (20, 390), (20, 310)], fill=255)
    return im


def zep3():  # striped balloon
    im, d = new()
    d.ellipse([40, 120, 472, 330], fill=255)
    for x in (150, 256, 362):
        d.rectangle([x - 12, 110, x + 12, 340], fill=0)
    d.rounded_rectangle([170, 360, 342, 420], radius=16, fill=255)
    return im


def zep4():  # hot air balloon
    im, d = new()
    d.ellipse([110, 40, 402, 340], fill=255)
    d.polygon([(140, 260), (372, 260), (300, 380), (212, 380)], fill=255)
    d.rectangle([200, 380, 312, 460], fill=255)
    return im


def zep5():  # blimp + propeller
    im, d = new()
    d.ellipse([90, 130, 480, 320], fill=255)
    d.rectangle([40, 215, 100, 235], fill=255)
    d.ellipse([20, 150, 60, 300], fill=255)
    d.rounded_rectangle([200, 320, 360, 380], radius=16, fill=255)
    return im


def zep6():  # balloon + gondola hung by ropes
    im, d = new()
    d.ellipse([60, 70, 452, 270], fill=255)
    d.line([(150, 250), (190, 380)], fill=255, width=16)
    d.line([(362, 250), (322, 380)], fill=255, width=16)
    d.line([(256, 270), (256, 380)], fill=255, width=16)
    d.rounded_rectangle([160, 370, 352, 450], radius=20, fill=255)
    return im


def zep7():  # seen from the front
    im, d = new()
    d.ellipse([100, 60, 412, 372], fill=255)
    d.ellipse([170, 130, 342, 302], fill=0)
    d.ellipse([200, 160, 312, 272], fill=255)
    d.rounded_rectangle([196, 380, 316, 450], radius=16, fill=255)
    d.rectangle([246, 360, 266, 390], fill=255)
    return im


def zep8():  # balloon with a flag on top
    im, d = new()
    d.ellipse([50, 170, 462, 370], fill=255)
    d.rectangle([246, 70, 266, 180], fill=255)
    d.polygon([(266, 75), (370, 105), (266, 135)], fill=255)
    d.rounded_rectangle([170, 380, 342, 440], radius=16, fill=255)
    return im


def zep9():  # hollow balloon outline
    im, d = new()
    d.ellipse([50, 110, 462, 320], fill=255)
    d.ellipse([90, 145, 422, 285], fill=0)
    d.rounded_rectangle([170, 340, 342, 410], radius=18, fill=255)
    return im


def zep10():  # chunky goblin balloon
    im, d = new()
    d.rounded_rectangle([60, 100, 452, 320], radius=110, fill=255)
    d.polygon([(60, 150), (10, 100), (10, 320), (60, 270)], fill=255)
    d.rectangle([140, 320, 372, 360], fill=255)
    d.rounded_rectangle([110, 360, 402, 430], radius=10, fill=255)
    return im


# ---------------------------------------------------------------- skycutter
def sky1():
    im, d = new()
    d.polygon([(130, 330), (382, 330), (340, 400), (172, 400)], fill=255)
    d.polygon([(256, 300), (20, 150), (60, 230), (170, 320)], fill=255)
    d.polygon([(256, 300), (492, 150), (452, 230), (342, 320)], fill=255)
    d.ellipse([216, 250, 296, 330], fill=255)
    return im


def sky2():  # boat under a small balloon
    im, d = new()
    d.ellipse([120, 50, 392, 200], fill=255)
    d.line([(170, 190), (170, 300)], fill=255, width=16)
    d.line([(342, 190), (342, 300)], fill=255, width=16)
    d.polygon([(60, 300), (452, 300), (390, 400), (122, 400)], fill=255)
    return im


def sky3():  # bird
    im, d = new()
    d.polygon([(256, 300), (30, 140), (120, 300)], fill=255)
    d.polygon([(256, 300), (482, 140), (392, 300)], fill=255)
    d.ellipse([200, 260, 312, 380], fill=255)
    return im


def sky4():  # wing
    im, d = new()
    d.polygon([(60, 400), (180, 120), (450, 80), (300, 200), (420, 220), (260, 300), (360, 330)], fill=255)
    return im


def sky5():  # feather
    im, d = new()
    d.ellipse([170, 40, 342, 420], fill=255)
    d.line([(256, 60), (256, 480)], fill=0, width=18)
    d.line([(256, 420), (256, 480)], fill=255, width=18)
    return im


def sky6():  # sailboat with wings
    im, d = new()
    d.polygon([(130, 350), (382, 350), (340, 420), (172, 420)], fill=255)
    d.polygon([(256, 100), (256, 330), (360, 330)], fill=255)
    d.polygon([(150, 360), (20, 250), (60, 360)], fill=255)
    d.polygon([(362, 360), (492, 250), (452, 360)], fill=255)
    return im


def sky7():  # boat on a cloud
    im, d = new()
    d.polygon([(110, 200), (402, 200), (350, 270), (162, 270)], fill=255)
    d.polygon([(256, 60), (256, 190), (350, 190)], fill=255)
    for box in ([60, 330, 200, 450], [160, 300, 330, 450], [290, 330, 450, 450]):
        d.ellipse(box, fill=255)
    return im


def sky8():  # double chevron up
    im, d = new()
    d.polygon([(256, 80), (470, 260), (400, 260), (256, 150), (112, 260), (42, 260)], fill=255)
    d.polygon([(256, 240), (470, 420), (400, 420), (256, 310), (112, 420), (42, 420)], fill=255)
    return im


def sky9():  # hull with a propeller
    im, d = new()
    d.polygon([(60, 280), (452, 280), (390, 380), (122, 380)], fill=255)
    d.rectangle([246, 130, 266, 280], fill=255)
    d.ellipse([120, 100, 392, 150], fill=255)
    return im


def sky10():  # winged ellipse (airship with wings)
    im, d = new()
    d.ellipse([140, 200, 372, 320], fill=255)
    d.polygon([(180, 250), (20, 170), (40, 260), (180, 290)], fill=255)
    d.polygon([(332, 250), (492, 170), (472, 260), (332, 290)], fill=255)
    return im


# ---------------------------------------------------------------- tram
def tram1():
    im, d = new()
    d.rounded_rectangle([110, 90, 402, 400], radius=60, fill=255)
    d.rounded_rectangle([150, 135, 362, 250], radius=20, fill=0)
    d.ellipse([150, 300, 210, 360], fill=0)
    d.ellipse([302, 300, 362, 360], fill=0)
    d.polygon([(150, 400), (110, 460), (150, 460), (180, 400)], fill=255)
    d.polygon([(362, 400), (402, 460), (362, 460), (332, 400)], fill=255)
    return im


def tram2():  # wagon side
    im, d = new()
    d.rounded_rectangle([40, 140, 472, 340], radius=30, fill=255)
    for x in (80, 190, 300):
        d.rectangle([x, 180, x + 90, 250], fill=0)
    d.ellipse([90, 320, 170, 400], fill=255)
    d.ellipse([342, 320, 422, 400], fill=255)
    return im


def tram3():  # rails
    im, d = new()
    d.rectangle([140, 40, 176, 472], fill=255)
    d.rectangle([336, 40, 372, 472], fill=255)
    for y in range(70, 472, 90):
        d.rectangle([100, y, 412, y + 36], fill=255)
    return im


def tram4():  # wheel
    im, d = new()
    poly_ring(d, 256, 256, 190, 50)
    d.ellipse([206, 206, 306, 306], fill=255)
    for i in range(6):
        a = i * math.pi / 3
        d.line([(256, 256), (256 + 160 * math.cos(a), 256 + 160 * math.sin(a))], fill=255, width=30)
    return im


def tram5():  # front, one big window
    im, d = new()
    d.rounded_rectangle([120, 70, 392, 420], radius=90, fill=255)
    d.rounded_rectangle([165, 120, 347, 280], radius=40, fill=0)
    d.rectangle([150, 430, 362, 460], fill=255)
    return im


def tram6():  # locomotive side
    im, d = new()
    d.rectangle([60, 200, 330, 340], fill=255)
    d.rectangle([300, 120, 450, 340], fill=255)
    d.rectangle([330, 150, 420, 220], fill=0)
    d.rectangle([110, 120, 160, 200], fill=255)
    for x in (110, 230, 380):
        d.ellipse([x - 45, 320, x + 45, 410], fill=255)
    return im


def tram7():  # rails in perspective
    im, d = new()
    d.polygon([(220, 40), (240, 40), (130, 472), (80, 472)], fill=255)
    d.polygon([(272, 40), (292, 40), (432, 472), (382, 472)], fill=255)
    for i, y in enumerate((100, 200, 320, 440)):
        w = 70 + i * 50
        d.rectangle([256 - w, y, 256 + w, y + 14 + i * 8], fill=255)
    return im


def tram8():  # tram with pantograph
    im, d = new()
    d.rounded_rectangle([90, 180, 422, 400], radius=40, fill=255)
    d.rectangle([130, 220, 382, 290], fill=0)
    d.line([(256, 180), (200, 110), (300, 60)], fill=255, width=20)
    d.rectangle([180, 50, 400, 70], fill=255)
    d.ellipse([120, 390, 200, 460], fill=255)
    d.ellipse([312, 390, 392, 460], fill=255)
    return im


def tram9():  # tunnel arch with rails
    im, d = new()
    d.pieslice([60, 60, 452, 452], 180, 360, fill=255)
    d.rectangle([60, 256, 452, 452], fill=255)
    d.pieslice([140, 140, 372, 372], 180, 360, fill=0)
    d.rectangle([140, 256, 372, 452], fill=0)
    d.rectangle([180, 330, 200, 452], fill=255)
    d.rectangle([312, 330, 332, 452], fill=255)
    return im


def tram10():  # gear (gnomish)
    im, d = new()
    for i in range(8):
        a = i * math.pi / 4
        cx, cy = 256 + 175 * math.cos(a), 256 + 175 * math.sin(a)
        d.ellipse([cx - 45, cy - 45, cx + 45, cy + 45], fill=255)
    d.ellipse([86, 86, 426, 426], fill=255)
    d.ellipse([186, 186, 326, 326], fill=0)
    return im


# ---------------------------------------------------------------- portal
def portal1():
    im, d = new()
    d.ellipse([110, 50, 402, 462], fill=255)
    d.ellipse([165, 115, 347, 397], fill=0)
    d.ellipse([215, 185, 297, 327], fill=255)
    return im


def portal2():  # spiral
    im, d = new()
    pts = []
    for i in range(400):
        t = i / 400 * 4 * math.pi
        r = 20 + t * 15
        pts.append((256 + r * math.cos(t), 256 + r * math.sin(t)))
    d.line(pts, fill=255, width=34, joint="curve")
    return im


def portal3():  # arch doorway
    im, d = new()
    d.pieslice([110, 40, 402, 330], 180, 360, fill=255)
    d.rectangle([110, 185, 402, 470], fill=255)
    d.pieslice([165, 100, 347, 290], 180, 360, fill=0)
    d.rectangle([165, 195, 347, 470], fill=0)
    d.ellipse([205, 230, 307, 430], fill=255)
    return im


def portal4():  # double ring
    im, d = new()
    poly_ring(d, 256, 256, 200, 40)
    poly_ring(d, 256, 256, 120, 36)
    return im


def portal5():  # burst
    im, d = new()
    pts = []
    for i in range(16):
        a = i * math.pi / 8
        r = 220 if i % 2 == 0 else 100
        pts.append((256 + r * math.cos(a), 256 + r * math.sin(a)))
    d.polygon(pts, fill=255)
    return im


def portal6():  # rune diamond
    im, d = new()
    d.polygon([(256, 30), (482, 256), (256, 482), (30, 256)], fill=255)
    d.polygon([(256, 110), (402, 256), (256, 402), (110, 256)], fill=0)
    d.polygon([(256, 190), (322, 256), (256, 322), (190, 256)], fill=255)
    return im


def portal7():  # vertical oval ring, thick
    im, d = new()
    d.ellipse([140, 30, 372, 482], fill=255)
    d.ellipse([200, 100, 312, 412], fill=0)
    return im


def portal8():  # swirl of three arcs
    im, d = new()
    for i in range(3):
        start = i * 120
        d.arc([60, 60, 452, 452], start, start + 80, fill=255, width=50)
        d.arc([150, 150, 362, 362], start + 60, start + 140, fill=255, width=40)
    d.ellipse([226, 226, 286, 286], fill=255)
    return im


def portal9():  # ring with orbiting dots
    im, d = new()
    poly_ring(d, 256, 256, 150, 40)
    for i in range(6):
        a = i * math.pi / 3
        cx, cy = 256 + 210 * math.cos(a), 256 + 210 * math.sin(a)
        d.ellipse([cx - 30, cy - 30, cx + 30, cy + 30], fill=255)
    return im


def portal10():  # hexagon
    im, d = new()
    outer = [(256 + 220 * math.cos(i * math.pi / 3 + math.pi / 6), 256 + 220 * math.sin(i * math.pi / 3 + math.pi / 6))
             for i in range(6)]
    inner = [(256 + 140 * math.cos(i * math.pi / 3 + math.pi / 6), 256 + 140 * math.sin(i * math.pi / 3 + math.pi / 6))
             for i in range(6)]
    d.polygon(outer, fill=255)
    d.polygon(inner, fill=0)
    d.ellipse([206, 206, 306, 306], fill=255)
    return im


KINDS = {
    "boat": [boat1, boat2, boat3, boat4, boat5, boat6, boat7, boat8, boat9, boat10],
    "zeppelin": [zep1, zep2, zep3, zep4, zep5, zep6, zep7, zep8, zep9, zep10],
    "skycutter": [sky1, sky2, sky3, sky4, sky5, sky6, sky7, sky8, sky9, sky10],
    "tram": [tram1, tram2, tram3, tram4, tram5, tram6, tram7, tram8, tram9, tram10],
    "portal": [portal1, portal2, portal3, portal4, portal5, portal6, portal7, portal8, portal9, portal10],
}
