import 'dart:math' as math;

import 'content.dart';

/// How a thing is shown hiding (docs/design.md 「好笑的畫面」): just there, or a silly picture.
enum Pose {
  none,
  sleep('睡覺'),
  dance('跳舞'),
  shiver('發抖'),
  bath('洗澡'),
  peek('');

  const Pose([this.zh = '']);

  final String zh;
}

/// A hiding place: place [slot] of the round's room [room] (an index into the palace's rooms). The
/// place is a number (content.dart: 0 to 3 the furniture, 4 the wall, 5 to 8 a second place).
class Spot {
  const Spot(this.room, this.slot);

  final int room;
  final int slot;

  @override
  bool operator ==(Object other) => other is Spot && other.room == room && other.slot == slot;

  @override
  int get hashCode => room * 10 + slot;

  @override
  String toString() => 'spot-$room-$slot';
}

/// A thing hidden in a place, with its pose.
class Placement {
  const Placement(this.spot, this.thing, this.pose);

  final Spot spot;
  final Thing thing;
  final Pose pose;
}

/// The position word said for [f] (beside becomes 左邊 or 右邊 when they are on: docs/design.md
/// 「方位詞」, only at 大 and only when a parent turns them on).
Word wordOf(HidePlace f, {required bool leftRight}) {
  if (f.word == Word.beside && leftRight) return f.side < 0 ? Word.left : Word.right;
  return f.word;
}

/// The position words a level hides with (docs/design.md 「方位詞」): 小小 裡面 and 上面, 下面 once a
/// round is easy at the most things; 中 adds 下面、旁邊、後面、前面; 大 adds 中間 (and 左邊、右邊
/// as 旁邊 when a parent turns them on).
Set<Word> wordsFor(Level level, {bool easy = false}) => switch (level) {
      Level.small => {Word.inside, Word.on, if (easy) Word.under},
      Level.mid => {Word.inside, Word.on, Word.under, Word.beside, Word.behind, Word.front},
      Level.big => {Word.inside, Word.on, Word.under, Word.beside, Word.behind, Word.front, Word.middle},
    };

/// How many rooms a round uses (docs/design.md 「三個難度的差別」): 小小 one; 中 one or two; 大 two
/// to four. The route goes through more rooms.
int roomsFor(Level level, Mode mode, int n, int available) {
  final want = switch ((level, mode)) {
    (Level.small, _) => 1,
    (_, Mode.self || Mode.missing || Mode.swap) => 1,
    (Level.mid, Mode.route) => 2,
    (Level.mid, _) => n >= 4 ? 2 : 1,
    (Level.big, Mode.route) => n >= 5 ? 4 : 3,
    (Level.big, _) => n >= 5 ? 3 : 2,
  };
  return math.min(want, available);
}

/// How many stops the route has (中 3 to 4, 大 4 to 6) for a child at [count] things.
int routeStops(Level level, int count) => switch (level) {
      Level.small => count.clamp(2, 3),
      Level.mid => count.clamp(3, 4),
      Level.big => count.clamp(4, 6),
    };

/// [n] different things for [palace]: none of [exclude], never two alike (the same group).
List<Thing> pickThings(math.Random rng, int n, Palace palace, {Set<String> exclude = const {}}) {
  final pool = [for (final t in thingsFor(palace)) if (!exclude.contains(t.id)) t]..shuffle(rng);
  final out = <Thing>[];
  final groups = <String>{};
  for (final t in pool) {
    if (out.length == n) break;
    if (t.group != null && groups.contains(t.group)) continue;
    out.add(t);
    if (t.group != null) groups.add(t.group!);
  }
  return out;
}

