"""The six palaces, their rooms along the route, and each room's background (docs/design.md 「六個宮殿」).
Writes the furniture of each palace in its style (furniture.py), the backgrounds, and
app/lib/core/palace_data.dart (never edit it by hand).

    box      我的家 (and every room kind a parent can choose for it), 阿嬤家 (三合院)
    balloon  動物園, 夜市
    stitch   城堡, 海底

A room is 400 x 300 units: the wall (or sky, or water) above, the floor (or ground) below the line at
y 190, furniture standing on y 268 in four slots (furniture.SLOTS).
"""
import kit
from kit import (BLUE, CORAL, CREAM, GRN, KRAFT, KRAFT_D, KRAFT_L, LILAC, ORA, PINK, RED, SKY, TEAL, YEL, circ, dk,
                 ell, flat, group, kface, line, lt, piece, poly, rr, smooth)
import furniture

W, H = 400, 300
WALL_Y = 190

STYLES = {"home": "box", "grandma": "box", "zoo": "balloon", "market": "balloon", "castle": "stitch", "sea": "stitch"}

# palace -> [(room id, 中文, background, [furniture in slots 1..4])], in route order.
PALACES = {
    "home": [
        ("entry", "玄關", "home_entry", ["shoe_cabinet", "plant", "stool", "front_door"]),
        ("living", "客廳", "home_living", ["lamp", "sofa", "tv_stand", "bookcase"]),
        ("kitchen", "廚房", "home_kitchen", ["fridge", "rice_cooker", "dining_table", "cupboard"]),
        ("bedroom", "臥室", "home_bedroom", ["wardrobe", "bed", "toy_box", "desk"]),
    ],
    "grandma": [
        ("yard", "門口埕", "grandma_yard", ["coop", "bamboo_chair", "water_jar", "bicycle"]),
        ("hall", "正廳", "grandma_hall", ["rattan_chair", "altar", "eight_table", "old_cabinet"]),
        ("kitchen", "灶腳", "grandma_kitchen", ["stove", "cupboard", "basket", "stool"]),
        ("garden", "菜園", "grandma_garden", ["cabbage", "scarecrow", "wheelbarrow", "well"]),
    ],
    "zoo": [
        ("gate", "大門", "zoo_gate", ["ticket_booth", "bench", "balloon_cart", "flower_bed"]),
        ("bear", "台灣黑熊", "zoo_bear", ["tree_hole", "bear", "rock", "honey_pot"]),
        ("giraffe", "長頸鹿", "zoo_giraffe", ["tree", "giraffe", "feeder", "hay"]),
        ("penguin", "企鵝館", "zoo_penguin", ["igloo", "penguin", "ice", "pool"]),
    ],
    "castle": [
        ("bridge", "吊橋", "castle_bridge", ["flag", "castle_gate", "barrel", "shield"]),
        ("hall", "大廳", "castle_hall", ["armor", "throne", "long_table", "candle"]),
        ("tower", "塔樓", "castle_tower", ["telescope", "royal_bed", "chest", "window_plant"]),
        ("treasure", "寶藏室", "castle_treasure", ["coins", "treasure_chest", "cushion", "vase"]),
    ],
    "sea": [
        ("coral", "珊瑚", "sea_coral", ["seaweed", "coral", "anemone", "sea_rock"]),
        ("ship", "沉船", "sea_ship", ["anchor", "shipwreck", "barrel_sea", "ship_wheel"]),
        ("shells", "貝殼", "sea_shells", ["giant_clam", "sea_turtle", "conch", "sand_castle"]),
        ("treasure", "寶箱", "sea_treasure", ["treasure_sea", "octopus", "clay_jar", "sea_arch"]),
    ],
    "market": [
        ("entrance", "入口", "market_entrance", ["lantern_arch", "claw_machine", "scooter", "sign"]),
        ("food", "小吃攤", "market_food", ["eggcake_stall", "steamer", "plastic_stool", "small_table"]),
        ("games", "遊戲攤", "market_games", ["fish_pool", "ring_toss", "pinball", "prize_shelf"]),
        ("drinks", "飲料攤", "market_drinks", ["tea_stand", "ice_box", "straw_cup", "parasol"]),
    ],
}

