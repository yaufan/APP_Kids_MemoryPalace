"""Design-stage sketches for version 0.2 of 記憶小宮殿 (docs/design.md 「0.2 草稿」).

    python3 make_mockups_02.py          # writes docs/mockups/11_ ... 18_ and 0.2_總覽.png
    python3 make_mockups_02.py 14       # one page (11..18), or c for the contact sheet

Unlike make_mockups.py (drawn before the real art existed), these pages are built from the real art:
the rooms, the furniture, the things and 松果 are drawn with design/art (kit.py, rooms.py,
furniture.py) and the SVG files in app/assets/art, placed with the same numbers the app uses
(furniture.placed: slot, floor line, the thing's centre). Only the new pieces of 0.2 are drawn here
(the wall places, ten more furniture for 「我的家」, the weather of 四季): if the user approves them,
they move into design/art. The screens' words are HTML in the app's font (jf open 粉圓); every page
has a 「草圖說明」 box at the bottom for the parent. render.js turns each page into a PNG (390 x 844,
device scale 2).

    11_少了什麼.png     lights back on, one thing is gone: which? (pick a picture)
    12_誰換位置了.png   lights back on, two things swapped places: tap them
    13_明天還記得嗎.png the next day, before the map: 「昨天藏的蘋果在哪裡？」 (小小: two picture cards)
    14_牆上的位置.png   at 大, a fifth place on the wall: a shelf, a picture frame, a clock
    15_上面下面.png     one piece of furniture, two places: 床上面 and 床底下
    16_更多家具.png     「排我的家」 with ten more pieces for Taiwanese homes
    17_四季天氣.png     the same room on a sunny, rainy, snowy day and at 過年
    18_家長看進步.png   parent mode: this month's 「一次記得住幾樣」 and the position word most often missed
    0.2_總覽.png        the eight pages small, with titles
"""
import base64
import math
import os
import pathlib
import subprocess
import sys
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT / "design" / "art"))
sys.dont_write_bytecode = True

import kit  # noqa: E402
import furniture  # noqa: E402
import rooms  # noqa: E402
from kit import (BLUE, CORAL, GREY, GRN, KRAFT, KRAFT_D, LILAC, ORA, PINK, RED, SKY, TEAL, WHITE, WOOD, YEL,  # noqa: E402
                 circ, dk, ell, flat, kface, line, lt, piece, poly, rr, smooth)
from furniture import F, FLOOR, PAD, SLOTS, legs, cavity, side_door, knob  # noqa: E402

ART = ROOT / "app" / "assets" / "art"
FONT = ROOT / "app" / "assets" / "fonts" / "jf-openhuninn-2.1.ttf"
SCRATCH = pathlib.Path(tempfile.gettempdir())
W, H = 390, 844

INK = "#4A3B33"
SOFT = "#8A786B"
PAPER = "#FBF3E6"
LINE = "#E8DCC8"
NIGHT = "#2E3560"


# ================================================================ new furniture (0.2 proposals, box style)
def P(sh, col, shade=1):
    return piece(sh, col, shade)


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


NEW = {}


def _new(fid, zh, word, w, h, fn, anchor, size=36, door=None, **kw):
    NEW[fid] = F(fid, zh, word, w, h, fn, anchor, size, door[1:] if door else None, door[0] if door else None, **kw)


_new("crib", "嬰兒床", "in", 84, 92, crib, (0, -52), 34, ("lip",))
_new("low_table", "和室桌", "under", 84, 46, low_table, (0, -18), 30)
_new("microwave", "微波爐", "in", 80, 98, microwave, (-9, -70), 30, ("side", -32, -90, 46, 40))
_new("water_dispenser", "飲水機", "beside", 40, 126, water_dispenser, (38, -18), 32, side=1)
_new("fan", "電風扇", "behind", 54, 124, fan, (22, -108), 32)
_new("book_rack", "繪本架", "on", 80, 76, book_rack, (0, -94), 34)
_new("bunk_bed", "雙層床", "on", 88, 176, bunk_bed, (-6, -158), 32)
_new("drying_rack", "曬衣架", "under", 84, 120, drying_rack, (0, -22), 34)
_new("fish_tank", "魚缸", "behind", 80, 112, fish_tank, (26, -104), 32)
_new("massage_chair", "按摩椅", "on", 84, 122, massage_chair, (0, -70), 34)


def fu_of(fid):
    return furniture.BY_ID.get(fid) or NEW[fid]


# ================================================================ SVG pieces
def layer_svg(fu, key, style):
    """One layer of a piece of furniture as SVG text (what furniture.write_layers writes), with its box
    in the piece's local units (feet at 0, 0)."""
    kit.start()
    kit.STYLE = style
    layers = fu.draw()
    if key not in layers:
        return None
    body = layers[key]
    if key == "door":
        dx, dy, dw, dh = fu.door
        return kit.svg(dw + 8, dh + 8, kit.group(body, -dx + 4, -dy + 4)), (dx - 4, dy - 4, dw + 8, dh + 8)
    hw = fu.w / 2
    return kit.svg(fu.w + 2 * PAD, fu.h + 2 + 2 * PAD, kit.group(body, hw + PAD, fu.h + PAD)), (-hw - PAD, -fu.h - PAD, fu.w + 2 * PAD, fu.h + 2 + 2 * PAD)


def nest(text, x, y, w, h, extra=""):
    """An SVG file's text placed as a nested <svg> at x, y, w x h."""
    text = text.strip()
    head, rest = text.split(">", 1)
    vb = head.split('viewBox="')[1].split('"')[0]
    return f'<svg x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" viewBox="{vb}" overflow="visible"{extra}>{rest}'


def asset(rel):
    return (ART / f"{rel}.svg").read_text()


def thing(tid, cx, cy, s, mood="smile"):
    return nest(asset(f"things/{tid}{'_sleep' if mood == 'sleep' else ''}"), cx - s / 2, cy - s / 2, s, s)


