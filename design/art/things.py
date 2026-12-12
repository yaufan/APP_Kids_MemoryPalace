"""The 36 things to remember (docs/design.md 「六個宮殿」: everyday things and toys, two of each palace's
own), in the neutral soft look so they stand out in every palace's style. Each has a face: awake
(things/<id>.svg) and asleep (things/<id>_sleep.svg); the app does the rest of the silly poses
(dancing, shivering, a bath, peeking) by moving them. 48 x 48 units, centred.
"""
import math

import kit
from kit import (BLUE, BROWN, CORAL, GREY, GRN, LILAC, ORA, PINK, RED, SKY, TEAL, WOOD, YEL, circ, dk, ell, flat, line, lt,
                 piece, poly, rr, smooth)

S = 48


def P(sh, col, shade=1):
    return piece(sh, col, shade)


def banana():
    return P(smooth([(-20, -8), (-10, 8), (8, 10), (21, -4), (19, -8), (6, 2), (-8, 0), (-17, -12)]), YEL) + flat(circ(-18, -11, 2.4), "#7A5A2A") + flat(circ(20, -6, 2.2), "#7A5A2A"), (0, 2, .6)


def sock():
    sh = smooth([(-8, -19), (8, -19), (8, 2), (17, 8), (15, 17), (-2, 15), (-10, 7)])
    return P(sh, BLUE) + f'<g {kit.clip(sh)}>{flat(rr(-12, -15, 24, 4, 1, cute=False), "#FFFFFF", .85)}{flat(rr(-12, -8, 24, 4, 1, cute=False), "#FFFFFF", .85)}</g>' + P(rr(-9, -22, 18, 6, 3), lt(BLUE, .3), 0), (0, 3, .55)


def ball():
    sh = circ(0, 0, 17)
    return P(sh, RED) + f'<g {kit.clip(sh)}><path d="M-20,-4 Q0,6 20,-4 L20,4 Q0,14 -20,4Z" fill="#FFFFFF" opacity=".9"/></g>', (0, -6, .6)


def hat():
    return P(ell(0, 9, 22, 6), dk(ORA, .05)) + P(smooth([(-16, 8), (-14, -8), (0, -16), (14, -8), (16, 8)]), ORA) + flat(rr(-15, 1, 30, 5, 2, cute=False), lt(ORA, .45)), (0, -4, .55)


def toothbrush():
    return P(rr(-21, -3, 32, 8, 4), TEAL) + P(rr(8, -7, 14, 8, 2), "#EAF2F6", 0) + "".join(line(f"M{10 + i * 3},-7 v-6", "#FFFFFF", 2.2) for i in range(4)), (-8, 1, .45)


def duck():
    return P(smooth([(-18, 6), (-14, 16), (8, 17), (18, 8), (12, 0), (-6, 0)]), YEL) + P(circ(3, -8, 10), YEL) + P(ell(14, -6, 6, 3.4), ORA, 0), (3, -9, .42)


def cup():
    return line("M13,-8 q11,0 9,8 q-2,7 -9,6", dk(PINK, .15), 4) + P(rr(-14, -14, 28, 28, 7), PINK), (0, -2, .55)


def umbrella():
    return (line("M0,0 V16 q0,5 -5,5 q-4,0 -4,-4", dk(LILAC, .4), 2.6)
            + P(smooth([(-22, 2), (-18, -12), (0, -20), (18, -12), (22, 2), (14, -1), (7, 2), (0, -1), (-7, 2), (-14, -1)]), LILAC)), (0, -8, .5)


def key():
    return P(circ(-10, 0, 10), YEL) + flat(circ(-10, 0, 4), "#FFFDF8") + P(rr(-2, -3, 24, 6, 3), YEL) + P(rr(14, 2, 4, 6, 1, cute=False), YEL, 0) + P(rr(8, 2, 4, 5, 1, cute=False), YEL, 0), (-10, 0, .32)


def spoon():
    return P(ell(-10, 0, 10, 8), "#D8DCE6") + P(rr(-2, -2.5, 24, 5, 2.5), "#C4C9D6"), (-10, -1, .4)


def block():
    return P(rr(-15, -15, 30, 30, 6), GRN) + flat(rr(-7, -7, 14, 14, 3, cute=False), lt(GRN, .35), .7), (0, 0, .55)


