"""The map, the six palace pictures (each in its own style), and the small shared pictures (neutral soft
look): the closed door of a palace in the full version, the nut on a palace played, the rest's tree,
the ways to play, the basket, the 回真實生活 cards. Also writes app/lib/app/map_layout.dart.
"""
import math

import kit
from kit import (BLUE, CORAL, CREAM, DARK, GREY, GRN, KRAFT, KRAFT_D, LILAC, ORA, PINK, RED, SKY, TEAL, WOOD, YEL, circ,
                 dk, ell, face, flat, group, kface, line, lt, piece, poly, rr, smooth, sparkle)

MAP_W, MAP_H = 390, 640
SPOTS = {"home": (.27, .13), "grandma": (.73, .24), "zoo": (.27, .38), "castle": (.73, .52), "sea": (.27, .66), "market": (.73, .80)}


def P(sh, col, shade=1):
    return piece(sh, col, shade)


def map_bg():
    o = [flat(rr(0, 0, MAP_W, MAP_H, 1, cute=False), kit.pastel("#CFEAD0"))]
    o.append(f'<path d="{rr(0, 0, MAP_W, 140, 1, cute=False).d}" fill="{kit.lg([(0, lt(SKY, .3)), (1, kit.pastel("#CFEAD0"))])}"/>')
    for cx, cy, rx, ry, c in ((60, 150, 120, 50, "#BFE2B8"), (330, 230, 130, 60, "#C9E8BE"), (70, 430, 140, 60, "#BFE2B8"), (330, 520, 140, 60, "#C9E8BE"), (190, 620, 240, 60, "#B5DCAE")):
        o.append(flat(ell(cx, cy, rx, ry), kit.pastel(c)))
    for x, y, s in ((60, 40, 1), (300, 60, .8), (190, 30, .6)):
        o.append(flat(smooth([(x - 24 * s, y), (x - 12 * s, y - 12 * s), (x + 4 * s, y - 16 * s), (x + 20 * s, y - 10 * s), (x + 28 * s, y), (x, y + 6 * s)]), "#FFFFFF", .9))
    pts = [(SPOTS[k][0] * MAP_W, SPOTS[k][1] * MAP_H + 34) for k in ("home", "grandma", "zoo", "castle", "sea", "market")]
    d = f"M{pts[0][0]:.0f},{pts[0][1]:.0f}"
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        d += f" C{x0:.0f},{(y0 + y1) / 2 + 20:.0f} {x1:.0f},{(y0 + y1) / 2 - 20:.0f} {x1:.0f},{y1:.0f}"
    o.append(line(d, "#E9D2A6", 22))
    o.append(line(d, "#F6E6C4", 14))
    o.append(line(d, "#FFFFFF", 3, .7, dash=(2, 12)))
    for x, y in ((40, 260), (350, 120), (180, 470), (360, 620), (30, 560), (200, 220)):
        o.append(line(f"M{x},{y} V{y - 12}", dk(GRN, .1), 2) + flat(circ(x, y - 14, 5), kit.pastel((PINK, YEL, LILAC)[x % 3])))
    return "".join(o)


def palace_home():
    o = P(rr(18, 22, 84, 76, 14), PINK, 2) + P(poly([(12, 28), (60, 4), (108, 28)]), CORAL, 1)
    for x in (32, 52, 72):
        for y in (38, 58):
            o += flat(rr(x - 7 + 4, y, 14, 12, 4, cute=False), lt(SKY, .3))
    o += P(rr(48, 72, 24, 26, 8), dk(PINK, .2), 0) + kface(60, 30, .5)
    return o


def palace_grandma():
    o = P(rr(4, 48, 30, 48, 8), "#D9785E", 2) + P(rr(86, 48, 30, 48, 8), "#D9785E", 2) + P(rr(26, 36, 68, 62, 10), "#E08A6A", 2)
    o += P(smooth([(16, 40), (60, 10), (104, 40), (96, 44), (24, 44)]), "#C9604A", 1) + P(rr(50, 66, 20, 32, 6), dk(WOOD, .1), 0)
    o += P(smooth([(0, 52), (19, 40), (38, 52)]), "#C9604A", 0) + P(smooth([(82, 52), (101, 40), (120, 52)]), "#C9604A", 0) + kface(60, 52, .45)
    return o