def zzz(x, y, s=1.0):
    return (f'<text x="{x}" y="{y}" font-family="Huninn" font-size="{11 * s}" fill="#6A71A8">z</text>'
            f'<text x="{x + 7 * s}" y="{y - 7 * s}" font-family="Huninn" font-size="{8 * s}" fill="#6A71A8">z</text>')


def bg_svg(name, style, extra=""):
    kit.start()
    kit.STYLE = style
    body = rooms.bg(name) if name else ""
    return kit.svg(400, 300, body + extra)


def drawn(style, body, w=400, h=300):
    """A picture drawn here with kit (new wall places, weather), as SVG text."""
    kit.start()
    kit.STYLE = style
    return kit.svg(w, h, body() if callable(body) else body)


def spot(slot, fid):
    """Where a slot's thing goes in room units: (cx, cy, size, before_back)."""
    fu = fu_of(fid)
    p = furniture.placed(fu)
    return SLOTS[slot] + fu.anchor[0] + p["off"], FLOOR + fu.anchor[1], fu.size, fu.word in ("under", "behind")


def ring(cx, cy, r, col="#FFFFFF", w=2.6, op=1.0):
    return (f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r:.1f}" fill="none" stroke="{col}" stroke-width="{w}" '
            f'stroke-dasharray="7 5" stroke-linecap="round" opacity="{op}"/>')


def glow(cx, cy, r):
    return (f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r + 6:.1f}" fill="#FFE27A" opacity=".35"/>'
            f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r:.1f}" fill="none" stroke="#F5C842" stroke-width="4"/>')


def tap(cx, cy):
    """A finger tapping: two rings and a dot."""
    return (f'<circle cx="{cx}" cy="{cy}" r="17" fill="none" stroke="#F0904A" stroke-width="3" opacity=".55"/>'
            f'<circle cx="{cx}" cy="{cy}" r="9" fill="#F0904A" opacity=".75"/><circle cx="{cx}" cy="{cy}" r="4" fill="#FFFFFF"/>')


def room(bg, style, fids, things=(), open_="auto", dark=False, over="", under_furn="", top="", bg_extra="", custom=None):
    """A whole room in room units (400 x 300), layered like room_view.dart: things under or behind ->
    each piece's back -> the other things -> fronts -> doors.

    things: (slot, thing id, mood) or ("xy", cx, cy, size, thing id, mood, before_back)."""
    o = [nest(custom if custom else bg_svg(bg, style, bg_extra), 0, 0, 400, 300)]
    o.append(under_furn)
    placed, used = [], set()
    for t in things:
        if t[0] == "xy":
            _, cx, cy, s, tid, mood, before = t
            used.add(min(range(4), key=lambda i: abs(SLOTS[i] - cx)))
        else:
            slot, tid, mood = t
            cx, cy, s, before = spot(slot, fids[slot])
            used.add(slot)
        placed.append((cx, cy, s, tid, mood, before))
    if open_ == "auto":
        open_ = used
    for cx, cy, s, tid, mood, before in placed:
        if before:
            o.append(thing(tid, cx, cy, s, mood))
    fronts, doors = [], []
    for i, fid in enumerate(fids):
        if fid is None:
            continue
        fu = fu_of(fid)
        off = furniture.placed(fu)["off"]
        sx = SLOTS[i] + off
        for key, bucket in (("back", o), ("front", fronts), ("door", doors)):
            r = layer_svg(fu, key, style)
            if r is None:
                continue
            text, (lx, ly, lw, lh) = r
            if key == "door" and (open_ is True or (open_ and i in open_)):
                continue
            bucket.append(nest(text, sx + lx, FLOOR + ly, lw, lh))
    for cx, cy, s, tid, mood, before in placed:
        if not before:
            o.append(thing(tid, cx, cy, s, mood))
    o += fronts + doors
    for cx, cy, s, tid, mood, before in placed:
        if mood == "sleep":
            o.append(zzz(cx + s * .35, cy - s * .45))
    if dark:
        o.append(f'<path d="{rr(4, 4, 392, 292, 22, cute=False).d}" fill="{NIGHT}" opacity=".5"/>')
    o.append(over)
    o.append(top)
    return "".join(o)


def svg_block(body, w=400, h=300, css=""):
    return f'<svg viewBox="0 0 {w} {h}" style="display:block;width:100%;{css}" xmlns="http://www.w3.org/2000/svg">{body}</svg>'


def data_uri(text):
    return "data:image/svg+xml;base64," + base64.b64encode(text.encode()).decode()


