import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/content.dart';
import '../../core/game.dart';
import '../../core/providers.dart';
import '../../core/rounds.dart';
import '../../core/sounds.dart';
import '../../core/speech.dart';
import '../play/room_view.dart';

/// The question the next time the app opens (docs/design.md 「自己藏」, Fritz et al. 2007: thinking
/// back after a while): 「上次小鴨藏在哪裡？」, one thing at a time, at most three, in the room it was
/// hidden in with the lights out. A miss gives a hint, then the door opens a crack. Each thing is
/// asked once.
class AskScreen extends ConsumerStatefulWidget {
  const AskScreen({super.key});

  @override
  ConsumerState<AskScreen> createState() => AskScreenState();
}

class AskScreenState extends ConsumerState<AskScreen> with HushOnLeave {
  late final List<Hidden> questions = ref.read(gameProvider).toAsk();
  var at = 0;
  var misses = 0;
  var done = false;
  final _looks = <int, SpotLook>{};
  String _line = '';
  String _mood = 'smile';
  Later? _next;
  late final RoundBusy _busy = ref.read(roundBusyProvider);

  Hidden? get current => at < questions.length ? questions[at] : null;

  @override
  void initState() {
    super.initState();
    _busy.start(this);
    _setUp();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final said = _say(Strings.askIntro);
      _next = Later(const Duration(milliseconds: 1200), _ask, after: said);
    });
  }

  @override
  void dispose() {
    _next?.cancel();
    _busy.end(this);
    super.dispose();
  }

  RoomPlan _room(Hidden h) => ref.read(gameProvider).roomsOf(h.palace).firstWhere((r) => r.id == h.room);

  void _setUp() {
    _looks.clear();
    final h = current;
    if (h == null) return;
    for (var s = 0; s < _room(h).furniture.length; s++) {
      _looks[s] = const SpotLook(ring: true);
    }
  }

  Future<void> _say(String line, {String mood = 'talk'}) {
    if (mounted) {
      setState(() {
        _line = line;
        _mood = mood;
      });
    }
    return speak(ref, line);
  }

  void _ask() {
    final h = current;
    if (!mounted || h == null) return;
    _say(Strings.askHidden(thing(h.thing)));
  }

  Word _word(Hidden h) => wordOf(furniture(h.furniture), leftRight: ref.read(gameProvider).settings.sayLeftRight);

  void tap(int slot) {
    final h = current;
    if (h == null || done) return;
    final f = furniture(h.furniture);
    final t = thing(h.thing);
    final sounds = ref.read(soundsProvider);
    if (slot == h.slot) {
      sounds
        ..play(f.hasDoor ? 'open' : 'found')
        ..play('found')
        ..play(t.sound);
      ref.read(gameProvider.notifier).change((g) => g.asked(h).finished(h.palace, Mode.self, 0, 0, [_word(h)], ref.read(clockProvider)()));
      setState(() {
        done = true;
        for (final k in _looks.keys) {
          _looks[k] = _looks[k]!.copyWith(ring: false, glow: false);
        }
        _looks[slot] = SpotLook(thing: t, door: DoorState.open, show: Show.shown, hop: 1, word: _word(h));
      });
      final said = _say(Say.found(t, f, _word(h)), mood: 'happy');
      _next = Later(const Duration(milliseconds: 1800), _nextOne, after: said);
      return;
    }
    misses++;
    sounds.play('wobble');
    setState(() => _looks[slot] = (_looks[slot] ?? const SpotLook()).copyWith(wiggle: (_looks[slot]?.wiggle ?? 0) + 1));
    if (misses == 1) {
      sounds.play('huh');
      _say(Say.clue(t, door: f.hasDoor, word: _word(h)), mood: 'oops');
    } else if (misses == 2) {
      sounds.play('crack');
      setState(() => _looks[h.slot] = (_looks[h.slot] ?? const SpotLook()).copyWith(thing: t, door: f.hasDoor ? DoorState.ajar : DoorState.closed, show: Show.peek, glow: true));
      _say('${Strings.oops}${f.hasDoor ? Strings.peekDoor : Strings.peekLight}', mood: 'oops');
    } else {
      _say(Strings.hmm, mood: 'oops');
    }
  }

  void _nextOne() {
    if (!mounted) return;
    setState(() {
      at++;
      misses = 0;
      done = false;
      _setUp();
    });
    if (current != null) {
      _ask();
      return;
    }
    _busy.end(this);
    ref.read(soundsProvider).play('done');
    final said = _say(Strings.askDone, mood: 'happy');
    _next = Later(const Duration(milliseconds: 1800), () {
      if (mounted) context.go('/');
    }, after: said);
  }

  @override
  Widget build(BuildContext context) {
    final h = current ?? (questions.isEmpty ? null : questions.last);
    final room = h == null ? null : _room(h);
    return WithMusic(
      music: h == null ? Music.map : Music.of(h.palace, dark: true),
      child: Scaffold(
        body: ColoredBox(
          color: Inks.paper,
          child: SafeArea(
            child: LayoutBuilder(builder: (context, box) {
              final s = math.min(box.maxWidth / 390, box.maxHeight / 760).clamp(.6, 2.2);
              return FittedBox(
                child: SizedBox(
                  width: box.maxWidth / s,
                  height: box.maxHeight / s,
                  child: Column(children: [
                    TopBar(title: h == null || room == null ? Strings.appName : Strings.askTitle(h.palace, room), onHome: () => context.go('/'), onSpeak: () => _say(_line, mood: _mood)),
                    if (room != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                        child: RoomView(room: room, looks: _looks, dark: current == null ? 0 : 1, onTap: tap),
                      ),
                    if (current != null) const SizedBox(key: ValueKey('asking')),
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: Align(alignment: Alignment.centerLeft, child: SquirrelSays(text: _line.isEmpty ? ' ' : _line, mood: _mood, size: 64, holding: current == null ? null : thing(current!.thing).picture, onTap: () => _say(_line, mood: _mood))),
                    ),
                  ]),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
