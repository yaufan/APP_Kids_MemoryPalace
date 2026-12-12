"""The drawing kit of 記憶小宮殿: three cute styles, one per pair of palaces (docs/design.md 「畫風」,
the user's option B), and a neutral soft look for 松果, the things to remember and the shared UI.

    box      圓圓紙箱屋 (我的家, 阿嬤家): rounded cardboard painted with pastel poster paint. A kraft copy
             of the shape moved 3.4 units down is the cut edge, with the flutes clipped into it; the
             painted face is matte with lighter brush patches clipped in.
    balloon  氣球屋 (動物園, 夜市): opaque puffy balloons: a slanted gradient, a long curved white
             shine and a dot of light clipped in, twist creases on wide pieces, a thin same-colour edge.
    stitch   刺繡布章 (城堡, 海底): embroidered patches: flat colour with fine diagonal satin threads
             clipped in (one path), a thick wrapped edge with a light dashed stitch on top of it.
    soft     neutral (松果, the 36 things, the map, buttons): a soft pastel gradient, a small light, a
             thin darker edge. It sits well beside all three.

All three cute styles: big rounded corners (at least three tenths of the short side), pastel colours
(mixed with a fifth of white), big eyes with two lights, pink cheeks, faces on the furniture, no black
outlines.

Only what flutter_svg draws like Chromium: paths, linear and radial gradients, <clipPath>, opacity,
transforms and dashed strokes on <path>. No filter, mask, pattern, style, text or image (check_svg).
Words are written by the app with the font. Every picture is deterministic (hash-based "randomness").
"""
import hashlib
import math
import pathlib
import re
import xml.etree.ElementTree as ET

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[1]
ART = ROOT / "app" / "assets" / "art"

# ---------------------------------------------------------------- colours
INK = "#4A3B33"
DARK = "#3A2C26"
WHITE = "#FFFDF8"
CREAM = "#FFF7E8"
KRAFT = "#CFA36B"
KRAFT_D = "#A9783F"
KRAFT_L = "#E4C391"
RED = "#E3604E"
ORA = "#F0904A"
YEL = "#F5C842"
GRN = "#6DB36A"
TEAL = "#4DB3A6"
BLUE = "#4F8ED8"
SKY = "#8EC5EC"
LILAC = "#A995DA"
PINK = "#F3A6B6"
CORAL = "#EA8466"
BROWN = "#A0714A"
WOOD = "#C98F5A"
GREY = "#B9B4C2"
SQ = "#9A7A63"
RUF = "#D8743F"
MUZZLE = "#F1E2CC"
CHEEK = "#FFA8B4"
NIGHT = "#22284A"
MOUTH = "#B5453E"


def _rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, t):
    ra, rb = _rgb(a), _rgb(b)
    return "#%02X%02X%02X" % tuple(round(ra[i] + (rb[i] - ra[i]) * t) for i in range(3))


def dk(c, t=.25):
    return mix(c, "#2A1A10", t)


def lt(c, t=.35):
    return mix(c, "#FFFFFF", t)


def pastel(c):
    return mix(c, "#FFFFFF", .22)


def _h(*parts):
    return hashlib.md5("|".join(map(str, parts)).encode()).hexdigest()[:8]


def rnd(seed, i):
    return int(hashlib.md5(f"{seed}|{i}".encode()).hexdigest()[:6], 16) / 0xFFFFFF


def f(v):
    """A number for a path: short, never '-0'."""
    s = f"{v:.1f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


# ---------------------------------------------------------------- one picture at a time: its defs
class _Defs:
    def __init__(self):
        self.d = {}

    def add(self, key, svg):
        self.d.setdefault(key, svg)
        return key


D = _Defs()


def start():
    """Begins a new picture (forgets the defs of the last one)."""
    global D
    D = _Defs()


def svg(w, h, body):
    defs = f"<defs>{''.join(D.d.values())}</defs>" if D.d else ""
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {f(w)} {f(h)}">{defs}{body}</svg>\n'


