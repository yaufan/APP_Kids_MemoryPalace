import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/content.dart';
import '../core/providers.dart';
import '../core/sounds.dart';
import '../core/voice.dart';
import 'strings.dart';
import 'theme.dart';

/// A drawing from assets/art/ (nothing at all if it is missing).
class Art extends StatelessWidget {
  const Art(this.path, {super.key, this.fit = BoxFit.contain, this.alignment = Alignment.center});

  /// Under assets/art/, without ".svg" (things/banana).
  final String path;
  final BoxFit fit;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) =>
      SvgPicture.asset('assets/art/$path.svg', fit: fit, alignment: alignment, excludeFromSemantics: true, errorBuilder: (_, _, _) => const SizedBox.expand());
}

/// The screen that spoke last (its WidgetRef), so a screen going away
/// hushes only its own line, never the next screen's first one.
Object? _speaker;

/// Says [text] out loud (if the parent left the voice on), slower if the
/// parent asked. Completes when the line has been said (or cut off by the
/// next one).
Future<void> speak(WidgetRef ref, String text) {
  final s = ref.read(gameProvider).settings;
  if (!s.voice) return Future.value();
  _speaker = ref;
  return ref.read(voiceProvider).say(text, slow: s.slow);
}

/// A screen that stops its own voice when the child leaves it, so a line
/// does not go on over the next screen.
mixin HushOnLeave<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  late final Voice _hush;
  late final Object _me;

  @override
  void initState() {
    super.initState();
    _hush = ref.read(voiceProvider);
    _me = ref;
  }

  @override
  void dispose() {
    if (identical(_speaker, _me)) {
      _speaker = null;
      _hush.stop();
    }
    super.dispose();
  }
}

/// Runs [then] after [min], and not before the line [after] has been said
/// (at most [atMost] of waiting for it), so a slow voice is not cut off by
/// the next line; [cancel] stops it.
class Later {
  Later(Duration min, VoidCallback then, {Future<void>? after, Duration atMost = const Duration(seconds: 10)}) : _then = then {
    _timer = Timer(min, () {
      _timeUp = true;
      _fire();
    });
    if (after == null) {
      _heard = true;
    } else {
      after.timeout(atMost).then((_) => _hear(), onError: (_) => _hear());
    }
  }

  final VoidCallback _then;
  late final Timer _timer;
  var _timeUp = false, _heard = false, _over = false;

  void _hear() {
    _heard = true;
    _fire();
  }

  void _fire() {
    if (_over || !_timeUp || !_heard) return;
    _over = true;
    _then();
  }

  void cancel() {
    _over = true;
    _timer.cancel();
  }
}

void sfx(WidgetRef ref, String name) => ref.read(soundsProvider).play(name);

/// The phone's back key (or back gesture) never closes the app, which would
/// lose the round: it does what the screen's own home button does
/// ([onBack]), or nothing at all on the map and at the rest.
class BackKey extends StatelessWidget {
  const BackKey({super.key, this.onBack, required this.child});

  final VoidCallback? onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) onBack?.call();
        },
        child: child,
      );
}

/// Shrinks a little while pressed and fires when the finger lifts on it
/// (raw pointer events: a touch counts at once, no gesture to wait for).
/// Only the first finger counts; a cancelled touch does nothing.
class Pressable extends ConsumerStatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.sound = 'tap'});

  final Widget child;
  final VoidCallback? onTap;
  final String? sound;

  @override
  ConsumerState<Pressable> createState() => _PressableState();
}

class _PressableState extends ConsumerState<Pressable> {
  int? _pointer;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: enabled && _pointer == null ? (e) => setState(() => _pointer = e.pointer) : null,
      onPointerCancel: (e) {
        if (e.pointer == _pointer) setState(() => _pointer = null);
      },
      onPointerUp: (e) {
        if (e.pointer != _pointer) return;
        setState(() => _pointer = null);
        final box = context.findRenderObject() as RenderBox?;
        if (!enabled || box == null || !(Offset.zero & box.size).inflate(12).contains(e.localPosition)) return;
        final s = widget.sound;
        if (s != null) ref.read(soundsProvider).play(s);
        widget.onTap!();
      },
      child: AnimatedScale(scale: _pointer != null ? 0.93 : 1, duration: const Duration(milliseconds: 90), child: widget.child),
    );
  }
}