# ================================================================ HTML: the app's chrome
CSS = f"""
@font-face {{ font-family: Huninn; src: url('file://{FONT}'); }}
* {{ margin:0; padding:0; box-sizing:border-box }}
body {{ width:{W}px; height:{H}px; background:{PAPER}; position:relative; overflow:hidden; font-family:Huninn, sans-serif; color:{INK} }}
.abs {{ position:absolute }}
.btn {{ position:absolute; width:46px; height:46px; border-radius:50%; box-shadow:0 3px 0 rgba(120,80,50,.18); display:flex; align-items:center; justify-content:center }}
.pill {{ position:absolute; background:#FFFDF8; border:2px solid {LINE}; border-radius:24px; box-shadow:0 3px 0 rgba(120,80,50,.12); text-align:center }}
.strip {{ position:absolute; left:10px; width:370px; height:62px; background:#F0DFC4; border:2px solid #D9C3A0; border-radius:31px }}
.dot {{ position:absolute; width:46px; height:46px; border-radius:50%; background:#FFFDF8; box-shadow:0 2px 0 rgba(120,80,50,.15); display:flex; align-items:center; justify-content:center; font-size:22px; color:#B9A58C }}
.dot.q {{ background:#EADBC2; border:2px solid #D9C3A0; box-shadow:none }}
.bubble {{ position:absolute; background:#FFFDF8; border:2px solid {LINE}; border-radius:22px; box-shadow:0 3px 0 rgba(120,80,50,.12); padding:12px 16px; font-size:20px; line-height:1.35; display:flex; align-items:center; gap:10px }}
.card {{ position:absolute; background:#FFFDF8; border:2px solid #EEE3D3; border-radius:18px; box-shadow:0 4px 0 rgba(120,80,50,.12); text-align:center; font-size:18px; color:#7A6656 }}
.note {{ position:absolute; left:10px; width:370px; background:#FFF4CF; border:2px dashed #E0BF6A; border-radius:18px; padding:26px 16px 12px 16px }}
.note .tag {{ position:absolute; left:14px; top:-13px; background:#F0904A; color:#fff; font-size:14px; padding:3px 12px; border-radius:12px }}
.note h2 {{ font-size:20px; font-weight:normal; margin-bottom:6px; letter-spacing:.5px }}
.note .body {{ font-size:15px; line-height:1.55; color:#5E4C40 }}
.note b {{ font-weight:normal; color:#C0542F }}
.chip {{ display:inline-block; background:#FFFDF8; border:1.5px solid #E3C77A; border-radius:10px; padding:0 7px; font-size:13.5px; color:#7A6656 }}
"""

HOUSE = '<svg width="26" height="26" viewBox="0 0 24 24"><path d="M12 3 L2.5 11.5 H5.5 V21 H10 V15 H14 V21 H18.5 V11.5 H21.5 Z" fill="#FFFFFF"/></svg>'
SPEAKER = '<svg width="26" height="26" viewBox="0 0 24 24"><path d="M3 9 H7 L12 4.5 V19.5 L7 15 H3 Z" fill="#FFFFFF"/><path d="M15.5 8.5 Q18 12 15.5 15.5 M18 6 Q22 12 18 18" stroke="#FFFFFF" stroke-width="2.2" fill="none" stroke-linecap="round"/></svg>'


def header(title, size=21):
    return (f'<div class="btn" style="left:10px;top:7px;background:#EE9C84">{HOUSE}</div>'
            f'<div class="pill" style="left:{195 - len(title) * size * .55 - 22}px;top:9px;width:{len(title) * size * 1.1 + 44}px;height:42px;font-size:{size}px;line-height:38px">{title}</div>'
            f'<div class="btn" style="right:10px;top:7px;background:#F3A66E">{SPEAKER}</div>')


def at(x, y, w, inner, css=""):
    return f'<div class="abs" style="left:{x}px;top:{y}px;width:{w}px;{css}">{inner}</div>'


def img(src, w, h, css=""):
    return f'<img src="{src}" style="width:{w}px;height:{h}px;display:block;{css}">'


def art_file(rel):
    return "file://" + str(ART / f"{rel}.svg")


def squirrel(x, y, mood="talk", h=96):
    return f'<img class="abs" src="{art_file("squirrel/" + mood)}" style="left:{x}px;top:{y}px;width:{h * 100 / 130:.0f}px;height:{h}px">'


def note(top, title, body, height=None):
    hs = f"height:{height}px;" if height else ""
    return f'<div class="note" style="top:{top}px;{hs}"><div class="tag">草圖說明</div><h2>{title}</h2><div class="body">{body}</div></div>'


def page(body):
    return f'<!doctype html><html><head><meta charset="utf-8"><style>{CSS}</style></head><body>{body}</body></html>'


def room_at(body, y, x=10, w=370):
    return at(x, y, w, svg_block(body))


def strip(y, label, items):
    """The strip under the room: 要記住 / 找回來 with circles (a thing id, '?' or None)."""
    o = [f'<div class="strip" style="top:{y}px"></div>', at(26, y + 19, 60, f'<div style="font-size:18px;color:#8A786B">{label}</div>')]
    for i, it in enumerate(items):
        x = 98 + i * 54
        if it == "?":
            o.append(f'<div class="dot q" style="left:{x}px;top:{y + 8}px">?</div>')
        else:
            o.append(f'<div class="dot" style="left:{x}px;top:{y + 8}px">{img(art_file("things/" + it), 34, 34)}</div>')
    return "".join(o)


def bubble(x, y, w, text, icon=None, size=20):
    ic = img(art_file("things/" + icon), 40, 40) if icon else ""
    return f'<div class="bubble" style="left:{x}px;top:{y}px;width:{w}px;font-size:{size}px">{ic}<span>{text}</span></div>'


def pick_card(x, y, w, h, src, label, iw=64, extra=""):
    return (f'<div class="card" style="left:{x}px;top:{y}px;width:{w}px;height:{h}px;{extra}">'
            f'<div style="display:flex;justify-content:center;margin-top:10px">{img(src, iw, iw)}</div>'
            f'<div style="margin-top:6px">{label}</div></div>')


# ================================================================ the rooms used
LIVING = ["lamp", "sofa", "tv_stand", "bookcase"]
BEAR = ["tree_hole", "bear", "rock", "honey_pot"]
BEDROOM = ["wardrobe", "bed", "toy_box", "desk"]
KITCHEN = ["fridge", "rice_cooker", "dining_table", "cupboard"]
YARD = ["coop", "bamboo_chair", "water_jar", "bicycle"]


def mini_room(body, w, label):
    return (f'<div style="width:{w}px;text-align:center">'
            f'<div style="border-radius:10px;overflow:hidden;box-shadow:0 2px 0 rgba(120,80,50,.15)">{svg_block(body)}</div>'
            f'<div style="font-size:13px;color:#7A6656;margin-top:3px">{label}</div></div>')


