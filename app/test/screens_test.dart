import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memory_palace/app/strings.dart';
import 'package:memory_palace/app/widgets.dart';
import 'package:memory_palace/core/content.dart';
import 'package:memory_palace/core/game.dart';
import 'package:memory_palace/core/providers.dart';
import 'package:memory_palace/core/rounds.dart';
import 'package:memory_palace/core/seasons.dart';
import 'package:memory_palace/core/sounds.dart';
import 'package:memory_palace/core/speech.dart';
import 'package:memory_palace/core/voice.dart';
import 'package:memory_palace/features/ask/ask_screen.dart';
import 'package:memory_palace/features/parent/grow_page.dart';
import 'package:memory_palace/features/parent/parent_gate.dart';
import 'package:memory_palace/features/play/play_screen.dart';
import 'package:memory_palace/features/play/room_view.dart';

import 'helpers.dart';
import 'play.dart';

/// A music player that takes as long as the test says to start a tune.
class SlowLoop implements MusicLoop {
  final calls = <String>[];
  String? playing;
  Completer<void>? loading;

  @override
  Future<void> stop() async {
    calls.add('stop');
    playing = null;
  }

  @override
  Future<void> play(String file, double volume) async {
    calls.add('play $file');
    final c = loading = Completer<void>();
    await c.future;
    playing = file;
  }
}

/// The answer to the gate's question (「七 加 五 等於多少？」).
int _answer(String q) {
  const digits = ['零', '一', '二', '三', '四', '五', '六', '七', '八', '九'];
  final ns = [for (final ch in q.split('')) if (digits.contains(ch)) digits.indexOf(ch)];
  return ns[0] + ns[1];
}