# 排「我的家」: the room kinds a parent can choose (3 to 5 of them, the order they press is the route),
# with the furniture each starts with; every slot can hold any of HOME_CATALOG.
HOME_ROOMS = [
    ("entry", "玄關", "home_entry", ["shoe_cabinet", "plant", "stool", "front_door"]),
    ("living", "客廳", "home_living", ["lamp", "sofa", "tv_stand", "bookcase"]),
    ("kitchen", "廚房", "home_kitchen", ["fridge", "rice_cooker", "dining_table", "cupboard"]),
    ("bedroom", "臥室", "home_bedroom", ["wardrobe", "bed", "toy_box", "desk"]),
    ("bath", "浴室", "home_bath", ["bathtub", "washer", "sink", "laundry_basket"]),
    ("balcony", "陽台", "home_balcony", ["washer", "plant", "laundry_basket", "stool"]),
]
HOME_CATALOG = ["shoe_cabinet", "stool", "plant", "front_door", "sofa", "tv_stand", "lamp", "bookcase", "fridge",
                "rice_cooker", "dining_table", "cupboard", "bed", "wardrobe", "toy_box", "desk", "bathtub", "washer",
                "sink", "laundry_basket", "altar",
                # 0.2: ten more found in Taiwanese homes (docs/design.md 「更多我的家的家具」)
                "crib", "low_table", "microwave", "water_dispenser", "fan", "book_rack", "bunk_bed",
                "drying_rack", "fish_tank", "massage_chair"]

# 牆上的位置 (0.2, only at 大: docs/design.md): each room has a fifth place up on the wall, drawn at
# every level (a shelf, a picture frame, a clock; outdoors a branch, at the night market a lantern,
# under the sea a big bubble). background -> (kind, x, y of the thing's centre). Its place is
# touched in a box that never meets any furniture's (the fixed rooms' own; in 「我的家」 any piece a
# parent may put in any slot), checked by build().
WALLS = {
    "home_entry": ("shelf", 96, 44), "home_living": ("clock", 300, 40), "home_kitchen": ("frame", 300, 42),
    "home_bedroom": ("shelf", 96, 44), "home_bath": ("shelf", 300, 44), "home_balcony": ("branch", 300, 44),
    "grandma_yard": ("shelf", 300, 112), "grandma_hall": ("clock", 96, 50), "grandma_kitchen": ("shelf", 290, 66),
    "grandma_garden": ("branch", 110, 64),
    "zoo_gate": ("clock", 330, 104), "zoo_bear": ("branch", 262, 72), "zoo_giraffe": ("branch", 330, 70),
    "zoo_penguin": ("shelf", 200, 36),
    "castle_bridge": ("clock", 335, 96), "castle_hall": ("frame", 214, 50), "castle_tower": ("shelf", 300, 60),
    "castle_treasure": ("frame", 110, 46),
    "sea_coral": ("bubble", 300, 70), "sea_ship": ("bubble", 70, 60), "sea_shells": ("bubble", 200, 70),
    "sea_treasure": ("bubble", 300, 64),
    "market_entrance": ("lantern", 290, 100), "market_food": ("lantern", 200, 62), "market_games": ("lantern", 110, 62),
    "market_drinks": ("lantern", 200, 62),
}
# kind -> (中文, word, the thing drawn before the piece (behind it, in it))
WALL_KINDS = {
    "shelf": ("架子", "on", False), "clock": ("時鐘", "on", False), "branch": ("樹枝", "on", False),
    "frame": ("相框", "behind", True), "lantern": ("燈籠", "behind", True), "bubble": ("大泡泡", "in", True),
}
WALL_THING = 30
WALL_HIT = (-34, -24, 68, 58)     # around the thing's centre