/// The places of [room] in use for a round at [level] (content.dart's numbers): the four pieces of
/// furniture; at 中 sometimes and at 大 often one piece with two places (上面 and 下面) instead of
/// another piece (a room still has four places on the floor); at 大 also the place on the wall.
/// [doubles] the chance of two places (null: the level's).
Set<int> layoutFor(math.Random rng, RoomPlan room, Level level, Set<Word> words, {double? doubles, bool wall = true}) {
  final out = {for (var s = 0; s < math.min(4, room.furniture.length); s++) s};
  if (level == Level.small) return out;
  final pairs = [
    for (final s in out)
      if (furniture(room.furniture[s]) case final f when f.second != null && words.contains(f.word) && words.contains(f.second!.word)) s,
  ];
  final chance = doubles ?? (level == Level.mid ? .35 : .7);
  if (pairs.isNotEmpty && rng.nextDouble() < chance) {
    final d = pairs[rng.nextInt(pairs.length)];
    final others = [for (final s in out) if (s != d) s]..shuffle(rng);
    out
      ..remove(others.first)
      ..add(secondPlace + d);
  }
  if (level == Level.big && wall && room.wall != null) out.add(wallPlace);
  return out;
}

/// The places of a [layout] a level can hide in (with the words it knows), in place order.
List<int> openPlaces(RoomPlan room, Set<int> layout, Set<Word> words) => [
      for (final p in layout.toList()..sort())
        if (placeIn(room, p) case final pl? when words.contains(pl.word)) p,
    ];

/// A round's rooms and places: which rooms (in route order) and which places, as many as [n], and
/// the places in use in each room ([layouts]). 小小 hides in one room with places it knows the
/// words of; if no room has enough, the room with the most, and if still short, any place in it.
/// A piece with two places in use gets a thing in both when its room has two things or more.
List<Spot> pickSpots(math.Random rng, List<RoomPlan> rooms, int n, Level level, Mode mode, Set<Word> words, {Map<int, Set<int>>? layouts}) {
  final lay = layouts ?? <int, Set<int>>{};
  for (var r = 0; r < rooms.length; r++) {
    lay.putIfAbsent(r, () => layoutFor(rng, rooms[r], level, words));
  }
  final k = roomsFor(level, mode, n, rooms.length);
  final order = List.generate(rooms.length, (i) => i);
  int open(int r) => openPlaces(rooms[r], lay[r]!, words).length;
  List<int> chosen;
  if (k == 1) {
    final rich = [for (final r in order) if (open(r) >= n) r]..shuffle(rng);
    if (rich.isNotEmpty) {
      chosen = [rich.first];
    } else {
      final best = [...order]..sort((a, b) => open(b) - open(a));
      chosen = [best.first];
    }
  } else {
    // Rooms next to each other on the route, so walking it makes sense.
    final start = rng.nextInt(rooms.length - k + 1);
    chosen = [for (var i = start; i < start + k; i++) i];
  }
  final per = <int, List<int>>{};
  for (final r in chosen) {
    var places = openPlaces(rooms[r], lay[r]!, words)..shuffle(rng);
    // Both places of a piece first (上面 and 下面 together are the point of them).
    final pair = [for (final p in places) if (isSecond(p)) p];
    if (pair.isNotEmpty && places.contains(pair.first - secondPlace)) {
      final a = pair.first, b = pair.first - secondPlace;
      places = [a, b, for (final p in places) if (p != a && p != b) p];
    }
    if (places.isEmpty || (k == 1 && places.length < n)) {
      final more = [for (final p in lay[r]!) if (!places.contains(p)) p]..shuffle(rng);
      places = [...places, ...more];
    }
    per[r] = places;
  }
  final out = <Spot>[];
  for (var round = 0; out.length < n && round < 9; round++) {
    for (final r in chosen) {
      if (out.length == n) break;
      // Up to two places a room for the route (one or two stops each), more for the other ways.
      if (mode == Mode.route && round >= 2) continue;
      final places = per[r]!;
      if (round < places.length) out.add(Spot(r, places[round]));
    }
  }
  // Route order: room by room, left to right (the wall after the floor).
  out.sort((a, b) => a.room != b.room ? a.room - b.room : _x(rooms[a.room], a.slot).compareTo(_x(rooms[b.room], b.slot)));
  return out;
}

