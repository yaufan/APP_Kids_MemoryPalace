"""松果, the red-bellied squirrel who guides (docs/design.md 「畫面和玩法」), in the neutral soft look:
grey-brown fur, a rust-red belly, a big tail. 100 x 130 units, feet on the bottom.

    squirrel/smile, talk, happy, sleep, oops (「我也忘了」), curl (asleep in the tree hole)
"""
import kit
from kit import (DARK, MUZZLE, PINK, RUF, SQ, cheeks, ell, eye, flat, happy_eye, line, lt, piece, sleep_eye, smile,
                 smooth, circ, dk)

W, H = 100, 130


def P(sh, col, shade=1):
    return piece(sh, col, shade)


def squirrel(mood):
    o = []
    tail = smooth([(6, -8), (34, -14), (52, -44), (50, -86), (30, -112), (8, -108), (12, -92), (30, -84), (34, -54), (18, -26)])
    o.append(P(tail, SQ))
    o.append(P(smooth([(30, -110), (16, -104), (18, -94), (32, -92), (42, -102)]), lt(SQ, .35), 0))
    o.append(P(ell(-10, -3, 10, 4.5), dk(SQ, .1), 0) + P(ell(10, -3, 10, 4.5), dk(SQ, .1), 0))
    o.append(P(ell(0, -30, 22, 27), SQ))
    o.append(P(ell(0, -25, 13, 18), RUF, 0))
    o.append(P(ell(-12, -96, 6, 9), SQ, 0) + P(ell(12, -96, 6, 9), SQ, 0))
    o.append(flat(ell(-12, -94, 3, 5), PINK) + flat(ell(12, -94, 3, 5), PINK))
    o.append(P(circ(0, -72, 23), SQ))
    o.append(P(ell(0, -62, 12, 9), MUZZLE, 0))
    if mood == "sleep":
        o.append(sleep_eye(-8, -76, 3.4) + sleep_eye(8, -76, 3.4))
    elif mood == "happy":
        o.append(happy_eye(-8, -76, 3.6) + happy_eye(8, -76, 3.6))
    else:
        o.append(eye(-8, -75, 4.6) + eye(8, -75, 4.6))
    if mood == "oops":
        o.append(line("M-14,-86 l6,-3 M14,-86 l-6,-3", DARK, 1.6))
    o.append(flat(ell(0, -66, 3, 2.2), DARK))
    if mood in ("talk", "happy"):
        o.append(smile(0, -61, 3.6, True))
    elif mood == "oops":
        o.append(line("M-3,-60 q1.5,-1.6 3,0 q1.5,1.6 3,0", DARK, 1.2))
    elif mood != "sleep":
        o.append(smile(0, -61, 3.2))
    o.append(cheeks(0, -64, 14, 3.4))
    if mood == "happy":
        o.append(P(ell(-20, -48, 6, 8), SQ, 0) + P(ell(20, -48, 6, 8), SQ, 0))
    elif mood == "oops":
        o.append(P(ell(-10, -84, 6, 7), SQ, 0) + P(ell(12, -38, 6, 7), SQ, 0))
    else:
        o.append(P(ell(-12, -38, 6, 7), SQ, 0) + P(ell(12, -38, 6, 7), SQ, 0))
    return "".join(o)


def curled():
    """Asleep, curled up with the tail over it (in the tree hole at the rest)."""
    o = [P(ell(0, -22, 30, 22), SQ), P(ell(-6, -30, 18, 16), SQ, 0), P(ell(-14, -46, 5, 7), SQ, 0), P(ell(2, -46, 5, 7), SQ, 0)]
    o.append(P(ell(-6, -24, 10, 7), MUZZLE, 0) + sleep_eye(-13, -32, 3) + sleep_eye(1, -32, 3) + flat(ell(-6, -26, 2.4, 1.8), DARK) + cheeks(-6, -27, 12, 3))
    o.append(P(smooth([(16, -6), (36, -22), (30, -44), (10, -40), (18, -28)]), lt(SQ, .1)))
    return "".join(o)


def build():
    kit.STYLE = "soft"
    for mood in ("smile", "talk", "happy", "sleep", "oops"):
        kit.start()
        kit.write(f"squirrel/{mood}", W, H, kit.group(squirrel(mood), 44, 124))
    kit.start()
    kit.write("squirrel/curl", 80, 60, kit.group(curled(), 38, 56))
    print("squirrel: 6 files")
