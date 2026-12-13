/// What is in the app (docs/design.md): the levels, the six palaces and their rooms, the furniture
/// (each one hiding place with one position word), the 36 things to remember, the ways to play and
/// the 30 回真實生活 cards. The rooms and the furniture's places come from design/art (rooms.py and
/// furniture.py write palace_data.dart and furniture_data.dart).
library;

part 'furniture_data.dart';
part 'palace_data.dart';

/// The three levels (docs/design.md 「三個難度的差別」).
enum Level {
  small('小小', '2 歲半～3 歲半'),
  mid('中', '3 歲半～4 歲半'),
  big('大', '4 歲半～6 歲');

  const Level(this.zh, this.ages);

  final String zh;
  final String ages;

  /// How many things a round starts with, and at most (docs/design.md 「數量怎麼慢慢加」).
  int get start => this == small ? 2 : 3;
  int get most => switch (this) { small => 3, mid => 4, big => 6 };

  /// The fewest things a round has (a hard round takes one away, never below this).
  static const least = 2;
}

/// The three cute styles, one per pair of palaces (the user's option B).
enum Style { box, balloon, stitch }

enum Palace {
  home('我的家', Style.box),
  grandma('阿嬤家', Style.box),
  zoo('動物園', Style.balloon),
  castle('城堡', Style.stitch),
  sea('海底', Style.stitch),
  market('夜市', Style.balloon);

  const Palace(this.zh, this.style);

  final String zh;
  final Style style;

  /// In the free version (docs/design.md 「以後上架和收費」).
  static const free = {Palace.home};
}

/// The ways to play. 少了什麼？ and 誰換位置了？ (0.2) remember the whole room, not one place;
/// 明天還記得嗎？ (0.2, it took over 0.1's 自己藏): the child hides, 松果 asks after midnight.
enum Mode {
  where('在哪裡？', 'mode_where', Level.small),
  what('這裡有什麼？', 'mode_what', Level.small),
  missing('少了什麼？', 'mode_missing', Level.small),
  swap('誰換位置了？', 'mode_swap', Level.mid),
  route('照路線走一圈', 'mode_route', Level.mid),
  self('明天還記得嗎？', 'mode_self', Level.small);

  const Mode(this.zh, this.icon, this.from);

  final String zh;

  /// Its picture under assets/art/ui/.
  final String icon;

  /// The youngest level that plays it.
  final Level from;

  bool forLevel(Level l) => l.index >= from.index;

  /// In the free version.
  static const free = {Mode.where, Mode.what, Mode.missing};

  /// Played in one room with everything in sight first (the whole picture is remembered).
  bool get whole => this == missing || this == swap;
}

/// The position words, in the order children learn them (docs/design.md 「方位詞」).
enum Word {
  inside('裡面'),
  on('上面'),
  under('下面'),
  beside('旁邊'),
  behind('後面'),
  front('前面'),
  middle('中間'),
  left('左邊'),
  right('右邊');

  const Word(this.zh);

  final String zh;
}

enum DoorKind { side, lid, round }

/// Which pictures a piece of furniture has: its back (always), a front drawn over the thing, a door.
enum Layers {
  back,
  backDoor,
  backFront,
  backFrontDoor;

  bool get front => this == backFront || this == backFrontDoor;
  bool get door => this == backDoor || this == backFrontDoor;
}

/// A door (or lid) in room units from the slot point: the app swings it about its left edge
/// (side, round) or its bottom edge (lid).
class Door {
  const Door(this.kind, this.x, this.y, this.w, this.h);

  final DoorKind kind;
  final double x, y, w, h;
}

/// 一樣家具兩個地方 (0.2, 中 and 大): a piece's second place, with its own word (a bed's 下面, a
/// table's 上面), its thing and, when both places are used in a round, where a finger touches each
/// ([hit] this one, [first] the piece's own place). In room units from the slot point.
class Second {
  const Second(this.word, {required this.thing, required this.hit, required this.first});