# ---------------------------------------------------------------- 11 少了什麼？
def p11():
    before = [(1, "duck", "smile"), (0, "ball", "smile"), (3, "book", "sleep")]
    after = [(0, "ball", "smile"), (3, "book", "sleep")]
    cx, cy, s, _ = spot(1, LIVING[1])
    o = [header("我的家・客廳")]
    o.append(room_at(room("home_living", "box", LIVING, after), 62))
    o.append(squirrel(14, 346, "talk", 86))
    o.append(bubble(96, 356, 284, "燈亮了！少了什麼呢？"))
    o.append(pick_card(22, 434, 108, 104, art_file("things/duck"), "小鴨", 58, "border:3px solid #F5C842"))
    o.append(pick_card(141, 434, 108, 104, art_file("things/banana"), "香蕉", 58))
    o.append(pick_card(260, 434, 108, 104, art_file("things/teddy"), "熊熊", 58))
    o.append(at(100, 440, 40, svg_block(tap(20, 20), 40, 40)))
    mini = room("home_living", "box", LIVING, before)
    o.append(note(586, "11 少了什麼？",
                  f'<div style="float:right;margin:-30px 0 4px 10px">{mini_room(mini, 124, "剛剛（關燈前）")}</div>'
                  "先看房間，燈關一下再打開，<b>有一樣不見了</b>（沙發上的小鴨）。小朋友從圖片選出不見的那一樣；另外兩張是剛剛沒有的東西。"
                  "練的是記住<b>整個畫面</b>。<br>"
                  '<span class="chip">小小 2～3 樣、兩張選一</span> <span class="chip">中 3～4 樣</span> <span class="chip">大 4～6 樣</span>'))
    return page("".join(o))


# ---------------------------------------------------------------- 12 誰換位置了？
def p12():
    before = [(0, "apple", "smile"), (1, "duck", "smile"), (2, "hat", "smile"), (3, "cookie", "smile")]
    a = spot(0, BEAR[0])
    h = spot(2, BEAR[2])
    after = [("xy", a[0], a[1], a[2], "hat", "smile", a[3]), (1, "duck", "smile"),
             ("xy", h[0], h[1], h[2], "apple", "smile", h[3]), (3, "cookie", "smile")]
    o = [header("動物園・台灣黑熊")]
    over = glow(a[0], a[1], 24) + ring(h[0], h[1], 25, "#F0904A", 3)
    o.append(room_at(room("zoo_bear", "balloon", BEAR, after, top=over), 62))
    o.append(strip(352, "找到", ["hat", "?"]))
    o.append(squirrel(14, 428, "talk", 92))
    o.append(bubble(96, 440, 284, "有兩樣東西偷偷<br>換位置了！還有誰？"))
    mini = room("zoo_bear", "balloon", BEAR, before)
    o.append(note(560, "12 誰換位置了？",
                  f'<span style="float:right;margin:0 0 4px 10px">{mini_room(mini, 132, "剛剛（關燈前）")}</span>'
                  "燈再亮時，<b>兩樣東西互相換了位置</b>（帽子和蘋果）。小朋友點這兩樣：點到的會發亮，兩樣都點到，它們就跳回原來的地方。點錯只會晃一下。<br>"
                  '<span class="chip">中 3～4 樣、換一對</span> <span class="chip">大 4～6 樣</span> <span class="chip">小小不玩</span>'))
    return page("".join(o))


# ---------------------------------------------------------------- 13 明天還記得嗎？
def p13():
    o = [f'<div class="abs" style="left:0;top:0;width:{W}px;height:330px;background:linear-gradient(#FFE9C2,{PAPER})"></div>']
    o.append(header("又見面了！"))
    sun = (f'<circle cx="60" cy="60" r="34" fill="#F7D468"/><circle cx="60" cy="60" r="44" fill="#F7D468" opacity=".25"/>'
           + "".join(f'<path d="M{60 + 52 * math.cos(math.radians(a)):.1f},{60 + 52 * math.sin(math.radians(a)):.1f} L{60 + 62 * math.cos(math.radians(a)):.1f},{60 + 62 * math.sin(math.radians(a)):.1f}" stroke="#F3B84A" stroke-width="5" stroke-linecap="round"/>' for a in range(0, 360, 45)))
    o.append(at(276, 66, 100, svg_block(sun, 120, 120)))
    o.append(squirrel(22, 70, "happy", 160))
    o.append(bubble(146, 168, 234, "昨天藏的蘋果<br>在哪裡呢？", "apple", 21))
    o.append(at(0, 296, W, f'<div style="text-align:center;font-size:15px;color:#8A786B">小小：兩張圖選一張（點一下就好）</div>'))
    fr = layer_svg(fu_of("fridge"), "back", "box")[0]
    door = layer_svg(fu_of("fridge"), "door", "box")
    fridge = nest(fr, 0, 0, 96, 214) + nest(door[0], 48 + door[1][0], 198 + door[1][1], door[1][2], door[1][3])
    tb = layer_svg(fu_of("toy_box"), "back", "box")[0]
    tbd = layer_svg(fu_of("toy_box"), "door", "box")
    toy = nest(tb, 0, 0, 108, 96) + nest(tbd[0], 54 + tbd[1][0], 80 + tbd[1][1], tbd[1][2], tbd[1][3])
    o.append(f'<div class="card" style="left:30px;top:328px;width:150px;height:200px"><div style="margin:10px auto 0;width:60px">{svg_block(fridge, 96, 214)}</div><div style="margin-top:6px;font-size:19px;color:{INK}">冰箱裡面</div></div>')
    o.append(f'<div class="card" style="left:210px;top:328px;width:150px;height:200px"><div style="margin:52px auto 0;width:96px">{svg_block(toy, 108, 96)}</div><div style="margin-top:22px;font-size:19px;color:{INK}">玩具箱裡面</div></div>')
    o.append(note(556, "13 明天還記得嗎？",
                  "今天玩完一輪，松果說「藏一樣給明天的你」，小朋友自己藏<b>一樣</b>（大最多三樣）。<b>隔天第一次打開</b>，先問這一題再到地圖。"
                  "小小只選兩張圖；中、大像 0.1 的「自己藏」，在暗暗的房間裡點。答對了東西跳出來，「你記了一整天耶！」；想不起來就偷看，一樣不會失敗。<br>"
                  '<span class="chip">小小 1 樣、兩張圖</span> <span class="chip">中 1～2 樣</span> <span class="chip">大 1～3 樣</span>'))
    return page("".join(o))