def lg(stops, x1=0, y1=0, x2=0, y2=1):
    k = "g" + _h(stops, x1, y1, x2, y2)
    D.add(k, f'<linearGradient id="{k}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">'
             + "".join(f'<stop offset="{o}" stop-color="{c}"/>' for o, c in stops) + "</linearGradient>")
    return f"url(#{k})"


def rg(stops):
    k = "r" + _h(stops)
    D.add(k, f'<radialGradient id="{k}">'
             + "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops) + "</radialGradient>")
    return f"url(#{k})"


# ---------------------------------------------------------------- shapes: a path with its bounding box
class Sh:
    def __init__(self, d, b):
        self.d, self.b = d, b

    @property
    def w(self):
        return self.b[2] - self.b[0]

    @property
    def h(self):
        return self.b[3] - self.b[1]


def poly(pts):
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    return Sh("M" + " L".join(f"{f(x)},{f(y)}" for x, y in pts) + "Z", (min(xs), min(ys), max(xs), max(ys)))


def rr(x, y, w, h, r=None, cute=True):
    """A rounded rectangle; cute corners are at least three tenths of the short side."""
    r = min(w, h) * .3 if r is None else r
    if cute:
        r = max(r, min(w, h) * .3)
    r = max(.1, min(r, w / 2, h / 2))
    d = (f"M{f(x + r)},{f(y)} H{f(x + w - r)} A{f(r)},{f(r)} 0 0 1 {f(x + w)},{f(y + r)} V{f(y + h - r)} "
         f"A{f(r)},{f(r)} 0 0 1 {f(x + w - r)},{f(y + h)} H{f(x + r)} A{f(r)},{f(r)} 0 0 1 {f(x)},{f(y + h - r)} "
         f"V{f(y + r)} A{f(r)},{f(r)} 0 0 1 {f(x + r)},{f(y)}Z")
    return Sh(d, (x, y, x + w, y + h))


def ell(cx, cy, rx, ry=None):
    ry = rx if ry is None else ry
    return Sh(f"M{f(cx - rx)},{f(cy)} A{f(rx)},{f(ry)} 0 1 0 {f(cx + rx)},{f(cy)} A{f(rx)},{f(ry)} 0 1 0 {f(cx - rx)},{f(cy)}Z",
              (cx - rx, cy - ry, cx + rx, cy + ry))


def circ(cx, cy, r):
    return ell(cx, cy, r, r)


def smooth(pts, closed=True):
    """A smooth curve through the points (Catmull-Rom as cubic beziers)."""
    n = len(pts)
    out = [f"M{f(pts[0][0])},{f(pts[0][1])}"]
    for i in (range(n) if closed else range(n - 1)):
        p0, p1, p2, p3 = pts[(i - 1) % n], pts[i], pts[(i + 1) % n], pts[(i + 2) % n]
        if not closed:
            p0, p3 = pts[max(i - 1, 0)], pts[min(i + 2, n - 1)]
        c1 = (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6)
        c2 = (p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6)
        out.append(f"C{f(c1[0])},{f(c1[1])} {f(c2[0])},{f(c2[1])} {f(p2[0])},{f(p2[1])}")
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    return Sh(" ".join(out) + ("Z" if closed else ""), (min(xs), min(ys), max(xs), max(ys)))


def blob(cx, cy, rx, ry, bumps=7, amp=.09, seed=0):
    pts = []
    for i in range(bumps * 2):
        a = 2 * math.pi * i / (bumps * 2)
        k = 1 + (amp if i % 2 == 0 else -amp * .4) + (rnd(seed, i) - .5) * .05
        pts.append((cx + rx * k * math.cos(a), cy + ry * k * math.sin(a)))
    return smooth(pts)


def dome(x, y, w, h):
    """A rounded top (a hill, a tent, a lamp shade) standing on y + h."""
    return smooth([(x, y + h), (x + w * .04, y + h * .35), (x + w * .5, y), (x + w * .96, y + h * .35), (x + w, y + h)])


def clip(sh):
    k = "c" + _h(sh.d)
    D.add(k, f'<clipPath id="{k}"><path d="{sh.d}"/></clipPath>')
    return f'clip-path="url(#{k})"'


def flat(sh, col, op=None):
    o = f' opacity="{op}"' if op is not None else ""
    return f'<path d="{sh.d}" fill="{col}"{o}/>'


def line(d, col, w, op=None, dash=None, cap="round"):
    o = f' stroke-opacity="{op}"' if op is not None else ""
    da = f' stroke-dasharray="{dash[0]} {dash[1]}"' if dash else ""
    return f'<path d="{d}" fill="none" stroke="{col}" stroke-width="{f(w)}" stroke-linecap="{cap}" stroke-linejoin="round"{o}{da}/>'


def group(body, x=0, y=0, s=1.0, rot=0.0, flip=False, op=None):
    t = []
    if x or y:
        t.append(f"translate({f(x)} {f(y)})")
    if rot:
        t.append(f"rotate({f(rot)})")
    if s != 1 or flip:
        t.append(f"scale({f(-s if flip else s)} {f(s)})")
    tr = f' transform="{" ".join(t)}"' if t else ""
    o = f' opacity="{op}"' if op is not None else ""
    return f"<g{tr}{o}>{body}</g>"


# ---------------------------------------------------------------- the four ways to draw one solid piece
def box_piece(sh, col, shade=1, thick=True):
    """紙箱屋: cardboard painted with poster paint; the cut edge shows the kraft flutes."""
    x0, y0, x1, y1 = sh.b
    w, h = max(1, x1 - x0), max(1, y1 - y0)
    o = []
    if shade:
        o.append(f'<path d="{sh.d}" fill="#5A3A1E" opacity=".13" transform="translate(2 {f(3 + 2.5 * shade)})"/>')
    if thick:
        step = 2.8
        fl = "".join(f"M{f(x0 + i * step)},{f(y0 + h * .4)}V{f(y1 + 4)}" for i in range(int(w / step) + 2))
        o.append(f'<g transform="translate(0 3.4)"><path d="{sh.d}" fill="{KRAFT}"/>'
                 f'<g {clip(sh)}><path d="{fl}" stroke="{KRAFT_D}" stroke-width=".9" opacity=".6"/></g></g>')
    o.append(flat(sh, col))
    g = []
    for i in range(3 if w * h > 900 else 1):
        bx, by = x0 + w * (.18 + .64 * rnd(sh.d, i)), y0 + h * (.18 + .64 * rnd(sh.d, i + 5))
        g.append(flat(blob(bx, by, w * (.16 + .1 * rnd(sh.d, i + 9)), h * (.1 + .08 * rnd(sh.d, i + 3)), 5, .14, i), lt(col, .18), .55))
    if w * h > 1600:
        sx, sy = x0 + w * (.15 + .6 * rnd(sh.d, 40)), y0 + h * (.25 + .5 * rnd(sh.d, 41))
        g.append(line(f"M{f(sx)},{f(sy)} q{f(w * .08)},-2 {f(w * .18)},1", dk(col, .12), 1.5, .35))
    o.append(f'<g {clip(sh)}>{"".join(g)}</g>')
    o.append(f'<path d="{sh.d}" fill="none" stroke="{dk(col, .38)}" stroke-width="1" stroke-opacity=".4"/>')
    return "".join(o)


def balloon_piece(sh, col, shade=1, thick=True):
    """氣球屋: an opaque puffy balloon: a long curved shine, a dot of light, twist creases."""
    x0, y0, x1, y1 = sh.b
    w, h = max(1, x1 - x0), max(1, y1 - y0)
    o = []
    if shade:
        o.append(f'<path d="{sh.d}" fill="#7A3A5A" opacity=".12" transform="translate(1.5 {f(3 + 2 * shade)})"/>')
    o.append(f'<path d="{sh.d}" fill="{lg([(0, lt(col, .3)), (.55, col), (1, dk(col, .16))], 0, 0, .35, 1)}"/>')
    g = []
    if w > 60 and h > 20:
        k = int(w / 46)
        for i in range(1, k + 1):
            cx = x0 + i * w / (k + 1)
            g.append(line(f"M{f(cx)},{f(y0 - 2)} q-3,{f(h / 2)} 0,{f(h + 4)}", dk(col, .22), 1.5, .42))
    sx, sy = x0 + w * .2, y0 + h * .24
    g.append(line(f"M{f(sx)},{f(sy + h * .3)} Q{f(sx)},{f(sy)} {f(sx + w * .3)},{f(sy - h * .05)}", "#FFFFFF", max(1.6, min(w, h) * .09), .72))
    g.append(flat(circ(sx + w * .42, sy - h * .03, max(.8, min(w, h) * .035)), "#FFFFFF", .8))
    o.append(f'<g {clip(sh)}>{"".join(g)}</g>')
    o.append(f'<path d="{sh.d}" fill="none" stroke="{dk(col, .2)}" stroke-width="1.2" stroke-opacity=".55"/>')
    return "".join(o)


def stitch_piece(sh, col, shade=1, thick=True):
    """刺繡布章: satin stitches as fine slanted threads, a thick wrapped edge with a light stitch on it."""
    x0, y0, x1, y1 = sh.b
    w, h = max(1, x1 - x0), max(1, y1 - y0)
    o = []
    if shade:
        o.append(f'<path d="{sh.d}" fill="#5A4A3A" opacity=".13" stroke="#5A4A3A" stroke-opacity=".13" stroke-width="4" transform="translate(1.5 {f(2.5 + 1.5 * shade)})"/>')
    o.append(flat(sh, col))
    step = 2.6 if w * h > 400 else 2.0
    n = int((w + h) / step) + 2
    th = "".join(f"M{f(x0 - h + i * step)},{f(y1 + 1)}L{f(x0 + i * step)},{f(y0 - 1)}" for i in range(n))
    o.append(f'<g {clip(sh)}><path d="{th}" stroke="{lt(col, .32)}" stroke-width=".9" opacity=".55"/>'
             f'{flat(ell(x0 + w * .35, y0 + h * .3, w * .3, h * .18), "#FFFFFF", .15)}</g>')
    ew = 4 if min(w, h) > 16 else 2.4
    o.append(f'<path d="{sh.d}" fill="none" stroke="{dk(col, .14)}" stroke-width="{f(ew)}" stroke-linejoin="round"/>')
    o.append(f'<path d="{sh.d}" fill="none" stroke="{lt(col, .42)}" stroke-width="{f(ew * .8)}" stroke-dasharray="1 1.6" opacity=".7"/>')
    return "".join(o)


def soft_piece(sh, col, shade=1, thick=True):
    """Neutral: a soft pastel gradient, a small light, a thin darker edge."""
    x0, y0, x1, y1 = sh.b
    w, h = max(1, x1 - x0), max(1, y1 - y0)
    o = []
    if shade:
        o.append(f'<path d="{sh.d}" fill="#5A3A3A" opacity=".1" transform="translate(1 {f(1.5 + 1.5 * shade)})"/>')
    o.append(f'<path d="{sh.d}" fill="{lg([(0, lt(col, .18)), (1, dk(col, .08))], 0, 0, .25, 1)}"/>')
    if w * h > 60:
        o.append(f'<g {clip(sh)}>{flat(ell(x0 + w * .32, y0 + h * .26, w * .22, h * .14), "#FFFFFF", .35)}</g>')
    o.append(f'<path d="{sh.d}" fill="none" stroke="{dk(col, .3)}" stroke-width="{f(max(.8, min(1.4, min(w, h) * .04)))}" stroke-opacity=".5"/>')
    return "".join(o)


PIECES = {"box": box_piece, "balloon": balloon_piece, "stitch": stitch_piece, "soft": soft_piece}
STYLE = "soft"          # set by the module drawing (furniture of a palace, things, UI)


def piece(sh, col, shade=1, thick=True, raw=False):
    """sh painted in the current STYLE, its colour made pastel."""
    return PIECES[STYLE](sh, col if raw else pastel(col), shade, thick)


# ---------------------------------------------------------------- faces
def eye(cx, cy, r):
    return (f'{flat(circ(cx, cy, r), DARK)}{flat(circ(cx + r * .35, cy - r * .38, r * .38), "#FFFFFF")}'
            f'{flat(circ(cx - r * .35, cy + r * .4, r * .16), "#FFFFFF")}')


def happy_eye(cx, cy, r):
    return line(f"M{f(cx - r)},{f(cy + r * .3)} q{f(r)},{f(-r * 1.4)} {f(2 * r)},0", DARK, max(1.4, r * .5))


def sleep_eye(cx, cy, r):
    return line(f"M{f(cx - r)},{f(cy - r * .2)} q{f(r)},{f(r * 1.2)} {f(2 * r)},0", DARK, max(1.2, r * .45))


def cheeks(cx, cy, dx, r):
    return flat(ell(cx - dx, cy, r, r * .65), CHEEK, .75) + flat(ell(cx + dx, cy, r, r * .65), CHEEK, .75)


def smile(cx, cy, w, open_=False):
    if open_:
        return f'<path d="M{f(cx - w)},{f(cy)} q{f(w)},{f(w * 1.5)} {f(2 * w)},0Z" fill="{MOUTH}"/>'
    return line(f"M{f(cx - w)},{f(cy)} q{f(w)},{f(w * .9)} {f(2 * w)},0", DARK, max(1.1, w * .35))


def face(cx, cy, s=1.0, mood="smile"):
    """A face: eyes s*2.6 big (with two lights), a mouth, cheeks. mood: smile, happy, sleep, wow, oops."""
    r, dx = 3.4 * s, 7 * s
    if mood == "sleep":
        o = sleep_eye(cx - dx, cy, r) + sleep_eye(cx + dx, cy, r) + line(f"M{f(cx - 2 * s)},{f(cy + 6 * s)} q{f(2 * s)},{f(1.4 * s)} {f(4 * s)},0", DARK, 1.1 * s)
    elif mood == "happy":
        o = happy_eye(cx - dx, cy, r) + happy_eye(cx + dx, cy, r) + smile(cx, cy + 5 * s, 3.4 * s, True)
    elif mood == "wow":
        o = eye(cx - dx, cy, r) + eye(cx + dx, cy, r) + flat(ell(cx, cy + 7 * s, 2.2 * s, 2.8 * s), MOUTH)
    elif mood == "oops":
        o = eye(cx - dx, cy, r) + eye(cx + dx, cy, r) + line(f"M{f(cx - 3 * s)},{f(cy + 7 * s)} q{f(1.5 * s)},{f(-1.6 * s)} {f(3 * s)},0 q{f(1.5 * s)},{f(1.6 * s)} {f(3 * s)},0", DARK, 1.1 * s)
    else:
        o = eye(cx - dx, cy, r) + eye(cx + dx, cy, r) + smile(cx, cy + 5 * s, 3 * s)
    return o + cheeks(cx, cy + 4.5 * s, dx + 3.5 * s, 2.6 * s)


def kface(cx, cy, s=1.0, mood="smile"):
    """A face on a piece of furniture (a little bigger, further apart)."""
    return face(cx, cy, max(.55, s * 1.25), mood)


def sparkle(cx, cy, r, c=YEL, op=1.0):
    return (f'<path d="M{f(cx)},{f(cy - r)} Q{f(cx + r * .16)},{f(cy - r * .16)} {f(cx + r)},{f(cy)} Q{f(cx + r * .16)},{f(cy + r * .16)} {f(cx)},{f(cy + r)} '
            f'Q{f(cx - r * .16)},{f(cy + r * .16)} {f(cx - r)},{f(cy)} Q{f(cx - r * .16)},{f(cy - r * .16)} {f(cx)},{f(cy - r)}Z" fill="{c}" opacity="{op}"/>')


# ---------------------------------------------------------------- checks (docs/art.md: flutter_svg)
FORBIDDEN = ("<filter", "<mask", "<style", "style=", "class=", "<text", "<image", "<foreignObject", "<pattern",
             "mix-blend-mode", "mask=", "filter=", "vector-effect", "<symbol", "<marker", "@import", "<circle", "<ellipse")
_TOK = re.compile(r"[MmLlHhVvCcSsQqTtAaZz]|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?")
_NARGS = {"M": 2, "L": 2, "H": 1, "V": 1, "C": 6, "S": 4, "Q": 4, "T": 2, "A": 7, "Z": 0}
DRAWN = {"path", "rect", "polygon", "polyline", "line", "use"}
MAX_KB = 90


def check_path(d):
    """ValueError unless d is path data flutter_svg reads (it drops the WHOLE picture over one bad path)."""
    toks = _TOK.findall(d)
    if not toks or toks[0] not in "Mm":
        raise ValueError(f"path does not start with M: {d[:40]!r}")
    if len("".join(toks)) != len(re.sub(r"[\s,]", "", d)):
        raise ValueError(f"stray characters in path: {d[:60]!r}")
    i = 0
    while i < len(toks):
        cmd = toks[i]
        if not cmd.isalpha():
            raise ValueError(f"numbers without a command: {d[:60]!r}")
        i += 1
        k = _NARGS[cmd.upper()]
        j = i
        while j < len(toks) and not toks[j].isalpha():
            j += 1
        cnt = j - i
        if (k == 0 and cnt) or (k and (cnt == 0 or cnt % k)):
            raise ValueError(f"command {cmd} has {cnt} numbers: {d[:60]!r}")
        i = j


def check_svg(name, text, size=None):
    """docs/art.md's rules: nothing flutter_svg cannot draw (circles too: dashed strokes start where a
    path starts), every drawn element has fill or stroke, every url(#) and clip-path points to
    something, under MAX_KB, well-formed XML, viewBox 0 0 w h. Returns the size in KB."""
    bad = [x for x in FORBIDDEN if x in text]
    if bad:
        raise SystemExit(f"{name}: uses {bad} (flutter_svg cannot draw these the same)")
    kb = len(text.encode()) / 1024
    if kb > MAX_KB:
        raise SystemExit(f"{name}: {kb:.0f} KB (keep under {MAX_KB} KB)")
    if not text.rstrip().endswith("</svg>"):
        raise SystemExit(f"{name}: does not end with </svg>")
    try:
        root = ET.fromstring(text)
    except ET.ParseError as e:
        raise SystemExit(f"{name}: not well-formed XML: {e}")
    ns = "{http://www.w3.org/2000/svg}"
    if root.tag != f"{ns}svg":
        raise SystemExit(f"{name}: root is not <svg xmlns=...>")
    vb = [float(v) for v in root.get("viewBox", "1 1 0 0").split()]
    if vb[0] or vb[1]:
        raise SystemExit(f"{name}: viewBox must start at 0 0")
    if size and (abs(vb[2] - size[0]) > .01 or abs(vb[3] - size[1]) > .01):
        raise SystemExit(f"{name}: viewBox {vb[2]:g} x {vb[3]:g}, expected {size[0]:g} x {size[1]:g}")
    defs = root.find(f"{ns}defs")
    in_defs = {id(el) for el in defs.iter()} if defs is not None else set()
    ids = {el.get("id") for el in root.iter() if el.get("id")}
    for el in root.iter():
        tag = el.tag.replace(ns, "")
        d = el.get("d")
        if d is not None:
            try:
                check_path(d)
            except ValueError as e:
                raise SystemExit(f"{name}: {e}")
        if tag in DRAWN and id(el) not in in_defs and el.get("fill") is None and el.get("stroke") is None:
            raise SystemExit(f"{name}: a <{tag}> without fill/stroke")
        for a in ("fill", "stroke", "clip-path"):
            v = el.get(a)
            if v and v.startswith("url(#") and v[5:-1] not in ids:
                raise SystemExit(f"{name}: {a} points to a missing {v}")
    return kb


def viewbox_of(path):
    vb = [float(v) for v in ET.parse(path).getroot().get("viewBox").split()]
    return vb[2], vb[3]


def write(rel, w, h, body):
    """Writes assets/art/<rel>.svg (checked) from the current defs and body."""
    text = svg(w, h, body)
    path = ART / f"{rel}.svg"
    check_svg(str(path.relative_to(ROOT)), text, (w, h))
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)
    return path