  final Word word;
  final (double, double, double) thing;
  final (double, double, double, double) hit;
  final (double, double, double, double) first;
}

/// 牆上的位置 (0.2, only at 大): a room's fifth place, up on the wall (a shelf, a frame, a clock, a
/// branch, a lantern, a big bubble). Drawn at every level; in room units (not from a slot).
class WallPlace {
  const WallPlace(this.zh, this.word, {required this.art, required this.box, required this.thing, required this.hit, this.before = false});

  final String zh;
  final Word word;

  /// Its picture under assets/art/, without .svg, and where it goes (x, y, w, h).
  final String art;
  final (double, double, double, double) box;
  final (double, double, double) thing;
  final (double, double, double, double) hit;

  /// The thing is drawn before the picture (behind a frame, in a bubble).
  final bool before;
}

/// Where a room's weather shows (四季和天氣, 0.2): through its windows (indoors), the whole sky
/// (outdoors), or nowhere (under the sea).
enum Sky { indoor, outdoor, sea }

/// One piece of furniture, one hiding place. Every place is in room units (a room is 400 x 300),
/// from the slot point: the slot's centre on the floor line.
class FurnitureData {
  const FurnitureData(this.id, this.zh, this.word,
      {required this.art, required this.thing, required this.hit, required this.layers, this.door, this.cold = false, this.wet = false, this.plain = false, this.side = 0, this.lip = false, this.second});

  final String id;
  final String zh;

  /// Where a thing hides with it (beside is said 左邊 or 右邊 when a parent turns them on).
  final Word word;

  /// The pictures' box (x, y, w, h).
  final (double, double, double, double) art;

  /// The thing's centre and size.
  final (double, double, double) thing;

  /// What a finger touches (x, y, w, h).
  final (double, double, double, double) hit;
  final Layers layers;
  final Door? door;

  /// A cold place (a thing shivers), a wet one (a thing has a bath), one never silly (神明桌).
  final bool cold, wet, plain;

  /// For beside: the thing is on the left (-1) or the right (1), as the child sees it.
  final int side;

  /// Inside, behind a front with no door (a basket): the top of the thing shows.
  final bool lip;

  /// A second place (中 and 大), or null.
  final Second? second;

  bool get hasDoor => door != null;
}

FurnitureData furniture(String id) => furnitureData[id]!;

/// A room: its name, its background picture, the furniture in slots 1 to 4, its place on the wall
/// and where its weather shows.
class RoomPlan {
  const RoomPlan(this.id, this.zh, this.bg, this.furniture, {this.wall, this.sky = Sky.indoor, this.windows = const []});

  final String id;
  final String zh;

  /// Under assets/art/, without .svg.
  final String bg;
  final List<String> furniture;
  final WallPlace? wall;
  final Sky sky;

  /// The glass of its windows (x, y, w, h): indoors the weather shows there.
  final List<(double, double, double, double)> windows;

  /// Its style's folder (box, balloon, stitch).
  String get style => bg.split('/').first;

  RoomPlan withFurniture(List<String> f) => RoomPlan(id, zh, bg, List.unmodifiable(f), wall: wall, sky: sky, windows: windows);

  bool same(RoomPlan o) => id == o.id && furniture.length == o.furniture.length && [for (var i = 0; i < furniture.length; i++) furniture[i] == o.furniture[i]].every((x) => x);
}

/// The four slots of a room (room units), and its size.
const slotX = [62.0, 154.0, 246.0, 338.0];
const floorY = 268.0;
const roomW = 400.0, roomH = 300.0;

/// The places of a room, by number: 0 to 3 the furniture in slots 1 to 4, [wallPlace] the place on
/// the wall (大), 5 to 8 the second place of the furniture in slots 1 to 4 (中 and 大).
const wallPlace = 4;
const secondPlace = 5;

/// The slot of place [p] (null: the wall).
int? slotOf(int p) => p < wallPlace ? p : (p >= secondPlace && p < secondPlace + 4 ? p - secondPlace : null);