# ---------------------------------------------------------------- 14 牆上的位置
def wall_shelf(x, y, w=86):
    return piece(rr(x, y, w, 10, 4, cute=False), WOOD, 1) + piece(poly([(x + 10, y + 10), (x + 22, y + 10), (x + 10, y + 26)]), dk(WOOD, .1), 0) + \
        piece(poly([(x + w - 10, y + 10), (x + w - 22, y + 10), (x + w - 10, y + 26)]), dk(WOOD, .1), 0) + kface(x + w / 2, y + 18, .34)


def wall_frame(x, y):
    return piece(rr(x, y, 62, 50, 10), "#FFFFFF", 1) + flat(rr(x + 7, y + 7, 48, 36, 6, cute=False), lt(GRN, .45)) + \
        flat(smooth([(x + 8, y + 42), (x + 22, y + 24), (x + 34, y + 36), (x + 44, y + 28), (x + 54, y + 42)]), lt(GRN, .1)) + kface(x + 31, y + 18, .3)


def wall_clock(x, y, r=22):
    return piece(circ(x, y, r), "#FFFFFF", 1) + piece(circ(x, y, r - 5), lt(YEL, .55), 0) + \
        line(f"M{x},{y} V{y - r + 9} M{x},{y} H{x + r - 11}", kit.DARK, 2.4) + kface(x, y + 8, .28)


def living_wall_bg():
    """客廳 with the window moved right, so a shelf fits above the sofa."""
    def body():
        return rooms._wall_floor("#F6E2D4", "#D9B07E") + rooms.window(218, 40) + wall_shelf(106, 104)
    return drawn("box", body)


def p14():
    things = [("xy", 149, 87, 32, "duck", "smile", False), (1, "sock", "sleep"), (2, "key", "smile"), (3, "crayon", "smile")]
    o = [header("我的家・客廳")]
    over = glow(149, 88, 22) + '<rect x="96" y="20" width="110" height="26" rx="13" fill="#F0904A"/>' + \
        '<text x="151" y="38" font-family="Huninn" font-size="15" fill="#FFFFFF" text-anchor="middle">第 5 個地方</text>'
    o.append(room_at(room(None, "box", LIVING, things, custom=living_wall_bg(), top=over, ), 62))
    o.append(strip(352, "要記住", ["duck", "sock", "key", "crayon"]))
    o.append(squirrel(14, 424, "talk", 92))
    o.append(bubble(96, 436, 284, "小鴨在<br><b style=\"font-weight:normal;color:#C0542F\">牆上的架子上面</b>跳舞！"))
    icons = drawn("box", lambda: wall_shelf(8, 40, 74) + kit.group(nest(asset("things/ball"), 0, 0, 28, 28), 31, 14)
                  + kit.group(nest(asset("things/key"), 0, 0, 30, 30), 150, 6) + wall_frame(108, 18)
                  + wall_clock(236, 46) + kit.group(nest(asset("things/hat"), 0, 0, 28, 28), 222, 0), 270, 80)
    o.append(note(560, "14 牆上的位置（大）",
                  "大難度每個房間多一個地方在<b>牆上</b>（地上 4 個＋牆上 1 個），眼睛要往上看。"
                  f'<span style="display:block;margin:8px 0 2px">{svg_block(icons, 270, 80, "width:300px")}</span>'
                  '<span style="display:flex;justify-content:space-between;width:300px;font-size:14px;color:#7A6656">'
                  '<span>架子上面</span><span>相框後面</span><span>時鐘上面</span></span>'
                  "小小和中不變（只有地上的 4 個），免得太多。"))
    return page("".join(o))


# ---------------------------------------------------------------- 15 上面、下面
def p15():
    bx = spot(1, "bed")
    bed_off = furniture.placed(fu_of("bed"))["off"]
    desk_off = furniture.placed(fu_of("desk"))["off"]
    under_bed = (SLOTS[1] + bed_off + 2, FLOOR - 15, 34)
    on_desk = (SLOTS[3] + desk_off + 22, FLOOR - 97, 30)
    under_desk = spot(3, "desk")
    things = [("xy", bx[0], bx[1], 34, "ball", "smile", False), ("xy", under_bed[0], under_bed[1], under_bed[2], "duck", "sleep", True),
              ("xy", on_desk[0], on_desk[1], on_desk[2], "cup", "smile", False), ("xy", under_desk[0], under_desk[1], 32, "shoe", "smile", True)]
    lab = lambda x, y, t: (f'<rect x="{x - len(t) * 7.5 - 8}" y="{y - 15}" width="{len(t) * 15 + 16}" height="22" rx="11" fill="#FFFDF8" opacity=".95"/>'
                           f'<text x="{x}" y="{y + 1}" font-family="Huninn" font-size="15" fill="{INK}" text-anchor="middle">{t}</text>')
    over = (ring(bx[0], bx[1], 23) + ring(under_bed[0], under_bed[1] - 1, 19) + ring(on_desk[0], on_desk[1], 20) + ring(under_desk[0], under_desk[1], 21)
            + lab(bx[0], bx[1] - 34, "床上面") + lab(under_bed[0] + 2, 293, "床底下") + lab(on_desk[0] - 6, on_desk[1] - 30, "書桌上面") + lab(under_desk[0] - 4, 293, "書桌下面"))
    o = [header("我的家・臥室")]
    o.append(room_at(room("home_bedroom", "box", BEDROOM, things, top=over), 62))
    o.append(strip(352, "要記住", ["ball", "duck", "cup", "shoe"]))
    o.append(squirrel(14, 428, "talk", 92))
    o.append(bubble(96, 440, 284, "皮球在床上面，<br>小鴨在床底下睡覺！"))
    o.append(note(560, "15 一樣家具兩個地方",
                  "同一張床，<b>上面</b>和<b>下面</b>都可以藏；書桌、沙發、餐桌、箱子（裡面／上面）也一樣。"
                  "小朋友要分清楚的不是「哪一樣家具」，而是<b>家具的哪裡</b>，最能練方位詞。<br>"
                  '<span class="chip">小小 不用（一樣家具一個地方）</span> <span class="chip">中 有時候一對</span> <span class="chip">大 常常有</span><br>'
                  "一個房間還是 4 個地方：兩個地方的家具算兩個，房間裡就少放一樣。"))
    return page("".join(o))