/// The route's order in a room: the pieces of furniture left to right (a piece's second place
/// just after its first), the wall last.
double _x(RoomPlan room, int p) => p == wallPlace ? 1000 : (slotOf(p) ?? 0) * 10 + (isSecond(p) ? 5 : 0);

/// A silly pose that suits the place (docs/design.md 「好笑的畫面」): asleep in the shoe cabinet,
/// shivering in the fridge, a bath in the rice cooker, dancing on the sofa, peeking from behind.
Pose sillyPose(HidePlace f, math.Random rng) {
  if (f.plain) return Pose.none;
  return switch (f.word) {
    Word.inside => f.cold ? Pose.shiver : (f.wet ? Pose.bath : Pose.sleep),
    Word.on => rng.nextBool() ? Pose.dance : Pose.sleep,
    Word.under || Word.middle => Pose.sleep,
    Word.behind => Pose.peek,
    _ => Pose.dance,
  };
}

/// Silly and plain mixed about half and half (silly pictures are easier to remember only among
/// plain ones: McDaniel and Einstein 1986), or all plain when a parent turned them off.
List<Pose> posesFor(List<HidePlace> places, math.Random rng, {required bool silly}) {
  final n = places.length;
  final sillyOnes = <int>{};
  if (silly) {
    final idx = List.generate(n, (i) => i)..shuffle(rng);
    final k = n == 1 ? 1 : (n ~/ 2 + (n.isOdd && rng.nextBool() ? 1 : 0));
    sillyOnes.addAll(idx.take(k));
  }
  return [for (var i = 0; i < n; i++) sillyOnes.contains(i) ? sillyPose(places[i], rng) : Pose.none];
}

/// One round: the palace's rooms, the things hidden (in route order) and, for 這裡有什麼？, the
/// pictures to choose from.
class Round {
  Round({required this.palace, required this.mode, required this.level, required this.rooms, required this.placements, this.layouts = const {}, this.choices = const [], this.askOrder = const [], this.stopAsks = const {}, this.tray = const [], this.leftRight = false, this.gone, this.swapped});

  final Palace palace;
  final Mode mode;
  final Level level;
  final List<RoomPlan> rooms;

  /// What is hidden where, in route order (the order 松果 hides them).
  final List<Placement> placements;

  /// 這裡有什麼？: the pictures for each placement (the right one among them).
  final List<List<Thing>> choices;

  /// The order the things are asked about (placement indexes).
  final List<int> askOrder;

  /// 照路線走 at 大: the stops where 松果 only says 「下一站」 and the child finds the place first.
  final Set<int> stopAsks;

  /// 照路線走: the things to bring back (the round's, shuffled).
  final List<Thing> tray;
  final bool leftRight;

  /// The places in use in each room (a room not given: its four pieces of furniture).
  final Map<int, Set<int>> layouts;

  /// 少了什麼？: the placement that goes missing when the lights come back on.
  final int? gone;

  /// 誰換位置了？: the two placements whose things change places.
  final (int, int)? swapped;

  /// The rooms used, in route order.
  List<int> get roomsUsed => ({for (final p in placements) p.spot.room}.toList()..sort());

  Set<int> layoutOf(int room) => layouts[room] ?? {for (var s = 0; s < math.min(4, rooms[room].furniture.length); s++) s};

  HidePlace placeOf(Spot s) => placeIn(rooms[s.room], s.slot)!;

  Word wordAt(Spot s) => wordOf(placeOf(s), leftRight: leftRight);

  int? placementAt(Spot s) {
    for (var i = 0; i < placements.length; i++) {
      if (placements[i].spot == s) return i;
    }
    return null;
  }
}