# 四季和天氣 (0.2): where the weather shows. Indoors through the windows (x, y, w, h of the glass);
# outdoors the whole sky above the ground; under the sea none (過年 still decorates).
WINDOWS = {
    "home_living": [(174, 54, 52, 38)], "home_kitchen": [(174, 50, 52, 38)], "home_bedroom": [(174, 54, 52, 38)],
    "home_bath": [(174, 60, 52, 36)], "home_balcony": [(34, 40, 332, 110)], "grandma_kitchen": [(174, 56, 48, 32)],
    "zoo_penguin": [(64, 64, 272, 82)], "castle_tower": [(174, 46, 52, 68)],
}
OUTDOOR = {"grandma_yard", "grandma_garden", "zoo_gate", "zoo_bear", "zoo_giraffe", "castle_bridge",
           "market_entrance", "market_food", "market_games", "market_drinks"}


# ================================================================ backgrounds
def _wall_floor(wall, floor, inner=True):
    """The inside of a big rounded box (indoors): wall, side walls in perspective, a floor."""
    o = []
    x0, x1, y0, y1 = 4, 396, 4, 296
    o.append(piece(rr(x0, y0, x1 - x0, y1 - y0, 22, cute=False), KRAFT if kit.STYLE == "box" else dk(wall, .1), 0))
    bx0, bx1 = 34, 366
    o.append(flat(poly([(x0 + 8, y0 + 8), (x1 - 8, y0 + 8), (bx1, 22), (bx0, 22)]), kit.pastel(dk(wall, .12))))
    o.append(flat(poly([(x0 + 8, y0 + 8), (bx0, 22), (bx0, WALL_Y), (x0 + 8, y1 - 8)]), kit.pastel(dk(wall, .07))))
    o.append(flat(poly([(x1 - 8, y0 + 8), (bx1, 22), (bx1, WALL_Y), (x1 - 8, y1 - 8)]), kit.pastel(dk(wall, .1))))
    o.append(flat(rr(bx0, 22, bx1 - bx0, WALL_Y - 22, 2, cute=False), kit.pastel(wall)))
    o.append(flat(poly([(bx0, WALL_Y), (bx1, WALL_Y), (x1 - 8, y1 - 8), (x0 + 8, y1 - 8)]), kit.pastel(floor)))
    for i in range(1, 6):
        t = i / 6
        o.append(line(f"M{bx0 + (bx1 - bx0) * t:.1f},{WALL_Y} L{x0 + 8 + (x1 - x0 - 16) * t:.1f},{y1 - 8}", dk(floor, .12), 1.2, .45))
    return "".join(o)


def _outdoor(sky, ground, horizon=WALL_Y):
    o = [piece(rr(4, 4, 392, 292, 22, cute=False), kit.pastel(dk(ground, .15)), 0, thick=False)]
    o.append(f'<path d="{rr(10, 10, 380, 280, 18, cute=False).d}" fill="{kit.lg([(0, lt(sky, .35)), (1, lt(sky, .05))])}"/>')
    o.append(flat(smooth([(10, horizon), (110, horizon - 10), (220, horizon + 2), (320, horizon - 8), (390, horizon), (390, 272), (380, 290), (20, 290), (10, 272)]), kit.pastel(ground)))
    return "".join(o)


def window(x, y, w=64, h=50):
    return (piece(rr(x, y, w, h, 12), "#FFFFFF", 1) + flat(rr(x + 6, y + 6, w - 12, h - 12, 8), lt(SKY, .25))
            + line(f"M{x + w / 2},{y + 6} V{y + h - 6} M{x + 6},{y + h / 2} H{x + w - 6}", kit.KRAFT_D, 3))


def frame(x, y, col):
    return piece(rr(x, y, 34, 28, 8), "#FFFFFF", 1) + flat(rr(x + 5, y + 5, 24, 18, 4, cute=False), lt(col, .3))