def palace_zoo():
    o = P(rr(80, 10, 12, 60, 6), "#F2C15A", 0) + P(ell(90, 10, 12, 9), "#F2C15A", 0) + kit.eye(92, 8, 2.4)
    o += P(rr(10, 40, 14, 58, 6), GRN, 1) + P(rr(96, 40, 14, 58, 6), GRN, 1) + P(rr(4, 30, 112, 22, 11), ORA, 2)
    for x, c in ((28, RED), (46, YEL), (64, TEAL), (82, LILAC)):
        o += P(ell(x, 41, 6, 7), c, 0)
    o += P(rr(26, 64, 68, 34, 12), lt(GRN, .3), 0) + kface(60, 78, .45)
    return o


def palace_market():
    o = P(rr(14, 46, 92, 52, 14), "#F4B26A", 2) + P(smooth([(8, 48), (20, 24), (60, 18), (100, 24), (112, 48)]), RED, 1)
    for i, x in enumerate((22, 42, 62, 82, 100)):
        o += P(ell(x, 14, 7, 9), (RED, YEL, ORA)[i % 3], 0)
    o += line("M14,6 Q60,22 108,6", "#E8D8A8", 1.4) + kface(60, 72, .5)
    return o


def palace_castle():
    o = P(rr(12, 34, 26, 64, 8), LILAC, 1) + P(rr(82, 34, 26, 64, 8), LILAC, 1) + P(rr(30, 46, 60, 52, 10), lt(LILAC, .15), 2)
    o += P(poly([(8, 36), (25, 6), (42, 36)]), PINK, 0) + P(poly([(78, 36), (95, 6), (112, 36)]), PINK, 0)
    o += line("M25,6 V-4 M95,6 V-4", GREY, 1.4) + P(poly([(25, -4), (36, 0), (25, 4)]), RED, 0) + P(poly([(95, -4), (106, 0), (95, 4)]), BLUE, 0)
    o += P(rr(48, 66, 24, 32, 12), WOOD, 0) + kface(60, 56, .45)
    return o


def palace_sea():
    o = P(circ(60, 52, 44), lt(SKY, .2), 2) + flat(smooth([(22, 74), (60, 66), (98, 74), (92, 88), (28, 88)]), kit.pastel("#EBD59E"))
    o += line("M36,84 Q30,66 38,52 Q46,40 40,30", kit.pastel(GRN), 6) + P(ell(66, 50, 14, 9), ORA, 0) + P(poly([(78, 50), (90, 42), (90, 58)]), ORA, 0)
    o += kit.eye(60, 48, 2.2) + P(rr(30, 92, 60, 10, 5), "#C9B48A", 1) + kface(60, 72, .4)
    return o


def door_closed():
    o = P(rr(10, 6, 60, 80, 28), WOOD, 1) + line("M28,18 V80 M40,12 V82 M52,18 V80", dk(WOOD, .2), 1.4, .6)
    o += P(rr(28, 46, 24, 20, 6), YEL, 0) + line("M33,46 V38 Q40,30 47,38 V46", dk(GREY, .2), 3) + flat(circ(40, 55, 2.6), DARK)
    return o


def nut():
    return P(ell(20, 24, 12, 14), "#C98A4A") + P(smooth([(6, 16), (12, 6), (28, 6), (34, 16), (20, 20)]), "#8A5A2E") + line("M20,6 V0", "#8A5A2E", 2.4)


def tree():
    o = P(kit.blob(100, 80, 92, 70, 8, .08, 2), "#7FBF7A", 2) + P(kit.blob(70, 60, 40, 30, 6, .1, 3), lt("#7FBF7A", .15), 0)
    o += P(smooth([(66, 300), (78, 200), (74, 120), (126, 120), (122, 200), (134, 300)]), "#9C7452", 2)
    o += flat(ell(100, 196, 26, 34), "#4A3428")
    return o


def moon():
    return P(smooth([(30, 4), (10, 18), (8, 40), (24, 56), (46, 54), (30, 44), (24, 28), (30, 4)]), "#FFE9A8") + kit.sleep_eye(22, 30, 2.6)