/// Builds a round of [mode] in [palace] with [n] things.
Round buildRound({
  required math.Random rng,
  required Palace palace,
  required Mode mode,
  required Level level,
  required List<RoomPlan> rooms,
  required int n,
  bool silly = true,
  bool leftRight = false,
  bool easy = false,
  Set<String> exclude = const {},
}) {
  final words = wordsFor(level, easy: easy);
  final lr = leftRight && level == Level.big;
  final layouts = <int, Set<int>>{};
  final spots = pickSpots(rng, rooms, n, level, mode, words, layouts: layouts);
  final items = pickThings(rng, spots.length, palace, exclude: exclude);
  final places = [for (final s in spots) placeIn(rooms[s.room], s.slot)!];
  // 少了什麼？ and 誰換位置了？ remember the picture: just there, no silly poses to tell apart.
  final poses = posesFor(places, rng, silly: silly && !mode.whole);
  final placements = [for (var i = 0; i < spots.length; i++) Placement(spots[i], items[i], poses[i])];
  final inRound = {for (final p in placements) p.thing.id};
  var choices = <List<Thing>>[];
  if (mode == Mode.what) {
    choices = [for (var i = 0; i < placements.length; i++) choicesFor(rng, placements, i, level, palace, exclude: {...exclude, ...inRound})];
  }
  int? gone;
  (int, int)? swapped;
  if (mode == Mode.missing) {
    gone = rng.nextInt(placements.length);
    choices = [missingChoices(rng, placements[gone].thing, level, palace, exclude: {...exclude, ...inRound})];
  }
  if (mode == Mode.swap && placements.length >= 2) {
    final idx = List.generate(placements.length, (i) => i)..shuffle(rng);
    swapped = idx[0] < idx[1] ? (idx[0], idx[1]) : (idx[1], idx[0]);
  }
  final order = List.generate(placements.length, (i) => i);
  if (mode != Mode.route) order.shuffle(rng);
  // 大's route: every other stop from the second, 「下一站」 and the child finds the place.
  final stopAsks = mode == Mode.route && level == Level.big ? {for (var i = 1; i < placements.length; i += 2) i} : <int>{};
  final tray = mode == Mode.route ? ([for (final p in placements) p.thing]..shuffle(rng)) : <Thing>[];
  return Round(palace: palace, mode: mode, level: level, rooms: rooms, placements: placements, layouts: layouts, choices: choices, askOrder: order, stopAsks: stopAsks, tray: tray, leftRight: lr, gone: gone, swapped: swapped);
}

/// 少了什麼？'s pictures: the thing gone and things that were never in the room (so the child must
/// remember what was there): 小小 two, 中 and 大 three; never two alike.
List<Thing> missingChoices(math.Random rng, Thing right, Level level, Palace palace, {Set<String> exclude = const {}}) {
  final k = level == Level.small ? 2 : 3;
  final out = <Thing>[right];
  final pool = [for (final t in thingsFor(palace)) if (!exclude.contains(t.id) && t.id != right.id) t]..shuffle(rng);
  for (final t in pool) {
    if (out.length == k) break;
    if (out.any((o) => o.group != null && o.group == t.group)) continue;
    out.add(t);
  }
  return out..shuffle(rng);
}

/// The pictures for 這裡有什麼？ at placement [i]: 小小 two, 中 and 大 three; one is right. 大 has a
/// thing hidden somewhere else in this round among them (where it is matters, not just what).
List<Thing> choicesFor(math.Random rng, List<Placement> placements, int i, Level level, Palace palace, {Set<String> exclude = const {}}) {
  final right = placements[i].thing;
  final k = level == Level.small ? 2 : 3;
  final out = <Thing>[right];
  if (level == Level.big && placements.length > 1) {
    final others = [for (var j = 0; j < placements.length; j++) if (j != i) placements[j].thing]..shuffle(rng);
    out.add(others.first);
  }
  final pool = [for (final t in thingsFor(palace)) if (!exclude.contains(t.id) && !out.any((o) => o.id == t.id) && (t.group == null || t.group != right.group)) t]..shuffle(rng);
  for (final t in pool) {
    if (out.length == k) break;
    if (out.any((o) => o.group != null && o.group == t.group)) continue;
    out.add(t);
  }
  return out..shuffle(rng);
}