def clock(x, y):
    return piece(circ(x, y, 15), "#FFFFFF", 1) + line(f"M{x},{y} V{y - 9} M{x},{y} H{x + 6}", kit.DARK, 2) + kface(x, y + 5, .25)


def cloud(x, y, s=1.0):
    return flat(smooth([(x - 24 * s, y), (x - 14 * s, y - 12 * s), (x, y - 16 * s), (x + 14 * s, y - 12 * s), (x + 24 * s, y), (x, y + 4 * s)]), "#FFFFFF", .85)


def bricks(x0, y0, x1, y1, col):
    o = [flat(rr(x0, y0, x1 - x0, y1 - y0, 6, cute=False), kit.pastel(col))]
    d = ""
    for r, y in enumerate(range(int(y0) + 12, int(y1), 12)):
        d += f"M{x0},{y} H{x1}"
        for x in range(int(x0) + (12 if r % 2 else 0), int(x1), 24):
            d += f"M{x},{y} V{y + 12}"
    o.append(line(d, lt(col, .45), 1.4, .7))
    return "".join(o)


def bg(name):
    """One background: its style is set by the caller."""
    s = kit.STYLE
    if name.startswith("home_"):
        kind = name[5:]
        wall, floor = {"entry": ("#F3E4C8", "#D6AF80"), "living": ("#F6E2D4", "#D9B07E"), "kitchen": ("#E2F0E4", "#E2C49A"),
                       "bedroom": ("#E6E0F4", "#DDB98C"), "bath": ("#DDEFF6", "#C9DCE6"), "balcony": ("#FBE9C8", "#C7B39A")}[kind]
        o = _wall_floor(wall, floor)
        o += {"entry": frame(170, 60, PINK) + clock(232, 74), "living": window(168, 48) + frame(70, 70, YEL),
              "kitchen": window(168, 44) + line("M60,110 H130", KRAFT_D, 3) + flat(circ(78, 102, 7), RED) + flat(circ(98, 102, 7), YEL),
              "bedroom": window(168, 48) + flat(smooth([(290, 70), (300, 60), (310, 70), (300, 84)]), YEL),
              "bath": flat(rr(170, 56, 60, 44, 14), lt(SKY, .4)) + "".join(line(f"M{x},140 h20", "#FFFFFF", 2, .7) for x in range(50, 350, 40)),
              "balcony": flat(rr(34, 40, 332, 120, 4, cute=False), lt(SKY, .3)) + cloud(110, 80) + cloud(270, 64, .8) + "".join(line(f"M{x},150 V190", "#C7B39A", 4) for x in range(44, 360, 24)) + line("M34,150 H366", "#C7B39A", 5)}[kind]
        return o
    if name == "grandma_yard":
        o = _outdoor("#9ED3F2", "#D9B48A")
        o += bricks(40, 92, 360, WALL_Y, "#D9785E") + piece(poly([(30, 96), (200, 60), (370, 96)]), "#C9604A", 1)
        o += flat(rr(170, 120, 60, 70, 10, cute=False), dk("#D9785E", .3)) + cloud(80, 40) + cloud(320, 34, .7)
        return o
    if name == "grandma_hall":
        o = _wall_floor("#F2DCC0", "#C9895E") + flat(rr(150, 40, 100, 70, 10), RED, .8) + flat(rr(162, 52, 76, 46, 8), lt(YEL, .3))
        return o + line("M60,60 V150 M340,60 V150", RED, 6, .7)
    if name == "grandma_kitchen":
        return _wall_floor("#EBD8BA", "#BFA27E") + bricks(40, 140, 360, WALL_Y, "#D9906E") + window(168, 50, 60, 44)
    if name == "grandma_garden":
        o = _outdoor("#A7DAF2", "#B7D98A") + cloud(90, 50) + cloud(300, 40, .8) + flat(circ(340, 48, 18), YEL)
        return o + "".join(line(f"M{x},{WALL_Y + 6} q10,-12 20,0", dk("#B7D98A", .2), 2, .6) for x in range(30, 380, 46))
    if name.startswith("zoo_"):
        kind = name[4:]
        if kind == "penguin":
            o = _wall_floor("#CDE8F6", "#EAF6FB") + flat(rr(60, 60, 280, 90, 20), lt(SKY, .2)) + cloud(130, 100, .7)
            return o + "".join(flat(circ(x, 90 + (x % 3) * 12, 3), "#FFFFFF", .8) for x in range(90, 320, 30))
        o = _outdoor("#9FD6F5", {"gate": "#A9DA8A", "bear": "#9CC98A", "giraffe": "#C9DA82"}[kind])
        o += cloud(80, 46) + cloud(300, 36, .8)
        if kind == "gate":
            o += piece(rr(60, 60, 280, 30, 15), PINK, 1) + "".join(piece(circ(x, 52, 9), c, 0) for x, c in ((90, RED), (150, YEL), (250, TEAL), (310, LILAC)))
        elif kind == "bear":
            o += piece(smooth([(10, 160), (90, 100), (180, 140), (260, 90), (390, 150), (390, 190), (10, 190)]), "#8FBF7E", 0)
        else:
            o += piece(smooth([(10, 170), (120, 130), (240, 160), (390, 120), (390, 190), (10, 190)]), "#E8D08A", 0)
        return o + line("M10,214 H390", lt("#B08560", .2), 4, .7) + "".join(line(f"M{x},204 V224", lt("#B08560", .2), 4, .7) for x in range(20, 390, 30))
    if name.startswith("market_"):
        kind = name[7:]
        o = _outdoor("#4A5A8E", "#C9A98A")
        o += f'<path d="{rr(10, 10, 380, 180, 18, cute=False).d}" fill="{kit.lg([(0, "#3C4778"), (1, "#7A84B8")])}"/>'
        o += "".join(flat(circ(x, 24 + (x * 7) % 40, 1.8), "#FFF6C8", .8) for x in range(30, 380, 37))
        o += line("M10,58 Q200,92 390,58", "#E8D8A8", 1.6)
        for i, x in enumerate(range(40, 380, 44)):
            y = 58 + 34 * (1 - ((x - 200) / 190) ** 2) * .95
            o += piece(ell(x, y + 10, 9, 11), (RED, ORA, YEL)[i % 3], 0)
        o += {"entrance": "", "food": piece(rr(40, 110, 320, 20, 10), "#F2A0A0", 0),
              "games": piece(rr(40, 110, 320, 20, 10), "#9ED38A", 0), "drinks": piece(rr(40, 110, 320, 20, 10), "#8FD0C4", 0)}[kind]
        return o
    if name.startswith("castle_"):
        kind = name[7:]
        if kind == "bridge":
            o = _outdoor("#B4DAF4", "#A8C98A") + cloud(90, 44) + cloud(310, 54, .8)
            o += piece(rr(20, 70, 90, 120, 16), "#C9BCE0", 1) + piece(rr(290, 70, 90, 120, 16), "#C9BCE0", 1)
            return o + flat(rr(10, 226, 380, 22, 10), lt(SKY, .1), .8)
        o = _wall_floor({"hall": "#E2DCF0", "tower": "#F0DCE8", "treasure": "#E8E0CC"}[kind], {"hall": "#B8A8C8", "tower": "#C9A8B8", "treasure": "#C9B07A"}[kind])
        o += "".join(line(f"M40,{y} H360", "#FFFFFF", 1.4, .5) for y in (60, 100, 140))
        if kind == "hall":
            o += piece(smooth([(80, 40), (110, 40), (110, 110), (95, 98), (80, 110)]), RED, 0) + piece(smooth([(290, 40), (320, 40), (320, 110), (305, 98), (290, 110)]), BLUE, 0)
        elif kind == "tower":
            o += piece(rr(168, 40, 64, 80, 32), lt(SKY, .3), 1) + kit.sparkle(200, 70, 8, YEL)
        else:
            o += kit.sparkle(80, 70, 10, YEL) + kit.sparkle(320, 90, 8, YEL) + kit.sparkle(200, 50, 7, PINK)
        return o
    if name.startswith("sea_"):
        kind = name[4:]
        o = [piece(rr(4, 4, 392, 292, 22, cute=False), "#3E7FB0", 0, thick=False)]
        o.append(f'<path d="{rr(10, 10, 380, 280, 18, cute=False).d}" fill="{kit.lg([(0, "#9FD8F2"), (1, "#4F9AD0")])}"/>')
        o.append(flat(smooth([(10, 200), (120, 186), (260, 204), (390, 190), (390, 272), (380, 290), (20, 290), (10, 272)]), kit.pastel("#EBD59E")))
        o.append("".join(line(f"M{x},{30 + i * 7} q14,-6 28,0", "#FFFFFF", 1.6, .4) for i, x in enumerate(range(30, 380, 70))))
        o.append("".join(flat(circ(x, y, r), "#FFFFFF", .45) for x, y, r in ((60, 120, 5), (70, 100, 3), (330, 140, 6), (340, 116, 3.5), (200, 90, 4))))
        if kind == "ship":
            o.append(flat(smooth([(240, 120), (300, 100), (360, 130), (380, 200), (230, 200)]), "#7FA9C8", .5))
        elif kind == "treasure":
            o.append(kit.sparkle(200, 70, 9, YEL, .8))
        return "".join(o)
    raise SystemExit(f"no background {name}")