def sun():
    """The sun of 「又見面了！」 (a new day): soft rays, a sleepy-happy face."""
    o = P(circ(60, 60, 44), "#FBE7A6") + P(circ(60, 60, 34), "#F7D468")
    for a in range(0, 360, 45):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        o += line(f"M{60 + 50 * c:.1f},{60 + 50 * s:.1f} L{60 + 60 * c:.1f},{60 + 60 * s:.1f}", "#F3B84A", 5)
    return o + kit.sleep_eye(48, 58, 3) + kit.sleep_eye(72, 58, 3) + P(circ(42, 68, 5), "#F6B0A0") + P(circ(78, 68, 5), "#F6B0A0")


def star():
    return sparkle(12, 12, 11, "#FFF1B0")


def basket():
    c = "#D7B27A"
    return (line("M10,30 Q50,-8 90,30", dk(c, .15), 5) + P(rr(4, 26, 92, 44, 16), c, 2)
            + "".join(line(f"M8,{y} Q50,{y + 5} 92,{y}", dk(c, .18), 1.4, .55) for y in (40, 54)))


def footprint():
    return P(ell(12, 18, 7, 10), KRAFT_D, 0) + "".join(flat(circ(x, 5, 2.6), KRAFT_D) for x in (5, 10, 15, 20))


def arrow(left):
    pts = [(4, 20), (26, 4), (26, 13), (46, 13), (46, 27), (26, 27), (26, 36)]
    if not left:
        pts = [(50 - x, y) for x, y in pts]
    return P(poly(pts), ORA, 1)


def mode_where():
    return P(rr(10, 8, 64, 76, 20), TEAL, 1) + P(rr(18, 16, 48, 60, 14), lt(TEAL, .15), 0) + P(circ(70, 64, 18), YEL, 1) + flat(circ(70, 64, 10), "#FFFFFF", .6) + line("M82,76 L94,88", dk(YEL, .3), 6)


def mode_what():
    o = ""
    for i, (x, c) in enumerate(((6, PINK), (34, SKY), (62, YEL))):
        o += P(rr(x, 18 + (i % 2) * 6, 30, 42, 9), c, 1)
    return o + sparkle(50, 12, 8, ORA)


def mode_route():
    o = ""
    for i, (x, y) in enumerate(((14, 70), (34, 52), (54, 66), (74, 46))):
        o += group(footprint(), x, y - 20, .8, rot=20 if i % 2 else -10)
    return P(circ(14, 20, 10), TEAL, 1) + P(circ(84, 18, 10), ORA, 1) + o


def mode_self():
    """明天還記得嗎？: a hand hiding something in a box, and the moon of the night between."""
    moon_ = P(circ(78, 22, 13), YEL, 1) + flat(circ(84, 17, 11), "#FFFFFF", 1)
    return P(rr(8, 50, 84, 40, 14), LILAC, 1) + P(smooth([(38, 52), (34, 20), (42, 8), (50, 20), (52, 36), (62, 30), (66, 40), (56, 54)]), "#FBE0CB", 1) + moon_


def mode_missing():
    """少了什麼？: three things in a row, one gone (a dashed place) and a sparkle."""
    o = P(rr(4, 30, 28, 40, 9), PINK, 1) + P(rr(68, 30, 28, 40, 9), SKY, 1)
    o += line(rr(36, 30, 28, 40, 9).d, dk(YEL, .2), 3, dash=(5, 5))
    return o + sparkle(50, 50, 9, ORA) + sparkle(50, 16, 6, YEL)


def mode_swap():
    """誰換位置了？: two things and the arrows of their swap."""
    o = P(circ(24, 62, 16), RED, 1) + P(rr(62, 46, 30, 32, 9), TEAL, 1)
    o += line("M26,38 Q50,8 74,34", ORA, 5) + P(poly([(66, 30), (80, 28), (76, 42)]), ORA, 0)
    o += line("M72,88 Q50,98 28,86", ORA, 5) + P(poly([(36, 92), (22, 90), (28, 78)]), ORA, 0)
    return o


