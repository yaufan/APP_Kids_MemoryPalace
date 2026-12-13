"""The furniture of the six palaces (docs/design.md 「六個宮殿」), each in its palace's style, and the
data the app places them with (app/lib/core/furniture_data.dart, written here: never edit it by hand).

Every piece of furniture is one hiding place with one position word (裡面, 上面, 下面, 旁邊, 後面,
前面, 中間). It is drawn in local units with its feet at (0, 0): x from -w/2 to w/2, y from -h to 0.
A room is 400 x 300 units; furniture stands on the floor line, one piece per slot (4 slots, 92 units
apart: docs/art.md). Up to three layers are written:

    <style>/f_<id>.svg        the back: drawn before the thing (a cabinet with its dark inside, a
                              container's dark opening, a table, a plant)
    <style>/f_<id>_front.svg  (some) drawn after the thing: a basket's front, a chest's front
    <style>/f_<id>_door.svg   (some) the door or lid, drawn last; the app swings it (side: about its
                              left edge; lid: about its bottom edge) closed, a crack (ajar) or open

The thing to remember is centred on the anchor; things 'under' and 'behind' are drawn before the back
(the legs and the leaves are in front of them).
"""
import math

import kit
from kit import (BLUE, BROWN, CORAL, CREAM, GREY, GRN, KRAFT, KRAFT_D, LILAC, ORA, PINK, RED, SKY, TEAL,
                 WHITE, WOOD, YEL, circ, dk, ell, flat, group, kface, line, lt, piece, poly, rr, smooth)

FLOOR = 268          # the floor line of a room (room units, 400 x 300)
SLOTS = (62, 154, 246, 338)
BAND = 88            # what one slot may take: furniture and its thing
PAD = 14             # room around each picture for what sticks out (leaves, shadows)
HIT_W, HIT_H = 60, 56  # the least a place is touched by (a 2½-year-old's finger: about 48 dp on a
                       # 360-wide phone); a low or thin piece is touched above or beside it too


class F:
    def __init__(self, fid, zh, word, w, h, draw, anchor, size=40, door=None, kind=None, cold=False, wet=False,
                 side=0, plain=False, unit="個", second=None):
        self.id, self.zh, self.word, self.w, self.h, self.draw = fid, zh, word, w, h, draw
        self.anchor, self.size, self.door, self.kind = anchor, size, door, kind
        self.cold, self.wet, self.side, self.plain, self.unit = cold, wet, side, plain, unit
        # 一樣家具兩個地方 (0.2, 中 and 大): (word, anchor, size, split): a second place with its own
        # word (a bed's 上面 and 下面, a table's 下面 and 上面); when both are used, the place 'on'
        # is touched above the split (local y) and the place 'under' below it.
        self.second = second


def P(sh, col, shade=1):
    return piece(sh, col, shade)


def knob(x, y, col):
    return flat(circ(x, y, 3.2), dk(col, .45)) + flat(circ(x - .8, y - .9, 1.1), "#FFFFFF", .7)


def cavity(x, y, w, h, col):
    """A dark inside (behind a door): deeper at the top."""
    s = rr(x, y, w, h, 6, cute=False)
    return f'<path d="{s.d}" fill="{kit.lg([(0, dk(col, .62)), (1, dk(col, .42))])}"/>'


def side_door(x, y, w, h, col, face=False):
    o = P(rr(x, y, w, h, 7, cute=False), lt(col, .06), 0) + knob(x + w - 8, y + h / 2, col)
    if face:
        o += kface(x + w / 2, y + h * .3, .7)
    return o


def legs(xs, y0, h, col, w=7):
    return "".join(P(rr(x - w / 2, y0, w, h, 3, cute=False), col, 0) for x in xs)


# ================================================================ 我的家 (box)
def shoe_cabinet():
    c = TEAL
    back = P(rr(-40, -104, 80, 104), c, 2) + kface(0, -92, .7) + cavity(-32, -80, 64, 62, c) + P(rr(-36, -14, 72, 10, 4, cute=False), dk(c, .08), 0)
    return dict(back=back, door=side_door(-32, -80, 64, 62, c))


def stool():
    c = YEL
    return dict(back=P(rr(-15, -38, 30, 12, 5, cute=False), c, 1) + legs((-10, 10), -28, 28, kit.KRAFT_D, 6) + kface(0, -32, .45))


def plant():
    o = []
    for a, l, c in ((-38, 66, GRN), (-12, 80, dk(GRN, .1)), (16, 74, GRN), (40, 60, dk(GRN, .14))):
        ex, ey = l * math.sin(math.radians(a)), -30 - l * math.cos(math.radians(a))
        o.append(P(smooth([(0, -30), (ex * .5 - 10, (ey - 30) / 2), (ex, ey), (ex * .5 + 10, (ey - 30) / 2)]), c, 0))
    o.append(P(poly([(-26, -36), (26, -36), (19, 0), (-19, 0)]), ORA, 2))
    o.append(P(rr(-29, -42, 58, 10, 3, cute=False), dk(ORA, .08), 0) + kface(0, -20, .65))
    return dict(back="".join(o))


def front_door():
    c = CORAL
    o = P(rr(-38, -176, 76, 176, 14, cute=False), lt(KRAFT, .3), 1) + P(rr(-31, -168, 62, 168, 12, cute=False), c, 0)
    o += flat(rr(-20, -150, 40, 30, 8, cute=False), lt(SKY, .3)) + knob(20, -86, c) + kface(0, -104, .75)
    o += P(rr(-40, -8, 80, 8, 3, cute=False), dk(KRAFT, .1), 0)
    return dict(back=o)


def sofa():
    c = CORAL
    o = P(rr(-40, -78, 80, 46, 16), c, 2) + P(rr(-36, -46, 72, 28, 10), lt(c, .12), 0)
    o += P(rr(-44, -58, 14, 48, 7), dk(c, .06), 1) + P(rr(30, -58, 14, 48, 7), dk(c, .06), 1)
    o += legs((-34, 34), -12, 12, KRAFT_D) + kface(10, -64, .6)
    return dict(back=o)


def tv_stand():
    c = BLUE
    o = P(rr(-30, -122, 60, 42, 8), "#6B7088", 1) + flat(rr(-24, -116, 48, 30, 5, cute=False), lt(SKY, .2)) + kface(0, -103, .5)
    o += P(rr(-6, -82, 12, 6, 2, cute=False), "#6B7088", 0)
    o += P(rr(-40, -76, 80, 76, 12), lt(c, .25), 2) + cavity(-32, -66, 64, 54, c)
    return dict(back=o, door=side_door(-32, -66, 64, 54, lt(c, .25)))


def lamp():
    o = P(ell(0, -4, 14, 4), dk(KRAFT, .1), 1) + P(rr(-2.5, -112, 5, 108, 2.5, cute=False), KRAFT_D, 0)
    o += P(smooth([(-22, -104), (22, -104), (15, -140), (-15, -140)]), YEL, 1) + kface(0, -120, .55)
    return dict(back=o)


def bookcase():
    c = WOOD
    o = P(rr(-38, -150, 76, 150, 10), c, 2) + kface(0, -138, .6)
    for y in (-124, -84, -44):
        o += cavity(-30, y, 60, 34, c)
    for i, (x, col, hh) in enumerate(((-26, RED, 26), (-19, BLUE, 30), (-12, GRN, 24), (14, YEL, 28), (21, LILAC, 30))):
        o += P(rr(x - 3, -124 + 34 - hh, 6, hh, 2, cute=False), col, 0)
    for i, (x, col, hh) in enumerate(((-24, ORA, 26), (16, TEAL, 28), (23, PINK, 24))):
        o += P(rr(x - 3, -44 + 34 - hh, 6, hh, 2, cute=False), col, 0)
    return dict(back=o)


def fridge():
    c = "#9FD4DE"
    o = P(rr(-34, -184, 68, 184, 14), c, 2) + cavity(-27, -120, 54, 108, c) + kface(0, -160, .7)
    o += line("M-27,-84 H27 M-27,-50 H27", "#E8F4F6", 2.4)
    o += P(rr(18, -170, 5, 22, 2.5, cute=False), dk(c, .25), 0)
    return dict(back=o, door=side_door(-27, -120, 54, 108, c))


def rice_cooker():
    c = "#7DBE95"
    o = P(rr(-34, -40, 68, 40, 10), KRAFT_D, 1)
    o += P(rr(-26, -90, 52, 48, 14), c, 2) + kface(0, -60, .55)
    o += P(rr(-34, -80, 9, 7, 3, cute=False), dk(c, .2), 0) + P(rr(25, -80, 9, 7, 3, cute=False), dk(c, .2), 0)
    back = flat(ell(0, -90, 22, 6), dk(c, .55))
    front = o
    lid = P(ell(0, -92, 27, 9), lt(c, .15), 0) + P(rr(-6, -106, 12, 10, 4, cute=False), dk(c, .25), 0)
    return dict(back=back + front, front=front, door=lid)


def dining_table():
    o = P(rr(-42, -78, 84, 12, 5, cute=False), lt(KRAFT, .25), 2) + legs((-34, 34), -68, 68, KRAFT_D, 8)
    o += kface(0, -72, .4)
    return dict(back=o)


def cupboard():
    c = "#E9B872"
    o = P(rr(-36, -150, 72, 150, 12), c, 2) + kface(0, -136, .6)
    o += cavity(-28, -120, 56, 48, c) + cavity(-28, -64, 56, 52, c)
    return dict(back=o, door=side_door(-28, -64, 56, 52, c))


