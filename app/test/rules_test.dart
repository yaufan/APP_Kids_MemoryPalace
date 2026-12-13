import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memory_palace/core/content.dart';
import 'package:memory_palace/core/content.dart' as content show hitOf;
import 'package:memory_palace/core/game.dart';
import 'package:memory_palace/core/level.dart';
import 'package:memory_palace/core/rounds.dart';
import 'package:memory_palace/core/seasons.dart';
import 'package:memory_palace/core/speech.dart';

/// The place a piece of furniture gives (as if it stood in the first slot of a room).
HidePlace pl(String id) => placeIn(RoomPlan('t', 't', 'box/bg_x', [id]), 0)!;

/// The rules of remembering, all pure Dart (docs/design.md): the rooms and places, choosing places
/// and things, the right number, the route's order, the words each level says, 自己藏 kept for next
/// time and forgotten when its room changes, and saving.
void main() {
  final allRooms = [for (final rs in palaceRooms.values) ...rs, ...homeRoomKinds];

  Rect hitOf(int slot, FurnitureData f) {
    final (x, y, w, h) = f.hit;
    return Rect.fromLTWH(slotX[slot] + x, floorY + y, w, h);
  }

  group('rooms and places', () {
    test('every palace has four rooms of four places, all drawn and known', () {
      for (final p in Palace.values) {
        final rooms = p == Palace.home ? HomeLayout.preset().rooms : palaceRooms[p]!;
        expect(rooms.length, 4, reason: '$p');
        for (final r in rooms) {
          expect(r.furniture.length, 4, reason: '${p.zh} ${r.zh}');
          for (final f in r.furniture) {
            expect(furnitureData.containsKey(f), isTrue, reason: f);
          }
        }
      }
      expect(homeRoomKinds.length, 6);
      for (final id in homeCatalog) {
        expect(furnitureData.containsKey(id), isTrue);
      }
    });

    test('places never overlap, stay in the room and are big enough for a finger', () {
      for (final r in allRooms) {
        for (var s = 0; s < 4; s++) {
          final f = furniture(r.furniture[s]);
          final hit = hitOf(s, f);
          expect(hit.left, greaterThanOrEqualTo(0), reason: '${r.zh} ${f.zh}');
          expect(hit.right, lessThanOrEqualTo(roomW));
          expect(hit.top, greaterThanOrEqualTo(0));
          expect(hit.bottom, lessThanOrEqualTo(roomH));
          // About 48 dp on a 360-wide phone: a 2½-year-old's finger (the stool and the pool were
          // 40 high, about 35 dp).
          expect(hit.width, greaterThanOrEqualTo(60), reason: '${f.zh}: a 2-year-old finger');
          expect(hit.height, greaterThanOrEqualTo(56), reason: '${f.zh}: a 2-year-old finger');
          final (tx, ty, ts) = f.thing;
          expect(hit.contains(Offset(slotX[s] + tx, floorY + ty)), isTrue, reason: '${f.zh}: its thing is inside its place');
          expect(ts, inInclusiveRange(24, 48));
          if (s > 0) {
            final left = hitOf(s - 1, furniture(r.furniture[s - 1]));
            expect(left.overlaps(hit), isFalse, reason: '${r.zh}: ${f.zh} and its neighbour');
          }
        }
      }
      // Any piece of 「我的家」 fits any slot next to any other.
      for (final a in homeCatalog) {
        for (final b in homeCatalog) {
          for (var s = 0; s < 3; s++) {
            expect(hitOf(s, furniture(a)).overlaps(hitOf(s + 1, furniture(b))), isFalse, reason: '$a next to $b');
          }
        }
      }
    });

    test('every place has a word; doors, lids and fronts are where they should be', () {
      for (final f in furnitureData.values) {
        expect(Word.values.take(7), contains(f.word));
        if (f.word == Word.beside) expect(f.side, isNot(0), reason: '${f.zh}: left or right');
        if (f.hasDoor) expect(f.word, Word.inside);
        if (f.door?.kind == DoorKind.lid) expect(f.layers.front, isTrue, reason: '${f.zh}: the thing rises out of it');
        if (f.lip) expect(f.layers, Layers.backFront);
      }
    });

    test('小小 can play every palace: one room with three places it has words for', () {
      for (final p in Palace.values) {
        final rooms = p == Palace.home ? HomeLayout.preset().rooms : palaceRooms[p]!;
        expect(rooms.any((r) => openPlaces(r, {0, 1, 2, 3}, wordsFor(Level.small)).length >= 3), isTrue, reason: p.zh);
      }
    });
  });

  group('choosing', () {
    test('things: never twice, never two alike, never one already in use', () {
      for (var seed = 0; seed < 200; seed++) {
        final rng = math.Random(seed);
        final p = Palace.values[seed % 6];
        final exclude = {things[seed % things.length].id};
        final ts = pickThings(rng, 6, p, exclude: exclude);
        expect(ts.length, 6);
        expect(ts.map((t) => t.id).toSet().length, 6);
        final groups = [for (final t in ts) if (t.group != null) t.group];
        expect(groups.toSet().length, groups.length, reason: 'no two alike');
        expect(ts.any((t) => exclude.contains(t.id)), isFalse);
        expect(ts.every((t) => t.palace == null || t.palace == p), isTrue, reason: "another palace's own things stay there");
      }
      expect(things.length, 36);
      for (final p in Palace.values) {
        expect(things.where((t) => t.palace == p).length, 2, reason: '${p.zh} has two of its own');
      }
    });

    test('rounds: places are different, words fit the level, rooms fit the level, the route goes in order', () {
      for (var seed = 0; seed < 60; seed++) {
        for (final p in Palace.values) {
          for (final level in Level.values) {
            for (final m in [Mode.where, Mode.what, Mode.route]) {
              if (!m.forLevel(level)) continue;
              final rooms = p == Palace.home ? HomeLayout.preset().rooms : palaceRooms[p]!;
              for (var n = Level.least; n <= level.most; n++) {
                final count = m == Mode.route ? routeStops(level, n) : n;
                final r = buildRound(rng: math.Random(seed * 31 + n), palace: p, mode: m, level: level, rooms: rooms, n: count, leftRight: true);
                final why = '${p.zh} ${level.zh} ${m.zh} $count';
                expect(r.placements.length, count, reason: why);
                expect(r.placements.map((x) => x.spot).toSet().length, count, reason: '$why: one thing a place');
                expect(r.placements.map((x) => x.thing.id).toSet().length, count, reason: '$why: no thing twice');
                final used = r.roomsUsed.length;
                switch (level) {
                  case Level.small:
                    expect(used, 1, reason: why);
                    for (final x in r.placements) {
                      expect({Word.inside, Word.on}, contains(r.placeOf(x.spot).word), reason: '$why: 小小 says 裡面 and 上面');
                    }
                  case Level.mid:
                    expect(used, inInclusiveRange(1, 2), reason: why);
                    for (final x in r.placements) {
                      expect(r.placeOf(x.spot).word, isNot(Word.middle), reason: '$why: 中間 is for 大');
                      expect(r.wordAt(x.spot), isNot(anyOf(Word.left, Word.right)), reason: '$why: 左右 only at 大');
                    }
                  case Level.big:
                    expect(used, inInclusiveRange(2, 4), reason: why);
                }
                final order = [for (final x in r.placements) x.spot];
                int at(Spot s) => s.slot == wallPlace ? 99 : slotOf(s.slot)! * 2 + (isSecond(s.slot) ? 1 : 0);
                final sorted = [...order]..sort((a, b) => a.room != b.room ? a.room - b.room : at(a) - at(b));
                expect(order, sorted, reason: '$why: hidden in route order');
                if (m == Mode.route) {
                  expect(r.askOrder, List.generate(count, (i) => i), reason: '$why: the route is walked in order');
                  final per = <int, int>{};
                  for (final x in r.placements) {
                    per[x.spot.room] = (per[x.spot.room] ?? 0) + 1;
                  }
                  expect(per.values.every((k) => k <= 2), isTrue, reason: '$why: one or two stops a room');
                  expect(r.stopAsks.isEmpty, level != Level.big, reason: '$why: only 大 thinks of the next stop');
                }
                if (m == Mode.what) {
                  for (var i = 0; i < count; i++) {
                    final c = r.choices[i];
                    expect(c.length, level == Level.small ? 2 : 3, reason: why);
                    expect(c.where((t) => t.id == r.placements[i].thing.id).length, 1, reason: '$why: one right picture');
                    expect(c.map((t) => t.id).toSet().length, c.length);
                    if (level == Level.big) {
                      expect(c.where((t) => r.placements.any((x) => x.thing.id == t.id)).length, 2, reason: '$why: 大 has a thing hidden elsewhere among them');
                    }
                  }
                }
              }
            }
          }
        }
      }
    });

    test('小小 hides 下面 too only once it is easy at three; a room short of places still makes a round', () {
      final r = buildRound(rng: math.Random(1), palace: Palace.home, mode: Mode.where, level: Level.small, rooms: HomeLayout.preset().rooms, n: 3, easy: true);
      for (final x in r.placements) {
        expect({Word.inside, Word.on, Word.under}, contains(r.placeOf(x.spot).word));
      }
      // A home arranged with only behind and beside places.
      final odd = [homeRoomKinds[0].withFurniture(['plant', 'stool', 'lamp', 'plant'])];
      final r2 = buildRound(rng: math.Random(2), palace: Palace.home, mode: Mode.where, level: Level.small, rooms: odd, n: 3);
      expect(r2.placements.length, 3);
    });

    test('silly and plain are mixed about half and half; off means all plain; 神明桌 is never silly', () {
      for (var seed = 0; seed < 50; seed++) {
        final rng = math.Random(seed);
        final places = [for (final id in ['shoe_cabinet', 'sofa', 'plant', 'fridge']) pl(id)];
        final poses = posesFor(places, rng, silly: true);
        expect(poses.where((p) => p != Pose.none).length, 2);
        expect(posesFor(places, rng, silly: false).every((p) => p == Pose.none), isTrue);
        expect(sillyPose(pl('altar'), rng), Pose.none);
      }
      expect(sillyPose(pl('fridge'), math.Random(1)), Pose.shiver);
      expect(sillyPose(pl('rice_cooker'), math.Random(1)), Pose.bath);
      expect(sillyPose(pl('shoe_cabinet'), math.Random(1)), Pose.sleep);
    });

    test('左邊、右邊 only at 大 and only when a parent turns them on', () {
      final lamp = pl('lamp'), stool = pl('stool');
      expect(wordOf(lamp, leftRight: false), Word.beside);
      expect(wordOf(lamp, leftRight: true), Word.right);
      expect(wordOf(stool, leftRight: true), Word.left);
      expect(const Settings(level: Level.mid, leftRight: true).sayLeftRight, isFalse);
      expect(const Settings(level: Level.big).sayLeftRight, isFalse);
      expect(const Settings(level: Level.big, leftRight: true).sayLeftRight, isTrue);
      expect(wordsFor(Level.small), {Word.inside, Word.on});
      expect(wordsFor(Level.mid), isNot(contains(Word.middle)));
      expect(wordsFor(Level.big), contains(Word.middle));
    });
  });

  group('finding', () {
    Round where(Level level, {int n = 3, int seed = 4, Mode mode = Mode.where}) => buildRound(rng: math.Random(seed), palace: Palace.home, mode: mode, level: level, rooms: HomeLayout.preset().rooms, n: n);

    Spot wrongFor(Round r, Spot s) => Spot(s.room, (s.slot + 1) % 4);

    test('小小: a miss opens the right door a crack at once; peeked things are asked once more', () {
      final r = where(Level.small);
      final h = Hunt(r);
      final first = h.current!;
      expect(h.tap(wrongFor(r, h.placement!.spot)), Outcome.peek);
      expect(h.tap(wrongFor(r, h.placement!.spot)), Outcome.wobble, reason: 'only wobbles after the peek');
      expect(h.tap(h.placement!.spot), Outcome.right);
      expect(h.queued(first), isTrue);
      var asked = 0;
      while (!h.done) {
        asked++;
        expect(h.tap(h.placement!.spot), Outcome.right);
      }
      expect(asked, r.placements.length, reason: 'the others, then the peeked one again');
      expect(h.peeked, {first});
      expect(h.found.length, r.placements.length);
    });

    test('中 and 大: a hint first, then the peek; a round always ends with everything found', () {
      for (final level in [Level.mid, Level.big]) {
        final r = where(level, n: 4);
        final h = Hunt(r);
        expect(h.tap(wrongFor(r, h.placement!.spot)), Outcome.clue);
        expect(h.tap(wrongFor(r, h.placement!.spot)), Outcome.peek);
        var guard = 0;
        while (!h.done && guard++ < 20) {
          h.tap(h.placement!.spot);
        }
        expect(h.done, isTrue);
      }
    });

    test('這裡有什麼？: a wrong picture turns over and the door opens a crack', () {
      final r = where(Level.mid, mode: Mode.what);
      final h = Hunt(r);
      final wrong = r.choices[h.current!].firstWhere((t) => t.id != h.placement!.thing.id);
      expect(h.pick(wrong.id), Outcome.peek);
      expect(h.pick(h.placement!.thing.id), Outcome.right);
      expect(h.tap(r.placements.first.spot), Outcome.wobble, reason: 'places are not touched here');
    });

    test('the route: stop by stop in order, the basket in order, 大 finds the next stop first', () {
      final r = where(Level.big, n: 5, mode: Mode.route);
      final h = Hunt(r);
      for (var i = 0; i < r.placements.length; i++) {
        expect(h.current, i);
        if (r.stopAsks.contains(i)) {
          expect(h.needStop, isTrue);
          expect(h.pick(h.placement!.thing.id), Outcome.wobble, reason: 'the place first');
          expect(h.tap(wrongFor(r, h.placement!.spot)), Outcome.wrongStop);
          expect(h.tap(h.placement!.spot), Outcome.rightStop);
        }
        if (i == 0) {
          final wrong = r.tray.firstWhere((t) => t.id != h.placement!.thing.id);
          expect(h.pick(wrong.id), Outcome.peek);
        }
        expect(h.pick(h.placement!.thing.id), Outcome.right);
      }
      expect(h.done, isTrue);
      expect(h.found, List.generate(r.placements.length, (i) => i));
      expect(h.peeked, {0});
    });

    test('自己藏: up to three things, one a place', () {
      final rooms = HomeLayout.preset().rooms;
      final sh = SelfHide(palace: Palace.home, rooms: rooms, room: 3, tray: pickThings(math.Random(1), 3, Palace.home));
      expect(sh.put(sh.tray[0], 1), isTrue);
      expect(sh.put(sh.tray[1], 1), isFalse, reason: 'taken');
      expect(sh.put(sh.tray[0], 2), isFalse, reason: 'already hidden');
      expect(sh.put(sh.tray[1], 0), isTrue);
      expect(sh.done, isFalse);
      expect(sh.put(sh.tray[2], 3), isTrue);
      expect(sh.done, isTrue);
      expect(sh.put(sh.tray[2], 2), isFalse);
    });
  });

  group('the right number of things', () {
    test('two easy rounds in a row bring one more; a hard round one fewer, never below two, never above the level', () {
      for (final l in Level.values) {
        var p = Pace.start(l);
        expect(p.count, l.start);
        for (var i = 0; i < 20; i++) {
          p = p.after(l, p.count, 0);
        }
        expect(p.count, l.most);
        p = p.after(l, p.count, p.count);
        expect(p.count, l.most - 1);
        for (var i = 0; i < 10; i++) {
          p = p.after(l, p.count, p.count);
        }
        expect(p.count, Level.least);
      }
      var p = const Pace(3);
      p = p.after(Level.mid, 3, 1);
      expect(p.count, 3, reason: 'one easy round is not enough');
      p = p.after(Level.mid, 3, 2);
      expect((p.count, p.easyRun), (2, 0), reason: 'two peeks in three is hard');
      expect(Pace.start(Level.small).count, 2);
      expect(Level.small.most, 3);
      expect(Level.mid.most, 4);
      expect(Level.big.most, 6);
    });

    test('the route has 中 3–4 and 大 4–6 stops; a parent can fix the number', () {
      expect(routeStops(Level.mid, 2), 3);
      expect(routeStops(Level.mid, 4), 4);
      expect(routeStops(Level.big, 3), 4);
      expect(routeStops(Level.big, 6), 6);
      final fixed = Game(settings: const Settings(level: Level.big, adapt: false, fixed: 5), paces: {Level.big: const Pace(3)});
      expect(fixed.countFor(Mode.where), 5);
      final g = fixed.finished(Palace.home, Mode.where, 5, 0, const [], DateTime(2026, 12, 12));
      expect(g.paceOf(Level.big).count, 3, reason: 'a fixed number does not move the pace');
      final adaptive = const Game(settings: Settings(level: Level.small));
      expect(adaptive.countFor(Mode.where), 2);
      final after = adaptive.finished(Palace.home, Mode.where, 2, 0, const [], DateTime(2026, 12, 12)).finished(Palace.home, Mode.where, 2, 0, const [], DateTime(2026, 12, 12));
      expect(after.countFor(Mode.where), 3);
    });

    test('輕鬆記得住: the most both of the last two rounds remembered; 有時候 the most any did', () {
      final now = DateTime(2026, 12, 12);
      final r = Remembered.of(const [RoundLog('2026-12-10', Level.mid, 3, 0), RoundLog('2026-12-11', Level.mid, 3, 0), RoundLog('2026-12-11', Level.mid, 4, 0), RoundLog('2026-12-12', Level.mid, 4, 2)]);
      expect((r.easy, r.sometimes), (3, 4));
      final g = Game(rounds: const [RoundLog('2026-12-01', Level.mid, 2, 0), RoundLog('2026-12-02', Level.mid, 2, 0), RoundLog('2026-12-10', Level.mid, 3, 0), RoundLog('2026-12-11', Level.mid, 3, 0)]);
      final (a, b) = g.remembered(now);
      expect(a.easy, 3);
      expect(b.easy, 2, reason: 'the week before');
    });
  });

  group('明天還記得嗎？ kept for after midnight', () {
    final now = DateTime(2026, 12, 12, 18);
    final tomorrow = DateTime(2026, 12, 13, 7);
    const big = Settings(level: Level.big);

    test('at most three, asked after midnight with the way to play on, while the place is the same', () {
      var g = const Game(settings: big).hide(Palace.home, 'bedroom', [(0, 'wardrobe', 'duck'), (1, 'bed', 'hat'), (2, 'toy_box', 'ball')], now);
      expect(g.toAsk(now), isEmpty, reason: 'not the same day');
      expect(g.toAsk(DateTime(2026, 12, 12, 23, 59)), isEmpty, reason: 'not before midnight');
      expect(g.toAsk(DateTime(2026, 12, 13, 0, 1)).length, 3, reason: 'just after midnight');
      g = g.hide(Palace.home, 'kitchen', [(0, 'fridge', 'cup')], tomorrow.subtract(const Duration(hours: 13)));
      expect(g.hidden.length, 1, reason: 'hiding again the same day replaces what was hidden earlier that day');
      g = g.hide(Palace.home, 'bedroom', [(0, 'wardrobe', 'duck'), (1, 'bed', 'hat')], DateTime(2026, 12, 11, 9));
      expect(g.hidden.map((h) => h.thing), ['cup', 'duck', 'hat']);
      g = g.hide(Palace.zoo, 'gate', [(1, 'bench', 'carrot')], DateTime(2026, 12, 10, 9));
      expect(g.hidden.length, 3, reason: 'the newest three');
      expect(g.toAsk(tomorrow).length, 3);
      expect(g.withSettings(big.copyWith(modes: {Mode.where})).toAsk(tomorrow), isEmpty, reason: '明天還記得嗎 turned off');
      expect(g.withSettings(big.copyWith(level: Level.mid)).hidden, isEmpty, reason: 'a new level clears them');
      final asked = g.asked(g.toAsk(tomorrow).first);
      expect(asked.hidden.length, 2);
    });

    test('every level plays it: 小小 hides one, 中 one or two, 大 up to three', () {
      for (final l in Level.values) {
        expect(Settings(level: l).modeOn(Mode.self), isTrue, reason: l.name);
        final g = Game(settings: Settings(level: l)).hide(Palace.home, 'kitchen', [(0, 'fridge', 'cup')], now);
        expect(g.toAsk(tomorrow).single.thing, 'cup', reason: l.name);
      }
      expect(SelfHide.countFor(Level.small, 3), 1);
      expect(SelfHide.countFor(Level.mid, 3), 1);
      expect(SelfHide.countFor(Level.mid, 4), 2);
      expect(SelfHide.countFor(Level.big, 3), 2);
      expect(SelfHide.countFor(Level.big, 6), 3);
    });

    test('not asked within three days, it is quietly let go', () {
      final g = const Game(settings: big).hide(Palace.home, 'kitchen', [(0, 'fridge', 'cup')], now);
      expect(g.toAsk(DateTime(2026, 12, 15, 20)).length, 1, reason: 'three days later');
      expect(g.toAsk(DateTime(2026, 12, 16, 8)), isEmpty, reason: 'four days later');
      expect(g.forgetOld(DateTime(2026, 12, 15, 20)).hidden.length, 1);
      expect(g.forgetOld(DateTime(2026, 12, 16, 8)).hidden, isEmpty);
      expect(identical(g.forgetOld(tomorrow), g), isTrue, reason: 'nothing to forget: the same game');
      // A clock set back before the day it was hidden: nothing to ask, and it is let go.
      expect(g.toAsk(DateTime(2026, 12, 11, 8)), isEmpty);
    });

    test('the place on the wall (大) is kept and asked too', () {
      final home = HomeLayout.preset().rooms;
      final withWall = home.firstWhere((r) => r.wall != null);
      final g = const Game(settings: big).hide(Palace.home, withWall.id, [(wallPlace, '', 'cup')], now);
      expect(g.toAsk(tomorrow).single.slot, wallPlace);
      expect(Game.fromJson(g.toJson()).toAsk(tomorrow).single.slot, wallPlace);
    });

    test('a changed room of 「我的家」 forgets what was hidden in it, other rooms keep theirs', () {
      var g = const Game(settings: big).hide(Palace.home, 'bedroom', [(1, 'bed', 'hat')], DateTime(2026, 12, 10)).hide(Palace.home, 'kitchen', [(0, 'fridge', 'cup')], DateTime(2026, 12, 11)).hide(Palace.zoo, 'gate', [(1, 'bench', 'carrot')], now);
      final rooms = [...g.homeLayout.rooms];
      rooms[3] = rooms[3].withFurniture(['wardrobe', 'toy_box', 'bed', 'desk']);
      g = g.withHome(HomeLayout(rooms));
      expect(g.hidden.map((h) => h.thing), ['cup', 'carrot']);
      g = g.withHome(HomeLayout([for (final r in g.homeLayout.rooms) if (r.id != 'kitchen') r]));
      expect(g.hidden.map((h) => h.thing), ['carrot'], reason: 'the kitchen was taken away');
    });

    test('saved and read back; broken parts are left out', () {
      final g = const Game(settings: big).hide(Palace.castle, 'tower', [(1, 'royal_bed', 'crown')], now);
      final back = Game.fromJson(g.toJson());
      expect(back.toAsk(tomorrow).single.thing, 'crown');
      final j = g.toJson();
      (j['hidden'] as List).add({'palace': 'moon', 'room': 'x', 'slot': 9});
      expect(Game.fromJson(j).hidden.length, 1);
    });
  });

  group('0.2: the wall, two places, 少了什麼？ and 誰換位置了？', () {
    test('every room has a place on the wall; it is used only at 大', () {
      for (final r in allRooms) {
        expect(r.wall, isNotNull, reason: r.id);
        expect(placeIn(r, wallPlace)!.word, isIn([Word.on, Word.behind, Word.inside]), reason: r.id);
      }
      for (var seed = 0; seed < 300; seed++) {
        final rng = math.Random(seed);
        final r = allRooms[seed % allRooms.length];
        for (final l in Level.values) {
          final lay = layoutFor(rng, r, l, wordsFor(l));
          expect(lay.contains(wallPlace), l == Level.big, reason: '${r.id} ${l.name}');
          expect(lay.where((p) => p != wallPlace).length, 4, reason: '${r.id}: still four places on the floor');
        }
      }
    });

    test('one piece, two places: never at 小小, sometimes at 中, often at 大; both words fit the level', () {
      final withTwo = allRooms.where((r) => r.furniture.any((id) => furniture(id).second != null)).toList();
      expect(withTwo.length, greaterThan(10));
      final seen = {for (final l in Level.values) l: 0};
      for (var seed = 0; seed < 400; seed++) {
        final r = withTwo[seed % withTwo.length];
        for (final l in Level.values) {
          final lay = layoutFor(math.Random(seed), r, l, wordsFor(l));
          final seconds = lay.where(isSecond).toList();
          expect(seconds.length, lessThanOrEqualTo(1));
          for (final p in seconds) {
            seen[l] = seen[l]! + 1;
            final f = furniture(r.furniture[slotOf(p)!]);
            expect(lay, contains(slotOf(p)), reason: 'the piece keeps its first place');
            expect(wordsFor(l), containsAll([f.word, f.second!.word]), reason: '${f.zh} at ${l.name}');
            // The two places are touched in two halves that do not overlap.
            final a = content.hitOf(r, slotOf(p)!, lay)!, b = content.hitOf(r, p, lay)!;
            expect(a.$2 + a.$4 <= b.$2 || b.$2 + b.$4 <= a.$2, isTrue, reason: '${f.zh}: two halves');
            expect(math.min(a.$3, b.$3), greaterThanOrEqualTo(56));
            expect(math.min(a.$4, b.$4), greaterThanOrEqualTo(28));
          }
        }
      }
      expect(seen[Level.small], 0);
      expect(seen[Level.mid], greaterThan(40));
      expect(seen[Level.big], greaterThan(seen[Level.mid]!));
    });

    test('rounds use the places in use only, and a piece with two places gets two things when there is room', () {
      var both = 0;
      for (var seed = 0; seed < 200; seed++) {
        final p = Palace.values[seed % 6];
        final rooms = p == Palace.home ? HomeLayout.preset().rooms : palaceRooms[p]!;
        for (final m in [Mode.where, Mode.missing, Mode.swap]) {
          for (final l in [Level.mid, Level.big]) {
            final r = buildRound(rng: math.Random(seed), palace: p, mode: m, level: l, rooms: rooms, n: l == Level.big ? 5 : 4);
            for (final x in r.placements) {
              expect(r.layoutOf(x.spot.room), contains(x.spot.slot), reason: '${p.zh} ${m.name} ${l.name}');
              if (x.spot.slot == wallPlace) expect(l, Level.big);
            }
            final spots = {for (final x in r.placements) x.spot};
            if (spots.any((s) => isSecond(s.slot) && spots.contains(Spot(s.room, slotOf(s.slot)!)))) both++;
          }
        }
      }
      expect(both, greaterThan(50));
    });

    test('少了什麼？: one thing gone; the other pictures were never in the room; 小小 two, 中 and 大 three', () {
      for (var seed = 0; seed < 150; seed++) {
        final p = Palace.values[seed % 6];
        final rooms = p == Palace.home ? HomeLayout.preset().rooms : palaceRooms[p]!;
        for (final l in Level.values) {
          final n = switch (l) { Level.small => 2 + seed % 2, Level.mid => 3 + seed % 2, Level.big => 4 + seed % 2 };
          final r = buildRound(rng: math.Random(seed), palace: p, mode: Mode.missing, level: l, rooms: rooms, n: n);
          expect(r.placements.length, n);
          expect(r.roomsUsed.length, 1, reason: 'one room, looked at as a whole');
          expect(r.placements.every((x) => x.pose == Pose.none), isTrue, reason: 'no silly poses to tell apart');
          final gone = r.placements[r.gone!].thing;
          final cards = r.choices.single;
          expect(cards.length, l == Level.small ? 2 : 3);
          expect(cards.where((t) => t.id == gone.id).length, 1);
          final inRoom = {for (final x in r.placements) x.thing.id};
          for (final t in cards) {
            if (t.id != gone.id) expect(inRoom.contains(t.id), isFalse, reason: 'a wrong picture was never in the room');
          }
        }
      }
    });

    test('少了什麼？ finding: 中 a hint then 剛剛; 小小 剛剛 at once; 大 also says where it was; it always ends', () {
      Round make(Level l) => buildRound(rng: math.Random(3), palace: Palace.home, mode: Mode.missing, level: l, rooms: HomeLayout.preset().rooms, n: l == Level.big ? 4 : 3);
      final mid = make(Level.mid), h = WholeHunt(mid);
      final wrong = mid.choices.single.firstWhere((t) => t.id != h.gone.thing.id);
      expect(h.pick(wrong.id), Outcome.clue);
      expect(h.pick(wrong.id), Outcome.peek);
      expect(h.peeked, isTrue);
      expect(h.pick(wrong.id), Outcome.wobble);
      expect(h.pick(h.gone.thing.id), Outcome.right);
      expect(h.done, isTrue);
      final small = make(Level.small), hs = WholeHunt(small);
      expect(hs.pick(small.choices.single.firstWhere((t) => t.id != hs.gone.thing.id).id), Outcome.peek);
      final big = make(Level.big), hb = WholeHunt(big);
      expect(hb.pick(hb.gone.thing.id), Outcome.rightStop);
      expect(hb.needPlace, isTrue);
      final other = big.placements.firstWhere((x) => x.spot != hb.gone.spot).spot;
      expect(hb.tap(other), Outcome.clue);
      expect(hb.tap(other), Outcome.peek);
      expect(hb.tap(hb.gone.spot), Outcome.right);
      expect(hb.done, isTrue);
    });

    test('誰換位置了？: two things trade places, not at 小小; a wobble, a hint, then 剛剛; both found ends it', () {
      expect(Mode.swap.forLevel(Level.small), isFalse);
      for (var seed = 0; seed < 100; seed++) {
        final l = seed.isEven ? Level.mid : Level.big;
        final r = buildRound(rng: math.Random(seed), palace: Palace.values[seed % 6], mode: Mode.swap, level: l, rooms: palaceRooms[Palace.values[seed % 6]] ?? HomeLayout.preset().rooms, n: l == Level.mid ? 3 + seed % 2 : 4 + seed % 2);
        final (a, b) = r.swapped!;
        expect(a, lessThan(b));
        expect(r.placements[a].thing.id, isNot(r.placements[b].thing.id));
      }
      final r = buildRound(rng: math.Random(5), palace: Palace.zoo, mode: Mode.swap, level: Level.mid, rooms: palaceRooms[Palace.zoo]!, n: 4);
      final h = WholeHunt(r);
      final (a, b) = r.swapped!;
      final other = [for (var i = 0; i < 4; i++) if (i != a && i != b) r.placements[i].spot].first;
      expect(h.tap(other), Outcome.wobble);
      expect(h.tap(other), Outcome.clue);
      expect(h.tap(r.placements[a].spot), Outcome.right);
      expect(h.tap(r.placements[a].spot), Outcome.wobble, reason: 'found already');
      expect(h.tap(other), Outcome.peek);
      expect(h.tap(other), Outcome.wobble);
      expect(h.done, isFalse);
      expect(h.tap(r.placements[b].spot), Outcome.right);
      expect(h.done, isTrue);
    });

    test('how many things: 少了什麼？ 小小 2–3, 中 3–4, 大 4–5 (a room has five places at 大)', () {
      for (final l in Level.values) {
        for (var n = Level.least; n <= l.most; n++) {
          final g = Game(settings: Settings(level: l, adapt: false, fixed: n));
          final c = g.countFor(Mode.missing);
          final (lo, hi) = switch (l) { Level.small => (2, 3), Level.mid => (3, 4), Level.big => (4, 5) };
          expect(c, inInclusiveRange(lo, hi));
          expect(g.countFor(Mode.swap), c);
        }
      }
    });

    test('少了什麼？ and 誰換位置了？ do not change the right number or the parent\'s progress', () {
      final now = DateTime(2026, 12, 12);
      const g = Game(settings: Settings(level: Level.mid));
      final a = g.finished(Palace.home, Mode.missing, 4, 0, const [], now).finished(Palace.home, Mode.swap, 4, 0, const [], now);
      expect(a.rounds, isEmpty);
      expect(a.paces, g.paces);
    });
  });

  group('四季和天氣', () {
    test('過年 is about two weeks around the Lunar New Year, from the table', () {
      expect(lunarNewYear[2027], (2, 6));
      expect(lunarNewYear[2026], (2, 17));
      expect(isNewYear(DateTime(2027, 2, 6)), isTrue);
      expect(isNewYear(DateTime(2027, 1, 30)), isTrue);
      expect(isNewYear(DateTime(2027, 1, 29)), isFalse);
      expect(isNewYear(DateTime(2027, 2, 13)), isTrue);
      expect(isNewYear(DateTime(2027, 2, 14)), isFalse);
      expect(isNewYear(DateTime(2028, 1, 19)), isTrue, reason: '2028 初一 is 1/26');
      expect(isNewYear(DateTime(2026, 12, 13)), isFalse);
      for (final e in lunarNewYear.entries) {
        final d = DateTime(e.key, e.value.$1, e.value.$2);
        expect(d.month == 1 && d.day >= 21 || d.month == 2 && d.day <= 20, isTrue, reason: '${e.key}: 初一 falls between 1/21 and 2/20');
        expect(weatherOn(d), Weather.newYear);
      }
      expect(lunarNewYear.keys, containsAll([for (var y = 2026; y <= 2045; y++) y]));
    });

    test('snow only in December to February, sometimes; otherwise mostly sunny, some rain; the same all day', () {
      final count = {for (final w in Weather.values) w: 0};
      var winter = 0, winterSnow = 0;
      for (var d = DateTime(2026, 3, 1); d.isBefore(DateTime(2030, 3, 1)); d = DateTime(d.year, d.month, d.day + 1)) {
        final w = weatherOn(d);
        count[w] = count[w]! + 1;
        final isWinter = d.month == 12 || d.month <= 2;
        if (w == Weather.snow) expect(isWinter, isTrue, reason: '$d');
        if (isWinter && w != Weather.newYear) {
          winter++;
          if (w == Weather.snow) winterSnow++;
        }
        expect(weatherOn(DateTime(d.year, d.month, d.day, 23, 30)), w, reason: 'the same all day');
      }
      expect(winterSnow / winter, inInclusiveRange(.1, .3));
      expect(count[Weather.sunny]! > count[Weather.rain]! * 2, isTrue);
      expect(count[Weather.rain], greaterThan(200));
    });

    test('a parent can turn it off or keep one; under the sea it neither rains nor snows', () {
      final day = DateTime(2027, 2, 6);
      expect(weatherFor(Seasons.auto, day), Weather.newYear);
      expect(weatherFor(Seasons.off, day), Weather.sunny);
      expect(weatherFor(Seasons.snow, DateTime(2027, 7, 1)), Weather.snow);
      final sea = palaceRooms[Palace.sea]!.first, yard = palaceRooms[Palace.grandma]!.first;
      expect(shows(sea, Weather.rain), isFalse);
      expect(shows(yard, Weather.rain), isTrue);
      expect(shows(sea, Weather.newYear), isTrue);
      final s = Settings.fromJson(const Settings(seasons: Seasons.rain).toJson());
      expect(s.seasons, Seasons.rain);
    });
  });

  group('家長看進步', () {
    final now = DateTime(2026, 12, 20);

    test('一次記得住幾樣: the most a round remembered with no peek, each day of a month', () {
      final g = Game(rounds: const [
        RoundLog('2026-11-03', Level.mid, 3, 0),
        RoundLog('2026-11-04', Level.mid, 3, 0),
        RoundLog('2026-12-01', Level.mid, 3, 0),
        RoundLog('2026-12-01', Level.mid, 4, 1),
        RoundLog('2026-12-02', Level.mid, 4, 0),
        RoundLog('2026-12-02', Level.mid, 3, 0),
        RoundLog('2026-12-05', Level.mid, 4, 0),
      ]);
      expect(g.bestByDay(now), {1: 3, 2: 4, 5: 4});
      expect(g.bestByDay(now, months: 1), {3: 3, 4: 3});
      expect(Game.usual(g.bestByDay(now)), 4);
      expect(Game.usual(const {}), isNull);
      expect(Game.usual(const {1: 3, 2: 4}), 4, reason: 'a tie: the more');
      expect(g.bestByDay(DateTime(2027, 1, 2), months: 1), {1: 3, 2: 4, 5: 4}, reason: 'last month across the new year');
    });

    test('the words peeked at, most first, this month only, kept about two months', () {
      var g = const Game();
      g = g.finished(Palace.home, Mode.where, 3, 1, const [], DateTime(2026, 11, 4), peeked: const [Word.inside]);
      g = g.finished(Palace.home, Mode.where, 3, 2, const [], DateTime(2026, 12, 3), peeked: const [Word.behind, Word.behind]);
      g = g.finished(Palace.home, Mode.where, 3, 1, const [], DateTime(2026, 12, 4), peeked: const [Word.under]);
      expect(g.peekedWords(now), [(Word.behind, 2), (Word.under, 1)]);
      expect(g.peekedWords(now, months: 1), [(Word.inside, 1)]);
      expect(Game.fromJson(g.toJson()).peekedWords(now), [(Word.behind, 2), (Word.under, 1)]);
      final later = g.finished(Palace.home, Mode.where, 3, 1, const [], DateTime(2027, 3, 1), peeked: const [Word.on]);
      expect(later.peeks.keys, ['2027-03-01'], reason: 'older than about two months is let go');
    });

    test('a tip to play at home for every word, and the words never have a digit', () {
      for (final w in Word.values) {
        expect(Say.hasDigit(Say.daysAgo(1) + w.zh), isFalse);
      }
      expect(Say.askHidden(thing('apple'), 1), '昨天藏的蘋果在哪裡呢？');
      expect(Say.askHidden(thing('apple'), 2), '前天藏的蘋果在哪裡呢？');
      expect(Say.hasDigit(Say.askHidden(thing('apple'), 3)), isFalse);
    });
  });

  group('saving', () {
    test('everything comes back; unknown values fall back', () {
      final now = DateTime(2026, 12, 12, 10);
      final rooms = [...homeRoomKinds.take(3), homeRoomKinds[4]];
      var g = Game(settings: const Settings(level: Level.big, minutes: 45, silly: false, leftRight: true, modes: {Mode.what, Mode.route}, palaces: {Palace.home, Palace.sea}, cards: false), home: HomeLayout(rooms));
      g = g.finished(Palace.sea, Mode.where, 3, 1, const [Word.inside, Word.on, Word.inside], now).keep(lifeCards.first, '2026-12-12').played(now, 120).rest(now);
      final back = Game.fromJson(g.toJson());
      expect(back.toJson(), g.toJson());
      expect(back.settings.minutes, 45);
      expect(back.homeLayout.rooms.map((r) => r.id), ['entry', 'living', 'kitchen', 'bath']);
      expect(back.wordsSaid(now).first, (Word.inside, 2));
      expect(back.visited, {Palace.sea});
      final odd = Game.fromJson({'settings': {'minutes': 7, 'level': 'huge', 'modes': ['route']}, 'home': {'rooms': []}, 'rounds': 'x'});
      expect(odd.settings.minutes, 30);
      expect(odd.settings.level, Level.mid);
      expect(odd.settings.modes, {Mode.route, Mode.missing, Mode.swap, Mode.where}, reason: 'at least 在哪裡？ or 這裡有什麼？; a save from 0.1 gets the new ways to play');
      expect(odd.homeLayout.rooms.length, 4);
      expect(Game.fromJson(null).setUp, isFalse, reason: 'a new phone chooses the age first');
    });

    test('things a parent turned off stay off; 我的家 always stays on', () {
      final s = const Settings().copyWith(palaces: {}, modes: {});
      expect(s.palaces, {Palace.home});
      expect(s.modes, {Mode.where});
      expect(const Settings(full: false).enabled(Palace.zoo), isFalse);
      expect(const Settings(full: false).modeOn(Mode.route), isFalse);
      expect(const Settings(level: Level.small).modeOn(Mode.route), isFalse);
      expect(const Settings(level: Level.small).modeOn(Mode.swap), isFalse, reason: '誰換位置了 is not for 小小');
      expect(const Settings(level: Level.small).modeOn(Mode.self), isTrue, reason: '明天還記得嗎 is for every level');
      expect(const Settings(full: false).modeOn(Mode.missing), isTrue, reason: '少了什麼 is free');
      expect(const Settings(full: false).modeOn(Mode.swap), isFalse);
      expect(Settings.minuteChoices, [10, 15, 20, 30, 45, 60]);
      expect(const Settings().minutes, 30);
    });

    test('words said are kept two weeks; a card is kept once a day', () {
      final d1 = DateTime(2026, 12, 1, 23, 59), d2 = DateTime(2026, 12, 20);
      var g = const Game().finished(Palace.home, Mode.where, 2, 0, const [Word.on], d1);
      g = g.finished(Palace.home, Mode.where, 2, 0, const [Word.under], d2);
      expect(g.words.keys, ['2026-12-20']);
      g = g.keep(lifeCards[3], '2026-12-20').keep(lifeCards[3], '2026-12-20');
      expect(g.diary.length, 1);
      expect(cardsFor(Level.small).every((c) => c.small), isTrue);
      expect(lifeCards.length, 30);
      expect(lifeCards.map((c) => c.id).toSet().length, 30);
    });
  });

  group('what 松果 says', () {
    test('the word every time, never a digit', () {
      final f = pl('shoe_cabinet');
      final t = thing('banana');
      expect(Say.hidden(t, f, Word.inside, Pose.sleep), '香蕉在鞋櫃裡面睡覺！');
      expect(Say.hidden(t, f, Word.inside, Pose.none), '香蕉在鞋櫃裡面。');
      expect(Say.hidden(thing('ball'), pl('plant'), Word.behind, Pose.peek), '皮球躲在盆栽後面！');
      expect(Say.found(t, f, Word.inside), '對！香蕉在鞋櫃裡面！');
      expect(Say.whatIs(pl('sofa'), Word.on), '沙發上面是什麼？');
      expect(Say.one(thing('sock')), '一隻襪子');
      for (var i = 0; i < 6; i++) {
        expect(Say.hasDigit(Say.stop(i, f)), isFalse);
      }
      for (final c in lifeCards) {
        expect(Say.hasDigit(c.text), isFalse, reason: c.id);
      }
    });
  });
}