bool isSecond(int p) => p >= secondPlace;

/// One place to hide in, whatever it is (a piece of furniture, its second place, the wall), in
/// room units: what 松果 calls it, its word, where its thing goes.
class HidePlace {
  const HidePlace(this.index, this.zh, this.word, {required this.thing, this.hasDoor = false, this.cold = false, this.wet = false, this.plain = false, this.side = 0, this.before = false});

  final int index;
  final String zh;
  final Word word;

  /// The thing's centre and size (room units).
  final (double, double, double) thing;
  final bool hasDoor;
  final bool cold, wet, plain;
  final int side;

  /// The thing is drawn before the picture (under, behind; in a bubble).
  final bool before;
}

/// Place [p] of [room], or null if it has none (no wall, no second place there).
HidePlace? placeIn(RoomPlan room, int p) {
  if (p == wallPlace) {
    final w = room.wall;
    if (w == null) return null;
    return HidePlace(p, w.zh, w.word, thing: w.thing, before: w.before);
  }
  final s = slotOf(p);
  if (s == null || s >= room.furniture.length) return null;
  final f = furniture(room.furniture[s]);
  if (isSecond(p)) {
    final sec = f.second;
    if (sec == null) return null;
    final (x, y, size) = sec.thing;
    return HidePlace(p, f.zh, sec.word, thing: (slotX[s] + x, floorY + y, size), plain: f.plain, before: sec.word == Word.under || sec.word == Word.behind);
  }
  final (x, y, size) = f.thing;
  return HidePlace(p, f.zh, f.word, thing: (slotX[s] + x, floorY + y, size), hasDoor: f.hasDoor, cold: f.cold, wet: f.wet, plain: f.plain, side: f.side, before: f.word == Word.under || f.word == Word.behind);
}

/// Where a finger touches place [p] of [room] (room units), given the places in use there
/// ([layout]: a piece with both places in use is touched in two halves).
(double, double, double, double)? hitOf(RoomPlan room, int p, Set<int> layout) {
  if (p == wallPlace) return room.wall?.hit;
  final s = slotOf(p);
  if (s == null || s >= room.furniture.length) return null;
  final f = furniture(room.furniture[s]);
  (double, double, double, double) at((double, double, double, double) h) => (slotX[s] + h.$1, floorY + h.$2, h.$3, h.$4);
  final sec = f.second;
  if (isSecond(p)) return sec == null ? null : at(sec.hit);
  if (sec != null && layout.contains(secondPlace + s)) return at(sec.first);
  return at(f.hit);
}

/// A thing to remember. [group]: things alike (two kinds of ball) are never in one round. [sound]:
/// its own little sound. [palace]: one of a palace's own things (null: anywhere).
class Thing {
  const Thing(this.id, this.zh, this.unit, this.sound, {this.group, this.palace});

  final String id;
  final String zh;

  /// Its measure word (一根香蕉, 一隻襪子).
  final String unit;
  final String sound;
  final String? group;
  final Palace? palace;

  String get picture => 'things/$id';
  String get asleep => 'things/${id}_sleep';
}

