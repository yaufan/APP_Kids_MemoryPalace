import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memory_palace/app/strings.dart';
import 'package:memory_palace/core/content.dart';
import 'package:memory_palace/core/rounds.dart';
import 'package:memory_palace/features/ask/ask_screen.dart';
import 'package:memory_palace/features/play/play_screen.dart';

/// Plays the round on screen as a child would (the flow test and the demo video use it). [tap]
/// touches a finder, [wait] lets the screen go on.
class Player {
  Player(this.tester, {required this.tap, required this.wait});

  final WidgetTester tester;
  final Future<void> Function(Finder f) tap;
  final Future<void> Function(int ms) wait;

  Finder key(String k) => find.byKey(ValueKey(k));

  PlayScreenState get state => tester.state<PlayScreenState>(find.byType(PlayScreen));

  bool get onPlay => find.byType(PlayScreen).evaluate().isNotEmpty;

  /// Waits until the round reaches [phases] (at most [ms] milliseconds).
  Future<void> until(Set<Phase> phases, {int ms = 40000}) async {
    for (var t = 0; t < ms && !phases.contains(state.phase); t += 300) {
      await wait(300);
    }
  }

  /// Watches 松果 hide everything and presses 「記住了！」. [midway] is called while hiding.
  Future<void> watch({Future<void> Function()? midway}) async {
    if (midway != null) {
      for (var t = 0; t < 20000 && state.phase == Phase.hiding && state.looks.values.where((l) => l.thing != null).length < 2; t += 300) {
        await wait(300);
      }
      await wait(500);
      await midway();
    }
    await until({Phase.remember});
    await wait(400);
    await tap(find.bySemanticsLabel(Strings.remembered));
    await until({Phase.hunt});
    await wait(600);
  }

  /// A place in the room on screen (switching rooms first in 在哪裡？).
  Future<void> touchSpot(Spot s) async {
    if (state.shownRoom != s.room) {
      await tap(key('room-${s.room}'));
      await wait(500);
    }
    await tap(key('spot-${s.slot}'));
  }

  /// Finds everything. [mistakes]: a miss first (a wrong place or picture), so the hint and the
  /// peek are seen. [midway] is called after the first thing is found.
  Future<void> findAll({bool mistakes = false, Future<void> Function()? midway}) async {
    var first = true;
    for (var guard = 0; guard < 40 && state.phase == Phase.hunt; guard++) {
      final h = state.hunt!;
      final p = h.placement;
      if (p == null) break;
      final mode = state.round.mode;
      if (mode == Mode.where || (mode == Mode.route && h.needStop)) {
        if (mistakes && first) {
          final wrong = Spot(p.spot.room, (p.spot.slot + 1) % 4);
          await touchSpot(wrong);
          await wait(1600);
          if (mode == Mode.where && state.round.level != Level.small) {
            await touchSpot(wrong);
            await wait(1600);
          }
        }
        await touchSpot(p.spot);
        await wait(mode == Mode.route ? 1200 : 2400);
      } else {
        final choices = mode == Mode.what ? state.round.choices[h.current!] : state.round.tray;
        if (mistakes && first) {
          final wrong = choices.firstWhere((t) => t.id != p.thing.id && find.byKey(ValueKey('card-${t.id}')).evaluate().isNotEmpty, orElse: () => p.thing);
          if (wrong != p.thing) {
            await tap(key('card-${wrong.id}'));
            await wait(1800);
          }
        }
        await tap(key('card-${p.thing.id}'));
        await wait(2400);
      }
      if (first && midway != null) await midway();
      first = false;
    }
    await until({Phase.card, Phase.end}, ms: 20000);
  }

  /// 自己藏: picks each thing and puts it in a free place.
  Future<void> hide({Future<void> Function()? midway}) async {
    final sh = state.self!;
    await wait(1200);
    for (var slot = 0; slot < 4 && !sh.done; slot++) {
      final t = sh.left.first;
      await tap(key('card-${t.id}'));
      await wait(500);
      await tap(key('spot-$slot'));
      await wait(2000);
      if (slot == 1 && midway != null) await midway();
    }
    await until({Phase.card, Phase.end}, ms: 20000);
  }

  /// Plays the whole round on screen.
  Future<void> play({bool mistakes = false, Future<void> Function()? hiding, Future<void> Function()? finding}) async {
    if (state.round.mode == Mode.self) {
      await hide(midway: hiding);
      return;
    }
    await watch(midway: hiding);
    await findAll(mistakes: mistakes, midway: finding);
  }

  /// Answers the question about last time on the ask page (a miss first if [mistakes]).
  Future<void> answerAsk({bool mistakes = false}) async {
    for (var guard = 0; guard < 6 && find.byType(AskScreen).evaluate().isNotEmpty; guard++) {
      final s = tester.state<AskScreenState>(find.byType(AskScreen));
      final h = s.current;
      if (h == null) break;
      if (mistakes) {
        await tap(key('spot-${(h.slot + 1) % 4}'));
        await wait(1500);
      }
      await tap(key('spot-${h.slot}'));
      await wait(3000);
    }
  }
}