def backgrounds():
    names = {}
    for palace, rooms in PALACES.items():
        for _, _, b, _ in rooms:
            names[b] = STYLES[palace]
    for _, _, b, _ in HOME_ROOMS:
        names[b] = "box"
    return names


# ================================================================ the wall places
def wall_piece(kind):
    """A wall place's picture, around its thing's centre (0, 0); returns (body, box)."""
    s = kit.STYLE
    if kind == "shelf":
        c = kit.WOOD if s != "stitch" else "#C9A3E0"
        o = piece(rr(-40, 15, 80, 10, 4, cute=False), c, 1)
        o += piece(poly([(-30, 25), (-18, 25), (-30, 41)]), dk(c, .1), 0) + piece(poly([(30, 25), (18, 25), (30, 41)]), dk(c, .1), 0)
        return o + kface(0, 33, .32), (-44, 9, 88, 38)
    if kind == "clock":
        o = piece(circ(0, 37, 22), "#FFFFFF", 1) + piece(circ(0, 37, 17), lt(YEL, .55), 0)
        o += line("M0,37 V24 M0,37 H10", kit.DARK, 2.4) + kface(0, 46, .28)
        return o, (-27, 11, 54, 54)
    if kind == "branch":
        c = "#A0714A"
        o = line("M-56,30 Q-20,20 4,17 Q24,15 42,8", c, 7)
        for x, y, r in ((-46, 22, 9), (-28, 30, 8), (30, 4, 9), (44, 14, 7), (-8, 28, 7)):
            o += piece(ell(x, y, r * 1.3, r * .8), kit.GRN, 0)
        return o + kface(-30, 26, .26), (-62, -6, 120, 50)
    if kind == "frame":
        o = piece(rr(-54, 3, 62, 50, 10), "#FFFFFF", 1) + flat(rr(-47, 10, 48, 36, 6, cute=False), lt(kit.GRN, .45))
        o += flat(smooth([(-46, 45), (-32, 27), (-20, 39), (-10, 31), (0, 45)]), lt(kit.GRN, .1)) + kface(-23, 21, .3)
        return o, (-58, -1, 70, 58)
    if kind == "lantern":
        o = line("M-20,-60 V-4", "#E8D8A8", 1.6) + piece(ell(-20, 16, 18, 17), RED, 1)
        o += piece(rr(-29, -5, 18, 6, 3, cute=False), YEL, 0) + piece(rr(-29, 31, 18, 6, 3, cute=False), YEL, 0)
        o += line("M-20,37 v10", YEL, 2) + kface(-20, 18, .3)
        return o, (-42, -62, 48, 112)
    if kind == "bubble":
        o = f'<path d="{circ(0, 0, 24).d}" fill="#FFFFFF" opacity=".28"/>'
        o += line(circ(0, 0, 24).d, "#FFFFFF", 2.2, .8) + line("M-15,-11 Q-12,-17 -5,-19", "#FFFFFF", 3, .9)
        return o, (-28, -28, 56, 56)
    raise SystemExit(f"no wall {kind}")