/// What a touch or a pick did (docs/design.md 「偷看一下」).
enum Outcome {
  /// The right place (or thing): found.
  right,

  /// 大's route: the right stop; now the thing.
  rightStop,

  /// A miss, with a hint (中 and 大 first).
  clue,

  /// A miss: the right door opens a crack.
  peek,

  /// Another miss after the peek: the wrong place only wobbles.
  wobble,

  /// 大's route: not the next stop; it glows.
  wrongStop,
}

/// The finding part of a round, after the lights go out: which thing is asked, what each touch
/// does, which were peeked at. Peeked things are asked once more at the end (in 在哪裡？ and 這裡有
/// 什麼？); a round always ends with everything found (docs/design.md 「做錯的時候」).
class Hunt {
  Hunt(this.round) {
    _queue.addAll(round.askOrder);
    _next();
  }

  final Round round;
  final _queue = <int>[];

  /// The placement asked about now (null: all found).
  int? current;
  int misses = 0;
  bool _peekedNow = false;

  /// 大's route: the stop was found, the thing is next.
  bool stopFound = false;

  /// Things peeked at in the first asking (the round's ease: core/level.dart).
  final peeked = <int>{};
  final _again = <int>{};

  /// The things found, in the order they came back (the route's basket).
  final found = <int>[];

  bool get done => current == null;

  /// Whether placement [i] will be asked again (peeked at: once more at the end).
  bool queued(int i) => _queue.contains(i);

  /// Asking again about a thing peeked at.
  bool get again => current != null && _again.contains(current) && _asked.contains(current);
  final _asked = <int>{};

  bool get needStop => current != null && round.mode == Mode.route && round.stopAsks.contains(current) && !stopFound;

  bool get peekedNow => _peekedNow;

  Placement? get placement => current == null ? null : round.placements[current!];

  void _next() {
    misses = 0;
    _peekedNow = false;
    stopFound = false;
    current = _queue.isEmpty ? null : _queue.removeAt(0);
  }

  Outcome _miss() {
    misses++;
    if (_peekedNow) return Outcome.wobble;
    final hint = round.level != Level.small && round.mode == Mode.where && misses == 1;
    if (hint) return Outcome.clue;
    _peekedNow = true;
    if (!_asked.contains(current)) peeked.add(current!);
    return Outcome.peek;
  }

  void _found() {
    final c = current!;
    if (!found.contains(c)) found.add(c);
    // Peeked at the first time: asked once more at the end (in the route the order matters more).
    if (_peekedNow && round.mode != Mode.route && !_again.contains(c)) {
      _again.add(c);
      _queue.add(c);
    }
    _asked.add(c);
    _next();
  }

  /// A place touched.
  Outcome tap(Spot s) {
    final p = placement;
    if (p == null) return Outcome.wobble;
    if (round.mode == Mode.route) {
      if (!needStop) return Outcome.wobble;
      if (p.spot == s) {
        stopFound = true;
        return Outcome.rightStop;
      }
      return Outcome.wrongStop;
    }
    if (round.mode != Mode.where) return Outcome.wobble;
    if (p.spot == s) {
      _found();
      return Outcome.right;
    }
    return _miss();
  }

  /// A picture picked (這裡有什麼？ and the route).
  Outcome pick(String thingId) {
    final p = placement;
    if (p == null || round.mode == Mode.where || needStop) return Outcome.wobble;
    if (p.thing.id == thingId) {
      _found();
      return Outcome.right;
    }
    return _miss();
  }
}

/// The whole room remembered (少了什麼？ and 誰換位置了？, 0.2), after the lights come back on: a
/// miss wobbles; then (中 and 大) a hint; then the 剛剛 picture (偷看一下). It always ends with
/// everything back where it was.
class WholeHunt {
  WholeHunt(this.round) : assert(round.mode.whole);