def bed():
    o = P(rr(-44, -96, 14, 96, 6, cute=False), LILAC, 1)
    o += P(rr(-40, -54, 84, 34, 10), WHITE, 2) + P(rr(-10, -60, 56, 28, 10), lt(BLUE, .3), 0) + kface(18, -46, .5, "sleep")
    o += P(rr(-38, -68, 28, 18, 8), "#FFFFFF", 0) + legs((-36, 38), -20, 20, KRAFT_D, 7)
    return dict(back=o)


def wardrobe():
    c = GRN
    o = P(rr(-38, -186, 76, 186, 14), c, 2) + kface(0, -172, .65) + cavity(-30, -156, 60, 142, c)
    o += line("M-26,-136 H26", "#D9C7A8", 2.4)
    return dict(back=o, door=side_door(-30, -156, 60, 142, c) + line("M0,-152 V-18", dk(c, .3), 1.4, .6))


def toy_box():
    c = YEL
    back = flat(ell(0, -54, 34, 7), dk(c, .55))
    front = P(rr(-38, -56, 76, 56, 14), c, 2) + kface(0, -30, .6) + flat(circ(-24, -12, 4), RED, .8) + flat(circ(24, -12, 4), BLUE, .8)
    lid = P(rr(-40, -66, 80, 14, 6, cute=False), ORA, 0)
    return dict(back=back + front, front=front, door=lid)


def desk():
    c = lt(KRAFT, .15)
    o = P(rr(-42, -80, 84, 12, 5, cute=False), c, 2) + legs((-36,), -70, 70, KRAFT_D, 8)
    o += P(rr(14, -70, 26, 52, 8), c, 1) + knob(27, -44, c) + legs((36,), -20, 20, KRAFT_D, 8)
    o += P(rr(-24, -104, 22, 24, 6), PINK, 0) + kface(-13, -94, .3)
    return dict(back=o)


def bathtub():
    c = "#B8DDF0"
    back = flat(ell(0, -58, 38, 8), lt(c, .4)) + flat(ell(0, -58, 32, 5), "#DDF1FA")
    front = P(rr(-42, -60, 84, 52, 22), c, 2) + kface(0, -36, .6) + legs((-30, 30), -10, 10, KRAFT_D, 8)
    return dict(back=back + front, front=front)


def washer():
    c = "#E4E8EE"
    o = P(rr(-36, -96, 72, 96, 14), c, 2) + flat(rr(-28, -88, 30, 8, 3, cute=False), lt(BLUE, .3))
    o += flat(circ(0, -42, 26), dk(c, .2)) + cavity(-18, -60, 36, 36, BLUE) + kface(20, -84, .35)
    door = P(circ(0, -42, 20), lt(SKY, .45), 0) + flat(circ(-6, -48, 6), "#FFFFFF", .5)
    return dict(back=o, door=door)


def sink():
    c = "#F0E6F2"
    o = P(rr(-36, -96, 72, 20, 10), c, 2) + flat(ell(0, -92, 24, 5), lt(SKY, .4)) + P(rr(-4, -112, 8, 16, 3, cute=False), GREY, 0)
    o += P(rr(-10, -78, 20, 64, 6, cute=False), dk(c, .05), 1) + P(ell(0, -8, 22, 6), dk(c, .08), 0) + kface(0, -86, .35)
    return dict(back=o)


def laundry_basket():
    c = "#D9B98A"
    back = flat(ell(0, -58, 30, 7), dk(c, .5))
    front = P(rr(-34, -60, 68, 60, 18), c, 2)
    front += "".join(line(f"M{x},-56 V-4", dk(c, .15), 1.6, .5) for x in (-22, -11, 0, 11, 22)) + kface(0, -34, .55)
    return dict(back=back + front, front=front)


def altar():
    c = "#C95A4A"
    o = P(rr(-42, -118, 84, 14, 5, cute=False), c, 2) + P(rr(-40, -104, 80, 70, 10), dk(c, .05), 1)
    o += P(rr(-12, -150, 24, 32, 6), "#F2C46A", 0) + flat(circ(-26, -126, 6), "#F2A64A") + flat(circ(26, -126, 6), "#F2A64A")
    o += legs((-34, 34), -34, 34, KRAFT_D, 8) + kface(0, -76, .5)
    return dict(back=o)


# ================================================================ 阿嬤家 (box: 三合院)
def bamboo_chair():
    c = "#D8C27A"
    o = P(rr(-26, -96, 52, 40, 10), c, 1) + "".join(line(f"M{x},-92 V-60", dk(c, .2), 1.4, .5) for x in (-16, -6, 4, 14))
    o += P(rr(-30, -54, 60, 12, 5, cute=False), lt(c, .1), 2) + legs((-24, 24), -44, 44, dk(c, .18), 6) + kface(0, -78, .45)
    return dict(back=o)


def water_jar():
    c = "#9C6B4A"
    back = flat(ell(0, -76, 26, 6), dk(c, .55))
    front = P(smooth([(-26, -76), (-36, -48), (-30, -10), (0, 0), (30, -10), (36, -48), (26, -76)]), c, 2) + kface(0, -42, .6)
    lid = P(ell(0, -80, 32, 7), lt(KRAFT, .1), 0)
    return dict(back=back + front, front=front, door=lid)


def coop():
    c = "#E0A35E"
    o = P(poly([(-42, -96), (0, -128), (42, -96)]), RED, 1) + P(rr(-38, -98, 76, 98, 10), c, 2)
    o += cavity(-26, -74, 52, 50, c) + kface(0, -88, .4)
    door = P(rr(-26, -74, 52, 50, 6, cute=False), lt(c, .08), 0) + "".join(line(f"M{x},-70 V-28", dk(c, .2), 1.3, .5) for x in (-14, 0, 14)) + knob(18, -49, c)
    return dict(back=o, door=door)


def bicycle():
    c = BLUE
    o = P(circ(-20, -16, 14), "#8A8F9E", 1) + flat(circ(-20, -16, 8), "#F6ECDA") + P(circ(18, -16, 14), "#8A8F9E", 1) + flat(circ(18, -16, 8), "#F6ECDA")
    o += line("M-20,-16 L-4,-44 L14,-44 L18,-16 M-4,-44 L-8,-54 M14,-44 L16,-58", dk(c, .15), 4.5)
    o += P(rr(-15, -60, 16, 6, 3, cute=False), dk(KRAFT, .3), 0) + P(rr(10, -62, 14, 6, 3, cute=False), GREY, 0) + kface(0, -36, .3)
    return dict(back=o)


def eight_table():
    c = "#B86F48"
    o = P(rr(-42, -82, 84, 14, 5, cute=False), c, 2) + P(rr(-40, -70, 80, 10, 4, cute=False), dk(c, .1), 0)
    o += legs((-34, 34), -62, 62, dk(c, .2), 9) + kface(0, -75, .4)
    return dict(back=o)


def rattan_chair():
    c = "#D9B275"
    o = P(smooth([(-24, -58), (-28, -100), (0, -116), (28, -100), (24, -58)]), c, 1)
    o += "".join(line(f"M-20,{y} Q0,{y - 6} 20,{y}", dk(c, .2), 1.3, .5) for y in (-100, -88, -76, -64))
    o += P(rr(-30, -60, 60, 14, 6, cute=False), lt(c, .1), 2) + legs((-22, 22), -46, 46, dk(c, .2), 6) + kface(0, -96, .45)
    return dict(back=o)


def old_cabinet():
    c = "#A8673F"
    o = P(rr(-38, -150, 76, 150, 12), c, 2) + kface(0, -136, .55) + cavity(-30, -118, 60, 86, c)
    o += legs((-30, 30), -24, 24, dk(c, .2), 8)
    door = side_door(-30, -118, 60, 86, c) + flat(circ(-15, -75, 7), "#E8C060", .9)
    return dict(back=o, door=door)


def stove():
    c = "#E0B48E"
    o = P(rr(-42, -84, 84, 84, 14), c, 2) + flat(rr(-16, -42, 32, 26, 8, cute=False), dk(c, .4))
    o += flat(ell(0, -22, 10, 5), ORA, .9) + kface(-22, -56, .4) + P(rr(14, -150, 14, 66, 5, cute=False), dk(c, .15), 1)
    back = o + flat(ell(-6, -86, 26, 6), dk(GREY, .5))
    front = o + P(smooth([(-32, -86), (-28, -70), (16, -70), (20, -86)]), "#5A5560", 0)
    lid = P(dome(-34, -102, 56, 16), "#9C8F7E", 0) + P(rr(-10, -108, 8, 7, 3, cute=False), WOOD, 0)
    return dict(back=back + front, front=front, door=lid)


def dome(x, y, w, h):
    return kit.dome(x, y, w, h)


def basket():
    c = "#D7B27A"
    back = flat(ell(0, -42, 30, 7), dk(c, .5))
    front = P(smooth([(-32, -44), (-26, -6), (0, 0), (26, -6), (32, -44)]), c, 2)
    front += "".join(line(f"M-28,{y} Q0,{y + 5} 28,{y}", dk(c, .18), 1.4, .55) for y in (-34, -22, -10)) + kface(0, -26, .5)
    handle = line("M-28,-44 Q0,-92 28,-44", dk(c, .12), 5)
    return dict(back=handle + back + front, front=front)