const things = <Thing>[
  Thing('banana', '香蕉', '根', 'crunch', group: 'long'),
  Thing('sock', '襪子', '隻', 'squeak', group: 'wear'),
  Thing('ball', '皮球', '顆', 'boing', group: 'round'),
  Thing('hat', '帽子', '頂', 'swish', group: 'hat'),
  Thing('toothbrush', '牙刷', '支', 'swish', group: 'brush'),
  Thing('duck', '小鴨', '隻', 'quack'),
  Thing('cup', '杯子', '個', 'clink', group: 'drink'),
  Thing('umbrella', '雨傘', '把', 'pop'),
  Thing('key', '鑰匙', '把', 'jingle', group: 'ring'),
  Thing('spoon', '湯匙', '支', 'clink'),
  Thing('block', '積木', '塊', 'wood'),
  Thing('crayon', '蠟筆', '支', 'wood', group: 'stick'),
  Thing('apple', '蘋果', '顆', 'boing'),
  Thing('book', '書', '本', 'page'),
  Thing('shoe', '鞋子', '隻', 'squeak', group: 'wear'),
  Thing('teddy', '熊熊', '隻', 'squeak'),
  Thing('glasses', '眼鏡', '副', 'clink'),
  Thing('mitten', '手套', '隻', 'squeak', group: 'wear'),
  Thing('bottle', '水壺', '個', 'clink', group: 'drink'),
  Thing('cookie', '餅乾', '片', 'crunch'),
  Thing('car', '小汽車', '台', 'beep'),
  Thing('bell', '鈴鐺', '個', 'jingle', group: 'ring'),
  Thing('towel', '毛巾', '條', 'swish'),
  Thing('comb', '梳子', '把', 'swish', group: 'brush'),
  Thing('remote', '遙控器', '個', 'beep', palace: Palace.home),
  Thing('milk', '牛奶', '瓶', 'clink', group: 'drink', palace: Palace.home),
  Thing('straw_hat', '斗笠', '頂', 'swish', group: 'hat', palace: Palace.grandma),
  Thing('sweet_potato', '番薯', '條', 'crunch', group: 'long', palace: Palace.grandma),
  Thing('carrot', '紅蘿蔔', '根', 'crunch', group: 'long', palace: Palace.zoo),
  Thing('fish', '小魚乾', '條', 'crunch', palace: Palace.zoo),
  Thing('crown', '皇冠', '頂', 'sparkle', group: 'hat', palace: Palace.castle),
  Thing('wand', '魔法棒', '支', 'sparkle', group: 'stick', palace: Palace.castle),
  Thing('starfish', '海星', '隻', 'sparkle', palace: Palace.sea),
  Thing('pearl', '珍珠', '顆', 'boing', group: 'round', palace: Palace.sea),
  Thing('marble', '彈珠', '顆', 'boing', group: 'round', palace: Palace.market),
  Thing('bubble_tea', '珍珠奶茶', '杯', 'clink', group: 'drink', palace: Palace.market),
];

Thing thing(String id) => things.firstWhere((t) => t.id == id);

Thing? thingById(String id) {
  for (final t in things) {
    if (t.id == id) return t;
  }
  return null;
}

/// The things that may hide in [p]: every everyday thing and p's own.
List<Thing> thingsFor(Palace p) => [for (final t in things) if (t.palace == null || t.palace == p) t];

/// A 回真實生活 card (docs/design.md 「回真實生活卡」). [small]: fit for 小小 too (done in the same
/// room, hidden in front of the child: docs/design.md 「2 歲半的小朋友怎麼玩」).
class LifeCard {
  const LifeCard(this.id, this.title, this.text, this.icon, {this.small = false});

  final String id;
  final String title;
  final String text;

  /// Its picture under assets/art/ui/ (card_ and the icon's name).
  final String icon;
  final bool small;

  String get picture => 'ui/card_$icon';
}