/// Something the child picks or puts somewhere (a picture in the tray): a tap
/// picks it; a drag (中 and 大) is let go somewhere, and [onDrop] gets where
/// (on the phone's screen). It follows the first finger while dragged; a
/// cancelled touch puts it back and does nothing; a finger that slid off
/// without dragging is not a tap.
class Pickable extends ConsumerStatefulWidget {
  const Pickable({super.key, required this.child, this.onPick, this.onDrop, this.drag = true, this.sound = 'tap'});

  final Widget child;
  final VoidCallback? onPick;

  /// Let go after a drag at this point on the screen; null: a drag let go anywhere is a pick.
  final void Function(Offset global)? onDrop;

  /// Whether it can be dragged at all (小小 only taps).
  final bool drag;
  final String? sound;

  /// A finger that moved further than this is a drag (else a tap that must
  /// lift on the thing).
  static const slop = 14.0;

  @override
  ConsumerState<Pickable> createState() => _PickableState();
}

class _PickableState extends ConsumerState<Pickable> {
  int? _pointer;

  /// Where the finger went down and how far it went, in this card's own units (the screens are
  /// scaled to fit the phone: a card follows the finger, not 1.7 times as fast on a tablet).
  Offset _start = Offset.zero, _drag = Offset.zero;

  void _reset() => setState(() {
        _pointer = null;
        _drag = Offset.zero;
      });

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPick != null;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: enabled && _pointer == null
          ? (e) => setState(() {
                _pointer = e.pointer;
                _start = e.localPosition;
                _drag = Offset.zero;
              })
          : null,
      onPointerMove: (e) {
        if (e.pointer == _pointer && widget.drag) setState(() => _drag = e.localPosition - _start);
      },
      onPointerCancel: (e) {
        if (e.pointer == _pointer) _reset();
      },
      onPointerUp: (e) {
        if (e.pointer != _pointer) return;
        final dragged = _drag.distance > Pickable.slop;
        _reset();
        final box = context.findRenderObject() as RenderBox?;
        final onIt = box != null && (Offset.zero & box.size).inflate(12).contains(e.localPosition);
        if (widget.onPick == null) return;
        if (dragged && widget.onDrop != null) {
          widget.onDrop!(e.position);
          return;
        }
        if (dragged || onIt) {
          final s = widget.sound;
          if (s != null) ref.read(soundsProvider).play(s);
          widget.onPick!();
        }
      },
      child: Transform.translate(
        offset: _drag,
        child: AnimatedScale(scale: _pointer != null ? 1.12 : 1, duration: const Duration(milliseconds: 90), child: widget.child),
      ),
    );
  }
}

/// A soft pastel block (the neutral look: docs/art.md), with a slightly darker edge.
BoxDecoration softBox(Color color, {double radius = 18, double edge = 2, Color? ring, bool shadow = true}) => BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: ring ?? Inks.edge(color).withValues(alpha: .55), width: ring == null ? edge : 4),
      boxShadow: shadow ? [BoxShadow(color: Inks.ink.withValues(alpha: .12), offset: const Offset(1.5, 3), blurRadius: 2)] : null,
    );

/// A round button with an icon.
class RoundButton extends StatelessWidget {
  const RoundButton({super.key, required this.label, required this.icon, this.onTap, this.size = 50, this.color = Inks.cream, this.sound = 'tap'});

  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final Color color;
  final String? sound;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: Pressable(
          onTap: onTap,
          sound: sound,
          child: Container(
            width: size,
            height: size,
            decoration: softBox(color, radius: size / 2),
            child: Icon(icon, size: size * 0.54, color: color.computeLuminance() > .55 ? Inks.ink : Inks.cream),
          ),
        ),
      );
}

