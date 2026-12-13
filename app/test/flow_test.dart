import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memory_palace/app/strings.dart';
import 'package:memory_palace/core/content.dart';
import 'package:memory_palace/core/game.dart';
import 'package:memory_palace/core/seasons.dart';
import 'package:memory_palace/core/speech.dart';
import 'package:memory_palace/features/parent/grow_page.dart';
import 'package:memory_palace/features/parent/parent_gate.dart';
import 'package:memory_palace/features/play/play_screen.dart';

import 'helpers.dart';
import 'play.dart';

/// A visit as a child (and a parent) would play it: the first time, every palace, every way to
/// play at every level, the question about what was hidden last time, parent mode and the rest, on
/// a phone and a tablet, with screenshots in `build/screenshots/<device>/`.
void main() {
  setUpAll(loadFonts);

  for (final MapEntry(key: device, value: (size, ratio)) in {'phone': (const Size(1080, 2340), 2.75), 'tablet': (const Size(1620, 2160), 2.0)}.entries) {
    testWidgets('a visit to the memory palace ($device)', (tester) async {
      final app = await TestApp.start(tester, game: Game.fresh, size: size, ratio: ratio, seed: 5);
      Future<void> shot(String name) => shoot(tester, device, name);
      var n = 0;
      String no() => (++n).toString().padLeft(2, '0');
      final player = Player(tester, tap: (f) async {
        if (f.evaluate().isEmpty) fail('nothing to tap: $f (${app.location})');
        await tester.tap(f.last, warnIfMissed: false);
        await app.settle(120);
      }, wait: (ms) => app.settle(ms));

      // The first time: a parent chooses the age.
      expect(app.location, '/hello');
      await shot('${no()}_hello');
      await app.tapLabel(Strings.levelLine(Level.small), ms: 900);
      expect(app.location, '/');
      expect(app.game.settings.level, Level.small);
      expect(app.voice.said.last, Strings.hello);
      await shot('${no()}_map');

      Future<void> round(Level level, Palace p, Mode m, {bool mistakes = false, bool shots = false, String? tag}) async {
        if (app.game.settings.level != level) {
          app.change((g) => g.withSettings(g.settings.copyWith(level: level)));
          await app.settle();
        }
        await tester.tap(find.byKey(ValueKey('palace-${p.name}')));
        await app.settle(600);
        if (shots && tag == 'modes') await shot('${no()}_modes_${p.name}');
        await tester.tap(find.byKey(ValueKey('mode-${m.name}')));
        await app.settle(900);
        expect(app.location, '/${p.name}/${m.name}');
        final name = '${level.name}_${p.name}_${m.name}';
        await player.play(
          mistakes: mistakes,
          hiding: () => shot('${no()}_${name}_hide'),
          finding: () => shot('${no()}_${name}_find'),
        );
        final st = player.state;
        expect(st.phase == Phase.card || st.phase == Phase.end, isTrue, reason: '$name ended');
        if (st.phase == Phase.card) {
          if (shots) await shot('${no()}_${name}_card');
          await app.tapLabel(Strings.ok, ms: 800);
        }
        await app.tapLabel(Strings.home, ms: 900);
        expect(app.location, '/');
      }

      // 小小: 在哪裡？ and 這裡有什麼？ (with misses: the door opens a crack).
      await round(Level.small, Palace.home, Mode.where, mistakes: true, shots: true, tag: 'modes');
      // 過年 (a parent keeps it): lanterns in the yard.
      app.change((g) => g.withSettings(g.settings.copyWith(seasons: Seasons.newYear)));
      await round(Level.small, Palace.grandma, Mode.what, mistakes: true, shots: true);
      app.change((g) => g.withSettings(g.settings.copyWith(seasons: Seasons.auto)));
      // 0.2: 少了什麼？ (two pictures at 小小) and 明天還記得嗎？ (one thing).
      await round(Level.small, Palace.home, Mode.missing, mistakes: true, shots: true);
      await round(Level.small, Palace.zoo, Mode.self, shots: true);
      expect(app.game.hidden.length, 1);
      // 中: one or two rooms, the route.
      await round(Level.mid, Palace.zoo, Mode.where, mistakes: true);
      await round(Level.mid, Palace.castle, Mode.what);
      await round(Level.mid, Palace.sea, Mode.route, mistakes: true);
      await round(Level.mid, Palace.zoo, Mode.swap, mistakes: true, shots: true);
      await round(Level.mid, Palace.castle, Mode.missing);
      // 大: more rooms, 左邊右邊 on, the route with 「下一站」, 自己藏.
      app.change((g) => g.withSettings(g.settings.copyWith(level: Level.big, leftRight: true)));
      await app.settle();
      await round(Level.big, Palace.market, Mode.where, mistakes: true);
      await round(Level.big, Palace.home, Mode.what, mistakes: true);
      await round(Level.big, Palace.grandma, Mode.route);
      await round(Level.big, Palace.sea, Mode.missing, mistakes: true, shots: true);
      // Snow (a parent keeps it): the market is outdoors.
      app.change((g) => g.withSettings(g.settings.copyWith(seasons: Seasons.snow)));
      await round(Level.big, Palace.market, Mode.swap, shots: true);
      app.change((g) => g.withSettings(g.settings.copyWith(seasons: Seasons.auto)));
      await round(Level.big, Palace.castle, Mode.self, shots: true);
      expect(app.game.hidden.length, inInclusiveRange(2, 3), reason: 'a new level cleared the earlier one; 大 hides two or three');
      expect(app.game.visited, {...Palace.values});
      await shot('${no()}_map_nuts');

      // The next day: 「又見面了！昨天藏的……在哪裡呢？」
      hideApp(tester);
      await app.settle();
      final saved = Game.fromJson(app.store.saved);
      showApp(tester);
      await app.end();
      final again = await TestApp.start(tester, game: saved, size: size, ratio: ratio, seed: 6, now: app.now.add(const Duration(hours: 20)));
      await again.settle(800);
      expect(again.location, '/ask');
      expect(again.voice.said, contains(Strings.askIntro));
      final p2 = Player(tester, tap: (f) async {
        await tester.tap(f.last, warnIfMissed: false);
        await again.settle(120);
      }, wait: (ms) => again.settle(ms));
      await again.settle(2400);
      await shoot(tester, device, '${no()}_ask');
      await p2.answerAsk(mistakes: true);
      await again.settle(2600);
      expect(again.location, '/');
      expect(again.game.hidden, isEmpty, reason: 'each is asked once');

      // Parent mode: gentle progress, 排「我的家」.
      ParentPass.grant();
      again.go('/parent');
      await again.settle(800);
      expect(find.byKey(const ValueKey('remembered')), findsOneWidget);
      await shoot(tester, device, '${no()}_parent');
      // 看進步: this month's picture, the word most often peeked at, a tip.
      await tester.tap(find.byKey(const ValueKey('grow')));
      await again.settle(600);
      expect(find.byType(GrowPage), findsOneWidget);
      await shoot(tester, device, '${no()}_parent_grow');
      await tester.tap(find.byTooltip(Strings.back));
      await again.settle(600);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('seasons')), 300, scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.byKey(const ValueKey('seasons')));
      await again.settle(300);
      await shoot(tester, device, '${no()}_parent_seasons');
      await tester.scrollUntilVisible(find.byKey(const ValueKey('arrange')), -300, scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.byKey(const ValueKey('arrange')));
      await tester.pump();
      await again.settle(300);
      await tester.tap(find.byKey(const ValueKey('arrange')));
      await again.settle(600);
      await tester.tap(find.byKey(const ValueKey('room-kind-bath')));
      await again.settle(300);
      await tester.ensureVisible(find.byKey(const ValueKey('slot-0')));
      await again.settle(300);
      await tester.tap(find.byKey(const ValueKey('slot-0')));
      await again.settle(300);
      await tester.ensureVisible(find.byKey(const ValueKey('pick-washer')));
      await again.settle(300);
      await tester.tap(find.byKey(const ValueKey('pick-washer')));
      await again.settle(300);
      // One of the ten new pieces (0.2).
      await tester.tap(find.byKey(const ValueKey('slot-1')));
      await again.settle(300);
      await tester.ensureVisible(find.byKey(const ValueKey('pick-fish_tank')));
      await again.settle(300);
      await tester.tap(find.byKey(const ValueKey('pick-fish_tank')));
      await again.settle(300);
      await tester.ensureVisible(find.byKey(const ValueKey('slot-0')));
      await again.settle(300);
      await shoot(tester, device, '${no()}_arrange');
      await tester.ensureVisible(find.byKey(const ValueKey('arrange-save')));
      await again.settle(300);
      await tester.tap(find.byKey(const ValueKey('arrange-save')));
      await again.settle(400);
      expect(again.game.homeLayout.rooms.map((r) => r.id), ['entry', 'living', 'kitchen', 'bedroom', 'bath']);
      expect(again.game.homeLayout.rooms.last.furniture.take(2), ['washer', 'fish_tank']);
      again.go('/');
      await again.settle(2600);

      // The play time runs out: 松果 goes to sleep.
      again.now = again.now.add(const Duration(minutes: 31));
      await again.settle(2600);
      expect(again.location, '/rest');
      expect(again.voice.said.last, Strings.restSay);
      await shoot(tester, device, '${no()}_rest');

      // Never a digit for the voice.
      expect([...app.voice.said, ...again.voice.said].where(Say.hasDigit), isEmpty);
      await again.end();
    }, timeout: const Timeout(Duration(minutes: 25)));
  }
}