def wall_hit(name):
    _, x, y = WALLS[name]
    hx, hy, hw, hh = WALL_HIT
    return (x + hx, y + hy, hw, hh)


def _overlap(a, b):
    return a[0] < b[0] + b[2] and b[0] < a[0] + a[2] and a[1] < b[1] + b[3] and b[1] < a[1] + a[3]


def furniture_hits(fid, slot):
    """Every box a piece in [slot] may be touched in (absolute room units)."""
    fu = furniture.BY_ID[fid]
    hits = [furniture.placed(fu)["hit"]]
    if fu.second:
        hits += list(furniture.split_hits(fu))
    x = furniture.SLOTS[slot]
    return [(x + h[0], furniture.FLOOR + h[1], h[2], h[3]) for h in hits]


def check_walls():
    for name in backgrounds():
        if name not in WALLS:
            raise SystemExit(f"{name}: no wall place")
        hit = wall_hit(name)
        if hit[0] < 10 or hit[1] < 10 or hit[0] + hit[2] > 390:
            raise SystemExit(f"{name}: the wall place is off the room")
        if name.startswith("home_"):
            pieces = [(fid, s) for fid in HOME_CATALOG for s in range(4)]
        else:
            pieces = [(fid, s) for rooms in PALACES.values() for _, _, b, fs in rooms if b == name for s, fid in enumerate(fs)]
        for fid, s in pieces:
            for h in furniture_hits(fid, s):
                if _overlap(hit, h):
                    raise SystemExit(f"{name}: the wall place meets {fid} in slot {s + 1}")