/// A wide printed button with a word.
class PillButton extends StatelessWidget {
  const PillButton({super.key, required this.label, this.onTap, this.color = Inks.green, this.icon, this.height = 58, this.sound = 'tap', this.expand = false});

  final String label;
  final VoidCallback? onTap;
  final Color color;
  final IconData? icon;
  final double height;
  final String? sound;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final fg = color.computeLuminance() > .5 ? Inks.ink : Inks.cream;
    return Semantics(
      container: true,
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Pressable(
        onTap: onTap,
        sound: sound,
        child: Container(
          height: height,
          padding: EdgeInsets.symmetric(horizontal: height * 0.4),
          decoration: softBox(color, radius: height / 2),
          child: Row(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
            if (icon != null) ...[Icon(icon, size: height * 0.46, color: fg), const SizedBox(width: 8)],
            Flexible(
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: height * 0.36, fontWeight: FontWeight.w700, color: fg)),
            ),
          ]),
        ),
      ),
    );
  }
}

/// A speech bubble (tap to hear it again).
class Bubble extends StatelessWidget {
  const Bubble({super.key, required this.text, this.onTap, this.size = 18});

  final String text;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        button: onTap != null,
        label: text,
        excludeSemantics: true,
        onTap: onTap,
        child: Pressable(
          onTap: onTap,
          sound: null,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            decoration: softBox(Inks.cream, radius: 20, edge: 2),
            child: Text(text, style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: Inks.ink, height: 1.35)),
          ),
        ),
      );
}

/// Plays [music] while this is on screen.
class WithMusic extends ConsumerStatefulWidget {
  const WithMusic({super.key, required this.music, required this.child});

  final Music music;
  final Widget child;

  @override
  ConsumerState<WithMusic> createState() => _WithMusicState();
}

class _WithMusicState extends ConsumerState<WithMusic> {
  late final Sounds _sounds = ref.read(soundsProvider);

  @override
  void initState() {
    super.initState();
    _sounds.hold(this, widget.music);
  }

  @override
  void didUpdateWidget(WithMusic old) {
    super.didUpdateWidget(old);
    // The same screen changes its tune (the lights go out).
    if (old.music != widget.music) _sounds.hold(this, widget.music);
  }

  @override
  void dispose() {
    _sounds.release(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Shakes its child side to side once each time [trigger] changes (a chick
/// shaking its head, a duck saying 「not me」).
class Wiggle extends StatefulWidget {
  const Wiggle({super.key, required this.trigger, required this.child, this.amount = 0.12});

  final int trigger;
  final Widget child;
  final double amount;

  @override
  State<Wiggle> createState() => _WiggleState();
}

class _WiggleState extends State<Wiggle> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));

  @override
  void didUpdateWidget(Wiggle old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, child) {
          final t = _c.value;
          return Transform.rotate(angle: math.sin(t * math.pi * 4) * (1 - t) * widget.amount, child: child);
        },
        child: widget.child,
      );
}

/// Jumps up once each time [trigger] changes (a thing being counted).
class Hop extends StatefulWidget {
  const Hop({super.key, required this.trigger, required this.child, this.height = 20});

  final int trigger;
  final Widget child;
  final double height;

  @override
  State<Hop> createState() => _HopState();
}

class _HopState extends State<Hop> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 460));

  @override
  void didUpdateWidget(Hop old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, child) {
          final t = _c.value;
          final up = math.sin(t * math.pi) * widget.height;
          return Transform.translate(offset: Offset(0, -up), child: child);
        },
        child: widget.child,
      );
}

/// A gentle bob up and down.
class Bob extends StatefulWidget {
  const Bob({super.key, required this.child, this.phase = 0, this.amount = 3, this.period = 2400});

  final Widget child;
  final double phase;
  final double amount;
  final int period;