# ---------------------------------------------------------------- 16 更多家具
def p16():
    fids = ["wardrobe", "bed", "crib", "desk"]
    body = room("home_bedroom", "box", fids, [])
    sl = furniture.placed(fu_of("crib"))
    o = [f'<div class="abs" style="left:0;top:0;width:{W}px;height:844px;background:#F5EFE6"></div>']
    o.append(f'<div class="abs" style="left:0;top:0;width:{W}px;height:52px;background:#E6E6DC"></div>')
    o.append(at(18, 12, 40, '<svg width="26" height="26" viewBox="0 0 24 24"><path d="M20 11 H7.8 L13.4 5.4 L12 4 L4 12 L12 20 L13.4 18.6 L7.8 13 H20 Z" fill="#3A2C26"/></svg>'))
    o.append(at(70, 10, 300, '<div style="font-size:22px;color:#3A2C26">排「我的家」</div>'))
    o.append(at(18, 62, 360, '<div style="font-size:17px">2. 臥室裡有什麼（從左到右）</div>'))
    o.append(at(45, 90, 300, f'<div style="border-radius:14px;overflow:hidden">{svg_block(body)}</div>'))
    names = [("左邊", "衣櫃", "藏在裡面"), ("中間偏左", "床", "藏在上面"), ("中間偏右", "嬰兒床", "藏在裡面"), ("右邊", "書桌", "藏在下面")]
    for i, (a, b, c) in enumerate(names):
        sel = i == 2
        o.append(f'<div class="abs" style="left:{18 + i * 89}px;top:324px;width:84px;height:62px;background:#fff;border-radius:12px;'
                 f'border:{"3px solid #F3A66E" if sel else "1.5px solid " + LINE};text-align:center;padding-top:4px">'
                 f'<div style="font-size:11.5px;color:{SOFT}">{a}</div><div style="font-size:15px">{b}</div><div style="font-size:11.5px;color:{SOFT}">{c}</div></div>')
    o.append(at(18, 394, 360, '<div style="font-size:15px;color:#5E4C40">換成：<span style="color:#C0542F">（橘色的「新」是 0.2 加的）</span></div>'))
    picks = ["crib", "low_table", "microwave", "water_dispenser", "fan", "book_rack", "bunk_bed", "drying_rack", "fish_tank", "massage_chair",
             "shoe_cabinet", "tv_stand", "sofa", "rice_cooker", "altar"]
    for i, fid in enumerate(picks):
        r, c = divmod(i, 5)
        fu = fu_of(fid)
        text = layer_svg(fu, "back", "box")[0]
        d = layer_svg(fu, "door", "box")
        if d:
            vbw, vbh = fu.w + 2 * PAD, fu.h + 2 + 2 * PAD
            text = drawn("box", nest(text, 0, 0, vbw, vbh) + nest(d[0], fu.w / 2 + PAD + d[1][0], fu.h + PAD + d[1][1], d[1][2], d[1][3]), vbw, vbh)
        new = fid in NEW
        sel = fid == "crib"
        badge = '<div style="position:absolute;right:-5px;top:-7px;background:#F0904A;color:#fff;font-size:11.5px;padding:0 6px;border-radius:9px">新</div>' if new else ""
        o.append(f'<div class="abs" style="left:{18 + c * 72}px;top:{422 + r * 78}px;width:66px;height:72px;background:#fff;border-radius:12px;'
                 f'border:{"3px solid #F3A66E" if sel else "1.5px solid " + LINE};text-align:center">{badge}'
                 f'<img src="{data_uri(text)}" style="width:50px;height:48px;object-fit:contain;margin-top:4px">'
                 f'<div style="font-size:12.5px">{fu.zh}</div></div>')
    o.append(note(670, "16 「我的家」更多家具",
                  "家長排「我的家」時多 <b>10 樣</b>（有橘色「新」的）。現在的 21 樣都留著，鞋櫃、電視櫃本來就有。"
                  "每樣都有一個方位詞，例如「嬰兒床裡面」「電風扇後面」「按摩椅上面」。"))
    return page("".join(o))


