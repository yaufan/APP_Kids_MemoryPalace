"""Design-stage sketches for the memory-palace app (記憶宮殿 / method of loci for ages 2½-6).

    python3 make_mockups.py          # writes docs/mockups/*.png (needs Node.js + Playwright's Chromium)
    python3 make_mockups.py 3        # only one page: 0 = first style page, k = cute style page, 1..10 = a screen, c = contact sheet

Every picture is drawn here as SVG by code: no outside pictures, no emoji. Words use the font jf open 粉圓 2.1,
taken from a sibling app's checkout. render.js turns each page into a PNG with Playwright's Chromium at 390x844,
device scale 2.

    0_畫風選擇.png     the same room corner (a shoe cabinet with a banana asleep inside, a sock on the sofa, a lamp,
                       the guide squirrel) in three styles: A 紙箱屋風 (recommended), B 鐵皮玩具風, C 糖霜餅乾風.
                       The user wanted something cuter and picked none of them.
    0_畫風選擇_可愛.png second round, all cute (round shapes, pastel paint, big eyes, faces and blush on the furniture):
                       A 圓圓紙箱屋 (recommended), B 氣球屋 (balloon), C 刺繡布章 (embroidered patch).
                       Screens 1-10 are drawn in the cute A (CUTE = True, STYLE = "box").
    1_地圖.png         home: six palaces on a map, the guide 松果 (a red-bellied squirrel)
    2_藏東西.png       the squirrel hides three things in the living room, each with a silly picture
    3_關燈了.png       the doors close and the light dims: 「襪子在哪裡？」 tap the place
    4_偷看一下.png     a miss is only a peek: the right door opens a crack
    5_這裡有什麼.png   「沙發上面是什麼？」 pick one of three pictures
    6_照路線走.png     (5-6) walk the same route through the rooms and bring each thing back in order
    7_自己藏.png       (5-6) the child hides things; 松果 asks about them later in the sitting
    8_休息.png         松果 sleeps in its tree hole: 「換你去做了！」 and a 回真實生活 card
    9_家長模式.png     settings and gentle progress (how many things are remembered comfortably, never a score)
    10_排我的家.png    the parent arranges 「我的家」 from preset rooms and furniture
    contact_sheet.png  screens 1-10 small, with titles

All three styles use only what a flutter_svg file can draw (paths, linear/radial gradients, clipPath, opacity,
transforms; no filter, mask, pattern, style, text or image element):
「紙箱屋風」 (box): each piece is cut from corrugated cardboard and painted with poster paint. A kraft-brown copy of
the shape moved 3 px down is the cut edge, with the flutes drawn as short vertical lines clipped to it; the
painted face is matte with two or three lighter brush patches clipped in; brown tape strips hold things together.
「鐵皮玩具風」 (tin): a printed tin toy. The face is a bright gradient with a sharp white glint band; a dark rolled
edge, a light inner edge, rivets on the bigger pieces and a faint printed dot pattern clipped inside.
「氣球屋」 (balloon): an opaque puffy gradient, a long curved white shine and a dot of light clipped in, faint
twist creases on wide pieces, a thin same-colour edge.
「刺繡布章」 (stitch): flat colour with fine diagonal satin-stitch threads clipped in (one path), a thick wrapped
edge with a light dashed stitch on top of it.
「糖霜餅乾風」 (cookie): each piece is an iced biscuit. The biscuit is the shape stroked wide in baked brown
underneath; the icing is the shape in a pastel colour with a glossy highlight clipped in and a piped edge.
"""
import hashlib
import math
import os
import pathlib
import subprocess
import sys
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
FONT = next(iter(sorted(pathlib.Path("/home/user").glob("app_kids_*/app/assets/fonts/jf-openhuninn-2.1.ttf"))), None)
if FONT is None:
    sys.exit("font jf-openhuninn-2.1.ttf not found in a sibling app's checkout")
SCRATCH = pathlib.Path("/dev/shm") if pathlib.Path("/dev/shm").is_dir() else pathlib.Path(tempfile.gettempdir())
W, H = 390, 844

# ---------------------------------------------------------------- colours
INK = "#4A3B33"
SOFT = "#8A786B"
WHITE = "#FFFDF8"
CREAM = "#FFF7E8"
KRAFT = "#CFA36B"
KRAFT_D = "#A9783F"
KRAFT_L = "#E4C391"
WALL = "#F3E4C8"
WALL2 = "#E9D4AE"
FLOOR = "#D6AF80"
RED = "#E3604E"
ORA = "#F0904A"
YEL = "#F5C842"
GRN = "#6DB36A"
TEAL = "#4DB3A6"
BLUE = "#4F8ED8"
LILAC = "#A995DA"
PINK = "#F3A6B6"
CORAL = "#EA8466"
SQ = "#9A7A63"
RUF = "#D8743F"
MUZZLE = "#F1E2CC"
NIGHT = "#22284A"
CHEEK = "#FFA8B4"
SKIN = "#FBE0CB"
GREY = "#D9D2C8"
DARK = "#3A2C26"
COOKIE = "#D9A25E"
PAPER = {"box": "#F6ECDA", "tin": "#EEF1F4", "cookie": "#FBEFE2"}
STYLE = "box"        # first round: A 紙箱屋風, B "tin" 鐵皮玩具風, C "cookie" 糖霜餅乾風 (the user picked none: wants cute)
CUTE = False         # second round (可愛): rounder corners, pastel paint, big eyes, faces and blush on the furniture
PAPER.update({"balloon": "#FCEBF0", "stitch": "#F2EADC"})


# ---------------------------------------------------------------- defs registry and small maths
class Defs:
    def __init__(self):
        self.d = {}

    def add(self, key, svg):
        self.d.setdefault(key, svg)
        return key

    def svg(self):
        return "<defs>" + "".join(self.d.values()) + "</defs>"


D = Defs()


def _h(*parts):
    return hashlib.md5("|".join(map(str, parts)).encode()).hexdigest()[:10]


def _rand(seed, i):
    return int(hashlib.md5(f"{seed}|{i}".encode()).hexdigest()[:6], 16) / 0xFFFFFF


def _rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mixc(a, b, t):
    ra, rb = _rgb(a), _rgb(b)
    return "#%02X%02X%02X" % tuple(round(ra[i] + (rb[i] - ra[i]) * t) for i in range(3))


def darker(c, t=.25):
    return mixc(c, "#2A1A10", t)


def lighter(c, t=.35):
    return mixc(c, "#FFFFFF", t)


def lg(stops, x1=0, y1=0, x2=0, y2=1):
    k = "lg" + _h(stops, x1, y1, x2, y2)
    D.add(k, f'<linearGradient id="{k}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">' + "".join(f'<stop offset="{o}" stop-color="{c}"/>' for o, c in stops) + "</linearGradient>")
    return f"url(#{k})"