def cabbage():
    o = P(blob(0, -30, 36, 30, 7, .1, 3), "#9FCF7A", 2) + P(blob(0, -32, 24, 22, 6, .1, 4), "#C6E79A", 0)
    o += line("M0,-52 V-14 M0,-34 L-14,-44 M0,-28 L14,-40", lt(GRN, .2), 1.8, .7) + kface(0, -26, .5)
    o += P(blob(0, -62, 20, 12, 5, .12, 8), "#8CC46A", 0)
    return dict(back=o)


def blob(cx, cy, rx, ry, b, a, s):
    return kit.blob(cx, cy, rx, ry, b, a, s)


def scarecrow():
    o = P(rr(-3, -120, 6, 120, 3, cute=False), KRAFT_D, 0) + P(rr(-36, -96, 72, 8, 4, cute=False), KRAFT_D, 0)
    o += P(rr(-24, -100, 48, 54, 14), "#E6A24A", 1) + P(circ(0, -118, 18), "#F3DFA8", 1) + face(0, -118, .7)
    o += P(smooth([(-30, -128), (0, -150), (30, -128), (20, -124), (-20, -124)]), "#D9B85A", 0)
    return dict(back=o)


def face(cx, cy, s, mood="smile"):
    return kit.face(cx, cy, s, mood)


def wheelbarrow():
    c = "#7FB0D6"
    back = flat(ell(4, -56, 34, 6), dk(c, .55))
    front = P(poly([(-36, -58), (42, -58), (28, -24), (-22, -24)]), c, 2) + kface(4, -42, .45)
    front += P(circ(20, -14, 12), "#6E7280", 1) + flat(circ(20, -14, 5), "#F6ECDA") + line("M-22,-26 L-34,0", KRAFT_D, 4)
    return dict(back=back + front, front=front)


def well():
    c = "#C9B49A"
    back = flat(ell(0, -60, 30, 7), dk(c, .6)) + P(rr(-36, -112, 6, 52, 3, cute=False), KRAFT_D, 0) + P(rr(30, -112, 6, 52, 3, cute=False), KRAFT_D, 0)
    back += P(poly([(-42, -110), (0, -130), (42, -110)]), RED, 0)
    front = P(rr(-36, -62, 72, 62, 14), c, 2) + "".join(line(f"M-34,{y} H34", dk(c, .15), 1.4, .5) for y in (-44, -26)) + kface(0, -34, .5)
    return dict(back=back + front, front=front)


# ================================================================ 動物園 (balloon)
def ticket_booth():
    c = PINK
    o = P(dome(-42, -170, 84, 34), RED, 1) + P(rr(-36, -140, 72, 140, 14), c, 2) + cavity(-26, -116, 52, 50, c) + kface(0, -42, .6)
    door = P(rr(-26, -116, 52, 50, 8, cute=False), lt(SKY, .35), 0) + line("M0,-114 V-68", "#FFFFFF", 2, .7)
    return dict(back=o, door=door)


def bench():
    c = "#F0A35E"
    o = P(rr(-40, -86, 80, 22, 10), c, 1) + P(rr(-42, -56, 84, 14, 7), lt(c, .1), 2) + legs((-32, 32), -44, 44, dk(c, .25), 8) + kface(0, -75, .45)
    return dict(back=o)


def balloon_cart():
    c = TEAL
    o = line("M-16,-70 L-22,-128 M0,-70 L2,-136 M16,-70 L22,-124", GREY, 1.2)
    o += P(ell(-22, -138, 11, 13), RED, 0) + P(ell(2, -146, 11, 13), YEL, 0) + P(ell(22, -134, 11, 13), LILAC, 0)
    o += P(rr(-36, -72, 72, 52, 14), c, 2) + P(circ(-22, -16, 11), "#7A7F8E", 1) + P(circ(22, -16, 11), "#7A7F8E", 1) + kface(0, -50, .55)
    return dict(back=o)


def flower_bed():
    o = P(rr(-40, -34, 80, 34, 12), "#B98A5E", 2)
    for i, (x, y, col) in enumerate(((-26, -58, RED), (-8, -70, YEL), (10, -60, PINK), (28, -66, LILAC))):
        o += line(f"M{x},{y + 6} V-30", GRN, 3) + P(circ(x, y, 10), col, 0) + flat(circ(x, y, 4), YEL)
    return dict(back=o + kface(0, -18, .45))


def bear():
    c = "#4A4250"
    o = P(circ(-20, -98, 9), c, 0) + P(circ(20, -98, 9), c, 0) + P(ell(0, -44, 30, 40), c, 2) + P(circ(0, -88, 22), c, 1)
    o += P(poly([(-14, -64), (14, -64), (0, -54)]), "#F6EEDF", 0) + P(ell(0, -80, 10, 7), "#C9A98A", 0)
    o += kit.eye(-8, -92, 3.4) + kit.eye(8, -92, 3.4) + flat(ell(0, -84, 3, 2), kit.DARK) + kit.cheeks(0, -84, 13, 3)
    return dict(back=o)


def rock():
    c = "#A9A3B3"
    return dict(back=P(blob(0, -34, 38, 34, 6, .08, 11), c, 2) + kface(0, -32, .55))


def tree_hole():
    c = "#B08560"
    o = P(blob(0, -150, 42, 32, 7, .12, 5), GRN, 1) + P(rr(-24, -130, 48, 130, 18), c, 2)
    o += flat(ell(0, -74, 15, 22), dk(c, .55)) + kface(0, -104, .45)
    front = P(smooth([(-18, -64), (0, -50), (18, -64), (22, -48), (-22, -48)]), c, 0)
    return dict(back=o, front=front)


def honey_pot():
    c = "#F5B942"
    back = flat(ell(0, -58, 22, 5), dk(c, .55))
    front = P(smooth([(-22, -58), (-34, -30), (-24, -2), (24, -2), (34, -30), (22, -58)]), c, 2) + kface(0, -30, .55)
    lid = P(rr(-26, -68, 52, 12, 6), ORA, 0)
    return dict(back=back + front, front=front, door=lid)


def giraffe():
    c = "#F2C15A"
    o = P(rr(-30, -86, 52, 40, 18), c, 2) + legs((-22, -8, 6, 16), -50, 50, c, 7) + P(rr(4, -176, 14, 96, 7), c, 1)
    o += P(ell(16, -180, 16, 12), c, 1) + kit.eye(18, -184, 3) + kit.cheeks(16, -176, 8, 2.4)
    for x, y in ((-18, -72), (-2, -64), (10, -76), (10, -130), (12, -104)):
        o += flat(circ(x, y, 4.5), "#D18A3E", .8)
    return dict(back=o)


def tree():
    c = "#A97E58"
    o = P(blob(0, -146, 44, 34, 7, .1, 7), GRN, 1) + P(blob(-14, -130, 24, 18, 5, .1, 8), lt(GRN, .15), 0)
    o += P(rr(-30, -112, 9, 112, 4, cute=False), c, 1) + P(rr(21, -112, 9, 112, 4, cute=False), c, 1) + P(rr(-30, -116, 60, 14, 6, cute=False), c, 1)
    o += kface(0, -146, .5)
    return dict(back=o)


def feeder():
    c = "#E8A05E"
    o = P(rr(-4, -110, 8, 110, 4, cute=False), dk(c, .2), 1) + P(rr(-36, -118, 72, 16, 8), c, 2)
    o += P(rr(-30, -124, 60, 8, 4, cute=False), lt(GRN, .2), 0) + kface(0, -110, .35)
    return dict(back=o)


def hay():
    c = "#E7CB72"
    back = P(blob(0, -52, 34, 24, 7, .14, 21), lt(c, .1), 1)
    front = P(rr(-38, -52, 76, 52, 16), c, 2) + "".join(line(f"M-34,{y} Q0,{y - 4} 34,{y}", dk(c, .15), 1.4, .5) for y in (-38, -24)) + kface(0, -22, .45)
    return dict(back=back + front, front=front)


def penguin():
    c = "#4E5A78"
    o = P(ell(0, -46, 26, 42), c, 2) + P(ell(0, -38, 18, 30), "#FFFFFF", 0) + P(poly([(-6, -60), (6, -60), (0, -52)]), ORA, 0)
    o += kit.eye(-7, -68, 3) + kit.eye(7, -68, 3) + kit.cheeks(0, -60, 12, 2.6) + P(ell(-12, -2, 9, 4), ORA, 0) + P(ell(12, -2, 9, 4), ORA, 0)
    return dict(back=o)


def ice():
    c = "#BDE6F4"
    return dict(back=P(rr(-38, -52, 76, 52, 14), c, 2) + P(rr(-24, -70, 48, 22, 8), lt(c, .2), 1) + kface(0, -30, .55))


def pool():
    c = "#7EC3E8"
    back = P(ell(0, -18, 42, 16), "#D6EEF8", 2) + flat(ell(0, -20, 34, 10), c)
    front = P(smooth([(-42, -20), (-30, -2), (30, -2), (42, -20), (34, -10), (-34, -10)]), lt(c, .3), 0)
    return dict(back=back + front + kface(24, -26, .35), front=front)


def igloo():
    c = "#EAF6FB"
    o = P(dome(-42, -96, 84, 96), c, 2) + "".join(line(f"M-38,{y} Q0,{y - 8} 38,{y}", lt(SKY, .3), 1.3, .7) for y in (-60, -32))
    o += cavity(-18, -46, 36, 46, SKY) + kface(0, -74, .5)
    door = P(rr(-18, -46, 36, 46, 14), lt(SKY, .45), 0)
    return dict(back=o, door=door)


