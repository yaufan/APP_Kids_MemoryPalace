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
import '../../core/seasons.dart';
import '../../core/sounds.dart';
import '../../core/speech.dart';
import 'room_view.dart';

enum Phase { hiding, remember, dark, hunt, cheer, card, end }

/// One round in a palace (docs/design.md 「畫面和玩法」): 松果 hides the things one by one, each with
/// a picture and a line; the child presses 「記住了！」; the lights go out and the doors close; then
/// the child finds them again: 在哪裡？ (touch the place), 這裡有什麼？ (a place lights up: choose
/// the picture), 照路線走一圈 (stop by stop, bring each thing back in order), 少了什麼？ and 誰換位置
/// 了？ (the whole room is looked at, the lights blink, something is gone or two things changed
/// places) or 明天還記得嗎？ (the child hides, 松果 asks after midnight). A miss is never wrong: the
/// right door opens a crack, or the 剛剛 picture shows.
class PlayScreen extends ConsumerStatefulWidget {
  const PlayScreen({super.key, required this.palace, required this.mode});

  final Palace palace;
  final Mode mode;

  @override
  ConsumerState<PlayScreen> createState() => PlayScreenState();
}

class PlayScreenState extends ConsumerState<PlayScreen> with HushOnLeave {
  late Round round;
  Hunt? hunt;
  WholeHunt? whole;
  SelfHide? self;

  /// 偷看一下 in 少了什麼？ and 誰換位置了？: the 剛剛 picture is showing.
  bool showBefore = false;
  late final Weather weather = weatherFor(ref.read(gameProvider).settings.seasons, ref.read(clockProvider)());
  var phase = Phase.hiding;

  /// The room on screen (an index into round.rooms).
  late int shownRoom;
  final looks = <Spot, SpotLook>{};
  String _line = '';
  String _mood = 'smile';
  String? _holding;
  int _placed = 0;
  int _party = 0;
  final _flipped = <String>{};
  Thing? _selected;
  final _said = <Word>[];

  /// The thing just found, while it comes out and 松果 says where it was: the next question is not
  /// asked yet, so a quick second tap (or a tap during the door's swing) is not an answer to it.
  int? _revealing;
  Later? _next;
  LifeCard? _card;
  String _cardDay = '';
  final _roomKey = GlobalKey();
  late final RoundBusy _busy = ref.read(roundBusyProvider);

  Palace get palace => widget.palace;
  Mode get mode => widget.mode;
  Settings get settings => ref.read(gameProvider).settings;