# ---------------------------------------------------------------- 17 四季和天氣
def weather(kind):
    """Extra paint on 阿嬤家・門口埕 (only the backdrop changes)."""
    o = []
    if kind == "rain":
        o.append(f'<path d="{rr(10, 10, 380, 180, 18, cute=False).d}" fill="#5E6E8A" opacity=".45"/>')
        for x, y, s in ((90, 36, 1.2), (220, 28, 1.4), (330, 40, 1.1)):
            o.append(flat(smooth([(x - 30 * s, y), (x - 16 * s, y - 14 * s), (x, y - 18 * s), (x + 16 * s, y - 14 * s), (x + 30 * s, y), (x, y + 6 * s)]), "#C9D2E0"))
        d = "".join(f"M{x + (y * 7) % 23},{y} l-5,13" for x in range(18, 390, 26) for y in range(56, 260, 34))
        o.append(line(d, "#E4F1FB", 2, .85))
        o.append(flat(ell(120, 278, 40, 6), "#A9C8E0", .7) + flat(ell(300, 280, 34, 5), "#A9C8E0", .7))
    elif kind == "snow":
        o.append(f'<path d="{rr(10, 10, 380, 180, 18, cute=False).d}" fill="#DDE6F2" opacity=".55"/>')
        o.append(flat(smooth([(26, 98), (110, 80), (200, 58), (290, 80), (374, 98), (360, 106), (290, 90), (200, 70), (110, 90), (40, 106)]), "#FFFFFF"))
        o.append(flat(smooth([(10, 236), (120, 226), (240, 238), (390, 228), (390, 272), (380, 290), (20, 290), (10, 272)]), "#FFFFFF", .8))
        o.append("".join(flat(circ(x + (y * 11) % 19, y, 2.6 if (x + y) % 3 else 3.6), "#FFFFFF") for x in range(16, 390, 30) for y in range(24, 220, 32)))
    elif kind == "newyear":
        o.append(flat(rr(150, 116, 14, 64, 3, cute=False), "#D9473A") + flat(rr(236, 116, 14, 64, 3, cute=False), "#D9473A"))
        o.append(flat(rr(168, 102, 64, 14, 3, cute=False), "#D9473A"))
        o.append(f'<path d="M200,128 L214,142 L200,156 L186,142 Z" fill="#E14B3D"/><text x="200" y="148" font-family="Huninn" font-size="15" fill="#F7D468" text-anchor="middle">福</text>')
        for x, t in ((157, "春"), (243, "福")):
            o.append(f'<text x="{x}" y="{140}" font-family="Huninn" font-size="10" fill="#F7D468" text-anchor="middle">{t}</text>')
        o.append(line("M30,96 Q200,118 370,96", "#8A5A3A", 1.4))
        for x in (70, 130, 270, 330):
            y = 96 + 22 * (1 - ((x - 200) / 170) ** 2) * .95
            o.append(line(f"M{x},{y} v6", "#8A5A3A", 1.4))
            o.append(piece(ell(x, y + 18, 13, 12), RED, 0) + flat(rr(x - 6, y + 4, 12, 4, 2, cute=False), YEL) + line(f"M{x},{y + 30} v8", YEL, 2))
    return "".join(o)


def p17():
    things = [(1, "duck", "smile"), (3, "hat", "smile")]
    kinds = [("sun", "平常（晴天）"), ("rain", "下雨天"), ("snow", "下雪（冬天）"), ("newyear", "過年")]
    o = [header("阿嬤家・門口埕")]
    for i, (k, label) in enumerate(kinds):
        r, c = divmod(i, 2)
        body = room("grandma_yard", "box", YARD, things, bg_extra=weather(k) if k in ("rain", "snow") else "",
                    top=weather(k) if k == "newyear" else "")
        o.append(at(10 + c * 188, 64 + r * 170, 182,
                    f'<div style="border-radius:12px;overflow:hidden">{svg_block(body)}</div>'
                    f'<div style="text-align:center;font-size:17px;margin-top:4px">{label}</div>'))
    o.append(squirrel(14, 412, "talk", 86))
    o.append(bubble(92, 420, 288, "下雨了！小鴨還是在<br>竹椅上面喔。", size=19))
    o.append(note(528, "17 四季和天氣",
                  "同一間房子，只換<b>背景</b>：下雨、下雪、過年的春聯和燈籠（也可以加中秋的月亮）。"
                  "家具、藏東西的地方、東西都<b>完全一樣</b>，所以不會變難，只是新鮮。室內的房間從窗戶看得到天氣，再多一兩樣小裝飾。<br>"
                  '<span class="chip">雨滴、雪花慢慢落下</span> <span class="chip">下雨聲小小的</span> <span class="chip">不會擋到要點的地方</span><br>'
                  "台灣很少下雪，雪是「好玩的冬天」，不是真的天氣。"))
    return page("".join(o))


# ---------------------------------------------------------------- 18 家長看進步
def chart():
    """This month's 「一次記得住幾樣」: one dot a day played (an example), a thin line through them."""
    days = [(1, 3), (2, 3), (4, 3), (5, 3), (7, 3), (8, 3), (9, 4), (11, 3), (12, 4), (13, 4)]
    x0, x1, y0, y1 = 44, 318, 18, 128
    X = lambda d: x0 + (d - 1) / 30 * (x1 - x0)
    Y = lambda v: y1 - (v - 2) / 4 * (y1 - y0)
    o = []
    for v in range(2, 7):
        o.append(f'<path d="M{x0},{Y(v):.1f} H{x1}" stroke="#EDE3D4" stroke-width="1"/>')
        o.append(f'<text x="{x0 - 8}" y="{Y(v) + 5:.1f}" font-family="Huninn" font-size="13" fill="{SOFT}" text-anchor="end">{v} 樣</text>')
    for d, t in ((1, "1 日"), (8, "8 日"), (15, "15 日"), (22, "22 日"), (29, "29 日")):
        o.append(f'<text x="{X(d):.1f}" y="{y1 + 20}" font-family="Huninn" font-size="12.5" fill="{SOFT}" text-anchor="middle">{t}</text>')
    o.append(f'<path d="M{X(13):.1f},{y0 - 4} V{y1}" stroke="#D9CBB6" stroke-width="1" stroke-dasharray="3 3"/>')
    o.append(f'<text x="{X(13) + 5:.1f}" y="{y0 + 4}" font-family="Huninn" font-size="12" fill="{SOFT}">今天</text>')
    pts = " L".join(f"{X(d):.1f},{Y(v):.1f}" for d, v in days)
    o.append(f'<path d="M{pts}" fill="none" stroke="#5FB3A8" stroke-width="2" stroke-linejoin="round"/>')
    for d, v in days:
        o.append(f'<circle cx="{X(d):.1f}" cy="{Y(v):.1f}" r="4.5" fill="#5FB3A8" stroke="#FFFFFF" stroke-width="2"/>')
    return svg_block("".join(o), 330, 156)