# ================================================================ 夜市 (balloon)
def lantern_arch():
    o = P(rr(-40, -150, 10, 150, 5, cute=False), RED, 1) + P(rr(30, -150, 10, 150, 5, cute=False), RED, 1) + P(rr(-44, -162, 88, 22, 10), RED, 2)
    o += line("M-30,-138 Q0,-120 30,-138", "#FFE08A", 1.5)
    for x in (-18, 0, 18):
        o += P(ell(x, -124, 7, 9), ORA, 0)
    return dict(back=o + kface(0, -151, .35))


def claw_machine():
    c = PINK
    o = P(rr(-36, -170, 72, 170, 14), c, 2) + cavity(-28, -150, 56, 76, LILAC) + P(rr(-28, -62, 56, 30, 8), dk(c, .08), 0) + kface(0, -46, .45)
    o += line("M0,-150 V-130", GREY, 2)
    door = P(rr(-28, -150, 56, 76, 8, cute=False), lt(SKY, .5), 0) + line("M-20,-142 L-6,-112", "#FFFFFF", 3, .55)
    return dict(back=o, door=door)


def scooter():
    c = "#7CC2E8"
    o = P(circ(-24, -14, 13), "#6E7280", 1) + P(circ(26, -14, 13), "#6E7280", 1) + P(rr(-38, -50, 76, 30, 14), c, 2)
    o += P(rr(-30, -60, 40, 12, 6), "#5E5A66", 0) + P(rr(22, -84, 8, 40, 4, cute=False), dk(c, .2), 0) + P(rr(16, -90, 22, 7, 3, cute=False), "#5E5A66", 0) + kface(-6, -36, .45)
    return dict(back=o)


def sign():
    c = YEL
    return dict(back=P(rr(-4, -60, 8, 60, 4, cute=False), "#B07A4A", 0) + P(rr(-38, -120, 76, 64, 18), c, 2) + flat(rr(-26, -108, 52, 18, 8), RED, .7) + kface(0, -76, .55))


def eggcake_stall():
    c = "#F4B26A"
    o = P(rr(-40, -78, 80, 78, 14), c, 2) + kface(0, -30, .55) + flat(ell(0, -78, 28, 6), dk(GREY, .5))
    front = P(rr(-40, -78, 80, 78, 14), c, 2) + kface(0, -30, .55)
    lid = P(rr(-32, -92, 64, 12, 6), "#8E8A96", 0) + P(rr(-4, -102, 8, 10, 3, cute=False), dk(GREY, .3), 0)
    return dict(back=o, front=front, door=lid)


def steamer():
    c = "#E3C08A"
    back = flat(ell(0, -48, 30, 6), dk(c, .5))
    front = P(rr(-34, -50, 68, 50, 14), c, 2) + line("M-32,-26 H32", dk(c, .2), 2) + kface(0, -36, .45)
    lid = P(dome(-34, -72, 68, 22), lt(c, .1), 0) + P(rr(-6, -78, 12, 8, 4, cute=False), dk(c, .2), 0)
    return dict(back=back + front, front=front, door=lid)


def plastic_stool():
    c = RED
    return dict(back=P(rr(-24, -52, 48, 14, 7), c, 2) + P(poly([(-20, -40), (20, -40), (24, 0), (12, 0), (8, -28), (-8, -28), (-12, 0), (-24, 0)]), dk(c, .05), 1) + kface(0, -45, .35))


def small_table():
    c = "#F2D06A"
    return dict(back=P(rr(-40, -66, 80, 14, 7), c, 2) + legs((-32, 32), -56, 56, dk(c, .3), 7) + kface(0, -59, .35))


def fish_pool():
    c = "#7CC4F0"
    back = P(rr(-42, -46, 84, 46, 16), "#F6B2C6", 2) + flat(ell(0, -44, 36, 7), c)
    front = P(rr(-42, -34, 84, 34, 14), "#F6B2C6", 0) + kface(0, -18, .45)
    for x, col in ((-24, ORA), (20, RED)):
        back += P(ell(x, -46, 7, 3.5), col, 0)
    return dict(back=back + front, front=front)


def ring_toss():
    c = "#9ED38A"
    o = P(rr(-40, -40, 80, 40, 14), c, 2) + kface(0, -18, .45)
    for x, col in ((-28, BLUE), (28, ORA)):
        o += P(rr(x - 6, -86, 12, 46, 6), col, 1)
    o += P(rr(-12, -66, 24, 26, 10), lt(YEL, .2), 0)
    return dict(back=o)


def pinball():
    c = LILAC
    o = P(rr(-14, -140, 28, 140, 12), c, 2) + flat(rr(-9, -128, 18, 70, 7), "#FBEFFF")
    for x, y in ((-4, -116), (4, -98), (-3, -80)):
        o += flat(circ(x, y, 3), PINK)
    return dict(back=o + kface(0, -40, .4))


def prize_shelf():
    c = "#F09AB4"
    o = P(rr(-40, -96, 80, 14, 7), c, 2) + legs((-32, 32), -86, 86, dk(c, .25), 7) + P(rr(-36, -44, 72, 10, 5, cute=False), c, 0)
    o += P(circ(-20, -58, 10), YEL, 0) + P(circ(20, -58, 10), SKY, 0) + kface(0, -89, .35)
    return dict(back=o)


def tea_stand():
    c = "#8FD0C4"
    o = P(dome(-42, -164, 84, 30), "#F2A0A0", 1) + P(rr(-4, -136, 8, 40, 4, cute=False), GREY, 0) + P(rr(-40, -96, 80, 96, 16), c, 2)
    o += P(rr(-26, -138, 18, 26, 6), "#F7E1C3", 0) + flat(circ(-17, -116, 3), dk(KRAFT, .4)) + kface(0, -56, .6)
    return dict(back=o)


def ice_box():
    c = "#7FC3EA"
    back = flat(ell(0, -54, 30, 6), dk(c, .5))
    front = P(rr(-36, -56, 72, 56, 16), c, 2) + flat(rr(-28, -46, 56, 10, 5), "#FFFFFF", .5) + kface(0, -24, .5)
    lid = P(rr(-38, -66, 76, 14, 7), "#F4F4F8", 0)
    return dict(back=back + front, front=front, door=lid)


def straw_cup():
    c = "#F5D282"
    o = P(rr(-12, -62, 24, 62, 10), c, 2) + kface(0, -26, .35)
    for x, col in ((-6, RED), (0, BLUE), (6, GRN)):
        o = line(f"M{x},-58 L{x * 2},-96", col, 3) + o
    return dict(back=o)


def parasol():
    c = "#F28B8B"
    o = P(rr(-3, -150, 6, 150, 3, cute=False), GREY, 0) + P(dome(-44, -170, 88, 40), c, 1) + P(rr(-14, -132, 28, 6, 3, cute=False), dk(c, .2), 0)
    o += P(rr(-38, -10, 76, 10, 5, cute=False), GREY, 0) + kface(0, -152, .45)
    return dict(back=o)


# ================================================================ 城堡 (stitch)
def castle_gate():
    c = "#B7A6CF"
    o = P(rr(-42, -170, 84, 170, 12), c, 2)
    for x in (-36, -12, 12, 36):
        o += P(rr(x - 6, -182, 12, 16, 4, cute=False), c, 0)
    o += cavity(-26, -92, 52, 92, "#5A4E6E") + kface(0, -128, .55)
    door = P(rr(-26, -92, 52, 92, 20), WOOD, 0) + "".join(line(f"M{x},-84 V-4", dk(WOOD, .25), 1.4, .6) for x in (-12, 0, 12)) + knob(16, -46, WOOD)
    return dict(back=o, door=door)


def flag():
    o = P(rr(-3, -170, 6, 170, 3, cute=False), "#C9B48A", 0) + P(smooth([(3, -166), (42, -156), (30, -142), (42, -128), (3, -124)]), RED, 1)
    o += P(rr(-40, -60, 80, 12, 6), "#9C8AB8", 1) + legs((-32, 32), -50, 50, "#8A7AA0", 7) + kface(20, -146, .35)
    return dict(back=o)


def barrel():
    c = "#C58A55"
    back = flat(ell(0, -66, 26, 6), dk(c, .55))
    front = P(smooth([(-26, -66), (-32, -34), (-26, -2), (26, -2), (32, -34), (26, -66)]), c, 2) + line("M-30,-48 H30 M-30,-18 H30", "#8A7A6A", 3) + kface(0, -34, .5)
    lid = P(ell(0, -68, 30, 8), lt(c, .1), 0)
    return dict(back=back + front, front=front, door=lid)


def shield():
    c = "#7FA7D9"
    o = P(smooth([(-30, -100), (30, -100), (28, -54), (0, -14), (-28, -54)]), c, 2) + P(rr(-4, -92, 8, 62, 4, cute=False), YEL, 0) + P(rr(-22, -72, 44, 8, 4, cute=False), YEL, 0)
    o += P(rr(-6, -14, 12, 14, 4, cute=False), "#9C8AB8", 0) + kface(-14, -84, .35)
    return dict(back=o)


def throne():
    c = "#D45D6A"
    o = P(rr(-30, -146, 60, 100, 20), c, 1) + P(smooth([(-20, -146), (-12, -160), (0, -150), (12, -160), (20, -146)]), YEL, 0)
    o += P(rr(-38, -56, 76, 18, 8), lt(c, .1), 2) + P(rr(-40, -88, 12, 50, 6), YEL, 0) + P(rr(28, -88, 12, 50, 6), YEL, 0) + legs((-30, 30), -38, 38, YEL, 8) + kface(0, -112, .55)
    return dict(back=o)