def crayon():
    return P(poly([(14, -5), (22, 0), (14, 5)]), dk(RED, .05), 0) + P(rr(-20, -5, 36, 10, 3), RED) + flat(rr(-12, -5, 4, 10, 1, cute=False), "#FFFFFF", .6), (2, 0, .4)


def apple():
    return line("M0,-14 q1,-6 4,-8", BROWN, 2.4) + P(smooth([(0, -12), (12, -16), (18, -2), (10, 16), (0, 12), (-10, 16), (-18, -2), (-12, -16)]), RED) + P(ell(8, -18, 6, 3), GRN, 0), (0, 1, .55)


def book():
    return P(rr(-18, -14, 36, 28, 5), BLUE) + flat(rr(-14, -11, 3, 22, 1, cute=False), "#FFFFFF", .7) + flat(rr(-4, -8, 16, 5, 2, cute=False), "#FFFFFF", .7), (4, 3, .5)


def shoe():
    return P(smooth([(-18, -10), (-6, -12), (-2, -2), (14, 0), (20, 8), (18, 12), (-18, 12)]), CORAL) + flat(rr(-19, 8, 39, 5, 2, cute=False), "#FFFFFF", .85), (-4, 2, .5)


def teddy():
    c = "#C9935E"
    return P(circ(-11, -14, 6), c, 0) + P(circ(11, -14, 6), c, 0) + P(ell(0, 10, 13, 11), c) + P(circ(0, -5, 13), c) + P(ell(0, 0, 5, 4), lt(c, .4), 0), (0, -7, .5)


def glasses():
    return line("M-6,0 Q0,-5 6,0", dk(GREY, .3), 2.4) + P(circ(-12, 0, 9), lt(SKY, .3)) + P(circ(12, 0, 9), lt(SKY, .3)), (0, 8, .38)


def mitten():
    return P(smooth([(-12, 16), (-14, -4), (-8, -16), (6, -16), (10, -4), (16, -8), (18, 2), (10, 8), (10, 16)]), "#F06E8A") + flat(rr(-13, 12, 24, 6, 2, cute=False), "#FFFFFF", .85), (-2, -2, .5)


def bottle():
    return P(rr(-6, -21, 12, 6, 2, cute=False), dk(TEAL, .2), 0) + P(rr(-12, -16, 24, 36, 9), lt(TEAL, .1)), (0, 2, .5)


def cookie():
    o = P(circ(0, 0, 17), "#E2A75E")
    for x, y in ((-7, -8), (8, -5), (-2, 9), (9, 8)):
        o += flat(circ(x, y, 2.4), "#7A4A2A")
    return o, (0, 0, .5)


def car():
    return (P(rr(-20, -4, 40, 16, 7), RED) + P(rr(-12, -14, 22, 14, 6), lt(RED, .15)) + flat(rr(-8, -11, 7, 7, 2, cute=False), lt(SKY, .3)) + flat(rr(1, -11, 7, 7, 2, cute=False), lt(SKY, .3))
            + P(circ(-11, 13, 5), "#5A5560", 0) + P(circ(11, 13, 5), "#5A5560", 0)), (0, 4, .45)


def bell():
    return P(smooth([(-16, 10), (-12, -6), (0, -16), (12, -6), (16, 10)]), YEL) + P(rr(-17, 8, 34, 6, 3), dk(YEL, .1), 0) + P(circ(0, 16, 3.5), dk(YEL, .2), 0), (0, -2, .5)


def towel():
    return P(rr(-16, -18, 32, 36, 7), "#7FC7D6") + "".join(flat(rr(-16, y, 32, 3, 1, cute=False), "#FFFFFF", .7) for y in (8, 13)), (0, -4, .55)


def comb():
    return P(rr(-18, -10, 36, 9, 4), PINK) + "".join(line(f"M{x},-2 v10", dk(PINK, .1), 2.4) for x in range(-15, 17, 5)), (0, -6, .38)


def remote():
    o = P(rr(-8, -20, 16, 40, 6), "#6E7288")
    for y, c in ((-12, RED), (-2, "#FFFFFF"), (6, "#FFFFFF"), (14, "#FFFFFF")):
        o += flat(circ(0, y, 2.6), c, .9)
    return o, (0, -4, .35)