def wall_files():
    out = set()
    for name, style in backgrounds().items():
        out.add((style, WALLS[name][0]))
    return sorted(out)


# ================================================================ 過年 (0.2)
def new_year():
    """過年: a string of red lanterns across the top and two red 斗方 (no words: the app never draws
    letters in a picture) in the upper corners, over any room."""
    o = [line("M24,22 Q200,52 376,22", "#B5453E", 1.6)]
    for i, x in enumerate((64, 132, 200, 268, 336)):
        y = 22 + 30 * (1 - ((x - 200) / 176) ** 2) * .95
        o.append(line(f"M{x},{y:.1f} v5", "#B5453E", 1.4))
        o.append(piece(ell(x, y + 16, 12, 11), RED, 0) + flat(rr(x - 6, y + 3, 12, 4, 2, cute=False), YEL) + line(f"M{x},{y + 27:.1f} v7", YEL, 2))
    for x in (46, 354):
        o.append(group(piece(rr(-15, -15, 30, 30, 4, cute=False), RED, 1) + flat(circ(0, 0, 7), YEL) + kit.sparkle(0, 0, 5, "#FFFFFF", .8), x, 78, rot=45))
    return "".join(o)


# ================================================================ the data for the app
def _extra(b, style):
    kind, x, y = WALLS[b]
    zh, word, before = WALL_KINDS[kind]
    _, (ax, ay, aw, ah) = _wall_box(kind, style)
    hx, hy, hw, hh = wall_hit(b)
    word = {"in": "inside"}.get(word, word)
    wall = (f"WallPlace('{zh}', Word.{word}, art: '{style}/w_{kind}', box: ({x + ax:g}, {y + ay:g}, {aw:g}, {ah:g}), "
            f"thing: ({x:g}, {y:g}, {WALL_THING}), hit: ({hx:g}, {hy:g}, {hw:g}, {hh:g}){', before: true' if before else ''})")
    sky = "Sky.outdoor" if b in OUTDOOR else ("Sky.sea" if b.startswith("sea_") else "Sky.indoor")
    win = ", ".join(f"({a:g}, {c:g}, {d:g}, {e:g})" for a, c, d, e in WINDOWS.get(b, []))
    return f", wall: {wall}, sky: {sky}" + (f", windows: [{win}]" if win else "")