def p18():
    o = [f'<div class="abs" style="left:0;top:0;width:{W}px;height:844px;background:#F5EFE6"></div>']
    o.append(at(18, 12, 40, '<svg width="26" height="26" viewBox="0 0 24 24"><path d="M6 4.6 L12 10.6 L18 4.6 L19.4 6 L13.4 12 L19.4 18 L18 19.4 L12 13.4 L6 19.4 L4.6 18 L10.6 12 L4.6 6 Z" fill="#3A2C26"/></svg>'))
    o.append(at(70, 10, 300, '<div style="font-size:22px;color:#3A2C26">家長模式・看進步</div>'))
    card = "position:absolute;left:14px;width:362px;background:#FFFDF8;border-radius:18px;padding:12px 14px"
    o.append(f'<div style="{card};top:58px;height:266px">'
             f'<div style="font-size:15px;color:{SOFT}">12 月：一次記得住幾樣（沒偷看）</div>'
             f'<div style="font-size:19px;margin:4px 0 2px">月初多半 3 樣，這幾天常常 4 樣</div>'
             f'<div style="margin-top:4px">{chart()}</div>'
             f'<div style="font-size:13px;color:{SOFT};line-height:1.45">每個點是玩過的一天，記得最多、又沒偷看的樣數。圖上的數字是範例。</div></div>')
    words = [("後面", 6), ("旁邊", 3), ("下面", 2), ("上面", 1), ("裡面", 0)]
    rows = ""
    for w_, n in words:
        bar = f'<div style="height:10px;width:{max(4, n * 30)}px;background:{"#E39A6E" if w_ == "後面" else "#CDBFAE"};border-radius:0 5px 5px 0"></div>'
        rows += (f'<div style="display:flex;align-items:center;gap:10px;margin:5px 0"><div style="width:44px;font-size:16px">{w_}</div>{bar}'
                 f'<div style="font-size:13px;color:{SOFT}">{"偷看 " + str(n) + " 次" if n else "都找得到"}</div></div>')
    o.append(f'<div style="{card};top:336px;height:252px">'
             f'<div style="font-size:15px;color:{SOFT}">這個月比較常找不到的方位詞</div>'
             f'<div style="font-size:19px;margin:4px 0 6px">「後面」還在練習</div>{rows}'
             f'<div style="margin-top:8px;background:#E6F3F0;border-radius:12px;padding:7px 10px;font-size:14px;line-height:1.45;color:#3E6B64">'
             f'在家試試看：把襪子藏在枕頭<b style="font-weight:normal;color:#C0542F">後面</b>，一起說「在後面！」</div></div>')
    o.append(note(614, "18 家長看進步",
                  "家長模式多一頁：這個月「一次記得住幾樣」的小圖，和<b>最常找不到的方位詞</b>，附一個在家玩的小點子。"
                  "只寫平平淡淡的話，不打分數、不排名、不和別人比；<b>小朋友在遊戲裡看不到</b>。"))
    return page("".join(o))


# ================================================================ render
PAGES = {"11_少了什麼": p11, "12_誰換位置了": p12, "13_明天還記得嗎": p13, "14_牆上的位置": p14,
         "15_上面下面": p15, "16_更多家具": p16, "17_四季天氣": p17, "18_家長看進步": p18}


def render(html, out, w, h, scale=2):
    p = SCRATCH / f"mp02_{os.getpid()}_{out.stem}.html"
    p.write_text(html)
    env = dict(os.environ)
    env["NODE_PATH"] = env.get("NODE_PATH", "") + ":/opt/node-tools/node_modules"
    try:
        subprocess.run(["node", str(HERE / "render.js"), str(p), str(out), str(w), str(h), str(scale)], check=True, env=env)
    finally:
        p.unlink(missing_ok=True)


def contact_sheet(names):
    cw_, ch_, gap, m = 232, 502, 24, 30
    per = 4
    rows = (len(names) + per - 1) // per
    w = per * cw_ + (per - 1) * gap + 2 * m
    top = 74
    rowh = ch_ + 60
    h = top + rows * rowh + 16
    items = [f'<div style="position:absolute;left:0;top:20px;width:{w}px;text-align:center;font:30px Huninn;color:{INK}">記憶小宮殿 0.2 草圖（等你看過再寫程式）</div>']
    for i, n in enumerate(names):
        r, c = divmod(i, per)
        x = m + c * (cw_ + gap)
        y = top + r * rowh
        items.append(f'<div style="position:absolute;left:{x}px;top:{y}px;width:{cw_}px;text-align:center">'
                     f'<img src="file://{HERE / (n + ".png")}" style="width:{cw_}px;height:{ch_}px;border-radius:18px;box-shadow:0 6px 16px rgba(90,60,40,.2)">'
                     f'<div style="font:21px Huninn, sans-serif;color:{INK};margin-top:9px">{n.replace("_", " ")}</div></div>')
    css = f"@font-face {{ font-family: Huninn; src: url('file://{FONT}'); }} * {{ margin:0; padding:0 }} body {{ width:{w}px; height:{h}px; background:#F7F1E8; position:relative }}"
    return f'<!doctype html><html><head><meta charset="utf-8"><style>{css}</style></head><body>{"".join(items)}</body></html>', w, h


def main(only=None):
    for name, make in PAGES.items():
        if only not in (None, name.split("_")[0]):
            continue
        render(make(), HERE / f"{name}.png", W, H, 2)
        print(name)
    if only in (None, "c"):
        html, w, h = contact_sheet(list(PAGES))
        render(html, HERE / "0.2_總覽.png", w, h, 1.25)
        print("0.2_總覽")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else None)