def milk():
    return P(poly([(-10, -12), (0, -21), (10, -12), (10, 20), (-10, 20)]), "#FFFFFF") + flat(rr(-10, 0, 20, 10, 2, cute=False), BLUE, .7), (0, -6, .42)


def straw_hat():
    return P(ell(0, 6, 22, 7), "#E2C47A") + P(smooth([(-12, 6), (0, -14), (12, 6)]), "#E9CF8A") + line("M-10,2 L10,2", dk("#E2C47A", .3), 1.6), (0, 0, .38)


def sweet_potato():
    return P(smooth([(-20, 2), (-12, -10), (6, -12), (20, -4), (16, 8), (-4, 12)]), "#C9607A") + line("M-20,2 l-4,2", BROWN, 2), (0, 0, .5)


def carrot():
    return P(smooth([(-6, -12), (6, -12), (2, 20), (0, 22), (-2, 20)]), ORA) + P(smooth([(-2, -12), (-8, -22), (0, -16), (8, -22), (2, -12)]), GRN, 0), (0, -2, .4)


def fish():
    return P(poly([(12, 0), (22, -9), (22, 9)]), "#9FB7CC", 0) + P(ell(-2, 0, 16, 10), "#B9CCDD"), (-4, -1, .45)


def crown():
    return P(poly([(-18, 12), (-20, -10), (-9, 0), (0, -14), (9, 0), (20, -10), (18, 12)]), YEL) + flat(circ(0, -14, 3), RED) + flat(circ(-20, -10, 2.6), BLUE) + flat(circ(20, -10, 2.6), BLUE), (0, 3, .5)


def wand():
    return line("M-14,16 L6,-4", "#C9A3E0", 4) + P(kit.Sh(_star(10, -10, 11), (-1, -21, 21, 1)), YEL), (10, -10, .38)


def _star(cx, cy, r):
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        rr_ = r if i % 2 == 0 else r * .5
        pts.append(f"{cx + rr_ * math.cos(a):.1f},{cy + rr_ * math.sin(a):.1f}")
    return "M" + " L".join(pts) + "Z"


def starfish():
    return P(kit.Sh(_star(0, 2, 21), (-21, -19, 21, 23)), "#F49A7A"), (0, 3, .5)


def pearl():
    return P(smooth([(-20, 8), (-16, -6), (0, -12), (16, -6), (20, 8), (0, 14)]), "#F5C0D4") + P(circ(0, 0, 9), "#FFFFFF"), (0, 0, .32)


def marble():
    sh = circ(0, 0, 15)
    return P(sh, lt(BLUE, .2)) + f'<g {kit.clip(sh)}><path d="M-16,4 Q-2,-12 16,-2" stroke="{YEL}" stroke-width="4" fill="none" opacity=".8"/></g>', (0, 1, .5)


def bubble_tea():
    return (line("M4,-22 L2,-12", RED, 3) + P(poly([(-12, -12), (12, -12), (9, 20), (-9, 20)]), "#E8C9A0")
            + "".join(flat(circ(x, y, 2.4), "#5A3A2A") for x, y in ((-5, 15), (0, 13), (5, 16), (-2, 17)))), (0, 0, .45)


THINGS = ["banana", "sock", "ball", "hat", "toothbrush", "duck", "cup", "umbrella", "key", "spoon", "block", "crayon",
          "apple", "book", "shoe", "teddy", "glasses", "mitten", "bottle", "cookie", "car", "bell", "towel", "comb",
          "remote", "milk", "straw_hat", "sweet_potato", "carrot", "fish", "crown", "wand", "starfish", "pearl",
          "marble", "bubble_tea"]


def build():
    kit.STYLE = "soft"
    n = 0
    for t in THINGS:
        for mood, suffix in (("smile", ""), ("sleep", "_sleep")):
            kit.start()
            body, (fx, fy, fs) = globals()[t]()
            if t == "duck":
                face = kit.sleep_eye(5, -10, 2.4) if mood == "sleep" else kit.eye(5, -10, 2.6)
                face += kit.cheeks(5, -5, 5, 2)
            else:
                face = kit.face(fx, fy, fs * 1.15, mood)
            kit.write(f"things/{t}{suffix}", S, S, kit.group(body + face, S / 2, S / 2))
            n += 1
    print(f"things: {n} files")