  @override
  State<Bob> createState() => _BobState();
}

class _BobState extends State<Bob> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: Duration(milliseconds: widget.period))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, child) => Transform.translate(offset: Offset(0, math.sin((_c.value + widget.phase) * 2 * math.pi) * widget.amount), child: child),
        child: widget.child,
      );
}

/// Pops in from nothing the first time it is built (a thing landing in the box).
class PopIn extends StatelessWidget {
  const PopIn({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: .2, end: 1),
        duration: const Duration(milliseconds: 320),
        curve: Curves.elasticOut,
        builder: (_, s, c) => Transform.scale(scale: s, child: c),
        child: child,
      );
}

/// A soft glowing ring behind something to tap (阿嬤's hint, the new melon).
class Glow extends StatefulWidget {
  const Glow({super.key, required this.on, required this.child, this.color = Inks.yellow, this.round = true});

  final bool on;
  final Widget child;
  final Color color;

  /// A circle (a thing), or a rounded box (a basket, a button).
  final bool round;

  @override
  State<Glow> createState() => _GlowState();
}

class _GlowState extends State<Glow> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.on) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) => DecoratedBox(
        decoration: BoxDecoration(
            shape: widget.round ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: widget.round ? null : BorderRadius.circular(24),
            boxShadow: [BoxShadow(color: widget.color.withValues(alpha: .55 + .35 * _c.value), blurRadius: 10 + 8 * _c.value, spreadRadius: 4 + 4 * _c.value)]),
        child: child,
      ),
      child: widget.child,
    );
  }
}

/// Little bits of paper flying up when a round is done.
class Confetti extends StatefulWidget {
  const Confetti({super.key, required this.trigger});

  final int trigger;

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didUpdateWidget(Confetti old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => _c.isAnimating ? CustomPaint(painter: _ConfettiPainter(_c.value, widget.trigger), size: Size.infinite) : const SizedBox.expand(),
        ),
      );
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t, this.seed);

  final double t;
  final int seed;

  static const colors = [Inks.red, Inks.yellow, Inks.blue, Inks.green, Inks.pink, Inks.orange, Inks.lilac];

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(seed);
    for (var i = 0; i < 32; i++) {
      final x0 = size.width * (.2 + .6 * r.nextDouble());
      final vx = (r.nextDouble() - .5) * size.width * .9;
      final vy = -size.height * (.6 + .5 * r.nextDouble());
      final x = x0 + vx * t;
      final y = size.height * .62 + vy * t + size.height * 1.3 * t * t;
      final p = Paint()..color = colors[i % colors.length].withValues(alpha: (1 - t).clamp(0, 1));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * 8 + i);
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-5, -3, 10, 6), const Radius.circular(1)), p);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

/// A card over a dimmed screen (the end of a round, the 回真實生活 card, the ways to play).
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        color: Inks.ink.withValues(alpha: .35),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            child: Container(padding: const EdgeInsets.fromLTRB(20, 16, 20, 20), decoration: softBox(Inks.cream, radius: 26), child: child),
          ),
        ),
      );
}

/// A name on a soft label (a palace on the map, the top bar).
class Label extends StatelessWidget {
  const Label({super.key, required this.text, this.size = 18, this.color = Inks.white});

  final String text;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: size * .7, vertical: size * .22),
        decoration: softBox(color, radius: size, shadow: true),
        child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: Inks.ink)),
      );
}

/// The bar at the top of a palace: home, its name, hear it again.
class TopBar extends StatelessWidget {
  const TopBar({super.key, required this.title, this.onHome, this.onSpeak});

  final String title;
  final VoidCallback? onHome;
  final VoidCallback? onSpeak;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 2),
        child: Row(children: [
          onHome == null ? const SizedBox(width: 46) : RoundButton(label: Strings.home, icon: Icons.home_rounded, onTap: onHome, size: 46, color: Inks.coral),
          Expanded(child: Center(child: Label(text: title, size: 19))),
          onSpeak == null ? const SizedBox(width: 46) : RoundButton(label: Strings.again, icon: Icons.volume_up_rounded, onTap: onSpeak, size: 44, color: Inks.orange, sound: null),
        ]),
      );
}