def _wall_box(kind, style):
    kit.start()
    kit.STYLE = style
    return wall_piece(kind)


def dart_data():
    words = {"in": "inside", "on": "on", "under": "under", "beside": "beside", "behind": "behind", "front": "front", "middle": "middle"}
    del words
    out = ["// Written by design/art/rooms.py (python3 build.py rooms): do not edit by hand.",
           "part of 'content.dart';", "",
           "/// Each palace's rooms, in route order: the room, its background and the furniture in slots 1 to 4.",
           "const palaceRooms = <Palace, List<RoomPlan>>{"]
    for palace, rooms in PALACES.items():
        out.append(f"  Palace.{palace}: [")
        for rid, zh, b, fs in rooms:
            out.append(f"    RoomPlan('{rid}', '{zh}', '{STYLES[palace]}/bg_{b}', [{', '.join(repr(x) for x in fs)}]{_extra(b, STYLES[palace])}),")
        out.append("  ],")
    out.append("};")
    out.append("")
    out.append("/// The room kinds a parent can arrange 「我的家」 from, with the furniture each starts with.")
    out.append("const homeRoomKinds = <RoomPlan>[")
    for rid, zh, b, fs in HOME_ROOMS:
        out.append(f"  RoomPlan('{rid}', '{zh}', 'box/bg_{b}', [{', '.join(repr(x) for x in fs)}]{_extra(b, 'box')}),")
    out.append("];")
    out.append("")
    out.append("/// The furniture a parent can put in any slot of 「我的家」.")
    out.append(f"const homeCatalog = <String>[{', '.join(repr(x) for x in HOME_CATALOG)}];")
    return "\n".join(out) + "\n"


def build():
    furniture.check_layers()
    styles = {}
    for palace, rooms in PALACES.items():
        for _, _, _, fs in rooms:
            for fid in fs:
                styles.setdefault(fid, set()).add(STYLES[palace])
    for fid in HOME_CATALOG:
        styles.setdefault(fid, set()).add("box")
    unknown = [f for f in styles if f not in furniture.BY_ID]
    if unknown:
        raise SystemExit(f"unknown furniture: {unknown}")
    for fid, ss in sorted(styles.items()):
        if len(ss) > 1:
            raise SystemExit(f"{fid} is drawn in two styles: {ss}")
    n = 0
    for fid, ss in styles.items():
        n += len(furniture.write_layers(furniture.BY_ID[fid], next(iter(ss))))
    unused = [f.id for f in furniture.CATALOG if f.id not in styles]
    if unused:
        raise SystemExit(f"furniture never used: {unused}")
    for name, style in backgrounds().items():
        kit.start()
        kit.STYLE = style
        kit.write(f"{style}/bg_{name}", W, H, bg(name))
        n += 1
    check_walls()
    for style, kind in wall_files():
        body, (x, y, w, h) = _wall_box(kind, style)
        kit.write(f"{style}/w_{kind}", w, h, group(body, -x, -y))
        n += 1
    for style in ("box", "balloon", "stitch"):
        kit.start()
        kit.STYLE = style
        kit.write(f"{style}/newyear", W, H, new_year())
        n += 1
    data = kit.ROOT / "app" / "lib" / "core"
    data.mkdir(parents=True, exist_ok=True)
    (data / "furniture_data.dart").write_text(furniture.dart_data())
    (data / "palace_data.dart").write_text(dart_data())
    print(f"rooms: {n} files, furniture_data.dart, palace_data.dart")