  @override
  void initState() {
    super.initState();
    _newRound();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _start();
    });
  }

  @override
  void dispose() {
    _next?.cancel();
    _busy.end(this);
    super.dispose();
  }

  void _newRound() {
    final g = ref.read(gameProvider);
    final rng = ref.read(randomProvider);
    final rooms = g.roomsOf(palace);
    looks.clear();
    _flipped.clear();
    _said.clear();
    _placed = 0;
    hunt = null;
    whole = null;
    showBefore = false;
    self = null;
    _revealing = null;
    _selected = null;
    _holding = null;
    _mood = 'smile';
    if (mode == Mode.self) {
      final r = rng.nextInt(rooms.length);
      final level = g.settings.level;
      final places = {...RoomView.plain(rooms[r]), if (level == Level.big && rooms[r].wall != null) wallPlace};
      final most = g.countFor(mode);
      round = Round(palace: palace, mode: mode, level: level, rooms: rooms, placements: const [], layouts: {r: places}, leftRight: g.settings.sayLeftRight);
      self = SelfHide(palace: palace, rooms: rooms, room: r, most: most, places: places, tray: pickThings(rng, most + 1, palace, exclude: {for (final h in g.hidden) h.thing}));
      shownRoom = r;
      for (final p in places) {
        looks[Spot(r, p)] = const SpotLook(door: DoorState.closed);
      }
    } else {
      round = buildRound(
        rng: rng,
        palace: palace,
        mode: mode,
        level: g.settings.level,
        rooms: rooms,
        n: g.countFor(mode),
        silly: g.settings.silly,
        leftRight: g.settings.sayLeftRight,
        easy: g.easyNow(),
      );
      shownRoom = round.placements.first.spot.room;
    }
    phase = Phase.hiding;
    _busy.start(this);
  }

  // ---- talking

  Future<void> _say(String line, {String mood = 'talk', String? holding, bool keepHolding = false}) {
    if (mounted) {
      setState(() {
        _line = line;
        _mood = mood;
        if (!keepHolding) _holding = holding;
      });
    }
    return speak(ref, line);
  }

  void _sfx(String name) => ref.read(soundsProvider).play(name);

  void _then(Duration min, VoidCallback f, {Future<void>? after}) {
    _next?.cancel();
    _next = Later(min, () {
      if (mounted) f();
    }, after: after);
  }

  SpotLook _look(Spot s) => looks[s] ?? const SpotLook();

  void _setLook(Spot s, SpotLook Function(SpotLook l) f) => looks[s] = f(_look(s));

  HidePlace _f(Spot s) => round.placeOf(s);

  void _show(int room) {
    if (room == shownRoom) return;
    _sfx('whoosh');
    setState(() => shownRoom = room);
  }

  // ---- hiding

  void _start() {
    if (mode == Mode.self) {
      _say(self!.most > 1 ? Strings.selfIntroMany : Strings.selfIntro);
      return;
    }
    if (mode.whole) {
      final said = _say(mode == Mode.swap ? Strings.lookSwapIntro : Strings.lookIntro);
      _then(const Duration(milliseconds: 1200), () => _show1(0), after: said);
      return;
    }
    final said = _say(mode == Mode.route ? Strings.routeIntro : Strings.hideIntro);
    _then(const Duration(milliseconds: 1400), () => _hide(0), after: said);
  }

  void _hide(int i) {
    if (i >= round.placements.length) {
      setState(() => phase = Phase.remember);
      _say(Strings.rememberAsk, mood: 'smile');
      return;
    }
    final p = round.placements[i];
    if (p.spot.room != shownRoom) {
      _show(p.spot.room);
      _then(const Duration(milliseconds: 700), () => _hide(i));
      return;
    }
    final f = _f(p.spot);
    _sfx('rustle');
    if (f.hasDoor) _sfx('open');
    setState(() {
      _placed = i + 1;
      _setLook(p.spot, (l) => l.copyWith(thing: p.thing, pose: p.pose, door: DoorState.open, show: Show.shown, hop: l.hop + 1, word: round.wordAt(p.spot)));
    });
    _sfx('place');
    _sfx(p.thing.sound);
    if (p.pose == Pose.sleep) _sfx('snore');
    if (p.pose == Pose.shiver) _sfx('brr');
    if (p.pose == Pose.bath) _sfx('splash');
    if (p.pose == Pose.dance) _sfx('dance');
    final said = _say(Say.hidden(p.thing, f, round.wordAt(p.spot), p.pose), holding: p.thing.picture);
    _said.add(round.wordAt(p.spot));
    // 小小: a game of peekaboo with each door, so the child sees the thing is still inside.
    if (round.level == Level.small && f.hasDoor) {
      _then(const Duration(milliseconds: 1500), () {
        _sfx('close');
        setState(() => _setLook(p.spot, (l) => l.copyWith(door: DoorState.closed)));
        _then(const Duration(milliseconds: 800), () {
          _sfx('open');
          setState(() => _setLook(p.spot, (l) => l.copyWith(door: DoorState.open, hop: l.hop + 1)));
          _then(const Duration(milliseconds: 800), () => _hide(i + 1));
        });
      }, after: said);
      return;
    }
    _then(const Duration(milliseconds: 1600), () => _hide(i + 1), after: said);
  }

  /// 少了什麼？ and 誰換位置了？: everything comes out one by one, with its name.
  void _show1(int i) {
    if (i >= round.placements.length) {
      setState(() => phase = Phase.remember);
      _say(Strings.rememberAsk, mood: 'smile');
      return;
    }
    final p = round.placements[i];
    _sfx('place');
    _sfx(p.thing.sound);
    setState(() {
      _placed = i + 1;
      _setLook(p.spot, (l) => l.copyWith(thing: p.thing, pose: Pose.none, door: DoorState.open, show: Show.shown, hop: l.hop + 1));
    });
    final said = _say(Say.one(p.thing), holding: p.thing.picture);
    _then(const Duration(milliseconds: 800), () => _show1(i + 1), after: said);
  }

  /// 少了什麼？ and 誰換位置了？ after 「記住了！」: the lights blink off; when they come back on,
  /// one thing is gone, or two have changed places.
  void _blink() {
    _sfx('dim');
    setState(() {
      phase = Phase.dark;
      _holding = null;
      for (final p in round.placements) {
        _setLook(p.spot, (l) => l.copyWith(show: Show.hidden));
      }
    });
    final said = _say(Strings.blink, mood: 'smile');
    _then(const Duration(milliseconds: 1800), () {
      final r = round;
      _sfx('lights_on');
      setState(() {
        phase = Phase.hunt;
        whole = WholeHunt(r);
        for (final p in r.placements) {
          _setLook(p.spot, (l) => l.copyWith(thing: p.thing, show: Show.shown));
        }
        if (r.mode == Mode.missing) {
          _setLook(r.placements[r.gone!].spot, (l) => l.copyWith(clearThing: true, show: Show.hidden));
        } else {
          final (a, b) = r.swapped!;
          final pa = r.placements[a], pb = r.placements[b];
          _setLook(pa.spot, (l) => l.copyWith(thing: pb.thing, hop: l.hop + 1));
          _setLook(pb.spot, (l) => l.copyWith(thing: pa.thing, hop: l.hop + 1));
        }
      });
      if (r.mode == Mode.swap) _sfx('swap');
      _say(r.mode == Mode.missing ? Strings.missingAsk : Strings.swapAsk);
    }, after: said);
  }

  /// 剛剛: the room as it was, for a moment (偷看一下).
  void _peekBefore() {
    _sfx('crack');
    setState(() => showBefore = true);
    final said = _say(Strings.peekBefore, mood: 'oops', keepHolding: true);
    _then(const Duration(milliseconds: 3200), () => setState(() => showBefore = false), after: said);
  }

  /// A place touched while finding the whole room (少了什麼？ at 大, 誰換位置了？).
  void _wholeTap(Spot s) {
    final w = whole!;
    final o = w.tap(s);
    final r = round;
    if (r.mode == Mode.missing) {
      final g = w.gone;
      switch (o) {
        case Outcome.right:
          _wholeDone();
        case Outcome.clue:
          _sfx('wobble');
          setState(() => _setLook(s, (l) => l.copyWith(wiggle: l.wiggle + 1)));
          _say(Strings.hmm, mood: 'oops', keepHolding: true);
        default:
          _sfx('wobble');
          _sfx('crack');
          setState(() {
            _setLook(s, (l) => l.copyWith(wiggle: l.wiggle + 1));
            _setLook(g.spot, (l) => l.copyWith(glow: true));
          });
          _say(Strings.wasHere, mood: 'oops', keepHolding: true);
      }
      return;
    }
    switch (o) {
      case Outcome.right:
        final i = w.swapFound.last;
        final p = r.placements[i];
        final shown = _look(p.spot).thing ?? p.thing;
        _sfx('found');
        _sfx(shown.sound);
        setState(() => _setLook(p.spot, (l) => l.copyWith(glow: true, hop: l.hop + 1)));
        if (w.done) {
          _next?.cancel();
          _wholeDone();
        } else {
          _say('${Say.swapOne(shown)}${Strings.swapMore}', mood: 'happy');
        }
      case Outcome.clue:
        _sfx('wobble');
        _sfx('huh');
        final (a, b) = r.swapped!;
        setState(() {
          _setLook(s, (l) => l.copyWith(wiggle: l.wiggle + 1));
          for (final i in [a, b]) {
            if (!w.swapFound.contains(i)) _setLook(r.placements[i].spot, (l) => l.copyWith(hop: l.hop + 1));
          }
        });
        _say(Strings.swapClue, mood: 'oops');
      case Outcome.peek:
        _sfx('wobble');
        setState(() => _setLook(s, (l) => l.copyWith(wiggle: l.wiggle + 1)));
        _peekBefore();
      default:
        _sfx('wobble');
        setState(() => _setLook(s, (l) => l.copyWith(wiggle: l.wiggle + 1)));
        _say(_look(s).thing != null && !w.swapFound.any((i) => r.placements[i].spot == s) ? Strings.notMoved : Strings.hmm, mood: 'oops');
    }
  }

  /// A picture chosen in 少了什麼？.
  void _wholePick(Thing t) {
    final w = whole!;
    final o = w.pick(t.id);
    final g = w.gone;
    switch (o) {
      case Outcome.right:
        _wholeDone();
      case Outcome.rightStop:
        // 大: and where was it?
        _sfx('found');
        _sfx(t.sound);
        setState(() {
          _flipped.clear();
          for (final p in round.layoutOf(g.spot.room)) {
            _setLook(Spot(g.spot.room, p), (l) => l.copyWith(ring: l.thing == null));
          }
        });
        _say('${Say.missingFound(t)}${Say.wasWhere(t)}', mood: 'happy', holding: t.picture);
      case Outcome.clue:
        _sfx('wobble');
        _sfx('huh');
        setState(() {
          _flipped.add(t.id);
          _setLook(g.spot, (l) => l.copyWith(glow: true));
        });
        _say('${Say.notHere(t)}${Strings.missingClue}', mood: 'oops');
      case Outcome.peek:
        _sfx('wobble');
        setState(() => _flipped.add(t.id));
        _peekBefore();
      default:
        _sfx('wobble');
        setState(() => _flipped.add(t.id));
        _say(Strings.hmm, mood: 'oops');
    }
  }

  /// Everything back where it was: the thing gone comes back, the two swapped go home.
  void _wholeDone() {
    final r = round;
    final w = whole!;
    _next?.cancel();
    _sfx('found');
    late Future<void> said;
    setState(() {
      showBefore = false;
      _clearMarks();
      _flipped.clear();
    });
    if (r.mode == Mode.missing) {
      final g = w.gone;
      final word = r.wordAt(g.spot);
      _sfx(g.thing.sound);
      setState(() => _setLook(g.spot, (l) => l.copyWith(thing: g.thing, show: Show.shown, hop: l.hop + 1, word: word)));
      _said.add(word);
      said = _say('${Say.missingFound(g.thing)}${Say.backTo(g.thing, _f(g.spot), word)}', mood: 'happy', holding: g.thing.picture);
    } else {
      final (a, b) = r.swapped!;
      final pa = r.placements[a], pb = r.placements[b];
      _sfx('swap');
      setState(() {
        _setLook(pa.spot, (l) => l.copyWith(thing: pa.thing, hop: l.hop + 1, glow: false));
        _setLook(pb.spot, (l) => l.copyWith(thing: pb.thing, hop: l.hop + 1, glow: false));
      });
      _said.addAll([r.wordAt(pa.spot), r.wordAt(pb.spot)]);
      said = _say(Say.swapBack(pa.thing, pb.thing), mood: 'happy');
    }
    _then(const Duration(milliseconds: 1600), _finish, after: said);
  }

  /// 「記住了！」: the lights go out, the doors close one by one.
  void remembered() {
    if (phase != Phase.remember) return;
    if (mode.whole) {
      _blink();
      return;
    }
    _sfx('dim');
    setState(() {
      phase = Phase.dark;
      _holding = null;
    });
    final said = _say(Strings.lightsOut, mood: 'smile');
    final doors = [for (final p in round.placements) p.spot];
    void close(int k) {
      if (!mounted) return;
      if (k >= doors.length) {
        _then(const Duration(milliseconds: 500), _beginHunt, after: said);
        return;
      }
      final s = doors[k];
      if (_f(s).hasDoor) _sfx('close');
      setState(() => _setLook(s, (l) => l.copyWith(door: DoorState.closed, show: Show.hidden)));
      _then(const Duration(milliseconds: 380), () => close(k + 1));
    }

    _then(const Duration(milliseconds: 900), () => close(0));
  }

  // ---- finding

  void _beginHunt() {
    setState(() {
      hunt = Hunt(round);
      phase = Phase.hunt;
    });
    _ask();
  }

  void _clearMarks() {
    for (final s in looks.keys.toList()) {
      _setLook(s, (l) => l.copyWith(glow: false, ring: false));
    }
  }

  void _ringRoom(int room) {
    for (final p in round.layoutOf(room)) {
      _setLook(Spot(room, p), (l) => l.copyWith(ring: true));
    }
  }

  void _ask() {
    _revealing = null;
    final h = hunt!;
    final p = h.placement;
    if (p == null) {
      _finish();
      return;
    }
    final again = h.again;
    setState(() {
      _clearMarks();
      _flipped.clear();
    });
    switch (mode) {
      case Mode.where:
        setState(() => _ringRoom(shownRoom));
        _say('${again ? Strings.askAgain : ''}${Say.whereIs(p.thing)}', holding: p.thing.picture);
      case Mode.what:
        _show(p.spot.room);
        setState(() => _setLook(p.spot, (l) => l.copyWith(glow: true)));
        final who = round.level == Level.big && h.current!.isOdd;
        _say('${again ? Strings.askAgain : ''}${Say.whatIs(_f(p.spot), round.wordAt(p.spot), who: who)}');
      case Mode.route:
        _show(p.spot.room);
        if (h.needStop) {
          setState(() => _ringRoom(p.spot.room));
          _say(Strings.nextStop);
        } else {
          setState(() => _setLook(p.spot, (l) => l.copyWith(glow: true)));
          _say(Say.stop(h.current!, _f(p.spot)));
        }
      case Mode.self || Mode.missing || Mode.swap:
        break;
    }
  }

  /// A place touched (on the room).
  void tapSpot(int slot) {
    final s = Spot(shownRoom, slot);
    switch (phase) {
      case Phase.remember:
        // Look again: the thing says where it is.
        final i = round.placementAt(s);
        if (i == null) return;
        final p = round.placements[i];
        _sfx(p.thing.sound);
        setState(() => _setLook(s, (l) => l.copyWith(hop: l.hop + 1)));
        _say(mode.whole ? Say.one(p.thing) : Say.hidden(p.thing, _f(s), round.wordAt(s), p.pose), holding: p.thing.picture);
      case Phase.hunt when mode.whole:
        final w = whole;
        if (w == null || w.done) return;
        if (mode == Mode.swap || w.needPlace) _wholeTap(s);
      case Phase.hunt:
        final h = hunt!;
        if (_revealing != null) return;
        if (mode == Mode.where || (mode == Mode.route && h.needStop)) _outcome(h.tap(s), s);
      case Phase.hiding when mode == Mode.self:
        _selfPut(slot);
      default:
        break;
    }
  }

  /// A picture chosen (這裡有什麼？, the route's tray).
  void pick(Thing t) {
    if (mode == Mode.missing) {
      final w = whole;
      if (phase == Phase.hunt && w != null && !w.done && !w.needPlace && !_flipped.contains(t.id)) _wholePick(t);
      return;
    }
    final h = hunt;
    if (phase != Phase.hunt || h == null || _revealing != null || _flipped.contains(t.id)) return;
    _outcome(h.pick(t.id), null, picked: t);
  }

  void _outcome(Outcome o, Spot? tapped, {Thing? picked}) {
    final h = hunt!;
    switch (o) {
      case Outcome.right:
        final i = h.found.last;
        _reveal(i);
      case Outcome.rightStop:
        final p = h.placement!;
        _sfx('crack');
        setState(() {
          _clearMarks();
          _setLook(p.spot, (l) => l.copyWith(glow: true));
        });
        _say(Say.stop(h.current!, _f(p.spot)));
      case Outcome.wrongStop:
        final p = h.placement!;
        _sfx('wobble');
        setState(() {
          if (tapped != null) _setLook(tapped, (l) => l.copyWith(wiggle: l.wiggle + 1));
          _setLook(p.spot, (l) => l.copyWith(glow: true));
        });
        _say(Strings.stopHere, mood: 'smile');
      case Outcome.clue:
        final p = h.placement!;
        _sfx('wobble');
        _sfx('huh');
        if (tapped != null) setState(() => _setLook(tapped, (l) => l.copyWith(wiggle: l.wiggle + 1)));
        final otherRoom = tapped != null && tapped.room != p.spot.room;
        final f = _f(p.spot);
        _say(Say.clue(p.thing, room: otherRoom ? round.rooms[p.spot.room].zh : null, door: f.hasDoor, word: round.wordAt(p.spot)), mood: 'oops', holding: p.thing.picture);
      case Outcome.peek:
        final p = h.placement!;
        _sfx('wobble');
        if (picked != null) {
          setState(() => _flipped.add(picked.id));
          _say('${Say.notHere(picked)}${Strings.oops}', mood: 'oops', keepHolding: true);
        }
        if (tapped != null) setState(() => _setLook(tapped, (l) => l.copyWith(wiggle: l.wiggle + 1)));
        _then(const Duration(milliseconds: 500), () {
          _show(p.spot.room);
          final f = _f(p.spot);
          _sfx('crack');
          setState(() {
            if (mode == Mode.where) _ringRoom(p.spot.room);
            _setLook(p.spot, (l) => l.copyWith(door: f.hasDoor ? DoorState.ajar : l.door, show: Show.peek, glow: true, ring: false));
          });
          if (picked == null) _say('${Strings.oops}${f.hasDoor ? Strings.peekDoor : Strings.peekLight}', mood: 'oops', keepHolding: true);
        });
      case Outcome.wobble:
        _sfx('wobble');
        if (tapped != null) setState(() => _setLook(tapped, (l) => l.copyWith(wiggle: l.wiggle + 1)));
        if (picked != null) {
          setState(() => _flipped.add(picked.id));
          _say(Say.notHere(picked), mood: 'smile', keepHolding: true);
        } else {
          _say(Strings.hmm, mood: 'oops', keepHolding: true);
        }
    }
  }

  void _reveal(int i) {
    final p = round.placements[i];
    final f = _f(p.spot);
    final w = round.wordAt(p.spot);
    _show(p.spot.room);
    if (f.hasDoor) _sfx('open');
    _sfx('found');
    _sfx(p.thing.sound);
    if (mode == Mode.route) _sfx('basket');
    setState(() {
      _revealing = i;
      _clearMarks();
      _flipped.clear();
      _setLook(p.spot, (l) => l.copyWith(thing: p.thing, door: DoorState.open, show: Show.shown, pose: p.pose, hop: l.hop + 1, word: w));
    });
    _said.add(w);
    final said = _say(Say.found(p.thing, f, w), mood: 'happy', holding: p.thing.picture);
    _then(const Duration(milliseconds: 1500), () {
      // A thing peeked at is asked once more at the end: it hides again until then.
      if (hunt!.queued(i)) setState(() => _setLook(p.spot, (l) => l.copyWith(door: DoorState.closed, show: Show.hidden)));
      _ask();
    }, after: said);
  }

  void _finish() {
    final now = ref.read(clockProvider)();
    if (mode.whole) {
      final w = whole!;
      ref.read(gameProvider.notifier).change((g) => g.finished(palace, mode, round.placements.length, w.peeked ? 1 : 0, _said, now));
      _busy.end(this);
      _sfx('done');
      setState(() {
        phase = Phase.cheer;
        _party++;
      });
      final said = _say(mode == Mode.missing ? Strings.missingDone : Strings.swapDone, mood: 'happy');
      _then(const Duration(milliseconds: 2200), _afterCheer, after: said);
      return;
    }
    final h = hunt!;
    final peekedWords = [for (final i in h.peeked) round.wordAt(round.placements[i].spot)];
    ref.read(gameProvider.notifier).change((g) => g.finished(palace, mode, round.placements.length, h.peeked.length, _said, now, peeked: peekedWords));
    _busy.end(this);
    _sfx('done');
    _sfx('dim');
    setState(() {
      phase = Phase.cheer;
      _party++;
      _clearMarks();
      for (final p in round.placements) {
        _setLook(p.spot, (l) => l.copyWith(thing: p.thing, door: DoorState.open, show: Show.shown, pose: p.pose, word: round.wordAt(p.spot)));
      }
    });
    final line = mode == Mode.route ? Say.inOrder([for (final i in h.found) round.placements[i].thing]) : Strings.allFound;
    final said = _say(line, mood: 'happy');
    _then(const Duration(milliseconds: 2200), _afterCheer, after: said);
  }

  void _afterCheer() {
    if (!settings.cards) {
      setState(() => phase = Phase.end);
      return;
    }
    final g = ref.read(gameProvider);
    final card = g.cardFor(g.settings.level);
    ref.read(gameProvider.notifier).change((g) => g.cardShown());
    _sfx('card');
    setState(() {
      _card = card;
      _cardDay = Days.key(ref.read(clockProvider)());
      phase = Phase.card;
    });
    _say(card.text, mood: 'smile');
  }

  void _cardAnswer(bool keep) {
    final card = _card;
    if (keep && card != null) ref.read(gameProvider.notifier).change((g) => g.keep(card, _cardDay));
    setState(() => phase = Phase.end);
    if (keep) _say(Strings.keepIt, mood: 'happy');
  }

  void _again() {
    _next?.cancel();
    setState(_newRound);
    _start();
  }

  // ---- 自己藏

  void selfPick(Thing t) {
    if (self == null || phase != Phase.hiding || self!.placed.values.contains(t)) return;
    setState(() => _selected = t);
    _sfx(t.sound);
    _say(Say.one(t), mood: 'talk', holding: t.picture);
  }

  void _selfDrop(Thing t, Offset global) {
    final box = _roomKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final slot = RoomView.placeAt(round.rooms[shownRoom], box.globalToLocal(global), box.size.width, layout: self?.places);
    _selected = t;
    if (slot != null) _selfPut(slot);
  }

  void _selfPut(int slot) {
    final sh = self!;
    if (sh.done) return;
    final t = _selected;
    if (t == null) {
      _sfx('huh');
      _say(Strings.selfPickFirst, mood: 'oops');
      return;
    }
    if (!sh.put(t, slot)) {
      _sfx('wobble');
      setState(() => _setLook(Spot(sh.room, slot), (l) => l.copyWith(wiggle: l.wiggle + 1)));
      _say(Strings.selfTaken, mood: 'oops');
      return;
    }
    final s = Spot(sh.room, slot);
    final f = _f(s);
    final w = wordOf(f, leftRight: round.leftRight);
    final pose = settings.silly ? sillyPose(f, ref.read(randomProvider)) : Pose.none;
    if (f.hasDoor) _sfx('open');
    _sfx('place');
    _sfx(t.sound);
    setState(() {
      _selected = null;
      _setLook(s, (l) => l.copyWith(thing: t, pose: pose, door: DoorState.open, show: Show.shown, hop: l.hop + 1, word: w));
    });
    _said.add(w);
    final said = _say(Say.hidden(t, f, w, pose), mood: 'happy', holding: t.picture);
    if (!sh.done) return;
    final now = ref.read(clockProvider)();
    final room = round.rooms[sh.room];
    ref.read(gameProvider.notifier).change((g) => g
        .hide(palace, room.id, [for (final e in sh.placed.entries) (e.key, e.key == wallPlace ? '' : room.furniture[e.key], e.value.id)], now)
        .finished(palace, mode, sh.placed.length, 0, _said, now));
    _busy.end(this);
    _then(const Duration(milliseconds: 1600), () {
      _sfx('done');
      setState(() {
        phase = Phase.cheer;
        _party++;
      });
      final s2 = _say(Strings.selfDone, mood: 'happy');
      _then(const Duration(milliseconds: 1800), _afterCheer, after: s2);
    }, after: said);
  }

  // ---- the screen

  bool get playing => phase == Phase.hiding || phase == Phase.remember || phase == Phase.dark || phase == Phase.hunt;

  double get _dark => phase == Phase.dark || (phase == Phase.hunt && !mode.whole) ? 1 : 0;

  @override
  Widget build(BuildContext context) {
    final rooms = round.rooms;
    final room = rooms[shownRoom];
    final used = mode == Mode.self ? [shownRoom] : round.roomsUsed;
    final dark = _dark > 0;
    return WithMusic(
      music: Music.of(palace, dark: dark),
      child: Scaffold(
        body: ColoredBox(
          color: Inks.paper,
          child: SafeArea(
            child: Stack(children: [
              // Filling the screen, so a tablet scales it up too (not a phone-sized corner).
              Positioned.fill(child: LayoutBuilder(builder: (context, box) {
                // Laid out like a 390 x 760 phone and scaled to fit (a short phone, a tablet).
                final s = math.min(box.maxWidth / 390, box.maxHeight / 760).clamp(.6, 2.2);
                // No wider than a phone (a wider room is taller and pushes the pictures below
                // off a tablet's screen): a tablet shows it centred, scaled up.
                final w = math.min(box.maxWidth / s, 490.0), h = box.maxHeight / s;
                return FittedBox(
                  child: SizedBox(
                    width: w,
                    height: h,
                    child: Column(children: [
                      TopBar(title: Strings.title(palace, room), onHome: () => context.go('/'), onSpeak: _line.isEmpty ? null : () => _say(_line, mood: _mood, keepHolding: true)),
                      if (used.length > 1) _strip(used),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                        child: SizedBox(
                          key: _roomKey,
                          child: Stack(children: [
                            RoomView(
                              room: room,
                              looks: {for (final e in looks.entries) if (e.key.room == shownRoom) e.key.slot: e.value},
                              layout: round.layoutOf(shownRoom),
                              dark: _dark,
                              weather: weather,
                              onTap: tapSpot,
                            ),
                            // 剛剛 pops up over the room like a photo (the pictures below stay put,
                            // so a short phone or a tablet never pushes them off the screen).
                            if (showBefore) Positioned.fill(child: IgnorePointer(child: Center(child: FractionallySizedBox(widthFactor: .74, child: _beforePicture())))),
                          ]),
                        ),
                      ),
                      if (playing) const SizedBox(key: ValueKey('playing')),
                      _row(),
                      Expanded(child: _bottom()),
                    ]),
                  ),
                );
              })),
              Positioned.fill(child: Confetti(trigger: _party)),
              if (phase == Phase.card && _card != null) Positioned.fill(child: _cardPanel(_card!)),
              if (phase == Phase.end) Positioned.fill(child: _endPanel()),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _strip(List<int> used) {
    final canGo = phase == Phase.remember || (phase == Phase.hunt && mode == Mode.where);
    return SizedBox(
      height: 40,
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (final (k, r) in used.indexed) ...[
          if (k > 0) const Padding(padding: EdgeInsets.symmetric(horizontal: 2), child: SizedBox(width: 14, height: 16, child: Art('ui/footprint'))),
          Semantics(
            key: ValueKey('room-$r'),
            container: true,
            button: canGo,
            label: round.rooms[r].zh,
            excludeSemantics: true,
            onTap: canGo ? () => _goRoom(r) : null,
            child: Pressable(
              onTap: canGo ? () => _goRoom(r) : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: softBox(r == shownRoom ? Inks.yellow : Inks.white, radius: 14, shadow: r == shownRoom),
                child: Text(round.rooms[r].zh, textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ],
      ]),
    );
  }

  void _goRoom(int r) {
    _show(r);
    if (phase == Phase.hunt && mode == Mode.where) {
      setState(() {
        _clearMarks();
        _ringRoom(r);
      });
    }
  }

  /// 要記住 (while hiding), 找回來 (finding), 帶回來了 (the route's basket).
  Widget _row() {
    // (少了什麼？ and 誰換位置了？ remember the room itself: a row of the things would tell.)
    if (mode == Mode.self || mode.whole) return const SizedBox(height: 4);
    final n = round.placements.length;
    final h = hunt;
    final finding = h != null;
    final title = !finding ? Strings.remember : (mode == Mode.route ? Strings.basketRow : Strings.foundRow);
    Widget slot(int i) {
      Thing? t;
      if (!finding) {
        if (i < _placed) t = round.placements[i].thing;
      } else if (mode == Mode.route) {
        if (i < h.found.length) t = round.placements[h.found[i]].thing;
      } else {
        if (h.found.contains(round.askOrder[i]) || phase == Phase.cheer || phase == Phase.card || phase == Phase.end) t = round.placements[round.askOrder[i]].thing;
      }
      return Container(
        key: ValueKey('row-$i${t != null ? '-${t.id}' : ''}'),
        width: 46,
        height: 46,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.all(4),
        decoration: softBox(t != null ? Inks.white : Inks.line, radius: 23, shadow: t != null),
        child: t != null ? PopIn(child: Art(t.picture)) : Center(child: Text(finding ? '?' : '', style: const TextStyle(fontSize: 20, color: Inks.inkSoft, fontWeight: FontWeight.w700))),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: softBox(Inks.kraft.withValues(alpha: .35), radius: 26, shadow: false),
        child: Row(children: [
          if (mode == Mode.route && finding) const SizedBox(width: 40, height: 30, child: Art('ui/basket')),
          Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Inks.inkSoft)),
          const SizedBox(width: 6),
          Expanded(child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [for (var i = 0; i < n; i++) slot(i)]))),
        ]),
      ),
    );
  }

  Widget _bottom() {
    final says = Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 4),
      child: Align(alignment: Alignment.centerLeft, child: SquirrelSays(text: _line.isEmpty ? ' ' : _line, mood: _mood, holding: _holding, size: 70, onTap: () => _say(_line.isEmpty ? Strings.chirp : _line, mood: _mood, keepHolding: true))),
    );
    Widget? action;
    final drag = settings.level != Level.small;
    if (phase == Phase.remember) {
      action = PillButton(label: Strings.remembered, color: Inks.green, icon: Icons.check_rounded, onTap: remembered);
    } else if (phase == Phase.hunt && mode == Mode.what && (_revealing != null || hunt?.placement != null)) {
      // While a found thing comes out, its own pictures stay (the next question's come with it).
      final choices = round.choices[_revealing ?? hunt!.current!];
      action = Wrap(spacing: 12, children: [for (final t in choices) ThingCard(thing: t, size: 98, flipped: _flipped.contains(t.id), onPick: () => pick(t))]);
    } else if (phase == Phase.hunt && mode == Mode.route && hunt?.placement != null && !hunt!.needStop) {
      final left = [for (final t in round.tray) if (!hunt!.found.any((i) => round.placements[i].thing.id == t.id)) t];
      action = Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
        for (final t in left) ThingCard(thing: t, size: left.length > 4 ? 70 : 86, flipped: _flipped.contains(t.id), drag: drag, onPick: () => pick(t)),
      ]);
    } else if (mode == Mode.missing && phase == Phase.hunt && whole != null && !whole!.needPlace && !whole!.done) {
      action = Wrap(spacing: 12, children: [
        for (final t in round.choices.first) ThingCard(thing: t, size: round.choices.first.length > 2 ? 98 : 112, flipped: _flipped.contains(t.id), onPick: () => pick(t)),
      ]);
    } else if (mode == Mode.self && phase == Phase.hiding && self != null) {
      final left = self!.left;
      action = Wrap(spacing: 10, alignment: WrapAlignment.center, children: [
        for (final t in left) ThingCard(thing: t, size: 92, lit: identical(_selected, t), drag: drag, onPick: () => selfPick(t), onDrop: (g) => _selfDrop(t, g)),
      ]);
    }
    return Column(children: [
      says,
      if (action != null) Expanded(child: Center(child: SingleChildScrollView(child: action))),
    ]);
  }

  /// 剛剛: a small picture of the room as it was (偷看一下 in 少了什麼？ and 誰換位置了？).
  Widget _beforePicture() {
    final r = round;
    final room = r.rooms[shownRoom];
    return PopIn(
      child: Container(
        key: const ValueKey('before'),
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
        decoration: softBox(Inks.white, radius: 18),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text(Strings.before, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Inks.inkSoft)),
          RoomView(
            room: room,
            layout: r.layoutOf(shownRoom),
            weather: weather,
            looks: {for (final p in r.placements) if (p.spot.room == shownRoom) p.spot.slot: SpotLook(thing: p.thing, door: DoorState.open, show: Show.shown)},
          ),
        ]),
      ),
    );
  }

  Widget _cardPanel(LifeCard card) => Panel(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: softBox(Inks.teal, radius: 16, shadow: false),
              child: const Text(Strings.lifeTitle, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Inks.white)),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(width: 110, height: 110, child: Art(card.picture)),
          const SizedBox(height: 6),
          Text(card.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Inks.red)),
          const SizedBox(height: 6),
          Semantics(
            container: true,
            label: card.text,
            excludeSemantics: true,
            child: Text(card.text, key: const ValueKey('life-card'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 19, height: 1.45, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: PillButton(label: Strings.later, color: Inks.cream, onTap: () => _cardAnswer(false))),
            const SizedBox(width: 12),
            Expanded(flex: 2, child: PillButton(label: Strings.ok, color: Inks.orange, icon: Icons.thumb_up_alt_rounded, onTap: () => _cardAnswer(true))),
          ]),
        ]),
      );

  Widget _endPanel() => Panel(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Bob(child: Squirrel(size: 90, mood: 'happy')),
          const SizedBox(height: 6),
          Text(switch (mode) { Mode.self => Strings.selfDone, Mode.missing => Strings.missingDone, Mode.swap => Strings.swapDone, _ => Strings.allFound }, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.4)),
          const SizedBox(height: 14),
          PillButton(label: Strings.playAgain, color: Inks.orange, icon: Icons.replay_rounded, expand: true, onTap: _again),
          const SizedBox(height: 10),
          PillButton(label: Strings.home, color: Inks.coral, icon: Icons.map_rounded, expand: true, onTap: () => context.go('/')),
        ]),
      );
}
