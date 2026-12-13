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

/// 明天還記得嗎？ (docs/design.md, Fritz et al. 2007: thinking back after a night's sleep): the
/// first time the map shows on a new day, 「又見面了！」 and 「昨天藏的蘋果在哪裡呢？」, one thing at
/// a time, at most three. 小小 picks between two big pictures of places (one miss: the right one
/// peeks); 中 and 大 touch the place in the room with the lights out (a miss gives a hint, then the
/// door opens a crack). Each thing is asked once and every question ends with the thing found.
class AskScreen extends ConsumerStatefulWidget {
  const AskScreen({super.key});

  @override
  ConsumerState<AskScreen> createState() => AskScreenState();
}

class AskScreenState extends ConsumerState<AskScreen> with HushOnLeave {
  late final DateTime _now = ref.read(clockProvider)();
  late final List<Hidden> questions = ref.read(gameProvider).toAsk(_now);
  late final bool _cards = ref.read(gameProvider).settings.level == Level.small;
  var at = 0;
  var misses = 0;
  var done = false;
  final _looks = <int, SpotLook>{};

  /// 小小: the two places to pick from (the right one and one more), in order on screen.
  var choices = <int>[];
  final _wiggle = <int, int>{};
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
      ref.read(soundsProvider).play('hello_again');
      final said = _say(Strings.askIntro, mood: 'happy');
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

  /// The places of the room the question is in: its four pieces of furniture, and the wall when
  /// the thing was hidden there.
  Set<int> _layout(Hidden h) => {...RoomView.plain(_room(h)), if (h.slot == wallPlace) wallPlace};

  void _setUp() {
    _looks.clear();
    _wiggle.clear();
    final h = current;
    if (h == null) return;
    for (final p in _layout(h)) {
      _looks[p] = const SpotLook(ring: true);
    }
    if (_cards) {
      // The other picture: another place of the same room, never the same furniture.
      final room = _room(h);
      final others = [
        for (final p in RoomView.plain(room))
          if (p != h.slot && (h.slot == wallPlace || room.furniture[p] != room.furniture[h.slot])) p,
      ];
      final other = others[(h.thing.hashCode & 0x7fffffff) % others.length];
      choices = (h.thing.length + at).isEven ? [h.slot, other] : [other, h.slot];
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

  int _days(Hidden h) {
    final d = Days.parse(h.day);
    return d == null ? 1 : Days.number(_now) - Days.number(d);
  }

  void _ask() {
    final h = current;
    if (!mounted || h == null) return;
    _say(Say.askHidden(thing(h.thing), _days(h)));
  }

  HidePlace _place(Hidden h) => placeIn(_room(h), h.slot)!;

  Word _word(Hidden h) => wordOf(_place(h), leftRight: ref.read(gameProvider).settings.sayLeftRight);

  /// A place touched (中, 大) or a picture picked (小小).
  void tap(int slot) {
    final h = current;
    if (h == null || done) return;
    final f = _place(h);
    final t = thing(h.thing);
    final sounds = ref.read(soundsProvider);
    if (slot == h.slot) {
      sounds
        ..play(f.hasDoor ? 'open' : 'found')
        ..play('found')
        ..play(t.sound);
      final peeked = misses >= (_cards ? 1 : 2);
      ref.read(gameProvider.notifier).change((g) => g.asked(h).finished(h.palace, Mode.self, 0, 0, [_word(h)], ref.read(clockProvider)(), peeked: [if (peeked) _word(h)]));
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
    setState(() {
      _wiggle[slot] = (_wiggle[slot] ?? 0) + 1;
      _looks[slot] = (_looks[slot] ?? const SpotLook()).copyWith(wiggle: (_looks[slot]?.wiggle ?? 0) + 1);
    });
    if (misses == 1 && !_cards) {
      sounds.play('huh');
      _say(Say.clue(t, door: f.hasDoor, word: _word(h)), mood: 'oops');
    } else if (misses == (_cards ? 1 : 2)) {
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
      music: h == null ? Music.map : Music.of(h.palace, dark: !_cards),
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFE9C2), Inks.paper], stops: [0, .45])),
          child: SafeArea(
            child: LayoutBuilder(builder: (context, box) {
              final s = math.min(box.maxWidth / 390, box.maxHeight / 760).clamp(.6, 2.2);
              return FittedBox(
                child: SizedBox(
                  width: box.maxWidth / s,
                  height: box.maxHeight / s,
                  child: Column(children: [
                    TopBar(title: Strings.askTitle, onHome: () => context.go('/'), onSpeak: () => _say(_line, mood: _mood)),
                    if (room != null) Text(Strings.askRoom(h!.palace, room), style: const TextStyle(fontSize: 16, color: Inks.inkSoft, fontWeight: FontWeight.w700)),
                    SizedBox(
                      height: 150,
                      child: Stack(children: [
                        const Positioned(right: 18, top: 0, width: 96, height: 96, child: Art('ui/sun', key: ValueKey('sun'))),
                        Positioned(
                          left: 10,
                          right: 10,
                          bottom: 4,
                          child: Align(alignment: Alignment.centerLeft, child: SquirrelSays(text: _line.isEmpty ? ' ' : _line, mood: _mood, size: 76, holding: current == null ? null : thing(current!.thing).picture, onTap: () => _say(_line, mood: _mood))),
                        ),
                      ]),
                    ),
                    if (current != null) const SizedBox(key: ValueKey('asking')),
                    if (room != null && _cards) Expanded(child: Center(child: _pictures(room))),
                    if (room != null && !_cards)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                        child: RoomView(room: room, looks: _looks, layout: _layout(h!), dark: current == null ? 0 : 1, onTap: tap),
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

  /// 小小: two big pictures of places to pick from.
  Widget _pictures(RoomPlan room) {
    final h = current ?? questions.last;
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      for (final p in choices)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: _picture(room, h, p),
        ),
    ]);
  }

  Widget _picture(RoomPlan room, Hidden h, int p) {
    final look = _looks[p] ?? const SpotLook();
    final place = placeIn(room, p)!;
    final word = wordOf(place, leftRight: ref.read(gameProvider).settings.sayLeftRight);
    final t = look.thing;
    return Semantics(
      key: ValueKey('pick-$p'),
      container: true,
      button: true,
      label: Say.place(place, word),
      excludeSemantics: true,
      onTap: () => tap(p),
      child: Pressable(
        onTap: () => tap(p),
        sound: null,
        child: Wiggle(
          trigger: _wiggle[p] ?? 0,
          child: Container(
            width: 168,
            height: 214,
            padding: const EdgeInsets.all(10),
            decoration: softBox(look.glow ? const Color(0xFFFFF4CC) : Inks.white, radius: 26),
            child: Column(children: [
              Expanded(
                child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                  PlacePicture(room: room, place: p, size: 136),
                  if (t != null && look.show != Show.hidden)
                    Positioned(
                      top: 0,
                      right: 0,
                      child: PopIn(key: ValueKey('card-thing-$p-${look.show.name}'), child: Opacity(opacity: look.show == Show.peek ? .55 : 1, child: SizedBox(width: 64, height: 64, child: Art(t.picture)))),
                    ),
                ]),
              ),
              Text(Say.place(place, word), textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      ),
    );
  }
}