/// 松果, the red-bellied squirrel.
class Squirrel extends StatelessWidget {
  const Squirrel({super.key, this.size = 80, this.mood = 'smile'});

  final double size;

  /// smile, talk, happy, sleep, oops.
  final String mood;

  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size * 1.3, child: Art('squirrel/$mood'));
}

/// 松果 with what it just said beside it (tap to hear it again), and the thing it holds up.
class SquirrelSays extends StatelessWidget {
  const SquirrelSays({super.key, required this.text, this.onTap, this.size = 64, this.mood = 'smile', this.holding});

  final String text;
  final VoidCallback? onTap;
  final double size;
  final String mood;

  /// A picture shown in the bubble (the thing asked about).
  final String? holding;

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Semantics(
          key: const ValueKey('squirrel'),
          container: true,
          button: onTap != null,
          label: '松果',
          excludeSemantics: true,
          onTap: onTap,
          child: Pressable(onTap: onTap, sound: 'chirp', child: Bob(child: Squirrel(size: size, mood: mood))),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Semantics(
              container: true,
              label: text,
              excludeSemantics: true,
              child: Container(
                key: const ValueKey('bubble'),
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                decoration: softBox(Inks.white, radius: 20),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (holding != null) ...[SizedBox(width: 40, height: 40, child: PopIn(key: ValueKey(holding), child: Art(holding!))), const SizedBox(width: 8)],
                  Flexible(child: Text(text, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Inks.ink, height: 1.35))),
                ]),
              ),
            ),
          ),
        ),
      ]);
}

/// A picture card to tap (or drag): a thing to choose or bring back.
class ThingCard extends StatelessWidget {
  const ThingCard({super.key, required this.thing, this.size = 84, this.onPick, this.onDrop, this.drag = false, this.lit = false, this.flipped = false, this.label = true});

  final Thing thing;
  final double size;
  final VoidCallback? onPick;
  final void Function(Offset global)? onDrop;
  final bool drag;

  /// Chosen (自己藏: picked up, waiting for a place).
  final bool lit;

  /// Turned over: 「不在這裡」.
  final bool flipped;
  final bool label;

  @override
  Widget build(BuildContext context) => Semantics(
        key: ValueKey('card-${thing.id}'),
        container: true,
        button: onPick != null,
        label: thing.zh,
        excludeSemantics: true,
        onTap: onPick,
        child: Pickable(
          onPick: onPick,
          onDrop: onDrop,
          drag: drag,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 250),
            opacity: flipped ? .45 : 1,
            child: Container(
              width: size,
              height: size * (label ? 1.16 : 1),
              padding: EdgeInsets.all(size * .08),
              decoration: softBox(flipped ? Inks.line : Inks.white, radius: size * .2, ring: lit ? Inks.yellow : null),
              child: Column(children: [
                Expanded(child: Art(thing.picture)),
                if (label) Text(thing.zh, maxLines: 1, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: size * .17, fontWeight: FontWeight.w700, color: Inks.inkSoft)),
              ]),
            ),
          ),
        ),
      );
}

/// A dashed ring where something may hide (the lights are out).
class DashedRing extends StatelessWidget {
  const DashedRing({super.key, this.color = Colors.white});

  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _RingPainter(color), size: Size.infinite);
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.min(size.width, size.height) / 2 - 2;
    final c = size.center(Offset.zero);
    canvas.drawCircle(c, r, Paint()..color = color.withValues(alpha: .1));
    final p = Paint()
      ..color = color.withValues(alpha: .85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.6, r * .09)
      ..strokeCap = StrokeCap.round;
    const n = 14;
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n;
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), a, math.pi / n * .9, false, p);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.color != color;
}