def armor():
    c = "#C3C6D6"
    o = P(rr(-20, -150, 40, 40, 16), c, 1) + flat(rr(-14, -134, 28, 6, 3, cute=False), dk(c, .5)) + P(rr(-24, -108, 48, 60, 14), c, 2)
    o += legs((-10, 10), -48, 48, dk(c, .1), 12) + P(rr(-3, -166, 6, 18, 3, cute=False), RED, 0) + kface(0, -86, .45)
    return dict(back=o)


def long_table():
    c = "#B9824E"
    return dict(back=P(rr(-42, -74, 84, 14, 6), c, 2) + P(rr(-38, -60, 76, 6, 3, cute=False), RED, 0) + legs((-34, 34), -60, 60, dk(c, .2), 9) + kface(0, -67, .35))


def candle():
    c = "#E8C46A"
    o = P(ell(0, -4, 14, 4), c, 1) + P(rr(-3, -96, 6, 92, 3, cute=False), c, 0) + P(rr(-10, -120, 20, 26, 6), "#FFF5E0", 1)
    o += P(smooth([(0, -142), (6, -128), (0, -122), (-6, -128)]), ORA, 0) + kface(0, -108, .35)
    return dict(back=o)


def royal_bed():
    o = P(rr(-44, -110, 14, 110, 6, cute=False), "#C9A3E0", 1) + P(rr(-42, -58, 86, 32, 12), "#F2E6F7", 2)
    o += P(rr(-14, -64, 58, 26, 10), PINK, 0) + kface(14, -52, .45, "sleep") + P(rr(-38, -72, 26, 16, 8), "#FFFFFF", 0) + legs((-36, 38), -26, 26, YEL, 7)
    return dict(back=o)


def chest():
    c = "#8EB8E0"
    back = flat(ell(0, -48, 32, 6), dk(c, .55))
    front = P(rr(-36, -50, 72, 50, 12), c, 2) + kface(0, -26, .5)
    lid = P(rr(-38, -62, 76, 16, 8), dk(c, .08), 0)
    return dict(back=back + front, front=front, door=lid)


def telescope():
    c = "#9C8AB8"
    o = line("M0,-60 L-12,0 M0,-60 L12,0 M0,-60 V0", "#C9B48A", 3) + P(rr(-28, -100, 52, 18, 9), c, 1) + group(P(rr(-6, -6, 12, 12, 4, cute=False), YEL, 0), 26, -92)
    o += kface(-2, -91, .3)
    return dict(back=o)


def window_plant():
    o = P(rr(-34, -36, 68, 36, 12), "#C98AA0", 2) + kface(0, -18, .45)
    for x, col in ((-22, RED), (0, YEL), (22, LILAC)):
        o = line(f"M{x},-34 V-62", GRN, 3) + P(circ(x, -68, 9), col, 0) + o
    return dict(back=o)


def treasure_chest():
    c = "#D9A85A"
    back = flat(ell(0, -50, 34, 6), dk(c, .55))
    front = P(rr(-38, -52, 76, 52, 12), c, 2) + line("M-36,-30 H36", YEL, 3) + flat(rr(-6, -38, 12, 14, 3, cute=False), YEL) + kface(-18, -20, .35)
    lid = P(dome(-40, -76, 80, 26), dk(c, .06), 0) + line("M-30,-64 Q0,-82 30,-64", YEL, 2.5)
    return dict(back=back + front, front=front, door=lid)


def coins():
    o = P(dome(-40, -52, 80, 52), "#F2C94C", 2)
    for x, y in ((-22, -18), (-4, -30), (14, -20), (4, -42), (24, -10), (-28, -6)):
        o += P(circ(x, y, 7), lt(YEL, .1), 0)
    return dict(back=o + kface(0, -22, .45))


def cushion():
    c = "#E0708A"
    o = P(rr(-14, -80, 28, 80, 10), "#9C8AB8", 1) + P(rr(-34, -100, 68, 24, 12), c, 2) + flat(circ(-30, -78, 4), YEL) + flat(circ(30, -78, 4), YEL)
    return dict(back=o + kface(0, -60, .4))


def vase():
    c = "#8FC7C0"
    back = flat(ell(0, -88, 14, 4), dk(c, .55))
    front = P(smooth([(-14, -90), (-10, -76), (-30, -44), (-22, -4), (22, -4), (30, -44), (10, -76), (14, -90)]), c, 2) + kface(0, -36, .5)
    return dict(back=back + front, front=front)


# ================================================================ 海底 (stitch)
def coral():
    c = "#F28C8C"
    o = ""
    for pts in ([(0, 0), (-4, -40), (-24, -70), (-30, -100)], [(0, -30), (14, -60), (30, -76)], [(-4, -40), (6, -90), (4, -124)]):
        o += line("M" + " L".join(f"{x},{y}" for x, y in pts), kit.pastel(c), 12)
    return dict(back=o + P(blob(0, -8, 30, 10, 5, .1, 1), dk(c, .1), 1) + kface(-4, -40, .45))


def anemone():
    c = "#B795E0"
    back = "".join(line(f"M{x},-30 Q{x * 1.4},-62 {x * 1.2},-74", kit.pastel("#F0A3D0"), 6) for x in (-24, -14, -4, 6, 16, 26))
    front = P(rr(-34, -44, 68, 44, 18), c, 2) + kface(0, -22, .5)
    return dict(back=back + front, front=front)


def sea_rock():
    c = "#8E9AB8"
    return dict(back=P(blob(0, -30, 40, 30, 6, .08, 13), c, 2) + P(blob(10, -54, 14, 8, 4, .1, 2), "#9FD8A6", 0) + kface(0, -26, .5))


def seaweed():
    o = ""
    for x, col in ((-6, "#6DBF8A"), (6, "#8DD39C")):
        o += line(f"M{x},0 Q{x - 14},-30 {x},-60 Q{x + 14},-90 {x},-128", kit.pastel(col), 10)
    return dict(back=o + kface(0, -60, .35))


def shipwreck():
    c = "#A9764E"
    o = P(poly([(-42, -96), (42, -96), (34, -14), (-34, -14)]), c, 2) + P(rr(-4, -178, 8, 84, 4, cute=False), dk(c, .1), 0)
    o += P(smooth([(4, -170), (38, -154), (4, -110)]), "#E9E2D2", 0) + cavity(-16, -76, 32, 32, "#3A5A7A")
    o += line("M-40,-38 H40", dk(c, .2), 2) + kface(-26, -86, .3)
    door = P(circ(0, -60, 16), lt(SKY, .4), 0) + flat(circ(-5, -65, 5), "#FFFFFF", .5)
    return dict(back=o, door=door)


def anchor():
    c = "#9AA3B8"
    o = P(circ(0, -104, 8), c, 0) + flat(circ(0, -104, 3.5), "#3F6E9A") + P(rr(-4, -96, 8, 84, 4, cute=False), c, 1) + P(rr(-18, -84, 36, 7, 3, cute=False), c, 0)
    o += line("M-22,-30 Q-20,-6 0,-8 Q20,-6 22,-30", kit.pastel(c), 8) + kface(0, -60, .3)
    return dict(back=o)


def ship_wheel():
    c = "#C9925E"
    o = ""
    for a in range(0, 360, 45):
        r = math.radians(a)
        o += line(f"M0,-58 L{40 * math.cos(r):.1f},{-58 + 40 * math.sin(r):.1f}", kit.pastel(c), 6)
    o += P(circ(0, -58, 30), c, 2) + flat(circ(0, -58, 22), kit.mix("#3F6E9A", "#FFFFFF", .3)) + P(circ(0, -58, 9), dk(c, .1), 0)
    return dict(back=o + kface(0, -60, .3))


def giant_clam():
    c = "#F5C0D4"
    back = P(smooth([(-40, -26), (-30, -4), (30, -4), (40, -26)]), "#FCE6EE", 0) + flat(ell(0, -30, 30, 7), dk(c, .4))
    front = P(smooth([(-42, -30), (-30, -2), (0, 4), (30, -2), (42, -30), (0, -22)]), c, 2) + "".join(line(f"M{x},-24 L{x * 1.2},-2", dk(c, .12), 1.2, .5) for x in (-24, -8, 8, 24)) + kface(0, -12, .35)
    lid = P(smooth([(-42, -30), (-30, -60), (0, -68), (30, -60), (42, -30)]), lt(c, .06), 0) + "".join(line(f"M{x * .3},-34 L{x},-62", dk(c, .12), 1.2, .5) for x in (-28, -10, 10, 28))
    return dict(back=back + front, front=front, door=lid)


def conch():
    c = "#F2C49E"
    back = flat(ell(-6, -62, 16, 7), dk(c, .55))
    front = P(smooth([(-24, -62), (-34, -36), (-10, 0), (34, -10), (30, -40), (12, -62)]), c, 2) + line("M-20,-44 Q4,-36 26,-30 M-16,-26 Q6,-18 26,-14", dk(c, .15), 1.6, .6) + kface(6, -30, .45)
    return dict(back=back + front, front=front)


def sand_castle():
    c = "#EBCB8A"
    o = P(rr(-40, -48, 80, 48, 12), c, 2) + P(rr(-28, -82, 22, 34, 6), c, 1) + P(rr(6, -92, 22, 44, 6), c, 1)
    o += P(smooth([(17, -116), (32, -108), (17, -100)]), RED, 0) + line("M17,-116 V-92", GREY, 1.5) + cavity(-8, -30, 16, 30, c) + kface(-17, -66, .35)
    return dict(back=o)