/// The house rules from the sibling apps' two reviews, checked from the start: play time, the
/// background, the back key, parent mode closing by itself, the gate's lock, the voice between
/// screens, the first finger only, what a parent turned off, midnight, each sound switch, music
/// queued, a short phone; and this app's own: the question next time, 左邊右邊, silly pictures.
void main() {
  Player playerFor(TestApp app) => Player(app.tester, tap: (f) async {
        await app.tester.tap(f.last, warnIfMissed: false);
        await app.settle(120);
      }, wait: (ms) => app.settle(ms));

  PlayScreenState play(WidgetTester tester) => tester.state<PlayScreenState>(find.byType(PlayScreen));

  /// Whether the app asked the phone to close it (the back key's default).
  Future<bool> back(TestApp app) async {
    var closed = false;
    app.tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') closed = true;
      return null;
    });
    await app.tester.binding.handlePopRoute();
    await app.settle(600);
    app.tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null);
    return closed;
  }

  group('play time', () {
    testWidgets('parent mode is not the child\'s play time (30 minutes by default)', (tester) async {
      final app = await TestApp.start(tester);
      app.now = app.now.add(const Duration(minutes: 20));
      await app.settle(2600);
      ParentPass.grant();
      app.go('/parent');
      await app.settle(2600);
      app.now = app.now.add(const Duration(minutes: 30));
      await app.settle(2600);
      expect(app.location, '/parent');
      app.go('/');
      await app.settle(2600);
      expect(app.location, '/', reason: '20 of the 30 minutes played');
      app.now = app.now.add(const Duration(minutes: 11));
      await app.settle(2600);
      expect(app.location, '/rest');
      expect(app.voice.said.last, Strings.restSay);
      expect(find.text(Strings.restTitle), findsOneWidget);
      expect(find.text(Strings.restLine), findsOneWidget);
      await app.end();
    });

    testWidgets('the background is not play time, nothing is checked while hidden, and a clock moved back gives none', (tester) async {
      final app = await TestApp.start(tester, game: const Game(settings: Settings(minutes: 15)));
      app.now = app.now.add(const Duration(minutes: 10));
      await app.settle(2600);
      hideApp(tester);
      app.now = app.now.add(const Duration(minutes: 8));
      for (var i = 0; i < 3; i++) {
        await app.settle(2600);
      }
      expect(app.location, '/', reason: 'no rest begins in the background');
      showApp(tester);
      await app.settle(2600);
      expect(app.location, '/', reason: '10 of 15 minutes; 8 in the background are not play');
      expect(app.game.log(app.now).seconds, lessThan(30), reason: 'today\'s minutes do not count the background either');
      app.now = app.now.subtract(const Duration(hours: 1));
      await app.settle(2600);
      app.now = app.now.add(const Duration(minutes: 6));
      await app.settle(2600);
      expect(app.location, '/rest', reason: '16 minutes played: the clock moved back an hour gave no extra hour');
      await app.end();
    });

    testWidgets('a clock moved back while the app is away gives no extra time either', (tester) async {
      final app = await TestApp.start(tester, game: const Game(settings: Settings(minutes: 15)));
      app.now = app.now.add(const Duration(minutes: 12));
      await app.settle(2600);
      hideApp(tester);
      app.now = app.now.subtract(const Duration(hours: 2));
      showApp(tester);
      await app.settle(2600);
      expect(app.location, '/');
      app.now = app.now.add(const Duration(minutes: 4));
      await app.settle(2600);
      expect(app.location, '/rest');
      await app.end();
    });

    testWidgets('a round being played is finished first, at most two minutes more', (tester) async {
      final app = await TestApp.start(tester, game: const Game(settings: Settings(minutes: 10)), at: '/home/where');
      await app.settle(800);
      expect(find.byKey(const ValueKey('playing')), findsOneWidget);
      app.now = app.now.add(const Duration(minutes: 10, seconds: 30));
      await app.settle(2600);
      expect(app.location, '/home/where', reason: 'the round goes on');
      app.now = app.now.add(const Duration(minutes: 2));
      await app.settle(2600);
      expect(app.location, '/rest', reason: 'but not for ever');
      await app.end();
    });

    testWidgets('the next round\'s grace is its own: the screen left behind cannot end it', (tester) async {
      final app = await TestApp.start(tester, game: const Game(settings: Settings(minutes: 10, cards: false, level: Level.small)), at: '/home/what');
      await app.settle(600);
      await playerFor(app).play();
      expect(find.text(Strings.playAgain), findsOneWidget);
      app.go('/grandma/where');
      await app.settle(1200);
      expect(find.byKey(const ValueKey('playing')), findsOneWidget);
      app.now = app.now.add(const Duration(minutes: 10, seconds: 10));
      await app.settle(2600);
      expect(app.location, '/grandma/where', reason: 'the new round is being played');
      await app.end();
    });

    testWidgets('closed and opened again within ten minutes, the sitting goes on; later it is new', (tester) async {
      final first = await TestApp.start(tester, game: const Game(settings: Settings(minutes: 15)));
      first.now = first.now.add(const Duration(minutes: 12));
      await first.settle(2600);
      hideApp(tester);
      await first.settle();
      final saved = Game.fromJson(first.store.saved);
      expect(saved.sitting!.used.inMinutes, 12);
      final closedAt = first.now;
      showApp(tester);
      await first.end();
      final app = await TestApp.start(tester, game: saved, now: closedAt.add(const Duration(minutes: 5)));
      app.now = app.now.add(const Duration(minutes: 2));
      await app.settle(2600);
      expect(app.location, '/');
      app.now = app.now.add(const Duration(minutes: 2));
      await app.settle(2600);
      expect(app.location, '/rest', reason: 'closing the app gave no new 15 minutes');
      await app.end();
      final t0 = DateTime(2026, 12, 12, 10);
      final late = await TestApp.start(tester, game: Game(settings: const Settings(minutes: 15), sitting: Sitting(const Duration(minutes: 14), t0.subtract(const Duration(minutes: 11)))), now: t0);
      late.now = late.now.add(const Duration(minutes: 10));
      await late.settle(2600);
      expect(late.location, '/', reason: 'ten minutes away was a rest');
      await late.end();
      final moved = await TestApp.start(tester, game: Game(settings: const Settings(minutes: 15), sitting: Sitting(const Duration(minutes: 14), t0.add(const Duration(hours: 2)))), now: t0);
      moved.now = moved.now.add(const Duration(minutes: 1, seconds: 10));
      await moved.settle(2600);
      expect(moved.location, '/rest', reason: 'a clock moved back while closed gives no extra time');
      await moved.end();
    });

    testWidgets('the rest ends the sitting and only the gate ends it early, without opening parent mode', (tester) async {
      final app = await TestApp.start(tester);
      app.change((g) => g.rest(app.now));
      await app.settle(2600);
      expect(app.location, '/rest');
      expect(app.game.sitting, isNull);
      await tester.tap(find.bySemanticsLabel(Strings.parent).last, warnIfMissed: false);
      await app.settle(800);
      expect(find.byType(ParentGatePage), findsOneWidget);
      final q = tester.widgetList<Text>(find.textContaining('加')).first.data!;
      for (final d in '${_answer(q)}'.split('')) {
        await tester.tap(find.byKey(ValueKey('gate-key-$d')));
        await app.settle(100);
      }
      await app.settle(2600);
      expect(app.location, '/');
      app.go('/parent');
      await app.settle();
      expect(app.location, '/', reason: 'no pass left over');
      await app.end();
    });
  });

  group('parent mode and the gate', () {
    testWidgets('parent mode left in the background is closed: the map, and the gate again', (tester) async {
      final app = await TestApp.start(tester);
      ParentPass.grant();
      app.go('/parent');
      await app.settle();
      hideApp(tester);
      await app.settle();
      showApp(tester);
      await app.settle();
      expect(app.location, '/');
      app.go('/parent');
      await app.settle();
      expect(app.location, '/', reason: 'the pass was used up');
      await app.end();
    });

    testWidgets('the gate closes in the background, and its time is not play time', (tester) async {
      final app = await TestApp.start(tester, game: const Game(settings: Settings(minutes: 15)));
      app.now = app.now.add(const Duration(minutes: 10));
      await app.settle(2600);
      await app.tapLabel(Strings.parent, ms: 800);
      expect(find.byKey(const ValueKey('gate-key-1')), findsOneWidget);
      app.now = app.now.add(const Duration(minutes: 20));
      await app.settle(2600);
      expect(app.location, '/');
      hideApp(tester);
      await app.settle();
      showApp(tester);
      await app.settle(1200);
      expect(find.byKey(const ValueKey('gate-key-1')), findsNothing, reason: 'a child finds the map');
      app.now = app.now.add(const Duration(minutes: 4));
      await app.settle(2600);
      expect(app.location, '/');
      app.now = app.now.add(const Duration(minutes: 2));
      await app.settle(2600);
      expect(app.location, '/rest', reason: '10 + 6 minutes played');
      await app.end();
    });

    testWidgets('the gate and parent mode close by themselves after five minutes without a touch', (tester) async {
      final app = await TestApp.start(tester);
      await app.tapLabel(Strings.parent, ms: 800);
      await tester.pump(const Duration(minutes: 4));
      await tester.tap(find.byKey(const ValueKey('gate-key-0')));
      await tester.pump(const Duration(minutes: 4));
      expect(find.byKey(const ValueKey('gate-key-1')), findsOneWidget, reason: 'a touch starts the five minutes again');
      await tester.pump(const Duration(minutes: 1, seconds: 5));
      await app.settle(1200);
      expect(find.byKey(const ValueKey('gate-key-1')), findsNothing);
      ParentPass.grant();
      app.go('/parent');
      await app.settle();
      await tester.pump(const Duration(minutes: 5, seconds: 5));
      await app.settle();
      expect(app.location, '/');
      await app.end();
    });

    testWidgets('the gate\'s wait grows (1, 5, 15 minutes), is kept, and a clock moved back does not lock it for ever', (tester) async {
      var lock = const GateLock();
      final t = DateTime(2026, 12, 12, 10);
      for (var i = 0; i < 3; i++) {
        lock = lock.miss(t);
      }
      expect(lock.left(t), const Duration(minutes: 1));
      for (var i = 0; i < 3; i++) {
        lock = lock.miss(t.add(const Duration(minutes: 2)));
      }
      expect(lock.left(t.add(const Duration(minutes: 2))), const Duration(minutes: 5));
      for (var i = 0; i < 6; i++) {
        lock = lock.miss(t.add(const Duration(minutes: 30)));
      }
      expect(lock.left(t.add(const Duration(minutes: 30))), const Duration(minutes: 15), reason: 'never longer than 15');
      expect(lock.locked(t.add(const Duration(minutes: 20))), isFalse, reason: 'a clock moved back is no wait');
      final app = await TestApp.start(tester);
      await app.tapLabel(Strings.parent, ms: 800);
      for (var i = 0; i < 6 && find.textContaining('請等').evaluate().isEmpty; i++) {
        await tester.tap(find.byKey(const ValueKey('gate-key-0')));
        await app.settle(100);
      }
      final saved = Game.fromJson(app.store.saved);
      expect(saved.gate.locked(app.now), isTrue);
      await app.end();
      final again = await TestApp.start(tester, game: saved);
      await again.tapLabel(Strings.parent, ms: 800);
      expect(find.textContaining('請等'), findsOneWidget, reason: 'still waiting after the app was closed');
      await again.end();
    });

    testWidgets('parent mode says the 國健署 advice and offers 10 to 60 minutes', (tester) async {
      final app = await TestApp.start(tester);
      ParentPass.grant();
      app.go('/parent');
      await app.settle(600);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('hpa')), 200, scrollable: find.byType(Scrollable).first);
      expect(find.textContaining('國健署建議：2 歲以上每天看螢幕不超過 1 小時'), findsOneWidget);
      for (final m in Settings.minuteChoices) {
        expect(find.byKey(ValueKey('minutes-$m')), findsOneWidget);
      }
      expect(find.textContaining('%'), findsNothing, reason: 'never a percentage');
      await app.end();
    });
  });

  group('the back key', () {
    testWidgets('never closes the app: a round goes to the map, the map and the rest stay, parent mode goes to the map', (tester) async {
      final app = await TestApp.start(tester, at: '/home/where');
      await app.settle(800);
      expect(await back(app), isFalse);
      expect(app.location, '/', reason: 'like the home button');
      expect(await back(app), isFalse);
      expect(app.location, '/');
      ParentPass.grant();
      app.go('/parent');
      await app.settle();
      expect(await back(app), isFalse);
      expect(app.location, '/');
      app.change((g) => g.rest(app.now));
      await app.settle(2600);
      expect(await back(app), isFalse);
      expect(app.location, '/rest');
      await app.end();
    });

    testWidgets('on the gate it only closes the gate; in 排「我的家」 it goes back to the settings', (tester) async {
      final app = await TestApp.start(tester);
      await app.tapLabel(Strings.parent, ms: 800);
      expect(await back(app), isFalse);
      await app.settle(1200);
      expect(find.byKey(const ValueKey('gate-key-1')), findsNothing);
      expect(app.location, '/');
      ParentPass.grant();
      app.go('/parent');
      await app.settle(600);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('arrange')), 300, scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.byKey(const ValueKey('arrange')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('arrange')));
      await app.settle(600);
      expect(find.text(Strings.arrangeTitle), findsOneWidget);
      expect(await back(app), isFalse);
      expect(app.location, '/parent');
      expect(find.text(Strings.parentTitle), findsOneWidget);
      await app.end();
    });
  });

  group('the voice', () {
    test('a line asked for while the voice is still setting up is said, and nothing after a stop', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      const channel = MethodChannel('flutter_tts');
      final calls = <String>[];
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method == 'speak' ? 'speak:${call.arguments}' : call.method);
        if (call.method == 'awaitSpeakCompletion') await Future<void>.delayed(const Duration(milliseconds: 80));
        return 1;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final voice = SystemVoice();
      final hello = voice.say('我是松果');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      final next = voice.say('襪子在哪裡？');
      await Future.wait([hello, next]);
      expect([for (final c in calls) if (c.startsWith('speak:')) c], ['speak:襪子在哪裡？'], reason: 'only the newest line');
      expect(calls.where((c) => c == 'setLanguage').length, 1, reason: 'set up once');
      calls.clear();
      final left = voice.say('一共');
      await voice.stop();
      await left;
      expect(calls.where((c) => c.startsWith('speak:')), isEmpty, reason: 'nothing after a stop');
      voice.dispose();
    });

    testWidgets('nothing is said in the background', (tester) async {
      TestWidgetsFlutterBinding.ensureInitialized();
      const channel = MethodChannel('flutter_tts');
      final spoken = <String>[];
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'speak') spoken.add('${call.arguments}');
        return 1;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final voice = SystemVoice();
      hideApp(tester);
      await voice.say('皮球在哪裡？');
      showApp(tester);
      await voice.say('對！');
      expect(spoken, ['對！']);
      voice.dispose();
    });

    testWidgets('leaving a screen stops its own line, but never the next screen\'s first one', (tester) async {
      final app = await TestApp.start(tester);
      app.go('/home/where');
      await app.settle(1200);
      expect(app.voice.said.last, Strings.hideIntro);
      final stops = app.voice.stops;
      await app.tapLabel(Strings.home, ms: 1200);
      expect(app.location, '/');
      expect(app.voice.stops, stops + 1, reason: 'the round\'s line does not go on over the map');
      app.go('/zoo/what');
      await app.settle(1200);
      expect(app.voice.stops, stops + 1, reason: 'the map said nothing: the zoo\'s first line is not cut');
      await app.end();
    });

    testWidgets('the next step waits until a slow line has been said, but not for ever', (tester) async {
      final line = Completer<void>();
      var ran = 0;
      Later(const Duration(milliseconds: 500), () => ran++, after: line.future);
      await tester.pump(const Duration(seconds: 2));
      expect(ran, 0, reason: 'still speaking');
      line.complete();
      await tester.pump();
      expect(ran, 1);
      Later(const Duration(milliseconds: 500), () => ran++, after: Completer<void>().future, atMost: const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 4));
      expect(ran, 2, reason: 'a voice that never says it is done does not hold the game up');
      Later(const Duration(milliseconds: 500), () => ran++).cancel();
      await tester.pump(const Duration(seconds: 1));
      expect(ran, 2);
    });
  });

  group('touch', () {
    testWidgets('a cancelled touch is no tap, a finger that slides off is no tap, a second finger does nothing', (tester) async {
      final app = await TestApp.start(tester, game: const Game(settings: Settings(level: Level.small)), at: '/home/where');
      final p = playerFor(app);
      await p.watch();
      final st = play(tester);
      final h = st.hunt!;
      final right = h.placement!.spot;
      final at = tester.getCenter(find.byKey(ValueKey('spot-${right.slot}')));
      // Cancelled by the system (a call coming in).
      final g = await tester.startGesture(at);
      await tester.pump(const Duration(milliseconds: 50));
      await g.cancel();
      await app.settle(300);
      expect(h.found, isEmpty, reason: 'cancelled is not a tap');
      // Slid off the place before lifting.
      final s = await tester.startGesture(at);
      await tester.pump(const Duration(milliseconds: 30));
      await s.moveBy(const Offset(0, 320));
      await tester.pump(const Duration(milliseconds: 30));
      await s.up();
      await app.settle(300);
      expect(h.found, isEmpty, reason: 'slid off');
      // A second finger while the first is down.
      final first = await tester.startGesture(at);
      await tester.pump(const Duration(milliseconds: 30));
      final second = await tester.startGesture(at, pointer: 9);
      await second.up();
      await tester.pump(const Duration(milliseconds: 50));
      expect(h.found, isEmpty, reason: 'the second finger is not the one down');
      await first.up();
      await app.settle(300);
      expect(h.found.length, 1);
      await app.end();
    });

    testWidgets('a picture dragged onto a place (中 and 大) hides it there; 小小 only taps', (tester) async {
      final app = await TestApp.start(tester, game: const Game(settings: Settings(level: Level.big)), at: '/home/self');
      await app.settle(1400);
      final st = play(tester);
      final t = st.self!.tray.first;
      await dragFinger(app, tester.getCenter(find.byKey(ValueKey('card-${t.id}'))), tester.getCenter(find.byKey(const ValueKey('spot-2'))));
      await app.settle(600);
      expect(st.self!.placed[2]?.id, t.id);
      await app.end();
    });
  });

  group('what a parent turned off, and this app\'s own rules', () {
    testWidgets('cards a parent turned off never come, not after a round and not at the rest', (tester) async {
      final app = await TestApp.start(tester, game: const Game(settings: Settings(cards: false, level: Level.small)), at: '/home/where');
      await playerFor(app).play();
      expect(find.byKey(const ValueKey('life-card')), findsNothing);
      expect(find.text(Strings.playAgain), findsOneWidget);
      expect(app.game.diary, isEmpty);
      app.change((g) => g.rest(app.now));
      await app.settle(2600);
      expect(find.byKey(const ValueKey('rest-card')), findsNothing);
      await app.end();
    });

    testWidgets('silly pictures off: every thing is just there', (tester) async {
      final app = await TestApp.start(tester, game: const Game(settings: Settings(silly: false, level: Level.big)), at: '/castle/where');
      await app.settle(600);
      expect(play(tester).round.placements.every((p) => p.pose == Pose.none), isTrue);
      await app.end();
    });

    testWidgets('左邊、右邊 at 大 with an arrow on the screen; not at 中 even if on', (tester) async {
      final rooms = [homeRoomKinds[0].withFurniture(['lamp', 'shoe_cabinet', 'stool', 'lamp'])];
      final layout = HomeLayout([...rooms, homeRoomKinds[1], homeRoomKinds[2]]);
      for (final level in [Level.mid, Level.big]) {
        final app = await TestApp.start(tester, game: Game(settings: Settings(level: level, leftRight: true), home: layout), at: '/home/where');
        await app.settle(600);
        final st = play(tester);
        final words = [for (final p in st.round.placements) st.round.wordAt(p.spot)];
        if (level == Level.mid) {
          expect(words.any((w) => w == Word.left || w == Word.right), isFalse);
        } else {
          final beside = st.round.placements.where((p) => st.round.placeOf(p.spot).word == Word.beside).toList();
          for (final p in beside) {
            expect(st.round.wordAt(p.spot), anyOf(Word.left, Word.right));
          }
          if (beside.isNotEmpty) {
            await playerFor(app).until({Phase.remember});
            final room = beside.first.spot.room;
            if (st.shownRoom != room) {
              await tester.tap(find.byKey(ValueKey('room-$room')));
              await app.settle(500);
            }
            expect(find.byKey(ValueKey('arrow-${beside.first.spot.slot}')), findsOneWidget);
          }
        }
        await app.end();
      }
    });

    testWidgets('a card shown before midnight goes in the diary on its own day', (tester) async {
      final app = await TestApp.start(tester, game: const Game(settings: Settings(level: Level.small)), at: '/home/what');
      app.now = DateTime(2026, 12, 12, 23, 58);
      app.container.read(sessionStartProvider.notifier).restart();
      await playerFor(app).play();
      expect(find.byKey(const ValueKey('life-card')), findsOneWidget);
      app.now = DateTime(2026, 12, 13, 0, 1);
      await app.settle(2600);
      await app.tapLabel(Strings.ok, ms: 600);
      expect(app.game.diary.single.day, '2026-12-12');
      expect(app.game.log(app.now).seconds, lessThan(30), reason: 'the new day starts empty');
      await app.end();
    });

    testWidgets('a miss opens the right door a crack (小小), never an error sound', (tester) async {
      final app = await TestApp.start(tester, game: const Game(settings: Settings(level: Level.small)), at: '/home/where');
      final p = playerFor(app);
      await p.watch();
      final st = play(tester);
      final right = st.hunt!.placement!.spot;
      final wrong = (right.slot + 1) % 4;
      await tester.tap(find.byKey(ValueKey('spot-$wrong')));
      await app.settle(1400);
      expect(st.looks[right]!.show, Show.peek);
      final f = st.round.placeOf(right);
      if (f.hasDoor) expect(st.looks[right]!.door, DoorState.ajar);
      expect(app.sounds.played, contains('crack'));
      expect(app.sounds.played.where((s) => s.contains('wrong') || s.contains('error') || s.contains('buzz')), isEmpty);
      await app.end();
    });

    testWidgets('each sound switch silences only its own sound', (tester) async {
      final app = await TestApp.start(tester, game: const Game(settings: Settings(level: Level.small)), at: '/home/where');
      await app.settle(800);
      expect(app.sounds.music, Music.home);
      void set(Settings Function(Settings s) f) => app.change((g) => g.withSettings(f(g.settings)));
      Future<(int, int, Music?)> chirp() async {
        final s = app.sounds.played.length, v = app.voice.said.length;
        await tester.tap(find.byKey(const ValueKey('squirrel')));
        await app.settle(300);
        return (app.sounds.played.length - s, app.voice.said.length - v, app.sounds.music);
      }

      set((s) => s.copyWith(sounds: false));
      await app.settle();
      var (sfx, said, music) = await chirp();
      expect((sfx, said, music), (0, 1, Music.home));
      set((s) => s.copyWith(sounds: true, music: false));
      await app.settle();
      (sfx, said, music) = await chirp();
      expect(sfx, greaterThan(0));
      expect(said, 1);
      expect(music, isNull);
      set((s) => s.copyWith(music: true, voice: false));
      await app.settle();
      (sfx, said, music) = await chirp();
      expect(sfx, greaterThan(0));
      expect(said, 0);
      expect(music, Music.home);
      await app.end();
    });

    testWidgets('the lights out play the palace\'s slower tune', (tester) async {
      final app = await TestApp.start(tester, game: const Game(settings: Settings(level: Level.small)), at: '/sea/where');
      await app.settle(600);
      expect(app.sounds.music, Music.sea);
      await playerFor(app).watch();
      expect(app.sounds.music, Music.seaDark);
      await app.end();
    });

    testWidgets('a quick change of music never plays the wrong tune or plays on after a stop', (tester) async {
      final loop = SlowLoop();
      final sounds = SystemSounds(loop: loop);
      final owner = Object();
      sounds.hold(owner, Music.map);
      await tester.pump();
      expect(loop.calls, ['stop', 'play music_map']);
      sounds.hold(owner, Music.home);
      await tester.pump();
      sounds.hold(owner, null);
      await tester.pump();
      loop.loading!.complete();
      await tester.pump();
      expect(loop.playing, isNull, reason: 'stopped after the start that was loading');
      expect(loop.calls, ['stop', 'play music_map', 'stop']);
      sounds.hold(owner, Music.homeDark);
      await tester.pump();
      loop.loading!.complete();
      await tester.pump();
      expect(loop.playing, 'music_home_dark');
      sounds.dispose();
    });
  });

  group('a short phone (360 × 640)', () {
    for (final (level, palace, mode) in [(Level.small, Palace.home, Mode.what), (Level.big, Palace.market, Mode.route), (Level.big, Palace.castle, Mode.self), (Level.small, Palace.home, Mode.missing), (Level.big, Palace.sea, Mode.missing)]) {
      testWidgets('everything fits: ${palace.name} ${mode.name}', (tester) async {
        await tester.runAsync(loadFonts);
        tester.view.padding = const FakeViewPadding(top: 72, bottom: 144);
        final app = await TestApp.start(tester, game: Game(settings: Settings(level: level)), size: const Size(1080, 1920), ratio: 3, at: '/${palace.name}/${mode.name}');
        final p = playerFor(app);
        if (mode != Mode.self) await p.watch();
        if (mode.whole) await p.until({Phase.hunt});
        await app.settle(mode.whole ? 2600 : 1200);
        final screen = Offset.zero & const Size(360, 640);
        final room = tester.getRect(find.byType(RoomView));
        expect(screen.contains(room.topLeft) && screen.contains(room.bottomRight), isTrue);
        expect(room.width / room.height, closeTo(4 / 3, .02), reason: 'shrunk whole, not squashed');
        final cards = find.byType(ThingCard);
        expect(cards, findsWidgets);
        for (final c in cards.evaluate()) {
          final r = tester.getRect(find.byWidget(c.widget));
          expect(r.overlaps(room), isFalse, reason: 'the pictures are under the room');
          expect(r.bottom, lessThanOrEqualTo(640 - 144 / 3 + 1), reason: 'above the phone\'s bar');
          expect(r.width, greaterThanOrEqualTo(44), reason: 'big enough for a finger');
        }
        for (var s = 0; s < 4; s++) {
          final r = tester.getRect(find.byKey(ValueKey('spot-$s')));
          expect(r.width, greaterThanOrEqualTo(48), reason: 'a place is still big enough for a 2½-year-old');
          expect(r.height, greaterThanOrEqualTo(46), reason: 'a place is still big enough for a 2½-year-old');
        }
        await shoot(tester, 'small_phone', '${palace.name}_${mode.name}');
        await app.end();
      });
    }

    testWidgets('the map fits', (tester) async {
      await tester.runAsync(loadFonts);
      tester.view.padding = const FakeViewPadding(top: 72, bottom: 144);
      final app = await TestApp.start(tester, size: const Size(1080, 1920), ratio: 3);
      for (final p in Palace.values) {
        final r = tester.getRect(find.byKey(ValueKey('palace-${p.name}')));
        expect(r.top, greaterThanOrEqualTo(0));
        expect(r.bottom, lessThanOrEqualTo(640));
      }
      await shoot(tester, 'small_phone', 'map');
      await app.end();
    });
  });

  group('the review before 0.1.0', () {
    testWidgets('a quick second tap while a found thing comes out is not an answer to the next question', (tester) async {
      final app = await TestApp.start(tester, game: const Game(settings: Settings(level: Level.small)), at: '/home/where');
      await playerFor(app).watch();
      final st = play(tester);
      final h = st.hunt!;
      final first = h.placement!, second = st.round.placements[st.round.askOrder[1]];
      final other = [for (var s = 0; s < 4; s++) s].firstWhere((s) => s != first.spot.slot && s != second.spot.slot);
      await tester.tap(find.byKey(ValueKey('spot-${first.spot.slot}')));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.tap(find.byKey(ValueKey('spot-$other')));
      await app.settle(300);
      expect(h.peeked, isEmpty, reason: 'the next thing was not even asked about yet');
      expect(st.looks[second.spot]?.show ?? Show.hidden, Show.hidden, reason: 'no door opened a crack');
      await app.settle(2400);
      expect(app.voice.said.last, Say.whereIs(second.thing), reason: 'the next question is asked');
      await app.end();
    });

    testWidgets('這裡有什麼？: the pictures stay until the next question, and a quick tap on them does nothing', (tester) async {
      final app = await TestApp.start(tester, game: const Game(settings: Settings(level: Level.mid)), at: '/home/what');
      await playerFor(app).watch();
      final st = play(tester);
      final h = st.hunt!;
      final asked = h.current!;
      final choices = st.round.choices[asked];
      await tester.tap(find.byKey(ValueKey('card-${st.round.placements[asked].thing.id}')));
      await tester.pump(const Duration(milliseconds: 120));
      for (final t in choices) {
        expect(find.byKey(ValueKey('card-${t.id}')), findsOneWidget, reason: 'the pictures of the question just answered');
      }
      final wrong = choices.firstWhere((t) => t.id != st.round.placements[asked].thing.id);
      await tester.tap(find.byKey(ValueKey('card-${wrong.id}')));
      await app.settle(300);
      expect(h.peeked, isEmpty);
      expect(h.misses, 0);
      await app.end();
    });

    testWidgets('the rest\'s card stays the same over midnight, and goes in the diary on its own day', (tester) async {
      final app = await TestApp.start(tester, now: DateTime(2026, 12, 12, 23, 50));
      app.change((g) => g.rest(app.now));
      await app.settle(2600);
      final card = tester.widget<Text>(find.byKey(const ValueKey('rest-card'))).data;
      app.now = DateTime(2026, 12, 13, 0, 10);
      app.change((g) => g.played(app.now, 0).copyWith(nextCard: 5));
      await app.settle(2600);
      expect(tester.widget<Text>(find.byKey(const ValueKey('rest-card'))).data, card);
      await app.tapLabel(Strings.weDid, ms: 600);
      final e = app.game.diary.single;
      expect(e.day, '2026-12-12');
      expect(cardById(e.card)!.text, card);
      await app.end();
    });

    testWidgets('on a tablet the round fills the screen, and a dragged picture stays under the finger', (tester) async {
      final app = await TestApp.start(tester, game: const Game(settings: Settings(level: Level.big)), size: const Size(1600, 2560), ratio: 2, at: '/home/self');
      await app.settle(1400);
      final room = tester.getRect(find.byType(RoomView));
      expect(room.width, greaterThan(600), reason: 'the round fills the tablet, not a phone-sized corner');
      expect(room.center.dx, closeTo(400, 2), reason: 'in the middle');
      for (final c in find.byType(ThingCard).evaluate()) {
        expect(tester.getRect(find.byWidget(c.widget)).bottom, lessThanOrEqualTo(1280), reason: 'the pictures are on the screen');
      }
      final st = play(tester);
      final key = find.byKey(ValueKey('card-${st.self!.tray.first.id}'));
      final card = find.descendant(of: key, matching: find.byType(AnimatedScale));
      final before = tester.getCenter(card);
      final g = await tester.startGesture(before);
      await tester.pump(const Duration(milliseconds: 30));
      for (var i = 1; i <= 4; i++) {
        await g.moveTo(before + Offset(0, -25.0 * i));
        await tester.pump(const Duration(milliseconds: 20));
      }
      final moved = tester.getCenter(card) - before;
      expect(moved.dy, closeTo(-100, 4), reason: 'with the finger, not ahead of it');
      await g.cancel();
      await app.end();
    });

    testWidgets('back after a night in the background, the map asks what was hidden last time', (tester) async {
      final t0 = DateTime(2026, 12, 12, 19);
      final hidden = Hidden(Palace.home, 'living', 1, 'sofa', 'duck', Days.key(t0));
      final app = await TestApp.start(tester, game: const Game(settings: Settings(level: Level.big)), now: t0);
      await app.settle(800);
      expect(app.location, '/');
      app.change((g) => g.copyWith(hidden: [hidden]));
      hideApp(tester);
      app.now = app.now.add(const Duration(minutes: 5));
      showApp(tester);
      await app.settle(800);
      expect(app.location, '/', reason: 'a few minutes away is the same visit');
      hideApp(tester);
      app.now = app.now.add(const Duration(hours: 13));
      showApp(tester);
      await app.settle(800);
      expect(app.location, '/ask', reason: 'the next morning is the next time');
      await app.end();
    });
  });

  group('0.2', () {
    Future<TestApp> nextDay(WidgetTester tester, Game saved, {DateTime? now, Size size = const Size(1080, 2340), double ratio = 2.75}) async {
      final app = await TestApp.start(tester, game: saved, now: now ?? DateTime(2026, 12, 13, 8), size: size, ratio: ratio);
      await app.settle(800);
      return app;
    }

    testWidgets('明天還記得嗎？: not asked the same day; the first map after midnight asks, 「又見面了！」', (tester) async {
      final app = await TestApp.start(tester, game: const Game(settings: Settings(level: Level.big)), at: '/home/self');
      await playerFor(app).play();
      expect(app.game.hidden.length, app.game.countFor(Mode.self));
      await app.tapLabel(Strings.ok, ms: 600);
      await app.tapLabel(Strings.home, ms: 900);
      expect(app.location, '/', reason: 'not asked the same day');
      final saved = Game.fromJson(app.store.saved);
      await app.end();
      final same = await TestApp.start(tester, game: saved, now: DateTime(2026, 12, 12, 21));
      await same.settle(800);
      expect(same.location, '/', reason: 'opened again the same evening: tomorrow');
      await same.end();
      final next = await nextDay(tester, saved);
      expect(next.location, '/ask');
      expect(find.byKey(const ValueKey('sun')), findsOneWidget);
      expect(find.text(Strings.askTitle), findsOneWidget);
      expect(next.sounds.played, contains('hello_again'));
      await next.settle(2400);
      expect(next.voice.said, contains(Strings.askIntro));
      expect(next.voice.said.last, Say.askHidden(thing(saved.hidden.first.thing), 1));
      await playerFor(next).answerAsk(mistakes: true);
      await next.settle(2600);
      expect(next.location, '/');
      expect(next.game.hidden, isEmpty, reason: 'each is asked once');
      await next.end();
      final changed = await nextDay(tester, saved.withSettings(saved.settings.copyWith(level: Level.mid)));
      expect(changed.location, '/', reason: 'a new level cleared it');
      await changed.end();
      final late = await nextDay(tester, saved, now: DateTime(2026, 12, 16, 8));
      expect(late.location, '/', reason: 'not asked within three days: let go');
      expect(late.game.hidden, isEmpty);
      await late.end();
    });

    testWidgets('明天還記得嗎？: kept in the background overnight, the map asks when the app comes back', (tester) async {
      final saved = const Game(settings: Settings(level: Level.mid)).hide(Palace.home, 'kitchen', [(0, 'fridge', 'cup')], DateTime(2026, 12, 12, 19));
      final app = await TestApp.start(tester, game: saved, now: DateTime(2026, 12, 12, 20));
      expect(app.location, '/');
      hideApp(tester);
      app.now = DateTime(2026, 12, 13, 0, 5);
      await app.settle(600);
      showApp(tester);
      await app.settle(1200);
      expect(app.location, '/ask', reason: 'just after midnight is the next day');
      await playerFor(app).answerAsk();
      await app.settle(2600);
      expect(app.location, '/');
      hideApp(tester);
      await app.settle(300);
      showApp(tester);
      await app.settle(800);
      expect(app.location, '/', reason: 'asked once a day');
      await app.end();
    });

    testWidgets('明天還記得嗎？ at 小小: one thing, then two big pictures; one miss and the right one peeks', (tester) async {
      final app = await TestApp.start(tester, game: const Game(settings: Settings(level: Level.small)), at: '/home/self');
      await playerFor(app).play();
      expect(app.game.hidden.length, 1);
      final saved = Game.fromJson(app.store.saved);
      await app.end();
      final next = await nextDay(tester, saved);
      expect(next.location, '/ask');
      await next.settle(2400);
      final s = tester.state<AskScreenState>(find.byType(AskScreen));
      expect(s.choices.length, 2);
      expect(s.choices, contains(saved.hidden.single.slot));
      expect(find.byKey(ValueKey('pick-${s.choices.first}')), findsOneWidget);
      expect(find.byType(RoomView), findsNothing, reason: 'pictures, not the dark room');
      final wrong = s.choices.firstWhere((p) => p != saved.hidden.single.slot);
      await tester.tap(find.byKey(ValueKey('pick-$wrong')));
      await next.settle(600);
      expect(next.sounds.played, contains('crack'));
      expect(find.byKey(ValueKey('card-thing-${saved.hidden.single.slot}-peek')), findsOneWidget);
      // A quick second tap on the right one answers only once.
      await tester.tap(find.byKey(ValueKey('pick-${saved.hidden.single.slot}')));
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(find.byKey(ValueKey('pick-${saved.hidden.single.slot}')));
      await next.settle(3600);
      expect(next.location, '/');
      expect(next.sounds.played.where((x) => x == 'done').length, 1, reason: 'answered once, then done');
      expect(next.game.peekedWords(next.now), isNotEmpty, reason: 'the peek is kept for the parent');
      await next.end();
    });

    testWidgets('少了什麼？: the lights blink, one thing is gone; a quick double tap answers once; it comes back', (tester) async {
      final app = await TestApp.start(tester, game: const Game(settings: Settings(level: Level.small)), at: '/home/missing');
      final p = playerFor(app);
      await p.watch();
      expect(app.sounds.played, contains('dim'));
      await p.until({Phase.hunt});
      await app.settle(2600);
      final st = play(tester);
      final r = st.round;
      final gone = r.placements[r.gone!];
      expect(app.sounds.played, contains('lights_on'));
      expect(st.looks[gone.spot]?.thing, isNull, reason: 'the thing gone is not there');
      for (final x in r.placements.where((x) => x != gone)) {
        expect(st.looks[x.spot]?.thing, x.thing, reason: 'the others are where they were');
      }
      expect(find.byType(ThingCard), findsNWidgets(2), reason: '小小 picks between two');
      expect(app.voice.said.last, Strings.missingAsk);
      final at = tester.getCenter(find.byKey(ValueKey('card-${gone.thing.id}')));
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tapAt(at);
      await app.settle(400);
      expect(st.whole!.done, isTrue);
      expect(st.looks[gone.spot]?.thing, gone.thing, reason: 'it comes back');
      await p.until({Phase.card, Phase.end}, ms: 20000);
      expect(app.game.rounds, isEmpty, reason: 'not counted for the right number');
      await app.end();
    });

    testWidgets('少了什麼？ at 大: the picture, then 「它剛剛在哪裡？」; a miss shows 剛剛', (tester) async {
      final app = await TestApp.start(tester, game: const Game(settings: Settings(level: Level.big)), at: '/zoo/missing');
      final p = playerFor(app);
      await p.watch();
      await p.until({Phase.hunt});
      await app.settle(2600);
      final st = play(tester);
      final r = st.round;
      final gone = r.placements[r.gone!];
      expect(find.byType(ThingCard), findsNWidgets(3));
      final wrong = [for (final t in r.choices.single) if (t.id != gone.thing.id) t];
      await tester.tap(find.byKey(ValueKey('card-${wrong[0].id}')));
      await app.settle(1800);
      expect(app.voice.said.last, contains(Strings.missingClue), reason: 'a hint first');
      await tester.tap(find.byKey(ValueKey('card-${wrong[0].id}')));
      await app.settle(300);
      expect(st.whole!.misses, 1, reason: 'a picture turned over is not picked again');
      await tester.tap(find.byKey(ValueKey('card-${wrong[1].id}')));
      await app.settle(600);
      expect(find.byKey(const ValueKey('before')), findsOneWidget, reason: '剛剛: the room as it was');
      await app.settle(4000);
      expect(find.byKey(const ValueKey('before')), findsNothing);
      await tester.tap(find.byKey(ValueKey('card-${gone.thing.id}')));
      await app.settle(1200);
      expect(st.whole!.needPlace, isTrue);
      expect(app.voice.said.last, contains(Say.wasWhere(gone.thing)));
      await tester.tap(find.byKey(ValueKey('spot-${gone.spot.slot}')));
      await app.settle(600);
      expect(st.whole!.done, isTrue);
      await p.until({Phase.card, Phase.end}, ms: 20000);
      await app.end();
    });

    testWidgets('誰換位置了？: two things trade places; a quick double tap counts one; both found, they go back', (tester) async {
      final app = await TestApp.start(tester, game: const Game(settings: Settings(level: Level.mid)), at: '/castle/swap');
      final p = playerFor(app);
      await p.watch();
      await p.until({Phase.hunt});
      await app.settle(2600);
      final st = play(tester);
      final r = st.round;
      final (a, b) = r.swapped!;
      final pa = r.placements[a], pb = r.placements[b];
      expect(st.looks[pa.spot]?.thing, pb.thing);
      expect(st.looks[pb.spot]?.thing, pa.thing);
      expect(app.sounds.played, contains('swap'));
      await tester.tap(find.byKey(ValueKey('spot-${pa.spot.slot}')));
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(find.byKey(ValueKey('spot-${pa.spot.slot}')));
      await app.settle(600);
      expect(st.whole!.swapFound, {a});
      expect(st.whole!.done, isFalse);
      expect(st.whole!.misses, 0, reason: 'the second tap on a found one is no miss');
      await tester.tap(find.byKey(ValueKey('spot-${pb.spot.slot}')));
      await app.settle(600);
      expect(st.whole!.done, isTrue);
      expect(st.looks[pa.spot]?.thing, pa.thing, reason: 'back where they were');
      expect(st.looks[pb.spot]?.thing, pb.thing);
      await p.until({Phase.card, Phase.end}, ms: 20000);
      await app.end();
    });

    testWidgets('誰換位置了？ never fails: a wobble, a hint, then 剛剛', (tester) async {
      final app = await TestApp.start(tester, game: const Game(settings: Settings(level: Level.big)), at: '/home/swap');
      final p = playerFor(app);
      await p.play(mistakes: true);
      expect(app.sounds.played, contains('wobble'));
      expect(app.voice.said, contains(Strings.swapClue));
      expect(app.voice.said, contains(Strings.peekBefore));
      expect(app.voice.said, contains(Strings.swapDone), reason: 'the round still ends with everything found…');
      expect(find.byType(PlayScreen), findsOneWidget);
      expect([Phase.card, Phase.end], contains(play(tester).phase), reason: '…and a card or the end');
      await app.end();
    });

    testWidgets('家長看進步: a page in parent mode with the picture, the word most peeked and a tip; the back key goes back', (tester) async {
      final now = DateTime(2026, 12, 20, 10);
      var g = const Game(settings: Settings(level: Level.mid));
      for (final (d, n, peeked) in [(1, 3, <Word>[]), (3, 3, <Word>[]), (8, 4, <Word>[]), (9, 4, [Word.behind]), (12, 4, [Word.behind, Word.under])]) {
        g = g.finished(Palace.home, Mode.where, n, peeked.length, const [], DateTime(2026, 12, d, 10), peeked: peeked);
      }
      final app = await TestApp.start(tester, game: g, now: now);
      ParentPass.grant();
      app.go('/parent');
      await app.settle(600);
      await tester.tap(find.byKey(const ValueKey('grow')));
      await app.settle(600);
      expect(find.byType(GrowPage), findsOneWidget);
      expect(find.text(Strings.growLine(3, null, 12, 11)), findsOneWidget, reason: 'the days with no peek: 3, 3 and 4');
      expect(find.byKey(const ValueKey('grow-paint')), findsOneWidget);
      expect(find.text(Strings.peekWord(Word.behind)), findsOneWidget);
      expect(find.text(Strings.tip(Word.behind)), findsOneWidget);
      expect(find.textContaining('%'), findsNothing, reason: 'no percentages');
      expect(await back(app), isFalse);
      expect(app.location, '/parent');
      expect(find.byType(GrowPage), findsNothing);
      expect(find.text(Strings.parentTitle), findsOneWidget);
      await app.end();
    });

    testWidgets('四季和天氣: the calendar on 過年, a parent keeps snow or turns it off', (tester) async {
      final app = await TestApp.start(tester, now: DateTime(2027, 2, 6, 10), at: '/home/where');
      expect(tester.widget<RoomView>(find.byType(RoomView)).weather, Weather.newYear);
      expect(find.byKey(const ValueKey('newyear')), findsOneWidget);
      app.go('/');
      await app.settle(600);
      app.change((g) => g.withSettings(g.settings.copyWith(seasons: Seasons.snow)));
      app.go('/grandma/where');
      await app.settle(800);
      expect(tester.widget<RoomView>(find.byType(RoomView)).weather, Weather.snow);
      app.go('/');
      await app.settle(600);
      app.change((g) => g.withSettings(g.settings.copyWith(seasons: Seasons.off)));
      app.go('/home/where');
      await app.settle(800);
      expect(tester.widget<RoomView>(find.byType(RoomView)).weather, Weather.sunny);
      expect(find.byKey(const ValueKey('newyear')), findsNothing);
      // In parent mode: the choice, and today's weather.
      ParentPass.grant();
      app.go('/parent');
      await app.settle(600);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('seasons-rain')), 200, scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.byKey(const ValueKey('seasons-rain')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('seasons-rain')));
      await app.settle(300);
      expect(app.game.settings.seasons, Seasons.rain);
      await app.end();
    });

    testWidgets('six ways to play fit on a short phone, and the 360 × 640 ask pictures fit', (tester) async {
      await tester.runAsync(loadFonts);
      tester.view.padding = const FakeViewPadding(top: 72, bottom: 144);
      final app = await TestApp.start(tester, game: const Game(settings: Settings(level: Level.big)), size: const Size(1080, 1920), ratio: 3);
      await tester.tap(find.byKey(const ValueKey('palace-home')));
      await app.settle(600);
      for (final m in Mode.values) {
        final f = find.byKey(ValueKey('mode-${m.name}'));
        expect(f, findsOneWidget);
        await tester.ensureVisible(f);
        await tester.pump();
        final r = tester.getRect(f);
        expect(r.width, greaterThanOrEqualTo(100), reason: m.name);
        expect(r.left, greaterThanOrEqualTo(0));
        expect(r.right, lessThanOrEqualTo(360));
      }
      await shoot(tester, 'small_phone', 'modes');
      await app.end();
      final saved = const Game(settings: Settings(level: Level.small)).hide(Palace.home, 'kitchen', [(0, 'fridge', 'cup')], DateTime(2026, 12, 12, 19));
      final ask = await nextDay(tester, saved, size: const Size(1080, 1920), ratio: 3);
      await ask.settle(2400);
      final s = tester.state<AskScreenState>(find.byType(AskScreen));
      for (final p in s.choices) {
        final r = tester.getRect(find.byKey(ValueKey('pick-$p')));
        expect(r.left >= 0 && r.right <= 360 && r.bottom <= 640 - 144 / 3 + 1, isTrue, reason: '$r');
        expect(r.width, greaterThanOrEqualTo(110));
      }
      await shoot(tester, 'small_phone', 'ask_small');
      await ask.end();
    });
  });
}