const lifeCards = <LifeCard>[
  LifeCard('cup_hide', '杯子躲貓貓', '當著小朋友的面，把一樣小東西藏到杯子下面，問：「在哪裡？」', 'eyes', small: true),
  LifeCard('blanket', '毯子下面', '把小熊藏到毯子下面，只露出一點點，讓小朋友找出來。', 'eyes', small: true),
  LifeCard('box_in', '放進箱子裡', '和小朋友一起把積木放進箱子「裡面」，再拿出來。', 'toys', small: true),
  LifeCard('shoe_home', '鞋子回家', '回家時說：「鞋子放在鞋櫃裡面」，讓小朋友自己放好。', 'route', small: true),
  LifeCard('teddy_bed', '熊熊睡覺', '請小朋友把熊熊放到床「上面」睡覺，再說一次放在哪裡。', 'toys', small: true),
  LifeCard('three_cups', '三個杯子', '桌上放三個杯子，把一顆球藏在其中一個下面，問在哪一個。', 'table', small: true),
  LifeCard('where_is', '在哪裡？', '問小朋友：「你的水壺在哪裡？」一起去找，說出它在哪裡。', 'talk', small: true),
  LifeCard('treasure3', '藏寶遊戲', '爸爸媽媽在家裡藏三樣東西，說出位置（「在沙發下面」），讓小朋友去找。', 'treasure'),
  LifeCard('kid_hides', '換你藏', '換小朋友藏一樣東西，再告訴爸爸媽媽提示：「在什麼的旁邊？」', 'treasure'),
  LifeCard('school_way', '上學路上', '今天上學的路上看到哪三樣東西？照順序說說看。', 'school'),
  LifeCard('bag_captain', '書包小隊長', '明天要帶的三樣東西，自己記、自己拿進書包。', 'school'),
  LifeCard('toys_home', '玩具回家', '收玩具的時候說：「積木在箱子裡面」「熊熊在床上面」。', 'toys'),
  LifeCard('home_route', '我家的路線', '從大門走到房間，說出路上經過什麼。', 'route'),
  LifeCard('whats_gone', '少了什麼', '桌上放四樣東西，閉上眼睛，拿走一樣，猜猜少了哪一樣。', 'table'),
  LifeCard('shop_list', '超市清單', '去超市前一起記三樣要買的東西，到了再一起想起來。', 'shop'),
  LifeCard('fridge_look', '冰箱裡有什麼', '打開冰箱看一下，關上門，說說看裡面有什麼。', 'eyes'),
  LifeCard('sock_pair', '襪子找朋友', '把一雙襪子分開藏在兩個地方，讓小朋友找回一雙。', 'treasure'),
  LifeCard('bedtime_three', '今天的三件事', '睡前一起說：今天做了哪三件事？照順序說。', 'talk'),
  LifeCard('kitchen_help', '廚房小幫手', '請小朋友記住兩樣要拿的東西（湯匙和碗），一起去拿。', 'table'),
  LifeCard('park_route', '公園的路', '去公園的路上，記住轉彎的地方，回家時由小朋友帶路。', 'route'),
  LifeCard('under_over', '上面下面', '玩「上面、下面」：把小車放在椅子上面、下面、旁邊，輪流說。', 'toys'),
  LifeCard('photo_room', '房間大搜查', '請小朋友說說臥室裡有什麼，再一起去看說對了幾樣（不用比分數）。', 'eyes'),
  LifeCard('grandma_call', '說給阿嬤聽', '打電話給阿嬤或親戚，說說今天藏了什麼、藏在哪裡。', 'talk'),
  LifeCard('line_up', '排排站', '把三個玩具排成一排，弄亂以後，請小朋友照原來的順序排回去。', 'toys'),
  LifeCard('lost_found', '幫忙找東西', '下次找不到鑰匙或遙控器時，請小朋友一起想：「最後在哪裡看到？」', 'treasure'),
  LifeCard('story_order', '故事的順序', '講完一個故事，請小朋友照順序說：先發生什麼、再來呢？', 'talk'),
  LifeCard('box_house', '紙箱藏寶屋', '用紙箱做一個有門的藏寶屋，把小東西藏進去再打開。', 'treasure'),
  LifeCard('market_walk', '逛夜市', '逛夜市或市場時，記住三個攤位，回家前說說看經過哪些。', 'shop'),
  LifeCard('left_right', '左邊右邊', '（大）玩「左手拿什麼、右手拿什麼」，再換手說一次。', 'eyes'),
  LifeCard('clean_up', '收拾比賽', '收玩具時，請小朋友說出每樣東西的家，自己放回去。', 'toys'),
];

LifeCard? cardById(String id) {
  for (final c in lifeCards) {
    if (c.id == id) return c;
  }
  return null;
}

/// The cards for [level], in turn (小小 only the ones done in the same room).
List<LifeCard> cardsFor(Level level) => level == Level.small ? [for (final c in lifeCards) if (c.small) c] : lifeCards;