def sea_turtle():
    c = "#7CC3A0"
    o = P(ell(-36, -22, 10, 7), c, 0) + P(ell(36, -22, 10, 7), c, 0) + P(ell(-44, -38, 12, 9), lt(c, .1), 1)
    o += P(dome(-34, -54, 68, 46), "#5FA884", 2) + "".join(line(d, lt(c, .3), 1.6, .7) for d in ("M-20,-30 L-10,-44 L10,-44 L20,-30", "M-10,-44 L-6,-52 M10,-44 L6,-52"))
    o += kit.eye(-46, -40, 2.4) + kit.cheeks(-44, -34, 5, 2)
    return dict(back=o)


def octopus():
    c = "#E89AC0"
    o = "".join(line(f"M{x},-40 Q{x * 1.5},-16 {x * 1.8 + 4},-4", kit.pastel(c), 7) for x in (-18, -8, 2, 12, 20))
    o += P(ell(0, -66, 26, 30), c, 2) + kface(0, -62, .55)
    return dict(back=o)


def clay_jar():
    c = "#D08C66"
    back = flat(ell(0, -76, 14, 4), dk(c, .55))
    front = P(smooth([(-14, -78), (-12, -66), (-32, -40), (-22, -2), (22, -2), (32, -40), (12, -66), (14, -78)]), c, 2) + line("M-30,-34 Q0,-26 30,-34", lt(c, .3), 2) + kface(0, -46, .45)
    return dict(back=back + front, front=front)


def sea_arch():
    c = "#9AA6C4"
    o = P(smooth([(-42, 0), (-40, -60), (-10, -92), (20, -88), (42, -56), (42, 0), (26, 0), (22, -48), (0, -58), (-20, -50), (-26, 0)]), c, 2)
    return dict(back=o + P(blob(-10, -90, 16, 8, 5, .1, 4), "#9FD8A6", 0) + kface(10, -72, .4))


# ================================================================ 我的家, more (0.2: docs/design.md 「更多我的家的家具」)
def crib():
    c = LILAC
    back = P(rr(-42, -92, 10, 92, 5, cute=False), c, 1) + P(rr(32, -92, 10, 92, 5, cute=False), c, 1)
    back += P(rr(-34, -44, 68, 14, 6, cute=False), WHITE, 0)
    front = P(rr(-36, -76, 72, 8, 4, cute=False), lt(c, .25), 0)
    front += "".join(P(rr(x - 2.5, -70, 5, 34, 2.5, cute=False), lt(c, .35), 0) for x in range(-27, 30, 9))
    front += P(rr(-38, -38, 76, 14, 6, cute=False), c, 1) + kface(0, -31, .42) + legs((-36, 36), -24, 24, KRAFT_D, 7)
    return dict(back=back + front, front=front)


def low_table():
    c = WOOD
    return dict(back=P(rr(-42, -46, 84, 12, 5, cute=False), lt(c, .1), 2) + legs((-33, 33), -36, 36, dk(c, .1), 8) + kface(0, -40, .4))


def microwave():
    c = "#E4E8EE"
    o = P(rr(-38, -42, 76, 42, 10), lt(KRAFT, .2), 1) + legs((-30, 30), -6, 6, KRAFT_D, 6)
    o += P(rr(-40, -98, 80, 56, 14), c, 2) + cavity(-32, -90, 46, 40, BLUE)
    o += P(rr(20, -90, 14, 40, 5, cute=False), dk(c, .08), 0) + flat(circ(27, -80, 3.5), RED) + flat(circ(27, -66, 3.5), TEAL)
    o += kface(0, -28, .5)
    door = P(rr(-32, -90, 46, 40, 7, cute=False), lt(SKY, .45), 0) + flat(rr(-26, -84, 12, 28, 4, cute=False), "#FFFFFF", .45)
    return dict(back=o, door=door)


def water_dispenser():
    o = P(rr(-20, -92, 40, 92, 12), WHITE, 2) + P(rr(-15, -126, 30, 38, 12), lt(SKY, .25), 1)
    o += flat(rr(-9, -120, 6, 26, 3, cute=False), "#FFFFFF", .55)
    o += P(rr(-14, -72, 28, 16, 6, cute=False), dk(WHITE, .1), 0) + flat(circ(-6, -76, 3), RED) + flat(circ(6, -76, 3), BLUE)
    o += kface(0, -40, .45)
    return dict(back=o)


def fan():
    o = P(ell(0, -5, 22, 6), lt(BLUE, .2), 1) + P(rr(-3, -76, 6, 72, 3, cute=False), dk(GREY, .1), 0)
    o += P(circ(0, -96, 27), lt(SKY, .45), 1)
    for a in (0, 120, 240):
        x, y = 15 * math.cos(math.radians(a - 90)), -96 + 15 * math.sin(math.radians(a - 90))
        o += P(ell(x, y, 9, 9), lt(BLUE, .25), 0)
    o += P(circ(0, -96, 10), WHITE, 0) + kface(0, -97, .32)
    o += line("M-27,-96 H27 M0,-123 V-69", dk(SKY, .2), 1.2, .5)
    return dict(back=o)


def book_rack():
    c = WOOD
    o = P(rr(-40, -76, 80, 76, 14), c, 2)
    for y, cols in ((-66, (RED, YEL, BLUE)), (-38, (GRN, PINK, ORA))):
        for i, col in enumerate(cols):
            o += P(rr(-32 + i * 22, y, 20, 24, 5, cute=False), col, 0)
    o += kface(0, -10, .4)
    return dict(back=o)


def bunk_bed():
    c = "#9FD4DE"
    o = P(rr(-44, -176, 9, 176, 4, cute=False), WOOD, 1) + P(rr(35, -176, 9, 176, 4, cute=False), WOOD, 1)
    o += P(rr(-38, -132, 76, 22, 9), WHITE, 1) + P(rr(-34, -142, 24, 12, 5), "#FFFFFF", 0) + P(rr(-8, -140, 46, 14, 6), lt(c, .1), 0)
    o += P(rr(-38, -48, 76, 22, 9), WHITE, 1) + P(rr(-34, -58, 24, 12, 5), "#FFFFFF", 0) + P(rr(-8, -56, 46, 14, 6), lt(PINK, .2), 0)
    o += P(rr(-40, -114, 80, 8, 4, cute=False), WOOD, 0) + P(rr(-40, -28, 80, 8, 4, cute=False), WOOD, 0)
    o += line("M24,-108 V-28 M38,-108 V-28 M24,-90 H38 M24,-70 H38 M24,-50 H38", dk(WOOD, .15), 2.4)
    o += kface(10, -125, .4, "sleep") + kface(10, -40, .4)
    return dict(back=o)


def drying_rack():
    c = lt(SKY, .1)
    o = line("M-38,0 L-30,-120 M38,0 L30,-120", dk(GREY, .15), 4) + line("M-34,-112 H34", dk(GREY, .2), 3.4)
    for x, col in ((-22, PINK), (2, YEL), (22, TEAL)):
        o += line(f"M{x},-112 v6", dk(GREY, .2), 1.4)
        o += P(poly([(x - 9, -106), (x + 9, -106), (x + 11, -78), (x - 11, -78)]), col, 0)
    o += kface(2, -94, .32)
    return dict(back=o)


def fish_tank():
    c = "#9FD4DE"
    o = P(rr(-40, -54, 80, 54, 12), WOOD, 2) + kface(0, -30, .45)
    o += P(rr(-38, -112, 76, 56, 10, cute=False), lt(c, .25), 1) + flat(rr(-33, -100, 66, 40, 7, cute=False), lt(SKY, .1), .8)
    o += P(ell(-10, -82, 10, 6), ORA, 0) + flat(poly([(0, -82), (8, -88), (8, -76)]), ORA) + P(ell(14, -70, 7, 4.5), YEL, 0)
    o += line("M-26,-60 q-4,-14 2,-26 M26,-60 q4,-12 -2,-22", GRN, 3)
    return dict(back=o)


def massage_chair():
    c = "#B58AC9"
    o = P(rr(-30, -122, 60, 80, 22), c, 2) + kface(0, -104, .45)
    o += P(rr(-34, -58, 68, 22, 10), lt(c, .1), 1) + P(rr(-42, -78, 14, 46, 7), dk(c, .06), 1) + P(rr(28, -78, 14, 46, 7), dk(c, .06), 1)
    o += P(rr(-26, -36, 52, 30, 10), dk(c, .05), 1) + P(rr(-34, -10, 68, 10, 5, cute=False), dk(c, .2), 0)
    return dict(back=o)