CARDS = {
    "treasure": lambda: P(rr(14, 40, 72, 44, 14), "#D9A85A", 2) + P(smooth([(12, 44), (24, 22), (76, 22), (88, 44)]), dk("#D9A85A", .06), 0) + sparkle(50, 14, 9, YEL),
    "school": lambda: P(rr(18, 22, 64, 64, 18), RED, 2) + P(rr(30, 10, 40, 22, 10), dk(RED, .15), 0) + flat(rr(30, 44, 40, 16, 6), "#FFFFFF", .8),
    "toys": lambda: P(rr(14, 46, 72, 40, 14), YEL, 2) + P(circ(36, 38, 12), RED, 1) + P(rr(52, 24, 22, 22, 6), GRN, 1),
    "route": lambda: P(rr(10, 40, 34, 46, 10), PINK, 1) + P(poly([(6, 44), (27, 24), (48, 44)]), CORAL, 0) + group(footprint(), 54, 52, .9) + group(footprint(), 72, 30, .9, rot=20),
    "table": lambda: P(rr(8, 50, 84, 12, 5), WOOD, 2) + P(circ(26, 40, 10), RED, 0) + P(rr(44, 28, 14, 22, 5), TEAL, 0) + P(circ(74, 42, 8), YEL, 0) + line("M16,62 V88 M84,62 V88", dk(WOOD, .2), 5),
    "shop": lambda: P(rr(14, 30, 72, 44, 12), BLUE, 2) + line("M14,30 L6,14", GREY, 4) + P(circ(30, 84, 8), "#6E7280", 0) + P(circ(70, 84, 8), "#6E7280", 0),
    "talk": lambda: P(rr(8, 14, 60, 40, 16), "#FFFFFF", 1) + P(rr(36, 46, 56, 36, 16), lt(TEAL, .2), 1) + "".join(flat(circ(x, 34, 4), GREY) for x in (24, 38, 52)),
    "eyes": lambda: P(circ(32, 50, 22), "#FFFFFF", 1) + P(circ(70, 50, 22), "#FFFFFF", 1) + kit.eye(34, 52, 9) + kit.eye(72, 52, 9),
}


def build():
    kit.STYLE = "soft"
    n = 0

    def w(rel, ww, hh, body):
        nonlocal n
        kit.write(rel, ww, hh, body)
        n += 1

    kit.start()
    w("ui/map", MAP_W, MAP_H, map_bg())
    for pid, fn in (("home", palace_home), ("grandma", palace_grandma), ("zoo", palace_zoo), ("market", palace_market), ("castle", palace_castle), ("sea", palace_sea)):
        kit.start()
        kit.STYLE = {"home": "box", "grandma": "box", "zoo": "balloon", "market": "balloon", "castle": "stitch", "sea": "stitch"}[pid]
        w(f"ui/palace_{pid}", 120, 110, group(fn(), 0, 6))
    kit.STYLE = "soft"
    for name, ww, hh, fn in (("door_closed", 80, 92, door_closed), ("nut", 40, 40, nut), ("tree", 200, 300, tree), ("moon", 60, 60, moon), ("sun", 120, 120, sun),
                             ("star", 24, 24, star), ("basket", 100, 76, basket), ("footprint", 26, 32, footprint),
                             ("arrow_left", 50, 40, lambda: arrow(True)), ("arrow_right", 50, 40, lambda: arrow(False)),
                             ("mode_where", 100, 100, mode_where), ("mode_what", 100, 100, mode_what), ("mode_route", 100, 100, mode_route), ("mode_self", 100, 100, mode_self),
                             ("mode_missing", 100, 100, mode_missing), ("mode_swap", 100, 100, mode_swap)):
        kit.start()
        w(f"ui/{name}", ww, hh, fn())
    for name, fn in CARDS.items():
        kit.start()
        w(f"ui/card_{name}", 100, 100, fn())
    lines = ["// Written by design/art/ui.py (python3 build.py ui): do not edit by hand.", "",
             "/// The map picture's width / height, and where each palace stands on it (0..1).",
             f"const mapAspect = {MAP_W} / {MAP_H};", "", "const mapSpots = <String, (double, double)>{"]
    for k, (x, y) in SPOTS.items():
        lines.append(f"  '{k}': ({x}, {y}),")
    lines.append("};")
    (kit.ROOT / "app" / "lib" / "app" / "map_layout.dart").write_text("\n".join(lines) + "\n")
    print(f"ui: {n} files, map_layout.dart")