def rg(stops):
    k = "rg" + _h(stops)
    D.add(k, f'<radialGradient id="{k}">' + "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops) + "</radialGradient>")
    return f"url(#{k})"


# ---------------------------------------------------------------- shapes: a path string with its bounding box
class Sh:
    def __init__(self, d, b):
        self.d, self.b = d, b


def poly(pts):
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    return Sh("M" + " L".join(f"{x:.1f},{y:.1f}" for x, y in pts) + "Z", (min(xs), min(ys), max(xs), max(ys)))


def rr(x, y, w, h, r=6, exact=False):
    if CUTE and not exact:
        r = max(r, min(w, h) * .3)
    r = max(0.1, min(r, w / 2, h / 2))
    d = (f"M{x + r:.1f},{y:.1f} h{w - 2 * r:.1f} a{r},{r} 0 0 1 {r},{r} v{h - 2 * r:.1f} a{r},{r} 0 0 1 {-r},{r} "
         f"h{-(w - 2 * r):.1f} a{r},{r} 0 0 1 {-r},{-r} v{-(h - 2 * r):.1f} a{r},{r} 0 0 1 {r},{-r}Z")
    return Sh(d, (x, y, x + w, y + h))


def circ(cx, cy, r):
    return Sh(f"M{cx - r:.1f},{cy:.1f} a{r},{r} 0 1 0 {2 * r},0 a{r},{r} 0 1 0 {-2 * r},0Z", (cx - r, cy - r, cx + r, cy + r))


def ell(cx, cy, rx, ry):
    return Sh(f"M{cx - rx:.1f},{cy:.1f} a{rx},{ry} 0 1 0 {2 * rx},0 a{rx},{ry} 0 1 0 {-2 * rx},0Z", (cx - rx, cy - ry, cx + rx, cy + ry))


def smooth(pts, closed=True):
    """A smooth curve through points (Catmull-Rom as cubic beziers)."""
    n = len(pts)
    out = [f"M{pts[0][0]:.1f},{pts[0][1]:.1f}"]
    for i in (range(n) if closed else range(n - 1)):
        p0, p1, p2, p3 = pts[(i - 1) % n], pts[i], pts[(i + 1) % n], pts[(i + 2) % n]
        if not closed:
            p0, p3 = pts[max(i - 1, 0)], pts[min(i + 2, n - 1)]
        c1 = (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6)
        c2 = (p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6)
        out.append(f"C{c1[0]:.1f},{c1[1]:.1f} {c2[0]:.1f},{c2[1]:.1f} {p2[0]:.1f},{p2[1]:.1f}")
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    return Sh(" ".join(out) + ("Z" if closed else ""), (min(xs), min(ys), max(xs), max(ys)))


def blob(cx, cy, rx, ry, bumps=7, amp=.09, seed=0):
    pts = []
    for i in range(bumps * 2):
        a = 2 * math.pi * i / (bumps * 2)
        k = 1 + (amp if i % 2 == 0 else -amp * .4) + (_rand(seed, i) - .5) * .05
        pts.append((cx + rx * k * math.cos(a), cy + ry * k * math.sin(a)))
    return smooth(pts)


def _clip(sh):
    k = "cp" + _h(sh.d)
    D.add(k, f'<clipPath id="{k}"><path d="{sh.d}"/></clipPath>')
    return k


# ---------------------------------------------------------------- the three ways to draw one solid piece
def box_piece(sh, col, shade=1, thick=True, extra=""):
    """紙箱屋: corrugated cardboard painted with poster paint; the cut edge shows the kraft flutes."""
    x0, y0, x1, y1 = sh.b
    w, h = max(1, x1 - x0), max(1, y1 - y0)
    k = _clip(sh)
    o = []
    if shade:
        o.append(f'<path d="{sh.d}" fill="#5A3A1E" opacity=".14" transform="translate(2 {3 + 2.5 * shade})"{extra}/>')
    if thick:
        step = 2.6
        fl = "".join(f"M{x0 + i * step:.1f},{y0:.1f}V{y1 + 1:.1f}" for i in range(int(w / step) + 2))
        o.append(f'<g transform="translate(0 3.4)"{extra}><path d="{sh.d}" fill="{KRAFT}"/>'
                 f'<g clip-path="url(#{k})"><path d="{fl}" stroke="{KRAFT_D}" stroke-width=".9" opacity=".7"/></g>'
                 f'<path d="{sh.d}" fill="none" stroke="{KRAFT_D}" stroke-width=".8" opacity=".7"/></g>')
    o.append(f'<path d="{sh.d}" fill="{col}"{extra}/>')
    g = [f'<g clip-path="url(#{k})"{extra}>']
    for i in range(3 if w * h > 900 else 1):
        bx, by = x0 + w * (.15 + .7 * _rand(sh.d, i)), y0 + h * (.15 + .7 * _rand(sh.d, i + 5))
        g.append(f'<path d="{blob(bx, by, w * (.18 + .12 * _rand(sh.d, i + 9)), h * (.12 + .08 * _rand(sh.d, i + 3)), 5, .14, i).d}" fill="{lighter(col, .16)}" opacity=".55"/>')
    if w * h > 1400:
        for i in range(2):
            sx = x0 + w * (.1 + .8 * _rand(sh.d, i + 40))
            sy = y0 + h * (.2 + .6 * _rand(sh.d, i + 41))
            g.append(f'<path d="M{sx:.1f},{sy:.1f} q{w * .08:.1f},-2 {w * .18:.1f},1" stroke="{darker(col, .12)}" stroke-width="1.6" fill="none" opacity=".35" stroke-linecap="round"/>')
    g.append("</g>")
    o.append("".join(g))
    o.append(f'<path d="{sh.d}" fill="none" stroke="{darker(col, .38)}" stroke-width="1" stroke-opacity=".45" stroke-linejoin="round"{extra}/>')
    return "".join(o)


def tin_piece(sh, col, shade=1, thick=True, extra=""):
    """鐵皮玩具: printed tinplate with a glint band, a rolled edge, rivets and a faint printed pattern."""
    x0, y0, x1, y1 = sh.b
    w, h = max(1, x1 - x0), max(1, y1 - y0)
    k = _clip(sh)
    col = mixc(col, "#FF2A55", .06)
    o = []
    if shade:
        o.append(f'<path d="{sh.d}" fill="#203040" opacity=".18" transform="translate(2 {2.5 + 2 * shade})"{extra}/>')
    glint = lg([(0, lighter(col, .22)), (.38, col), (.47, lighter(col, .62)), (.53, lighter(col, .1)), (1, darker(col, .22))], 0, 0, 1, 1)
    o.append(f'<path d="{sh.d}" fill="{glint}"{extra}/>')
    g = [f'<g clip-path="url(#{k})"{extra}>']
    if w * h > 1500:
        dd = "".join(f'M{x0 + 4 + c * 9 + (4.5 if r % 2 else 0):.1f},{y0 + 4 + r * 9:.1f}h.1' for r in range(int(h / 9) + 1) for c in range(int(w / 9) + 1))
        g.append(f'<path d="{dd}" stroke="{lighter(col, .45)}" stroke-width="2.6" stroke-linecap="round" opacity=".35"/>')
    g.append(f'<path d="{sh.d}" fill="none" stroke="#FFFFFF" stroke-width="2" opacity=".5" transform="translate(1.2 1.2)"/></g>')
    o.append("".join(g))
    o.append(f'<path d="{sh.d}" fill="none" stroke="{darker(col, .5)}" stroke-width="2.2" stroke-linejoin="round"{extra}/>')
    if w > 34 and h > 34:
        for rx, ry in ((x0 + 6, y0 + 6), (x1 - 6, y0 + 6), (x0 + 6, y1 - 6), (x1 - 6, y1 - 6)):
            o.append(f'<circle cx="{rx:.1f}" cy="{ry:.1f}" r="1.8" fill="{lighter(col, .5)}" stroke="{darker(col, .45)}" stroke-width=".7"{extra}/>')
    return "".join(o)


def cookie_piece(sh, col, shade=1, thick=True, extra=""):
    """糖霜餅乾: a baked biscuit rim, smooth pastel icing with a glossy highlight and a piped edge."""
    x0, y0, x1, y1 = sh.b
    w, h = max(1, x1 - x0), max(1, y1 - y0)
    k = _clip(sh)
    ice = lighter(col, .22)
    o = []
    if shade:
        o.append(f'<path d="{sh.d}" fill="#6A3A1A" opacity=".14" stroke="#6A3A1A" stroke-opacity=".14" stroke-width="7" transform="translate(2 {3 + 2 * shade})"{extra}/>')
    rim = 7 if min(w, h) > 14 else 4
    o.append(f'<path d="{sh.d}" fill="{COOKIE}" stroke="{darker(COOKIE, .18)}" stroke-width="{rim}" stroke-linejoin="round" transform="translate(0 1.6)"{extra}/>')
    o.append(f'<path d="{sh.d}" fill="{COOKIE}" stroke="{COOKIE}" stroke-width="{rim}" stroke-linejoin="round"{extra}/>')
    o.append(f'<path d="{sh.d}" fill="{ice}"{extra}/>')
    g = [f'<g clip-path="url(#{k})"{extra}>']
    g.append(f'<path d="{ell(x0 + w * .34, y0 + h * .26, w * .34, h * .2).d}" fill="#FFFFFF" opacity=".38"/>')
    g.append(f'<path d="{sh.d}" fill="none" stroke="{darker(ice, .1)}" stroke-width="3" opacity=".35" transform="translate(-1 -1.4)"/></g>')
    o.append("".join(g))
    o.append(f'<path d="{sh.d}" fill="none" stroke="{lighter(col, .55)}" stroke-width="2" stroke-linejoin="round"{extra}/>')
    return "".join(o)


def balloon_piece(sh, col, shade=1, thick=True, extra=""):
    """氣球屋: blown-up latex balloons: opaque and puffy, a long curved shine, a small dot of light, twist creases."""
    x0, y0, x1, y1 = sh.b
    w, h = max(1, x1 - x0), max(1, y1 - y0)
    k = _clip(sh)
    o = []
    if shade:
        o.append(f'<path d="{sh.d}" fill="#7A3A5A" opacity=".13" transform="translate(1.5 {3 + 2 * shade})"{extra}/>')
    o.append(f'<path d="{sh.d}" fill="{lg([(0, lighter(col, .28)), (.55, col), (1, darker(col, .16))], 0, 0, .35, 1)}"{extra}/>')
    g = [f'<g clip-path="url(#{k})"{extra}>']
    if w > 60 and h > 20:
        for i in range(1, int(w / 46) + 1):
            cx = x0 + i * w / (int(w / 46) + 1)
            g.append(f'<path d="M{cx:.1f},{y0 - 2:.1f} q-3,{h / 2:.1f} 0,{h + 4:.1f}" stroke="{darker(col, .22)}" stroke-width="1.6" fill="none" opacity=".45"/>')
    sx, sy = x0 + w * .2, y0 + h * .22
    g.append(f'<path d="M{sx:.1f},{sy + h * .32:.1f} Q{sx:.1f},{sy:.1f} {sx + w * .3:.1f},{sy - h * .04:.1f}" stroke="#FFFFFF" stroke-width="{max(1.6, min(w, h) * .09):.1f}" fill="none" stroke-linecap="round" opacity=".75"/>')
    g.append(f'<circle cx="{sx + w * .42:.1f}" cy="{sy - h * .02:.1f}" r="{max(.8, min(w, h) * .035):.1f}" fill="#FFFFFF" opacity=".8"/></g>')
    o.append("".join(g))
    o.append(f'<path d="{sh.d}" fill="none" stroke="{darker(col, .2)}" stroke-width="1.2" stroke-opacity=".6" stroke-linejoin="round"{extra}/>')
    return "".join(o)


def stitch_piece(sh, col, shade=1, thick=True, extra=""):
    """刺繡布章: an embroidered patch: satin stitches as fine parallel threads, a thick wrapped (merrowed) edge."""
    x0, y0, x1, y1 = sh.b
    w, h = max(1, x1 - x0), max(1, y1 - y0)
    k = _clip(sh)
    o = []
    if shade:
        o.append(f'<path d="{sh.d}" fill="#5A4A3A" opacity=".14" stroke="#5A4A3A" stroke-opacity=".14" stroke-width="4" transform="translate(1.5 {2.5 + 1.5 * shade})"{extra}/>')
    o.append(f'<path d="{sh.d}" fill="{col}"{extra}/>')
    n = int((w + h) / 2.4) + 2
    th = "".join(f"M{x0 - h + i * 2.4:.1f},{y1 + 1:.1f}L{x0 + i * 2.4:.1f},{y0 - 1:.1f}" for i in range(n))
    o.append(f'<g clip-path="url(#{k})"{extra}><path d="{th}" stroke="{lighter(col, .3)}" stroke-width=".9" opacity=".55"/>'
             f'<path d="{ell(x0 + w * .35, y0 + h * .3, w * .3, h * .18).d}" fill="#FFFFFF" opacity=".16"/></g>')
    ew = 4.2 if min(w, h) > 16 else 2.6
    o.append(f'<path d="{sh.d}" fill="none" stroke="{darker(col, .14)}" stroke-width="{ew}" stroke-linejoin="round"{extra}/>')
    o.append(f'<path d="{sh.d}" fill="none" stroke="{lighter(col, .4)}" stroke-width="{ew}" stroke-dasharray=".9 1.5" stroke-linejoin="round" opacity=".7"{extra}/>')
    return "".join(o)


def piece(sh, col, shade=1, thick=True, extra=""):
    if CUTE:
        col = mixc(col, "#FFFFFF", .22)
    return {"box": box_piece, "tin": tin_piece, "cookie": cookie_piece, "balloon": balloon_piece, "stitch": stitch_piece}[STYLE](sh, col, shade, thick, extra)


def kface(cx, cy, s=1.0, mood="smile"):
    """A face on a piece of furniture (only in the cute round)."""
    if not CUTE:
        return ""
    r, dx = 4.4 * s, 11 * s
    o = eye(cx - dx, cy, r) + eye(cx + dx, cy, r)
    if mood == "sleep":
        o = sleep_eye(cx - dx, cy, r) + sleep_eye(cx + dx, cy, r)
    o += smile(cx, cy + 6 * s, 3 * s, mood == "happy")
    return o + cheeks(cx, cy + 5 * s, dx + 4 * s, 3.2 * s)


def flat(sh, col, extra=""):
    return f'<path d="{sh.d}" fill="{col}"{extra}/>'


def stroke(d, col, w, dash=None, op=1.0, cap="round"):
    da = f' stroke-dasharray="{dash[0]} {dash[1]}"' if dash else ""
    return f'<path d="{d}" fill="none" stroke="{col}" stroke-opacity="{op}" stroke-width="{w}" stroke-linecap="{cap}" stroke-linejoin="round"{da}/>'


def place(x, y, s, fn, *a, rot=0.0, flip=False, **kw):
    t = f"translate({x:.1f} {y:.1f})" + (f" rotate({rot})" if rot else "") + (f" scale({-s if flip else s} {s})" if (s != 1 or flip) else "")
    return f'<g transform="{t}">{fn(*a, **kw)}</g>'


def tape(x, y, w=34, rot=-8):
    """A strip of brown packing tape (only in the cardboard style)."""
    if STYLE != "box":
        return ""
    pts = [(0, 0)] + [(w * i / 6, -1.5 if i % 2 else 0) for i in range(1, 6)] + [(w, 0), (w, 12)] + [(w - w * i / 6, 13.5 if i % 2 else 12) for i in range(1, 6)] + [(0, 12)]
    return f'<g transform="translate({x} {y}) rotate({rot})">{flat(poly(pts), "#E3C894", " opacity=\".8\"")}{stroke(f"M2,3 H{w - 2}", "#FFFFFF", 1.2, op=.45)}</g>'


# ---------------------------------------------------------------- words
def tx(x, y, s, size=16, color=INK, anchor="middle", extra=""):
    return f'<text x="{x:.1f}" y="{y:.1f}" font-size="{size}" fill="{color}" text-anchor="{anchor}" font-family="Huninn, sans-serif" {extra}>{s}</text>'


def txo(x, y, s, size, color, ol="#FFFFFF", ow=6, anchor="middle"):
    return tx(x, y, s, size, color, anchor, f'stroke="{ol}" stroke-width="{ow}" stroke-linejoin="round" paint-order="stroke"')


# ---------------------------------------------------------------- faces
def eye(cx, cy, r):
    if CUTE:
        r = r * 1.3
        return (f'<circle cx="{cx}" cy="{cy}" r="{r:.1f}" fill="{DARK}"/><circle cx="{cx + r * .35:.1f}" cy="{cy - r * .38:.1f}" r="{r * .38:.1f}" fill="#FFFFFF"/>'
                f'<circle cx="{cx - r * .35:.1f}" cy="{cy + r * .4:.1f}" r="{r * .16:.1f}" fill="#FFFFFF"/>')
    return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{DARK}"/><circle cx="{cx + r * .35:.1f}" cy="{cy - r * .4:.1f}" r="{r * .35:.1f}" fill="#FFFFFF"/>'


def happy_eye(cx, cy, r):
    return stroke(f"M{cx - r},{cy + r * .3} q{r},{-r * 1.4} {2 * r},0", DARK, max(1.6, r * .55))


def sleep_eye(cx, cy, r):
    return stroke(f"M{cx - r},{cy - r * .2} q{r},{r * 1.2} {2 * r},0", DARK, max(1.4, r * .5))


def cheeks(cx, cy, dx, r):
    return f'<ellipse cx="{cx - dx}" cy="{cy}" rx="{r}" ry="{r * .65:.1f}" fill="{CHEEK}" opacity=".75"/><ellipse cx="{cx + dx}" cy="{cy}" rx="{r}" ry="{r * .65:.1f}" fill="{CHEEK}" opacity=".75"/>'


def smile(cx, cy, w, open_=False):
    if open_:
        return f'<path d="M{cx - w},{cy} q{w},{w * 1.5} {2 * w},0Z" fill="#B5453E"/>'
    return stroke(f"M{cx - w},{cy} q{w},{w * .9} {2 * w},0", DARK, max(1.4, w * .35))


def face(cx, cy, s=1.0, mood="smile"):
    r, dx = 2.6 * s, 6.5 * s
    if mood == "sleep":
        o = sleep_eye(cx - dx, cy, r) + sleep_eye(cx + dx, cy, r) + stroke(f"M{cx - 2 * s},{cy + 6 * s} q{2 * s},{1.4 * s} {4 * s},0", DARK, 1.2 * s)
    elif mood == "happy":
        o = happy_eye(cx - dx, cy, r) + happy_eye(cx + dx, cy, r) + smile(cx, cy + 5 * s, 3.4 * s, True)
    elif mood == "cold":
        o = eye(cx - dx, cy, r) + eye(cx + dx, cy, r) + stroke(f"M{cx - 4 * s},{cy + 7 * s} l2,-1.5 l2,1.5 l2,-1.5 l2,1.5", DARK, 1.1 * s)
    elif mood == "wow":
        o = eye(cx - dx, cy, r) + eye(cx + dx, cy, r) + f'<ellipse cx="{cx}" cy="{cy + 7 * s:.1f}" rx="{2.2 * s:.1f}" ry="{2.8 * s:.1f}" fill="#B5453E"/>'
    else:
        o = eye(cx - dx, cy, r) + eye(cx + dx, cy, r) + smile(cx, cy + 5 * s, 3 * s)
    return o + cheeks(cx, cy + 4 * s, dx + 3 * s, 2.4 * s)


def zzz(x, y, s=1.0, col="#7C8DB5"):
    return tx(x, y, "Z", 13 * s, col, extra='font-weight="bold"') + tx(x + 9 * s, y - 10 * s, "z", 10 * s, col) + tx(x + 16 * s, y - 18 * s, "z", 8 * s, col)


def shiver(x, y):
    return stroke(f"M{x},{y} q-4,6 0,12 M{x + 6},{y - 2} q-4,6 0,12", "#7FB6E0", 1.6)


# ---------------------------------------------------------------- the guide: 松果, a red-bellied squirrel (feet at 0,0)
def squirrel(mood="smile", holding=None, wave=False):
    o = []
    tail = smooth([(6, -8), (34, -14), (52, -44), (50, -86), (30, -112), (8, -108), (12, -92), (30, -84), (34, -54), (18, -26)])
    o.append(piece(tail, SQ, shade=1))
    o.append(piece(smooth([(30, -110), (16, -104), (18, -94), (32, -92), (42, -102)]), lighter(SQ, .35), shade=0, thick=False))
    o.append(piece(ell(-10, -3, 10, 4.5), darker(SQ, .1), shade=0))
    o.append(piece(ell(10, -3, 10, 4.5), darker(SQ, .1), shade=0))
    o.append(piece(ell(0, -30, 22, 27), SQ, shade=1))
    o.append(piece(ell(0, -25, 13, 18), RUF, shade=0, thick=False))
    o.append(piece(ell(-12, -96, 6, 9), SQ, shade=0) + piece(ell(12, -96, 6, 9), SQ, shade=0))
    o.append(flat(ell(-12, -94, 3, 5), PINK) + flat(ell(12, -94, 3, 5), PINK))
    o.append(piece(circ(0, -72, 23), SQ, shade=1))
    o.append(piece(ell(0, -62, 12, 9), MUZZLE, shade=0, thick=False))
    if mood == "sleep":
        o.append(sleep_eye(-8, -76, 3.2) + sleep_eye(8, -76, 3.2))
    elif mood == "happy":
        o.append(happy_eye(-8, -76, 3.4) + happy_eye(8, -76, 3.4))
    else:
        o.append(eye(-8, -75, 3.6) + eye(8, -75, 3.6))
    o.append(f'<ellipse cx="0" cy="-66" rx="3" ry="2.2" fill="{DARK}"/>')
    if mood in ("talk", "happy"):
        o.append(smile(0, -61, 3.6, True))
    elif mood != "sleep":
        o.append(smile(0, -61, 3.2))
    o.append(cheeks(0, -64, 14, 3.4))
    if holding:
        o.append(place(0, -44, .8, holding))
        o.append(piece(ell(-12, -42, 6, 5), SQ, shade=0) + piece(ell(12, -42, 6, 5), SQ, shade=0))
    elif wave:
        o.append(piece(ell(-16, -38, 6, 8), SQ, shade=0) + piece(ell(22, -56, 6, 8), SQ, shade=0))
    else:
        o.append(piece(ell(-12, -38, 6, 7), SQ, shade=0) + piece(ell(12, -38, 6, 7), SQ, shade=0))
    return "".join(o)


# ---------------------------------------------------------------- the things to remember (centred at 0,0, about 44 px)
def banana(mood=None):
    sh = smooth([(-22, -6), (-10, 8), (8, 10), (22, -4), (20, -8), (6, 2), (-8, 0), (-18, -10)])
    o = piece(sh, YEL) + flat(circ(-20, -9, 2.6), "#7A5A2A") + flat(circ(21, -6, 2.4), "#7A5A2A")
    if mood:
        o += face(0, 2, .65, mood)
    return o


def sock(mood=None):
    sh = smooth([(-8, -20), (8, -20), (8, 2), (18, 8), (16, 18), (-2, 16), (-10, 8)])
    o = piece(sh, BLUE)
    k = _clip(sh)
    o += f'<g clip-path="url(#{k})"><rect x="-12" y="-16" width="24" height="4" fill="#FFFFFF" opacity=".85"/><rect x="-12" y="-9" width="24" height="4" fill="#FFFFFF" opacity=".85"/></g>'
    o += piece(rr(-9, -24, 18, 6, 3), lighter(BLUE, .3), shade=0, thick=False)
    if mood:
        o += face(0, 2, .6, mood)
    return o


def ball(mood=None):
    sh = circ(0, 0, 17)
    k = _clip(sh)
    o = piece(sh, RED) + f'<g clip-path="url(#{k})"><path d="M-20,-4 Q0,6 20,-4 L20,4 Q0,14 -20,4Z" fill="#FFFFFF" opacity=".9"/></g>'
    if mood:
        o += face(0, -6, .6, mood)
    return o


def hat(mood=None):
    o = piece(ell(4, 8, 22, 6), darker(ORA, .05)) + piece(smooth([(-16, 8), (-14, -8), (0, -16), (14, -8), (16, 8)]), ORA)
    o += flat(rr(-15, 1, 31, 5, 2), lighter(ORA, .45))
    if mood:
        o += face(0, -4, .55, mood)
    return o


def toothbrush(mood=None):
    o = piece(rr(-22, -3, 34, 7, 3.5), TEAL)
    o += piece(rr(8, -6, 14, 7, 2), "#EAF2F6", shade=0)
    o += "".join(stroke(f"M{10 + i * 3},-6 v-6", "#FFFFFF", 2.2) for i in range(4))
    if mood:
        o += face(-8, 0, .45, mood)
    return o


def duck(mood=None):
    o = piece(smooth([(-18, 4), (-14, 14), (8, 16), (18, 6), (12, -2), (-6, -2)]), YEL)
    o += piece(circ(4, -10, 10), YEL) + piece(ell(15, -8, 6, 3.4), ORA, shade=0)
    o += eye(6, -12, 1.8) if not mood else ""
    if mood == "cold":
        o += eye(6, -12, 1.8) + shiver(-22, -6)
    elif mood == "sleep":
        o += sleep_eye(4, -12, 2.2)
    elif mood:
        o += happy_eye(4, -12, 2.2)
    return o


def cup(mood=None):
    o = piece(rr(-14, -14, 28, 28, 6), PINK)
    o += stroke("M14,-8 q12,0 10,8 q-2,7 -10,6", darker(PINK, .2), 4)
    if mood:
        o += face(0, -2, .55, mood)
    return o


def umbrella(mood=None):
    o = piece(smooth([(-22, 2), (-18, -12), (0, -20), (18, -12), (22, 2), (14, -1), (7, 2), (0, -1), (-7, 2), (-14, -1)]), LILAC)
    o += stroke("M0,0 V16 q0,5 -5,5 q-4,0 -4,-4", darker(LILAC, .4), 2.6)
    if mood:
        o += face(0, -8, .5, mood)
    return o


THINGS = {"香蕉": banana, "襪子": sock, "皮球": ball, "帽子": hat, "牙刷": toothbrush, "小鴨": duck, "杯子": cup, "雨傘": umbrella}


# ---------------------------------------------------------------- furniture (drawn with its feet at 0,0)
def door_panel(x, y, w, h, col, state, side="left"):
    """A door: closed covers the opening, ajar shows a thin slice of light, open swings out to one side."""
    if state == "closed":
        return piece(rr(x, y, w, h, 4), col, shade=0) + f'<circle cx="{x + (w - 8 if side == "left" else 8)}" cy="{y + h / 2}" r="3" fill="{darker(col, .45)}"/>'
    if state == "ajar":
        return (piece(poly([(x, y - 2), (x + w * .8, y + 4), (x + w * .8, y + h - 4), (x, y + h + 2)]), darker(col, .05), shade=0)
                + f'<circle cx="{x + w * .7}" cy="{y + h / 2}" r="3" fill="{darker(col, .45)}"/>')
    sx = x - w * .45 if side == "left" else x + w
    return piece(poly([(sx, y - 6), (x if side == "left" else x + w, y), (x if side == "left" else x + w, y + h), (sx, y + h + 6)]), darker(col, .04), shade=0)


def shoe_cabinet(state="closed", inside=None, col=TEAL):
    top = -108 if CUTE else -92
    o = [piece(rr(-52, top, 104, -top, 6), col, shade=2), kface(0, -97, .8)]
    o.append(flat(rr(-44, -84, 88, 62, 4), darker(col, .32 if CUTE else .55)))
    o.append(f'<rect x="-44" y="-84" width="88" height="62" rx="4" fill="{lg([(0, "#000000"), (1, darker(col, .5))])}" opacity=".25"/>')
    if inside and state == "ajar":
        o.append(f'<path d="M-44,-84 L-16,-84 L-16,-22 L-44,-22Z" fill="{YEL}" opacity=".45"/>')
        o.append(f'<g clip-path="url(#{_clip(rr(-44, -84, 88, 62, 4))})">{place(-24, -50, 1.0, inside)}</g>')
    elif inside:
        o.append(place(0, -48, 1.0, inside))
    if state == "ajar":
        o.append(piece(rr(-15, -86, 60, 66, 3), col, shade=0) + flat(rr(-17, -86, 5, 66, 2), darker(col, .3)) + f'<circle cx="-6" cy="-53" r="3" fill="{darker(col, .45)}"/>')
    elif state == "closed":
        o.append(door_panel(-44, -84, 88, 62, col, "closed"))
    else:
        o.append(door_panel(-44, -84, 44, 62, col, "open", "left"))
    o.append(piece(rr(-46, -16, 92, 10, 3), darker(col, .08), shade=0))
    o.append(tape(-30, -97, 30, -6) if not CUTE else tape(-62, top + 14, 22, -50))
    return "".join(o)


def sofa(on=None, col=CORAL):
    o = [piece(rr(-78, -84, 156, 52, 18), col, shade=2)]
    o.append(piece(rr(-70, -48, 140, 30, 10), lighter(col, .12), shade=0) + kface(36, -36, .75))
    o.append(piece(rr(-86, -60, 24, 52, 10), darker(col, .06), shade=1) + piece(rr(62, -60, 24, 52, 10), darker(col, .06), shade=1))
    o.append(piece(rr(-70, -14, 8, 14, 3), KRAFT_D, shade=0) + piece(rr(62, -14, 8, 14, 3), KRAFT_D, shade=0))
    if on:
        o.append(place(-20, -64, 1.05, on))
    o.append(tape(40, -88, 28, 10))
    return "".join(o)


def lamp(on=True):
    o = []
    if on:
        o.append(f'<ellipse cx="0" cy="-120" rx="70" ry="60" fill="{rg([(0, "#FFE9A8", .7), (1, "#FFE9A8", 0)])}"/>')
    o.append(piece(ell(0, -4, 20, 5), darker(KRAFT, .1), shade=1))
    o.append(piece(rr(-3, -110, 6, 106, 3), KRAFT_D, shade=0))
    o.append(piece(smooth([(-28, -102), (28, -102), (18, -142), (-18, -142)]) if CUTE else poly([(-26, -102), (26, -102), (16, -140), (-16, -140)]), YEL if on else "#C9B78A", shade=1))
    o.append(kface(0, -118, .75, "smile" if on else "sleep"))
    return "".join(o)


def plant(behind=None):
    o = []
    if behind:
        o.append(place(0, -46, .9, behind))
    for a, l, c in ((-38, 64, GRN), (-12, 78, darker(GRN, .1)), (16, 72, GRN), (40, 58, darker(GRN, .14))):
        ex, ey = l * math.sin(math.radians(a)), -30 - l * math.cos(math.radians(a))
        o.append(piece(smooth([(0, -30), (ex * .5 - 9, (ey - 30) / 2), (ex, ey), (ex * .5 + 9, (ey - 30) / 2)]), c, shade=0))
    o.append(piece(poly([(-26, -36), (26, -36), (19, 0), (-19, 0)]), ORA, shade=2))
    o.append(piece(rr(-29, -42, 58, 9, 3), darker(ORA, .08), shade=0) + kface(0, -20, .75))
    return "".join(o)


def tv_stand():
    o = [piece(rr(-58, -40, 116, 40, 5), lighter(BLUE, .25), shade=2)]
    o.append(piece(rr(-40, -96, 80, 54, 6), "#555B6E", shade=1) + flat(rr(-34, -90, 68, 42, 4), "#8FB7D6") + kface(0, -72, .8))
    o.append(flat(rr(-50, -30, 44, 22, 3), darker(BLUE, .05)) + flat(rr(6, -30, 44, 22, 3), darker(BLUE, .05)))
    return "".join(o)


def fridge(state="closed", inside=None):
    col = "#BFE0E6"
    o = [piece(rr(-40, -176, 80, 176, 10), col, shade=2)]
    o.append(stroke("M-36,-122 H36", darker(col, .3), 2) + kface(0, -150, .9))
    if state != "closed":
        o.append(flat(rr(-34, -116, 68, 108, 5), "#F6FBFC"))
        o.append(stroke("M-34,-80 H34 M-34,-44 H34", "#CFE3E8", 3))
        if inside:
            o.append(place(0, -96, .95, inside))
        o.append(door_panel(-34, -116, 68, 108, col, "open", "right"))
    for y in (-150, -98):
        o.append(piece(rr(26, y, 6, 24, 3), darker(col, .25), shade=0))
    return "".join(o)


def rice_cooker():
    col = "#7DBE95"
    o = [piece(rr(-30, -46, 60, 46, 12), col, shade=2)]
    o.append(piece(ell(0, -48, 28, 9), lighter(col, .15), shade=0))
    o.append(piece(rr(-6, -62, 12, 10, 4), darker(col, .25), shade=0))
    o.append(piece(rr(-40, -34, 12, 7, 3), darker(col, .2), shade=0) + piece(rr(28, -34, 12, 7, 3), darker(col, .2), shade=0))
    o.append(kface(0, -26, .8) if CUTE else piece(rr(-8, -20, 16, 10, 3), "#F6E9D2", shade=0))
    return "".join(o)


def table(w=120):
    o = [piece(rr(-w / 2 + 8, -60, 9, 60, 3), KRAFT_D, shade=0), piece(rr(w / 2 - 17, -60, 9, 60, 3), KRAFT_D, shade=0)]
    o.append(piece(rr(-w / 2, -70, w, 14, 5), KRAFT_L, shade=2))
    return "".join(o)


def bed(on=None):
    o = [piece(rr(-98, -92, 20, 92, 6), LILAC, shade=1)]
    o.append(piece(rr(-90, -46, 186, 36, 8), WHITE, shade=2))
    o.append(piece(rr(-40, -54, 136, 30, 10), lighter(BLUE, .3), shade=0) + kface(40, -40, .75, "sleep"))
    o.append(piece(rr(-82, -66, 44, 22, 10), "#FFFFFF", shade=0))
    if on:
        o.append(place(-60, -72, .85, on))
    o.append(piece(rr(-88, -10, 10, 10, 2), KRAFT_D, shade=0) + piece(rr(84, -10, 10, 10, 2), KRAFT_D, shade=0))
    return "".join(o)


def wardrobe(state="closed", inside=None, col=GRN):
    top = -190 if CUTE else -170
    o = [piece(rr(-46, top, 92, -top, 6), col, shade=2), kface(0, -176, .8)]
    o.append(flat(rr(-38, -160, 76, 146, 4), darker(col, .55)))
    if state != "closed":
        o.append(stroke("M-34,-140 H34", "#C9B9A0", 2.5))
        if inside:
            o.append(place(0, -110, 1.0, inside))
        o.append(door_panel(-38, -160, 38, 146, col, "open", "left") + door_panel(0, -160, 38, 146, col, "open", "right"))
    else:
        o.append(door_panel(-38, -160, 38, 146, col, "closed", "left") + door_panel(0, -160, 38, 146, col, "closed", "right"))
    return "".join(o)


def toy_box():
    o = [piece(rr(-40, -44, 80, 44, 6), YEL, shade=2), piece(rr(-44, -52, 88, 12, 4), ORA, shade=0)]
    o.append(kface(0, -22, .75) if CUTE else stroke("M-20,-26 l6,-6 l6,6 M6,-28 h12", WHITE, 3))
    return "".join(o)


# ---------------------------------------------------------------- a room: the inside of an open box (y0..y1)
def room(y0, y1, wall=WALL, floor=FLOOR, x0=14, x1=376, depth=110):
    bx0, bx1, by0, by1 = x0 + 34, x1 - 34, y0 + 24, y1 - depth
    o = []
    if STYLE == "box":
        o.append(piece(poly([(x0, y0), (x0 + 30, y0 - 22), (x1 - 30, y0 - 22), (x1, y0)]), KRAFT_L, shade=0))
    o.append(piece(rr(x0, y0, x1 - x0, y1 - y0, 16 if CUTE else 6, exact=True), KRAFT, shade=2))
    o.append(flat(poly([(x0 + 8, y0 + 8), (x1 - 8, y0 + 8), (bx1, by0), (bx0, by0)]), darker(wall, .12)))
    o.append(flat(poly([(x0 + 8, y0 + 8), (bx0, by0), (bx0, by1), (x0 + 8, y1 - 8)]), darker(wall, .07)))
    o.append(flat(poly([(x1 - 8, y0 + 8), (bx1, by0), (bx1, by1), (x1 - 8, y1 - 8)]), darker(wall, .1)))
    o.append(flat(rr(bx0, by0, bx1 - bx0, by1 - by0, 1, exact=True), wall))
    o.append(flat(poly([(bx0, by1), (bx1, by1), (x1 - 8, y1 - 8), (x0 + 8, y1 - 8)]), floor))
    for i in range(1, 5):
        t = i / 5
        o.append(stroke(f"M{bx0 + (bx1 - bx0) * t:.1f},{by1} L{x0 + 8 + (x1 - x0 - 16) * t:.1f},{y1 - 8}", darker(floor, .1), 1.2, op=.5))
    if STYLE == "box":
        o.append(tape(x0 + 10, y0 + 2, 40, -4) + tape(x1 - 52, y1 - 16, 42, 4))
    return "".join(o)


def dim(y0, y1, x0=14, x1=376, op=.6):
    return f'<rect x="{x0}" y="{y0 - 24}" width="{x1 - x0}" height="{y1 - y0 + 26}" rx="6" fill="{NIGHT}" opacity="{op}"/>'


def spot_ring(cx, cy, r=26, col="#FFFFFF", op=.85):
    return (f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="#FFFFFF" opacity=".08"/>'
            + stroke(f"M{cx - r},{cy} a{r},{r} 0 1 0 {2 * r},0 a{r},{r} 0 1 0 {-2 * r},0", col, 2.4, dash=(5, 5), op=op))


def glow_ring(cx, cy, r=34):
    return (f'<circle cx="{cx}" cy="{cy}" r="{r + 16}" fill="{rg([(0, YEL, .55), (.6, YEL, .25), (1, YEL, 0)])}"/>'
            + stroke(f"M{cx - r},{cy} a{r},{r} 0 1 0 {2 * r},0 a{r},{r} 0 1 0 {-2 * r},0", YEL, 3.4))


# ---------------------------------------------------------------- UI pieces
def finger(x, y, rot=-20.0):
    o = [f'<g transform="translate({x} {y}) rotate({rot})">']
    o.append(f'<path d="M-9,46 V12 a9,9 0 0 1 18,0 v10 l4,-2 a6,6 0 0 1 8,4 l4,-1 a6,6 0 0 1 8,6 l2,1 a6,6 0 0 1 7,6 v18 a24,24 0 0 1 -24,24 h-16 a14,14 0 0 1 -11,-20Z" fill="{SKIN}" stroke="{darker(SKIN, .35)}" stroke-width="2" stroke-linejoin="round"/>')
    o.append(f'<circle cx="0" cy="0" r="15" fill="none" stroke="{YEL}" stroke-width="3" opacity=".9"/><circle cx="0" cy="0" r="25" fill="none" stroke="{YEL}" stroke-width="2" opacity=".5"/></g>')
    return "".join(o)


def sparkle(cx, cy, r, c=YEL, op=1.0):
    return (f'<path d="M{cx},{cy - r} Q{cx + r * .16},{cy - r * .16} {cx + r},{cy} Q{cx + r * .16},{cy + r * .16} {cx},{cy + r} '
            f'Q{cx - r * .16},{cy + r * .16} {cx - r},{cy} Q{cx - r * .16},{cy - r * .16} {cx},{cy - r}Z" fill="{c}" opacity="{op}"/>')


def plank(cx, cy, w, text, size=22, col=KRAFT_L, h=44):
    o = [piece(rr(cx - w / 2, cy - h / 2, w, h, 10), col, shade=2)]
    o.append(tx(cx, cy + size * .36, text, size, INK))
    return "".join(o)


def round_btn(cx, cy, r, col, icon=""):
    return piece(circ(cx, cy, r), col, shade=2) + icon


def home_icon(cx, cy):
    return flat(poly([(cx - 11, cy), (cx, cy - 11), (cx + 11, cy)]), RED) + flat(rr(cx - 8, cy - 1, 16, 10, 2), RED)


def speaker_icon(cx, cy, s=1.0, col="#FFFFFF"):
    o = [flat(poly([(cx - 9 * s, cy - 4 * s), (cx - 4 * s, cy - 4 * s), (cx + 3 * s, cy - 10 * s), (cx + 3 * s, cy + 10 * s), (cx - 4 * s, cy + 4 * s), (cx - 9 * s, cy + 4 * s)]), col)]
    o.append(stroke(f"M{cx + 7 * s},{cy - 5 * s} q5,5 0,10 M{cx + 11 * s},{cy - 9 * s} q8,9 0,18", col, 2.2 * s))
    return "".join(o)


def topbar(title, sub=None):
    o = round_btn(36, 42, 21, KRAFT_L, home_icon(36, 45)) + plank(195, 42, 190, title, 21) + round_btn(354, 42, 21, ORA, speaker_icon(352, 42, .95))
    return o


def shadow_rect(x, y, w, h, r=18, col=WHITE, op=.12):
    return (f'<rect x="{x + 1}" y="{y + 4}" width="{w}" height="{h}" rx="{r}" fill="#5A3A1E" opacity="{op}"/>'
            f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{col}"/>')


def bubble(x, y, w, h, text=None, size=17, tail=None, fill=WHITE, lines=None):
    o = [shadow_rect(x, y, w, h, 16, fill)]
    if tail == "down":
        o.append(f'<path d="M{x + 30},{y + h - 1} l10,16 l10,-16Z" fill="{fill}"/>')
    elif tail == "left":
        o.append(f'<path d="M{x + 1},{y + h / 2 - 10} l-14,10 l14,10Z" fill="{fill}"/>')
    elif tail == "right":
        o.append(f'<path d="M{x + w - 1},{y + h / 2 - 10} l14,10 l-14,10Z" fill="{fill}"/>')
    if lines:
        top = y + h / 2 - (len(lines) - 1) * (size + 8) / 2 + size * .36
        for i, ln in enumerate(lines):
            o.append(tx(x + w / 2, top + i * (size + 8), ln, size, INK))
    else:
        o.append(tx(x + w / 2, y + h / 2 + size * .36, text, size, INK))
    return "".join(o)


def lock_chip(x=14, y=16):
    o = [piece(rr(x, y, 42, 30, 10), KRAFT_L, shade=2)]
    o.append(stroke(f"M{x + 21},{y + 7} m-5,7 v-3 a5,5 0 0 1 10,0 v3", "#8A8F9C", 2.2))
    o.append(flat(rr(x + 13, y + 14, 16, 11, 3), "#8A8F9C"))
    return "".join(o)


def toggle(x, y, on=True):
    col = GRN if on else GREY
    return piece(rr(x, y, 46, 26, 13), col, shade=0, thick=False) + piece(circ(x + (33 if on else 13), y + 13, 10), "#FFFFFF", shade=0, thick=False)


def big_btn(cx, cy, w, text, col=GRN, size=22):
    return piece(rr(cx - w / 2, cy - 28, w, 56, 22), col, shade=2) + tx(cx, cy + size * .36, text, size, "#FFFFFF", extra=f'stroke="{darker(col, .45)}" stroke-width="4" paint-order="stroke"')


def thing_card(cx, cy, name, size=86, col=WHITE, picked=False, label=True):
    o = []
    if picked:
        o.append(f'<rect x="{cx - size / 2 - 6}" y="{cy - size / 2 - 6}" width="{size + 12}" height="{size + 12}" rx="22" fill="{YEL}"/>')
    o.append(piece(rr(cx - size / 2, cy - size / 2, size, size, 18), col, shade=2))
    o.append(place(cx, cy - (8 if label else 0), size / 70, THINGS[name]))
    if label:
        o.append(tx(cx, cy + size / 2 - 10, name, 14, SOFT))
    return "".join(o)


def page(body, bg="#F7EEDC", w=W, h=H):
    css = (f"@font-face {{ font-family: Huninn; src: url('file://{FONT}'); }}"
           f"* {{ margin: 0; padding: 0; }} body {{ width: {w}px; height: {h}px; overflow: hidden; background: {bg}; }}")
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{D.svg()}{body}</svg>'
    return f'<!doctype html><html><head><meta charset="utf-8"><style>{css}</style></head><body>{svg}</body></html>'


def render(html, out, w, h, scale):
    env = dict(os.environ)
    env["NODE_PATH"] = env.get("NODE_PATH", "") + ":/opt/node-tools/node_modules"
    with tempfile.TemporaryDirectory(dir=SCRATCH) as tmp:
        p = pathlib.Path(tmp) / "page.html"
        p.write_text(html)
        subprocess.run(["node", str(HERE / "render.js"), str(p), str(out), str(w), str(h), str(scale)], check=True, env=env)
    if pathlib.Path(out).stat().st_size > 400_000:
        from PIL import Image
        im = Image.open(out).convert("RGB")
        im.quantize(colors=256, method=Image.Quantize.MEDIANCUT, kmeans=2, dither=Image.Dither.FLOYDSTEINBERG).save(out, optimize=True)


def bg_paper(col="#F7EEDC"):
    return f'<rect width="{W}" height="{H}" fill="{col}"/>'


# ================================================================ the living room used by screens 2-5
LR_TOP, LR_BOT = 106, 548
SPOTS = {"架子": (92, 234), "鞋櫃": (84, 418), "沙發": (192, 466), "盆栽": (326, 476), "檯燈": (338, 322)}


def shelf(on=None, w=112):
    o = [piece(rr(-w / 2, -10, w, 10, 3), KRAFT_L, shade=1)]
    o.append(piece(poly([(-w / 2 + 12, 0), (-w / 2 + 22, 0), (-w / 2 + 12, 16)]), KRAFT_D, shade=0) + piece(poly([(w / 2 - 22, 0), (w / 2 - 12, 0), (w / 2 - 12, 16)]), KRAFT_D, shade=0))
    for i, (c, bh) in enumerate(((RED, 34), (BLUE, 28), (YEL, 31))):
        o.append(piece(rr(w / 2 - 44 + i * 11, -10 - bh, 10, bh, 2), c, shade=0, thick=False))
    if on:
        o.append(place(-18, -26, .9, on))
    return "".join(o)


def wall_clock():
    o = [piece(circ(0, 0, 22), WHITE, shade=1)]
    o.append(stroke("M0,0 V-13 M0,0 L9,4", INK, 2.6))
    o.append("".join(f'<circle cx="{16 * math.sin(i * math.pi / 2):.1f}" cy="{-16 * math.cos(i * math.pi / 2):.1f}" r="1.8" fill="{SOFT}"/>' for i in range(4)))
    return "".join(o)


def living_room(cab="open", cab_in=None, sofa_on=None, plant_behind=None, lamp_on=True, shelf_on=None):
    o = [room(LR_TOP, LR_BOT)]
    o.append(f'<rect x="196" y="172" width="92" height="76" rx="6" fill="{lighter(BLUE, .55)}" stroke="{KRAFT_D}" stroke-width="4"/>'
             + stroke("M242,174 V246 M198,210 H286", KRAFT_D, 3))
    o.append(place(116, 262, 1.0, shelf, shelf_on))
    o.append(place(322, 196, .9, wall_clock))
    o.append(place(338, 462, .98, lamp, lamp_on))
    o.append(place(84, 470, 1.1, shoe_cabinet, cab, cab_in))
    o.append(place(326, 530, 1.05, plant, plant_behind))
    o.append(place(204, 532, 1.05, sofa, sofa_on))
    return "".join(o)


def remember_row(y, names, placed):
    """The little shelf of things to remember: how many there are, never a score."""
    o = [piece(rr(24, y - 30, 342, 60, 18), KRAFT_L, shade=1)]
    o.append(tx(44, y + 6, "要記住", 16, INK, "start"))
    for i, n in enumerate(names):
        cx = 140 + i * 64
        o.append(piece(circ(cx, y, 24), WHITE if i < placed else GREY, shade=0, thick=False))
        o.append(place(cx, y, .62, THINGS[n]) if i <= placed else tx(cx, y + 6, "?", 18, SOFT))
    return "".join(o)


def found_row(x, y, names, found):
    """Things brought back in this round: the found ones show, the rest are question marks (no count, no score)."""
    o = [piece(rr(x, y - 28, 232, 56, 18), KRAFT_L, shade=1), tx(x + 18, y + 6, "找回來", 15, INK, "start")]
    for i, n in enumerate(names):
        cx = x + 106 + i * 52
        o.append(piece(circ(cx, y, 20), WHITE if i < found else GREY, shade=0, thick=False))
        o.append(place(cx, y, .5, THINGS[n]) if i < found else tx(cx, y + 6, "?", 17, SOFT))
    return "".join(o)


# ================================================================ SCREEN 1: the map of palaces (home)
def mini_home():
    o = [piece(rr(-38, -78, 76, 78, 6), PINK, shade=2)]
    for r in range(3):
        for c in range(3):
            o.append(flat(rr(-28 + c * 20, -68 + r * 18, 13, 11, 2), lighter(BLUE, .45)))
    o.append(piece(rr(-9, -20, 18, 20, 3), darker(PINK, .3), shade=0))
    return "".join(o)


def mini_grandma():
    brick = "#C8664A"
    o = [piece(rr(-58, -40, 30, 40, 3), brick, shade=1), piece(rr(28, -40, 30, 40, 3), brick, shade=1)]
    o.append(piece(rr(-30, -54, 60, 54, 3), brick, shade=2))
    o.append(piece(smooth([(-40, -50), (-20, -70), (20, -70), (40, -50), (0, -56)]), "#5E6066", shade=0))
    o.append(piece(poly([(-62, -38), (-46, -52), (-24, -52), (-24, -38)]), "#5E6066", shade=0) + piece(poly([(62, -38), (46, -52), (24, -52), (24, -38)]), "#5E6066", shade=0))
    o.append(piece(rr(-9, -28, 18, 28, 2), RED, shade=0) + flat(rr(-16, -48, 32, 10, 2), "#F4D35E"))
    return "".join(o)


def mini_zoo():
    o = [piece(rr(-50, -62, 14, 62, 4), GRN, shade=1), piece(rr(36, -62, 14, 62, 4), GRN, shade=1)]
    o.append(piece(rr(-56, -78, 112, 22, 8), YEL, shade=2))
    o.append(piece(rr(4, -104, 12, 44, 5), "#F0B84E", shade=0) + piece(ell(16, -106, 14, 9), "#F0B84E", shade=0))
    o.append(f'<circle cx="8" cy="-90" r="3" fill="{darker(ORA, .2)}"/><circle cx="12" cy="-74" r="3" fill="{darker(ORA, .2)}"/>' + eye(22, -108, 2))
    return "".join(o)


def mini_castle():
    col = "#B9B4D6"
    o = [piece(rr(-50, -70, 26, 70, 3), col, shade=1), piece(rr(24, -70, 26, 70, 3), col, shade=1), piece(rr(-30, -54, 60, 54, 3), lighter(col, .15), shade=2)]
    o.append(piece(poly([(-54, -70), (-37, -98), (-20, -70)]), RED, shade=0) + piece(poly([(20, -70), (37, -98), (54, -70)]), RED, shade=0))
    o.append(piece(smooth([(-11, 0), (-11, -18), (0, -28), (11, -18), (11, 0)]), darker(col, .4), shade=0))
    o.append(stroke("M37,-98 V-112", INK, 2) + flat(poly([(37, -112), (50, -107), (37, -102)]), YEL))
    return "".join(o)


def mini_sea():
    o = [piece(circ(0, -48, 48), lighter(BLUE, .35), shade=2)]
    k = _clip(circ(0, -48, 48))
    o.append(f'<g clip-path="url(#{k})">' + piece(rr(-50, -20, 100, 30, 4), "#E9D29A", shade=0, thick=False)
             + stroke("M-28,-14 q-6,-14 0,-26 q6,-12 0,-24", GRN, 5) + stroke("M30,-14 q6,-12 0,-22", GRN, 5) + "</g>")
    o.append(piece(smooth([(-8, -60), (6, -68), (20, -60), (6, -52)]), ORA, shade=0) + flat(poly([(-8, -60), (-16, -67), (-16, -53)]), ORA) + eye(12, -62, 1.8))
    o.append(piece(rr(-14, -30, 28, 18, 4), KRAFT_D, shade=0) + flat(rr(-3, -26, 6, 6, 1), YEL))
    o.append(f'<circle cx="-22" cy="-74" r="4" fill="#FFFFFF" opacity=".7"/><circle cx="-16" cy="-84" r="2.6" fill="#FFFFFF" opacity=".7"/>')
    return "".join(o)


def mini_market():
    o = [piece(rr(-54, -46, 108, 46, 4), KRAFT_L, shade=2)]
    for i in range(6):
        o.append(piece(rr(-58 + i * 19.3, -72, 19.3, 26, 3), RED if i % 2 == 0 else WHITE, shade=0, thick=False))
    o.append(stroke("M-60,-76 H60", INK, 1.5))
    for lx in (-40, 0, 40):
        o.append(stroke(f"M{lx},-76 v-8", INK, 1.2) + piece(ell(lx, -92, 9, 11), RED, shade=0) + flat(rr(lx - 4, -104, 8, 3, 1), YEL))
    o.append(f'<circle cx="-24" cy="-30" r="8" fill="{YEL}"/><circle cx="-6" cy="-30" r="8" fill="{ORA}"/><circle cx="14" cy="-30" r="8" fill="{GRN}"/>')
    return "".join(o)


def screen_map():
    o = [f'<rect width="{W}" height="{H}" fill="{lg([(0, "#DCEFF6"), (.35, "#EEF3DE"), (1, "#DDEBC4")])}"/>']
    o.append(piece(blob(195, 620, 260, 330, 6, .03, 3), "#C9E3A5", shade=0, thick=False))
    path = smooth([(90, 236), (290, 244), (300, 420), (96, 414), (92, 580), (296, 588)], closed=False)
    o.append(stroke(path.d, "#E8D3A6", 26) + stroke(path.d, "#FFF6E0", 3, dash=(8, 10)))
    places = [("我的家", 90, 236, mini_home, PINK), ("阿嬤家", 296, 244, mini_grandma, "#C8664A"), ("動物園", 300, 420, mini_zoo, GRN),
              ("城堡", 94, 414, mini_castle, LILAC), ("海底", 92, 580, mini_sea, BLUE), ("夜市", 300, 588, mini_market, RED)]
    for name, x, y, fn, col in places:
        o.append(f'<ellipse cx="{x}" cy="{y + 2}" rx="62" ry="12" fill="#5A3A1E" opacity=".1"/>')
        o.append(place(x, y, 1.0, fn))
        o.append(piece(rr(x - 42, y + 10, 84, 32, 12), col, shade=1) + tx(x, y + 32, name, 17, "#FFFFFF", extra=f'stroke="{darker(col, .45)}" stroke-width="3.5" paint-order="stroke"'))
    o.append(place(90, 160, 1.0, lambda: "".join(sparkle(x, y, r) for x, y, r in ((-50, 14, 7), (50, 0, 6), (40, 44, 4)))))
    o.append(lock_chip())
    o.append(round_btn(354, 31, 21, ORA, speaker_icon(352, 31, .95)))
    o.append(tx(195, 76, "記憶小宮殿", 30, INK, extra='stroke="#FFFFFF" stroke-width="7" stroke-linejoin="round" paint-order="stroke"'))
    o.append(place(74, 816, 1.25, squirrel, "talk", wave=True))
    o.append(bubble(150, 708, 222, 74, lines=["我是松果！", "今天去哪裡藏東西？"], size=18, tail="left"))
    return page("".join(o))


# ================================================================ SCREEN 2: hiding (the squirrel places things)
def screen_hide():
    o = [bg_paper(), topbar("我的家・客廳")]
    o.append(living_room("open", lambda: banana("sleep"), lambda: sock("happy"), None))
    o.append(zzz(104, 352))
    o.append(spot_ring(326, 476, 30, "#B08A3A", .9))
    o.append(remember_row(600, ["香蕉", "襪子", "皮球"], 2))
    o.append(place(64, 790, 1.22, squirrel, "talk", ball))
    o.append(bubble(132, 660, 240, 82, lines=["皮球躲在", "盆栽後面！"], size=20, tail="left"))
    o.append(big_btn(262, 790, 200, "記住了！", GRN))
    o.append(tx(262, 834, "小朋友自己按，沒有倒數", 12, SOFT))
    return page("".join(o))


# ================================================================ SCREEN 3: lights out, where is it?
def screen_where():
    o = [bg_paper(), topbar("我的家・客廳")]
    o.append(living_room("closed", None, None, None, lamp_on=False))
    o.append(dim(LR_TOP, LR_BOT))
    for name, (x, y) in SPOTS.items():
        o.append(spot_ring(x, y, 28))
    o.append(tx(195, 140, "關燈囉，大家躲起來了", 16, "#FFFFFF"))
    o.append(finger(206, 486, -18))
    o.append(place(70, 770, 1.3, squirrel, "talk", sock))
    o.append(bubble(140, 620, 232, 80, lines=["襪子在哪裡？", "點一點它在的地方"], size=19, tail="left"))
    o.append(found_row(140, 768, ["香蕉", "襪子", "皮球"], 1))
    return page("".join(o))


# ================================================================ SCREEN 4: a miss is only a peek
def screen_peek():
    o = [bg_paper(), topbar("我的家・客廳")]
    o.append(living_room("closed", None, None, None, lamp_on=False))
    o.append(dim(LR_TOP, LR_BOT, op=.6))
    o.append(f'<ellipse cx="84" cy="420" rx="92" ry="80" fill="{rg([(0, "#FFE9A8", .55), (1, "#FFE9A8", 0)])}"/>')
    o.append(place(84, 470, 1.1, shoe_cabinet, "ajar", lambda: banana("sleep")))
    o.append(f'<path d="M40,446 L68,446 L110,536 L28,536Z" fill="#FFE9A8" opacity=".35"/>')
    o.append(sparkle(40, 348, 10) + sparkle(140, 334, 7) + sparkle(150, 392, 5))
    o.append(spot_ring(192, 466, 28, "#FFFFFF", .5))
    o.append(stroke("M158,446 q-6,-10 0,-18 M226,446 q6,-10 0,-18", "#FFFFFF", 2.6, op=.85))
    o.append(tx(192, 424, "咦？", 18, "#FFFFFF"))
    o.append(spot_ring(326, 476, 28, "#FFFFFF", .5) + spot_ring(338, 322, 28, "#FFFFFF", .5) + spot_ring(92, 234, 26, "#FFFFFF", .5))
    o.append(place(70, 770, 1.3, squirrel, "talk", banana))
    o.append(bubble(140, 620, 232, 80, lines=["偷看一下……", "鞋櫃的門開了一點點！"], size=18, tail="left"))
    o.append(tx(256, 756, "點錯：不扣分、沒有叉叉", 14, SOFT) + tx(256, 778, "對的門開一條縫，再點一次就好", 14, SOFT))
    return page("".join(o))


# ================================================================ SCREEN 5: what was here? pick one of three
def screen_what():
    o = [bg_paper(), topbar("我的家・客廳")]
    o.append(living_room("closed", None, None, None, lamp_on=False))
    o.append(dim(LR_TOP, LR_BOT))
    o.append(f'<path d="M180,104 L212,104 L292,520 L100,520Z" fill="{rg([(0, "#FFF2C2", .55), (1, "#FFF2C2", .05)])}"/>')
    o.append(glow_ring(196, 470, 34))
    o.append(tx(196, 430, "?", 34, "#FFFFFF", extra='stroke="#B08A3A" stroke-width="4" paint-order="stroke"'))
    o.append(place(56, 694, 1.0, squirrel, "talk"))
    o.append(bubble(116, 588, 256, 62, "沙發上面是什麼？", 21, tail="left"))
    for i, n in enumerate(["帽子", "襪子", "杯子"]):
        o.append(thing_card(110 + i * 85, 742, n, 76, WHITE, picked=(n == "襪子")))
    o.append(finger(222, 772, -12))
    o.append(tx(246, 670, "小小：兩張選一張　中、大：三張", 12.5, SOFT))
    return page("".join(o))


# ================================================================ SCREEN 6: walk the route and bring them back in order
def route_strip(y, rooms, cur):
    o = [piece(rr(16, y - 34, 358, 70, 18), KRAFT_L, shade=1)]
    xs = [56 + i * 93 for i in range(len(rooms))]
    for i in range(len(rooms) - 1):
        for k in range(4):
            fx = xs[i] + 26 + k * 11
            o.append(f'<ellipse cx="{fx}" cy="{y - 2 + (3 if k % 2 else -3)}" rx="3.4" ry="2.4" fill="{KRAFT_D}" opacity="{.9 if i < cur else .35}"/>')
    for i, (name, col) in enumerate(rooms):
        lit = i == cur
        if lit:
            o.append(f'<rect x="{xs[i] - 30}" y="{y - 30}" width="60" height="44" rx="12" fill="{YEL}"/>')
        o.append(piece(rr(xs[i] - 24, y - 26, 48, 34, 8), col if i <= cur else GREY, shade=0))
        o.append(tx(xs[i], y + 28, name, 13, INK if i <= cur else SOFT))
        o.append(tx(xs[i], y - 4, str(i + 1), 16, "#FFFFFF", extra=f'stroke="{darker(col, .45)}" stroke-width="3" paint-order="stroke"'))
    return "".join(o)


def screen_route():
    o = [bg_paper(), topbar("照路線走一圈")]
    o.append(route_strip(110, [("玄關", TEAL), ("客廳", CORAL), ("廚房", GRN), ("臥室", LILAC)], 2))
    y0, y1 = 186, 548
    o.append(room(y0, y1, "#EAF1E2", "#CFB48E"))
    o.append(f'<rect x="210" y="226" width="110" height="18" rx="4" fill="{KRAFT_D}"/>' + "".join(f'<rect x="{214 + i * 36}" y="244" width="30" height="30" rx="3" fill="{lighter(GRN, .5)}" stroke="{KRAFT_D}" stroke-width="2"/>' for i in range(3)))
    o.append(place(92, 510, .9, fridge, "closed"))
    o.append(place(272, 470, 1.0, table, 130))
    o.append(place(250, 402, 1.0, rice_cooker))
    o.append(glow_ring(250, 376, 40))
    for k in range(5):
        o.append(f'<ellipse cx="{150 + k * 18}" cy="{520 - k * 22}" rx="5" ry="3.4" fill="{KRAFT_D}" opacity=".55" transform="rotate(-40 {150 + k * 18} {520 - k * 22})"/>')
    o.append(spot_ring(92, 420, 28, INK, .4))
    o.append(place(56, 676, .95, squirrel, "talk"))
    o.append(bubble(112, 580, 262, 62, lines=["第 3 站：電鍋。", "這裡藏了什麼？"], size=17, tail="left"))
    o.append(piece(rr(112, 652, 262, 50, 16), "#FFFFFF", shade=0) + tx(132, 683, "帶回來了", 14, SOFT, "start"))
    for i, n in enumerate(["香蕉", "襪子"]):
        o.append(place(232 + i * 40, 677, .62, THINGS[n]) + tx(232 + i * 40, 698, str(i + 1), 11, SOFT))
    o.append(tx(330, 683, "＋？", 16, SOFT))
    for i, n in enumerate(["牙刷", "小鴨", "皮球"]):
        o.append(thing_card(110 + i * 85, 768, n, 72, WHITE, picked=(n == "小鴨")))
    o.append(tx(195, 830, "大難度：一次走 3～4 個房間，4～6 樣", 12, SOFT))
    return page("".join(o))


# ================================================================ SCREEN 7: hide it yourself (5-6)
def screen_self():
    o = [bg_paper(), topbar("我的家・臥室")]
    y0, y1 = 104, 520
    o.append(room(y0, y1, "#EEE6F5", "#D4B38C"))
    o.append(f'<rect x="168" y="146" width="80" height="60" rx="6" fill="{lighter(BLUE, .55)}" stroke="{KRAFT_D}" stroke-width="4"/>')
    o.append(place(84, 486, .95, wardrobe, "open"))
    o.append(place(250, 480, .9, bed, lambda: duck("sleep")))
    o.append(zzz(196, 380, .9))
    o.append(place(330, 500, .8, toy_box))
    o.append(spot_ring(84, 380, 30, INK, .45) + spot_ring(330, 448, 26, INK, .45) + spot_ring(250, 500, 24, INK, .45))
    o.append(tx(250, 540, "床底下", 12, SOFT))
    o.append(place(84, 384, .9, hat))
    o.append(piece(rr(16, 640, 358, 72, 20), KRAFT_L, shade=1))
    o.append(tx(40, 682, "我來藏", 15, INK, "start"))
    o.append(spot_ring(250, 676, 26, "#B08A3A", .8))
    o.append(thing_card(324, 676, "牙刷", 56, WHITE, label=False))
    o.append(stroke("M244,650 Q190,520 100,402", "#B08A3A", 3, dash=(2, 8)))
    o.append(finger(96, 398, -26))
    o.append(place(56, 820, .95, squirrel, "happy"))
    o.append(bubble(112, 730, 262, 80, lines=["小鴨睡在枕頭上面！", "下次見面我會問你喔"], size=17, tail="left"))
    return page("".join(o))


# ================================================================ SCREEN 8: rest time
def screen_rest():
    o = [f'<rect width="{W}" height="{H}" fill="{lg([(0, "#3A3F72"), (.45, "#B07A9E"), (.75, "#F2B58A")])}"/>']
    o.append(f'<circle cx="310" cy="120" r="30" fill="#FFF2C2"/><circle cx="322" cy="112" r="26" fill="#7A6A9A" opacity=".9"/>')
    for x, y, r in ((60, 90, 3), (120, 60, 2), (220, 80, 2.5), (180, 140, 2), (40, 170, 2)):
        o.append(sparkle(x, y, r * 2.4, "#FFF2C2", .9))
    o.append(piece(blob(195, 560, 330, 120, 5, .03, 4), "#6F9A6A", shade=0, thick=False))
    o.append(piece(rr(130, 210, 120, 330, 30), "#8A6448", shade=2))
    o.append(piece(blob(190, 210, 170, 110, 7, .1, 5), "#5E8C5A", shade=1))
    o.append(piece(ell(190, 380, 42, 54), "#3E2A22", shade=0, thick=False))
    o.append(place(190, 430, .78, squirrel, "sleep"))
    o.append(zzz(232, 340, 1.1, "#FFF2C2"))
    o.append(tx(195, 600, "換你去做了！", 30, "#FFFFFF", extra=f'stroke="{darker("#6F9A6A", .4)}" stroke-width="6" paint-order="stroke"'))
    o.append(piece(rr(28, 628, 334, 190, 22), CREAM, shade=2))
    o.append(tx(195, 664, "回真實生活：藏寶遊戲", 19, INK))
    o.append(tx(195, 696, "請爸爸媽媽在家裡藏 3 樣東西，", 16, INK))
    o.append(tx(195, 721, "說出藏在哪裡：「在沙發下面」……", 16, INK))
    o.append(tx(195, 746, "再換你藏，給爸爸媽媽找！", 16, INK))
    o.append(piece(rr(60, 766, 130, 40, 16), GRN, shade=1) + tx(125, 792, "我們做了", 16, "#FFFFFF"))
    o.append(piece(rr(200, 766, 130, 40, 16), GREY, shade=1) + tx(265, 792, "下次", 16, INK))
    return page("".join(o))


# ================================================================ SCREEN 9: parents
def seg(x, y, w, labels, sel):
    o = [piece(rr(x, y, w, 38, 14), "#EFE6D8", shade=0, thick=False)]
    cw = w / len(labels)
    for i, l in enumerate(labels):
        if i == sel:
            o.append(piece(rr(x + i * cw + 3, y + 3, cw - 6, 32, 12), TEAL, shade=0, thick=False))
        o.append(tx(x + i * cw + cw / 2, y + 25, l, 14.5, "#FFFFFF" if i == sel else INK))
    return "".join(o)


def screen_parents():
    o = [bg_paper("#F4EFE6")]
    o.append(round_btn(36, 42, 21, KRAFT_L, home_icon(36, 45)) + tx(195, 50, "家長模式", 24, INK))
    o.append(shadow_rect(16, 80, 358, 250, 20, WHITE))
    o.append(tx(34, 112, "最近一週", 17, INK, "start") + tx(356, 112, "玩了 5 天", 14, SOFT, "end"))
    o.append(tx(34, 146, "輕鬆記得住", 15, SOFT, "start"))
    for i in range(6):
        col = GRN if i < 3 else (lighter(GRN, .55) if i == 3 else "#EEE7DC")
        o.append(piece(circ(150 + i * 36, 141, 13), col, shade=0, thick=False))
    o.append(tx(34, 180, "3 樣；有時候 4 樣（上週是 3 樣）", 15, INK, "start"))
    o.append(tx(34, 214, "常說的方位詞", 15, SOFT, "start"))
    for i, (w, done) in enumerate((("裡面", 1), ("上面", 1), ("下面", 1), ("旁邊", 1), ("後面", 0))):
        o.append(piece(rr(34 + i * 64, 226, 56, 28, 12), TEAL if done else "#EEE7DC", shade=0, thick=False) + tx(62 + i * 64, 246, w, 14, "#FFFFFF" if done else SOFT))
    o.append(tx(34, 284, "回真實生活：藏寶遊戲、上學路上看到的 3 樣", 14, INK, "start"))
    o.append(tx(34, 308, "不是分數，也不和別人比", 13, SOFT, "start"))
    o.append(shadow_rect(16, 346, 358, 440, 20, WHITE))
    y = 384
    o.append(tx(34, y, "難度", 16, INK, "start") + seg(150, y - 25, 206, ["小小", "中", "大"], 1))
    o.append(tx(34, y + 26, "小小 2½～3½ 歲、中 3½～4½ 歲、大 4½～6 歲", 12.5, SOFT, "start"))
    y += 14
    y += 56
    o.append(tx(34, y, "每次玩多久", 16, INK, "start") + seg(150, y - 25, 206, ["15 分", "20 分", "30 分"], 2))
    o.append(tx(34, y + 26, "國健署建議：2 歲以上每天看螢幕不超過 1 小時", 12.5, SOFT, "start"))
    y += 70
    o.append(tx(34, y, "數量自己慢慢加", 16, INK, "start") + toggle(310, y - 19, True))
    o.append(tx(34, y + 22, "從 2 樣開始，記得輕鬆才多一樣", 12.5, SOFT, "start"))
    y += 66
    o.append(tx(34, y, "好笑的樣子", 16, INK, "start") + toggle(310, y - 19, True))
    o.append(tx(34, y + 22, "香蕉在鞋櫃裡睡覺；關掉就是一般的樣子", 12.5, SOFT, "start"))
    y += 62
    o.append(tx(34, y, "左邊、右邊", 16, INK, "start") + toggle(310, y - 19, False))
    o.append(tx(34, y + 22, "只在大難度，預設關掉", 12.5, SOFT, "start"))
    y += 58
    o.append(piece(rr(34, y - 24, 322, 48, 16), PINK, shade=1) + tx(195, y + 6, "排「我的家」", 18, "#FFFFFF", extra=f'stroke="{darker(PINK, .45)}" stroke-width="3.5" paint-order="stroke"'))
    y += 56
    o.append(piece(rr(34, y - 24, 322, 48, 16), TEAL, shade=1) + tx(195, y + 6, "回真實生活卡（30 張）", 18, "#FFFFFF", extra=f'stroke="{darker(TEAL, .45)}" stroke-width="3.5" paint-order="stroke"'))
    o.append(tx(195, 816, "完整版（一次買斷）只在這裡買", 13, SOFT))
    return page("".join(o), "#F4EFE6")


# ================================================================ SCREEN 10: arrange 「我的家」 (parents)
def screen_myhome():
    o = [bg_paper("#F4EFE6")]
    o.append(round_btn(36, 42, 21, KRAFT_L, home_icon(36, 45)) + tx(195, 50, "排「我的家」", 24, INK))
    o.append(tx(195, 82, "照家裡的樣子選，不用拍照", 14, SOFT))
    o.append(tx(24, 118, "1. 房間和走的順序（3～5 間）", 16, INK, "start"))
    rooms = [("玄關", TEAL, 1), ("客廳", CORAL, 2), ("廚房", GRN, 3), ("臥室", LILAC, 4), ("浴室", BLUE, 0), ("陽台", YEL, 0)]
    for i, (n, col, k) in enumerate(rooms):
        x, yy = 24 + (i % 3) * 116, 134 + (i // 3) * 56
        o.append(piece(rr(x, yy, 106, 44, 14), col if k else "#EEE7DC", shade=1 if k else 0))
        o.append(tx(x + 60, yy + 29, n, 17, "#FFFFFF" if k else SOFT, extra=(f'stroke="{darker(col, .45)}" stroke-width="3" paint-order="stroke"' if k else "")))
        if k:
            o.append(piece(circ(x + 18, yy + 22, 11), WHITE, shade=0, thick=False) + tx(x + 18, yy + 28, str(k), 14, INK))
    o.append(tx(24, 274, "2. 客廳裡有什麼（左、中、右）", 16, INK, "start"))
    o.append(room(304, 520))
    o.append(place(92, 484, .85, shoe_cabinet, "closed"))
    o.append(place(200, 492, .78, sofa))
    o.append(place(320, 490, .75, tv_stand))
    for x in (92, 200, 320):
        o.append(stroke(f"M{x - 40},{516} H{x + 40}", YEL, 3))
    o.append(f'<rect x="{250}" y="{356}" width="122" height="156" rx="14" fill="none" stroke="{YEL}" stroke-width="4"/>')
    o.append(tx(24, 556, "右邊放：", 16, INK, "start"))
    opts = [("電視櫃", tv_stand, .42, True), ("書櫃", lambda: wardrobe("closed", None, KRAFT_L), .26, False), ("盆栽", plant, .5, False), ("冰箱", fridge, .26, False)]
    for i, (n, fn, s, sel) in enumerate(opts):
        x = 24 + i * 88
        if sel:
            o.append(f'<rect x="{x - 4}" y="572" width="86" height="108" rx="18" fill="{YEL}"/>')
        o.append(piece(rr(x, 576, 78, 100, 16), WHITE, shade=1))
        o.append(place(x + 39, 650, s, fn))
        o.append(tx(x + 39, 668, n, 13, INK))
    o.append(tx(24, 716, "每個房間 3～4 個藏東西的地方，", 14, SOFT, "start"))
    o.append(tx(24, 738, "照家裡的路線排，小朋友玩起來就像在家裡走一圈。", 14, SOFT, "start"))
    o.append(piece(rr(100, 762, 190, 50, 18), GRN, shade=2) + tx(195, 794, "好了", 20, "#FFFFFF"))
    return page("".join(o), "#F4EFE6")


# ================================================================ STYLE SHEET: one corner, three ways
def corner(x, y, w=330, h=250):
    o = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="14" fill="{PAPER[STYLE]}"/>']
    k = _clip(rr(x, y, w, h, 14, exact=True))
    o.append(f'<g clip-path="url(#{k})">')
    walls = {"box": WALL, "tin": "#F7E9D6", "cookie": "#F8E3D8", "balloon": "#FDEFF4", "stitch": "#EEF2F7"}
    floors = {"box": FLOOR, "tin": "#D9B68C", "cookie": "#E7C09A", "balloon": "#F6D9C4", "stitch": "#E3D2BC"}
    if CUTE and STYLE == "box":
        walls["box"], floors["box"] = "#FBEEDD", "#EBCDA8"
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h * .6}" fill="{walls[STYLE]}"/>')
    o.append(f'<rect x="{x}" y="{y + h * .6}" width="{w}" height="{h * .4}" fill="{floors[STYLE]}"/>')
    if STYLE == "stitch":
        o.append(stroke(f"M{x + 8},{y + h * .6} H{x + w - 8}", "#C9B79E", 1.6, dash=(4, 3)))
        o.append(f'<rect x="{x + 6}" y="{y + 6}" width="{w - 12}" height="{h - 12}" rx="10" fill="none" stroke="#C9B79E" stroke-width="1.6" stroke-dasharray="4 3"/>')
    o.append(piece(rr(x + 140, y + 22, 74, 56, 6), lighter(BLUE, .5), shade=0, thick=False) + stroke(f"M{x + 177},{y + 24} V{y + 76} M{x + 142},{y + 50} H{x + 212}", KRAFT_D, 3))
    o.append(place(x + 290, y + 178, .82, lamp, True))
    o.append(place(x + 66, y + 196, 1.12, shoe_cabinet, "open", lambda: banana("sleep")))
    o.append(zzz(x + 86, y + 78, .9))
    o.append(place(x + 186, y + 238, .86, sofa, lambda: sock("happy")))
    o.append(place(x + 292, y + 246, .78 if CUTE else .7, squirrel, "talk"))
    o.append(place(x + 44, y + 226, .9, ball))
    o.append("</g>")
    return "".join(o)


def style_sheet():
    global STYLE
    ph = 1336
    o = [f'<rect width="{W}" height="{ph}" fill="#F7F2EA"/>']
    o.append(tx(195, 54, "畫風：三選一", 30, INK))
    o.append(tx(195, 84, "同一個客廳角落，三種畫法", 16, SOFT))
    bands = [("A 紙箱屋風", "瓦楞紙箱剪出來再塗廣告顏料：切口看得到", "紙箱的波浪、有膠帶。門就是紙箱的蓋子。", "box"),
             ("B 鐵皮玩具風", "印花的鐵皮玩具：亮亮的反光、捲起來的", "鐵邊和鉚釘，上面印著小點點花紋。", "tin"),
             ("C 糖霜餅乾風", "每樣東西都是一片糖霜餅乾：烤過的", "餅乾邊、亮亮的粉彩糖霜、擠花的邊。", "cookie")]
    y = 108
    for title, d1, d2, st in bands:
        h = 380
        if st == "box":
            o.append(f'<rect x="12" y="{y - 4}" width="366" height="{h + 8}" rx="28" fill="#5DB86A"/>')
            o.append(f'<rect x="16" y="{y}" width="358" height="{h}" rx="24" fill="#FFFFFF"/>')
            o.append(f'<rect x="262" y="{y - 14}" width="100" height="30" rx="15" fill="#5DB86A"/>' + tx(312, y + 7, "建議這個", 14, "#FFFFFF"))
        else:
            o.append(f'<rect x="16" y="{y + 4}" width="358" height="{h}" rx="24" fill="#E9DED3"/><rect x="16" y="{y}" width="358" height="{h}" rx="24" fill="#FFFFFF"/>')
        o.append(tx(34, y + 40, title, 22, INK, "start"))
        o.append(tx(34, y + 68, d1, 13.5, "#6E5C52", "start"))
        o.append(tx(34, y + 90, d2, 13.5, "#6E5C52", "start"))
        STYLE = st
        o.append(corner(30, y + 110, 330, 250))
        STYLE = "box"
        y += h + 24
    return page("".join(o), "#F7F2EA", W, ph), ph


def cute_style_sheet():
    """Second round: three cute styles on the same corner (the user asked for 可愛 and picked none of A/B/C)."""
    global STYLE, CUTE
    ph = 1336
    o = [f'<rect width="{W}" height="{ph}" fill="#FBF4F1"/>']
    o.append(tx(195, 54, "可愛的畫風：三選一", 28, INK))
    o.append(tx(195, 84, "同一個客廳角落：圓圓的、大眼睛、家具也有臉", 15, SOFT))
    bands = [("A 圓圓紙箱屋", "圓角的紙箱塗粉彩顏料，切口看得到紙箱的", "波浪。門就是紙箱的蓋子，打開關上最自然。", "box"),
             ("B 氣球屋", "每樣東西都是吹起來的氣球：胖胖的、", "有一道長長的亮光，接的地方有扭過的線。", "balloon"),
             ("C 刺繡布章", "每樣東西是一枚繡出來的布章：細細的", "絲線、包邊的粗針腳，像縫在小朋友衣服上。", "stitch")]
    y = 108
    for title, d1, d2, st in bands:
        h = 380
        if st == "box":
            o.append(f'<rect x="12" y="{y - 4}" width="366" height="{h + 8}" rx="28" fill="#5DB86A"/>')
            o.append(f'<rect x="16" y="{y}" width="358" height="{h}" rx="24" fill="#FFFFFF"/>')
            o.append(f'<rect x="262" y="{y - 14}" width="100" height="30" rx="15" fill="#5DB86A"/>' + tx(312, y + 7, "建議這個", 14, "#FFFFFF"))
        else:
            o.append(f'<rect x="16" y="{y + 4}" width="358" height="{h}" rx="24" fill="#EEDDE0"/><rect x="16" y="{y}" width="358" height="{h}" rx="24" fill="#FFFFFF"/>')
        o.append(tx(34, y + 40, title, 22, INK, "start"))
        o.append(tx(34, y + 68, d1, 13.5, "#6E5C52", "start"))
        o.append(tx(34, y + 90, d2, 13.5, "#6E5C52", "start"))
        STYLE, CUTE = st, True
        o.append(corner(30, y + 110, 330, 250))
        STYLE, CUTE = "box", False
        y += h + 24
    return page("".join(o), "#FBF4F1", W, ph), ph


# ================================================================ CONTACT SHEET AND MAIN
def contact_sheet(names):
    cw_, ch_, gap, m = 232, 502, 24, 30
    per = 5
    rows = (len(names) + per - 1) // per
    w = per * cw_ + (per - 1) * gap + 2 * m
    rowh = ch_ + 64
    h = rows * rowh + 40
    items = []
    for i, n in enumerate(names):
        r, c = divmod(i, per)
        x = m + c * (cw_ + gap)
        y = 28 + r * rowh
        items.append(f'<div style="position:absolute;left:{x}px;top:{y}px;width:{cw_}px;text-align:center">'
                     f'<img src="file://{HERE / (n + ".png")}" style="width:{cw_}px;height:{ch_}px;border-radius:18px;box-shadow:0 6px 16px rgba(90,60,40,.2)">'
                     f'<div style="font:19px Huninn, sans-serif;color:{INK};margin-top:10px">{n.replace("_", " ")}</div></div>')
    css = f"@font-face {{ font-family: Huninn; src: url('file://{FONT}'); }} * {{ margin:0; padding:0 }} body {{ width:{w}px; height:{h}px; background:#F7F1E8; position:relative }}"
    return f'<!doctype html><html><head><meta charset="utf-8"><style>{css}</style></head><body>{"".join(items)}</body></html>', w, h


SCREENS = {"1_地圖": screen_map, "2_藏東西": screen_hide, "3_關燈了": screen_where, "4_偷看一下": screen_peek,
           "5_這裡有什麼": screen_what, "6_照路線走": screen_route, "7_自己藏": screen_self, "8_休息": screen_rest,
           "9_家長模式": screen_parents, "10_排我的家": screen_myhome}


def main(only=None):
    global D
    if only in (None, "0"):
        D = Defs()
        html, ph = style_sheet()
        render(html, HERE / "0_畫風選擇.png", W, ph, 2)
        print("0_畫風選擇")
    if only in (None, "k"):
        D = Defs()
        html, ph = cute_style_sheet()
        render(html, HERE / "0_畫風選擇_可愛.png", W, ph, 2)
        print("0_畫風選擇_可愛")
    global CUTE
    for name, make in SCREENS.items():
        if only not in (None, name.split("_")[0]):
            continue
        D = Defs()
        CUTE = True          # the screens use the recommended cute style (可愛 A 圓圓紙箱屋)
        render(make(), HERE / f"{name}.png", W, H, 2)
        CUTE = False
        print(name)
    if only in (None, "c"):
        html, w, h = contact_sheet(list(SCREENS))
        render(html, HERE / "contact_sheet.png", w, h, 1.25)
        print("contact_sheet")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else None)