  final Round round;
  int misses = 0;

  /// The 剛剛 picture was shown.
  bool peeked = false;

  /// 少了什麼？ at 大, the picture chosen: now 「它剛剛在哪裡？」.
  bool needPlace = false;
  bool done = false;

  /// 誰換位置了？: the swapped placements touched.
  final swapFound = <int>{};

  bool get small => round.level == Level.small;

  /// The placement gone (少了什麼？).
  Placement get gone => round.placements[round.gone!];

  Outcome _miss({required bool hintFirst}) {
    misses++;
    if (peeked) return Outcome.wobble;
    if (hintFirst && !small && misses == 1) return Outcome.clue;
    peeked = true;
    return Outcome.peek;
  }

  /// A picture picked (少了什麼？).
  Outcome pick(String thingId) {
    if (done || needPlace || round.mode != Mode.missing) return Outcome.wobble;
    if (gone.thing.id == thingId) {
      misses = 0;
      if (round.level == Level.big) {
        needPlace = true;
        return Outcome.rightStop;
      }
      done = true;
      return Outcome.right;
    }
    return _miss(hintFirst: true);
  }

  /// A place touched: 少了什麼？ at 大 (where it was), 誰換位置了？ (one of the two).
  Outcome tap(Spot s) {
    if (done) return Outcome.wobble;
    if (round.mode == Mode.missing) {
      if (!needPlace) return Outcome.wobble;
      if (gone.spot == s) {
        done = true;
        return Outcome.right;
      }
      misses++;
      if (misses == 1) return Outcome.clue;
      return Outcome.peek;
    }
    final (a, b) = round.swapped!;
    final i = round.placements[a].spot == s ? a : (round.placements[b].spot == s ? b : null);
    if (i != null) {
      if (swapFound.contains(i)) return Outcome.wobble;
      swapFound.add(i);
      if (swapFound.length == 2) done = true;
      return Outcome.right;
    }
    misses++;
    if (peeked) return Outcome.wobble;
    if (misses == 1) return Outcome.wobble;
    if (misses == 2) return Outcome.clue;
    peeked = true;
    return Outcome.peek;
  }
}

/// 明天還記得嗎？ (every level, 0.2; it took over 0.1's 自己藏): the child puts a thing or a few where
/// it likes (小小 one, 中 one or two, 大 up to three); 松果 says each place with a funny picture.
/// What is put where is kept and asked about after midnight (core/game.dart Hidden).
class SelfHide {
  SelfHide({required this.palace, required this.rooms, required this.room, required this.tray, this.most = 3, Set<int>? places})
      : places = places ?? {for (var s = 0; s < math.min(4, rooms[room].furniture.length); s++) s};

  final Palace palace;
  final List<RoomPlan> rooms;
  final int room;
  final List<Thing> tray;

  /// How many to hide, and the places there are (the wall at 大).
  final int most;
  final Set<int> places;

  /// The most any level hides.
  static const atMost = 3;

  /// How many [level] hides, for a child at [count] things (小小 one; 中 one, two from four; 大 two,
  /// three from five).
  static int countFor(Level level, int count) => switch (level) {
        Level.small => 1,
        Level.mid => count >= 4 ? 2 : 1,
        Level.big => count >= 5 ? 3 : 2,
      };

  /// Place -> thing.
  final placed = <int, Thing>{};

  List<Thing> get left => [for (final t in tray) if (!placed.values.contains(t)) t];

  bool get done => placed.length >= math.min(most, tray.length);

  /// Puts [t] in place [p]; false if the place is taken or the thing already hidden.
  bool put(Thing t, int p) {
    if (done || placed.containsKey(p) || placed.values.contains(t) || !places.contains(p)) return false;
    placed[p] = t;
    return true;
  }
}