# ================================================================ the catalog
# (id, 中文, word, w, h, draw, anchor (thing centre, local), size, door (kind, x, y, w, h), flags)
def _cat():
    a = []

    def add(fid, zh, word, w, h, fn, anchor, size=40, door=None, **kw):
        a.append(F(fid, zh, word, w, h, fn, anchor, size, door[1:] if door else None, door[0] if door else None, **kw))

    # 我的家 (and the furniture a parent can choose from)
    add("shoe_cabinet", "鞋櫃", "in", 80, 104, shoe_cabinet, (0, -49), 42, ("side", -32, -80, 64, 62))
    add("stool", "小板凳", "beside", 30, 40, stool, (-34, -18), 34, side=-1)
    add("plant", "盆栽", "behind", 60, 112, plant, (24, -76), 38)
    add("front_door", "大門", "front", 80, 176, front_door, (0, -22), 40)
    add("sofa", "沙發", "on", 88, 78, sofa, (-14, -64), 42)
    add("tv_stand", "電視櫃", "in", 80, 122, tv_stand, (0, -39), 40, ("side", -32, -66, 64, 54))
    add("lamp", "檯燈", "beside", 44, 140, lamp, (40, -18), 34, side=1)
    add("bookcase", "書櫃", "middle", 76, 150, bookcase, (0, -67), 32)
    add("fridge", "冰箱", "in", 68, 184, fridge, (0, -101), 42, ("side", -27, -120, 54, 108), cold=True)
    add("rice_cooker", "電鍋", "in", 68, 106, rice_cooker, (0, -98), 36, ("lid", -27, -106, 54, 23), wet=True)
    add("dining_table", "餐桌", "under", 84, 78, dining_table, (0, -22), 38, second=("on", (0, -92), 30, -58))
    add("cupboard", "碗櫃", "in", 72, 150, cupboard, (0, -38), 40, ("side", -28, -64, 56, 52))
    add("bed", "床", "on", 88, 96, bed, (-4, -76), 40, second=("under", (2, -13), 28, -40))
    add("wardrobe", "衣櫃", "in", 76, 186, wardrobe, (0, -96), 44, ("side", -30, -156, 60, 142))
    add("toy_box", "玩具箱", "in", 80, 66, toy_box, (0, -62), 40, ("lid", -40, -66, 80, 14))
    add("desk", "書桌", "under", 84, 104, desk, (-14, -24), 36, second=("on", (22, -94), 28, -60))
    add("bathtub", "浴缸", "in", 84, 60, bathtub, (0, -60), 40, ("lip",), wet=True)
    add("washer", "洗衣機", "in", 72, 96, washer, (0, -42), 30, ("round", -20, -62, 40, 40), wet=True)
    add("sink", "洗手台", "under", 72, 112, sink, (-22, -22), 32)
    add("laundry_basket", "洗衣籃", "in", 68, 60, laundry_basket, (0, -60), 40, ("lip",))
    add("altar", "神明桌", "under", 84, 150, altar, (0, -18), 30, plain=True)
    # 我的家, more (0.2)
    add("crib", "嬰兒床", "in", 84, 92, crib, (0, -52), 34, ("lip",))
    add("low_table", "和室桌", "under", 84, 46, low_table, (0, -18), 30, second=("on", (0, -60), 28, -30))
    add("microwave", "微波爐", "in", 80, 98, microwave, (-9, -70), 30, ("side", -32, -90, 46, 40))
    add("water_dispenser", "飲水機", "beside", 40, 126, water_dispenser, (38, -18), 32, side=1)
    add("fan", "電風扇", "behind", 54, 124, fan, (22, -108), 32)
    add("book_rack", "繪本架", "on", 80, 76, book_rack, (0, -94), 34)
    add("bunk_bed", "雙層床", "on", 88, 176, bunk_bed, (-6, -158), 32, second=("under", (0, -12), 26, -40))
    add("drying_rack", "曬衣架", "under", 84, 120, drying_rack, (0, -22), 34)
    add("fish_tank", "魚缸", "behind", 80, 112, fish_tank, (26, -104), 32)
    add("massage_chair", "按摩椅", "on", 84, 122, massage_chair, (0, -70), 34)
    # 阿嬤家
    add("bamboo_chair", "竹椅", "on", 60, 96, bamboo_chair, (0, -72), 38, second=("under", (0, -18), 28, -42))
    add("water_jar", "水缸", "in", 72, 87, water_jar, (0, -80), 38, ("lid", -32, -87, 64, 14), wet=True)
    add("coop", "雞舍", "in", 84, 128, coop, (0, -49), 40, ("side", -26, -74, 52, 50))
    add("bicycle", "腳踏車", "beside", 64, 62, bicycle, (-42, -18), 28, side=-1)
    add("eight_table", "八仙桌", "under", 84, 82, eight_table, (0, -24), 38, second=("on", (0, -96), 30, -58))
    add("rattan_chair", "藤椅", "on", 60, 116, rattan_chair, (0, -70), 36)
    add("old_cabinet", "木櫃", "in", 76, 150, old_cabinet, (0, -75), 44, ("side", -30, -118, 60, 86))
    add("stove", "大灶", "in", 84, 150, stove, (-6, -90), 34, ("lid", -34, -108, 56, 22), wet=True)
    add("basket", "竹籃", "in", 64, 92, basket, (0, -44), 40, ("lip",))
    add("cabbage", "高麗菜", "behind", 76, 74, cabbage, (22, -60), 36)
    add("scarecrow", "稻草人", "front", 72, 150, scarecrow, (0, -22), 38)
    add("wheelbarrow", "手推車", "in", 84, 58, wheelbarrow, (4, -58), 40, ("lip",))
    add("well", "水井", "in", 84, 130, well, (0, -62), 40, ("lip",), wet=True)
    # 動物園
    add("ticket_booth", "售票亭", "in", 84, 170, ticket_booth, (0, -91), 42, ("side", -26, -116, 52, 50))
    add("bench", "長椅", "on", 84, 86, bench, (0, -74), 40, second=("under", (0, -18), 30, -42))
    add("balloon_cart", "氣球車", "beside", 72, 160, balloon_cart, (-34, -18), 30, side=-1)
    add("flower_bed", "花圃", "behind", 80, 80, flower_bed, (20, -58), 36)
    add("bear", "台灣黑熊", "beside", 60, 112, bear, (42, -18), 32, side=1)
    add("rock", "大石頭", "behind", 80, 70, rock, (22, -58), 38)
    add("tree_hole", "樹洞", "in", 84, 184, tree_hole, (0, -74), 30, ("lip",))
    add("honey_pot", "蜂蜜罐", "in", 68, 68, honey_pot, (0, -60), 38, ("lid", -26, -68, 52, 12))
    add("giraffe", "長頸鹿", "behind", 64, 192, giraffe, (-20, -102), 36)
    add("tree", "大樹", "under", 88, 180, tree, (0, -24), 38)
    add("feeder", "食物架", "on", 72, 124, feeder, (0, -142), 38)
    add("hay", "乾草堆", "in", 76, 76, hay, (0, -54), 40, ("lip",))
    add("penguin", "企鵝", "front", 52, 88, penguin, (0, -16), 32)
    add("ice", "冰塊", "on", 76, 70, ice, (0, -88), 38, cold=True)
    add("pool", "小水池", "in", 84, 34, pool, (0, -22), 36, ("lip",), wet=True)
    add("igloo", "雪屋", "in", 84, 96, igloo, (0, -23), 30, ("side", -18, -46, 36, 46), cold=True)
    # 夜市
    add("lantern_arch", "燈籠牌樓", "under", 88, 162, lantern_arch, (0, -24), 38)
    add("claw_machine", "夾娃娃機", "in", 72, 170, claw_machine, (0, -104), 42, ("side", -28, -150, 56, 76))
    add("scooter", "摩托車", "on", 76, 90, scooter, (-12, -68), 36)
    add("sign", "招牌", "behind", 76, 120, sign, (24, -110), 34)
    add("eggcake_stall", "雞蛋糕機", "in", 80, 102, eggcake_stall, (0, -80), 36, ("lid", -32, -102, 64, 22))
    add("steamer", "蒸籠", "in", 68, 78, steamer, (0, -52), 36, ("lid", -34, -78, 68, 28), wet=True)
    add("plastic_stool", "塑膠椅", "on", 48, 52, plastic_stool, (0, -70), 36)
    add("small_table", "小桌子", "under", 80, 66, small_table, (0, -22), 36, second=("on", (0, -80), 30, -48))
    add("fish_pool", "撈魚池", "in", 84, 46, fish_pool, (0, -40), 34, ("lip",), wet=True)
    add("ring_toss", "套圈圈", "middle", 80, 86, ring_toss, (0, -60), 30)
    add("pinball", "彈珠台", "beside", 28, 140, pinball, (-34, -18), 32, side=-1)
    add("prize_shelf", "獎品架", "on", 80, 96, prize_shelf, (0, -114), 36)
    add("tea_stand", "飲料攤", "behind", 84, 164, tea_stand, (24, -108), 34)
    add("ice_box", "冰桶", "in", 72, 66, ice_box, (0, -58), 38, ("lid", -38, -66, 76, 14), cold=True)
    add("straw_cup", "吸管筒", "beside", 28, 96, straw_cup, (36, -18), 32, side=1)
    add("parasol", "大陽傘", "under", 88, 170, parasol, (0, -32), 38)
    # 城堡
    add("castle_gate", "城門", "in", 84, 182, castle_gate, (0, -46), 42, ("side", -26, -92, 52, 92))
    add("flag", "旗子", "under", 84, 170, flag, (0, -22), 34)
    add("barrel", "木桶", "in", 64, 76, barrel, (0, -64), 38, ("lid", -30, -76, 60, 16))
    add("shield", "盾牌", "behind", 60, 100, shield, (22, -86), 36)
    add("throne", "王座", "on", 80, 160, throne, (0, -74), 38)
    add("armor", "盔甲", "behind", 48, 166, armor, (-20, -132), 34)
    add("long_table", "長桌", "under", 84, 74, long_table, (0, -22), 36, second=("on", (0, -88), 30, -54))
    add("candle", "燭台", "beside", 28, 142, candle, (36, -18), 32, side=1)
    add("royal_bed", "公主床", "on", 88, 110, royal_bed, (-6, -78), 38, second=("under", (2, -14), 28, -40))
    add("chest", "衣箱", "in", 76, 62, chest, (0, -54), 38, ("lid", -38, -62, 76, 16))
    add("telescope", "望遠鏡", "beside", 52, 100, telescope, (-42, -18), 30, side=-1)
    add("window_plant", "花盆", "behind", 68, 77, window_plant, (22, -64), 32)
    add("treasure_chest", "寶箱", "in", 80, 76, treasure_chest, (0, -56), 38, ("lid", -40, -76, 80, 26))
    add("coins", "金幣堆", "behind", 80, 52, coins, (22, -50), 36)
    add("cushion", "寶物墊", "on", 68, 100, cushion, (0, -118), 36)
    add("vase", "大花瓶", "in", 60, 90, vase, (0, -88), 30, ("lip",))
    # 海底
    add("coral", "珊瑚", "behind", 68, 130, coral, (18, -100), 34)
    add("anemone", "海葵", "in", 68, 74, anemone, (0, -46), 36, ("lip",))
    add("sea_rock", "岩石", "on", 80, 62, sea_rock, (0, -74), 38)
    add("seaweed", "海草", "beside", 28, 128, seaweed, (-36, -18), 32, side=-1)
    add("shipwreck", "沉船", "in", 84, 178, shipwreck, (0, -60), 26, ("round", -16, -76, 32, 32))
    add("anchor", "船錨", "beside", 52, 112, anchor, (42, -18), 30, side=1)
    add("barrel_sea", "木桶", "in", 64, 76, barrel, (0, -64), 38, ("lid", -30, -76, 60, 16))
    add("ship_wheel", "船舵", "behind", 84, 98, ship_wheel, (22, -88), 34)
    add("giant_clam", "大貝殼", "in", 84, 68, giant_clam, (0, -34), 34, ("lid", -42, -68, 84, 38))
    add("conch", "海螺", "in", 68, 62, conch, (-6, -62), 32, ("lip",))
    add("sand_castle", "沙堡", "front", 80, 116, sand_castle, (0, -18), 36)
    add("sea_turtle", "海龜", "on", 84, 56, sea_turtle, (2, -66), 36)
    add("octopus", "章魚", "beside", 56, 96, octopus, (40, -18), 30, side=1)
    add("clay_jar", "陶罐", "in", 64, 78, clay_jar, (0, -76), 30, ("lip",))
    add("sea_arch", "石拱門", "under", 84, 98, sea_arch, (0, -24), 36, second=("on", (14, -112), 28, -62))
    add("treasure_sea", "寶箱", "in", 80, 76, treasure_chest, (0, -56), 38, ("lid", -40, -76, 80, 26))
    return a


CATALOG = _cat()
BY_ID = {x.id: x for x in CATALOG}

# Which style draws which furniture (the palace's: rooms.py).
STYLE_OF = {}


def placed(fu):
    """Where the art, the thing and the hit box go, relative to the slot point (slot centre x, the
    floor): the art is shifted so that art and thing together are centred in the slot."""
    hw, ax, ay, s = fu.w / 2, fu.anchor[0], fu.anchor[1], fu.size
    x0, x1 = min(-hw, ax - s / 2), max(hw, ax + s / 2)
    y0 = min(-fu.h, ay - s / 2)
    off = -(x0 + x1) / 2
    if x1 - x0 > BAND:
        raise SystemExit(f"{fu.id}: furniture and thing are {x1 - x0:.0f} wide (at most {BAND})")
    if FLOOR + y0 - PAD < 0:
        raise SystemExit(f"{fu.id}: too tall for a room")
    # The place a finger touches: the piece and its thing, and never smaller than HIT_W x HIT_H.
    hx0, hx1 = x0 + off, x1 + off
    if hx1 - hx0 < HIT_W:
        hx0, hx1 = -HIT_W / 2, HIT_W / 2
    hy0 = min(y0, -HIT_H)
    return dict(off=off, hit=(hx0, hy0, hx1 - hx0, -hy0))


def split_hits(fu):
    """A piece with two places (fu.second), both used: (the first place's hit, the second's), each
    at least HIT_W x HIT_H; the place 'on' is touched above the split, the place 'under' below it
    (down past the floor line, where nothing else is)."""
    word2, (ax, ay), s, split = fu.second
    p = placed(fu)
    hx, hy, hw, hh = p["hit"]
    top_y = min(hy, ay - s / 2 - 4, fu.anchor[1] - fu.size / 2 - 4, split - HIT_H)
    top = (hx, top_y, hw, split - top_y)
    bottom = (hx, split, hw, max(HIT_H, 8 - split))
    if split > -30 or FLOOR + split + bottom[3] > 298:
        raise SystemExit(f"{fu.id}: the split leaves too little below it")
    return (top, bottom) if word2 == "under" else (bottom, top)


def second_thing(fu):
    word2, (ax, ay), s, _ = fu.second
    return (ax + placed(fu)["off"], ay, s)


def write_layers(fu, style):
    """Writes the furniture's layers in its style; returns the files written."""
    kit.STYLE = style
    layers = fu.draw()
    hw = fu.w / 2
    out = []
    for key, suffix in (("back", ""), ("front", "_front")):
        if key in layers:
            kit.start()
            kit.STYLE = style
            body = fu.draw()[key]
            out.append(kit.write(f"{style}/f_{fu.id}{suffix}", fu.w + 2 * PAD, fu.h + 2 + 2 * PAD, group(body, hw + PAD, fu.h + PAD)))
    if "door" in layers:
        kind, (dx, dy, dw, dh) = fu.kind, fu.door
        kit.start()
        kit.STYLE = style
        body = fu.draw()["door"]
        pad = 4
        out.append(kit.write(f"{style}/f_{fu.id}_door", dw + 2 * pad, dh + 2 * pad, group(body, -dx + pad, -dy + pad)))
    return out


def check_layers():
    for fu in CATALOG:
        layers = fu.draw()
        if fu.kind in ("side", "round") and "door" not in layers:
            raise SystemExit(f"{fu.id}: a door without a door picture")
        if fu.kind in ("lid", "lip") and "front" not in layers:
            raise SystemExit(f"{fu.id}: a lid or lip needs a front layer")
        if fu.kind == "lid" and "door" not in layers:
            raise SystemExit(f"{fu.id}: a lid without a lid picture")
        if fu.word not in ("in", "on", "under", "beside", "behind", "front", "middle"):
            raise SystemExit(f"{fu.id}: unknown word {fu.word}")
        if fu.word == "beside" and fu.side == 0:
            raise SystemExit(f"{fu.id}: beside needs a side")
        placed(fu)
        if fu.second:
            word2 = fu.second[0]
            if fu.kind or {fu.word, word2} != {"on", "under"}:
                raise SystemExit(f"{fu.id}: two places are 上面 and 下面 of a piece without a door")
            a, b = split_hits(fu)
            if a[1] + a[3] > b[1] + .01 and b[1] + b[3] > a[1] + .01:
                raise SystemExit(f"{fu.id}: the two places overlap")


def dart_data():
    """app/lib/core/furniture_data.dart: what the app needs to place each piece."""
    lines = ["// Written by design/art/furniture.py (python3 build.py furniture): do not edit by hand.",
             "// Room units: a room is 400 x 300; furniture stands on the floor line (y 268) in one of four",
             "// slots. Offsets are from the slot point (the slot's centre on the floor).",
             "part of 'content.dart';", "",
             "const furnitureData = <String, FurnitureData>{"]
    for fu in CATALOG:
        p = placed(fu)
        hx, hy, hw, hh = p["hit"]
        ax, ay = fu.anchor[0] + p["off"], fu.anchor[1]
        door = "null"
        if fu.kind and fu.kind != "lip":
            dx, dy, dw, dh = fu.door
            door = f"Door(DoorKind.{fu.kind}, {dx + p['off'] - 4:g}, {dy - 4:g}, {dw + 8:g}, {dh + 8:g})"
        layers = "Layers.back" + ("Front" if fu.kind in ("lid", "lip") else "") + ("Door" if fu.kind and fu.kind != "lip" else "")
        flags = []
        if fu.cold:
            flags.append("cold: true")
        if fu.wet:
            flags.append("wet: true")
        if fu.plain:
            flags.append("plain: true")
        if fu.side:
            flags.append(f"side: {fu.side}")
        if fu.kind == "lip":
            flags.append("lip: true")
        if fu.second:
            first, hit2 = split_hits(fu)
            tx, ty, ts = second_thing(fu)
            flags.append(f"second: Second(Word.{fu.second[0]}, thing: ({tx:g}, {ty:g}, {ts:g}), hit: ({hit2[0]:g}, {hit2[1]:g}, {hit2[2]:g}, {hit2[3]:g}), first: ({first[0]:g}, {first[1]:g}, {first[2]:g}, {first[3]:g}))")
        fl = (", " + ", ".join(flags)) if flags else ""
        word = {"in": "inside"}.get(fu.word, fu.word)
        lines.append(f"  '{fu.id}': FurnitureData('{fu.id}', '{fu.zh}', Word.{word}, art: ({-fu.w / 2 + p['off'] - PAD:g}, {-fu.h - PAD:g}, {fu.w + 2 * PAD:g}, {fu.h + 2 + 2 * PAD:g}), "
                     f"thing: ({ax:g}, {ay:g}, {fu.size:g}), hit: ({hx:g}, {hy:g}, {hw:g}, {hh:g}), layers: {layers}, door: {door}{fl}),")
    lines.append("};")
    return "\n".join(lines) + "\n"
