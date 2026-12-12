import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/content.dart';
import '../../core/rounds.dart';

enum DoorState { closed, ajar, open }

/// Whether a thing in a place is seen: not at all (the lights are out), all of it, or a little
/// (偷看一下: through the crack of the door, or lit from the side).
enum Show { hidden, shown, peek }

/// How one place in the room looks now.
class SpotLook {
  const SpotLook({this.thing, this.pose = Pose.none, this.door = DoorState.closed, this.show = Show.hidden, this.glow = false, this.ring = false, this.wiggle = 0, this.hop = 0, this.word});

  final Thing? thing;
  final Pose pose;
  final DoorState door;
  final Show show;

  /// Lit up (這裡有什麼？'s spotlight, the next stop, the peek).
  final bool glow;

  /// A dashed ring: something may hide here (the lights are out).
  final bool ring;

  /// Changes each time the place wobbles (a miss) or the thing hops (found).
  final int wiggle;
  final int hop;

  /// The word said (left and right get an arrow).
  final Word? word;

  SpotLook copyWith({Thing? thing, bool clearThing = false, Pose? pose, DoorState? door, Show? show, bool? glow, bool? ring, int? wiggle, int? hop, Word? word}) => SpotLook(
        thing: clearThing ? null : (thing ?? this.thing),
        pose: pose ?? this.pose,
        door: door ?? this.door,
        show: show ?? this.show,
        glow: glow ?? this.glow,
        ring: ring ?? this.ring,
        wiggle: wiggle ?? this.wiggle,
        hop: hop ?? this.hop,
        word: word ?? this.word,
      );
}

/// One room of a palace, drawn in its style (docs/art.md): the background, the furniture in its
/// four slots, the things hiding with them, doors that close, open a crack and open, and the
/// lights that go out ([dark] 0 to 1). Each place is touched with the first finger only.
class RoomView extends StatelessWidget {
  const RoomView({super.key, required this.room, required this.looks, this.dark = 0, this.onTap});

  final RoomPlan room;

  /// Slot -> how it looks (a slot not given: an empty place, door closed).
  final Map<int, SpotLook> looks;
  final double dark;
  final void Function(int slot)? onTap;

  /// The place under [local] (a point in a room [w] wide), or null.
  static int? slotAt(RoomPlan room, Offset local, double w) {
    final k = w / roomW;
    for (var s = 0; s < room.furniture.length; s++) {
      final f = furniture(room.furniture[s]);
      final (x, y, hw, hh) = f.hit;
      final r = Rect.fromLTWH((slotX[s] + x) * k, (floorY + y) * k, hw * k, hh * k).inflate(4);
      if (r.contains(local)) return s;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        final k = w / roomW;
        return SizedBox(
          width: w,
          height: w * roomH / roomW,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: dark),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeInOut,
            builder: (context, d, _) => Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(child: _Dim(d, Art(room.bg, fit: BoxFit.fill))),
              for (var s = 0; s < room.furniture.length; s++) Positioned.fill(child: _Slot(slot: s, f: furniture(room.furniture[s]), look: looks[s] ?? const SpotLook(), k: k, dark: d)),
              for (var s = 0; s < room.furniture.length; s++) ..._marks(s, furniture(room.furniture[s]), looks[s] ?? const SpotLook(), k),
              if (onTap != null)
                for (var s = 0; s < room.furniture.length; s++) _hit(s, furniture(room.furniture[s]), k),
            ]),
          ),
        );
      });

  Rect _thingRect(int s, FurnitureData f, double k) {
    final (x, y, size) = f.thing;
    return Rect.fromCenter(center: Offset((slotX[s] + x) * k, (floorY + y) * k), width: size * k, height: size * k);
  }

  List<Widget> _marks(int s, FurnitureData f, SpotLook look, double k) {
    final r = _thingRect(s, f, k);
    return [
      if (look.glow)
        Positioned.fromRect(
          rect: Rect.fromCenter(center: r.center, width: r.width * 2.4, height: r.height * 2.4),
          child: IgnorePointer(child: _GlowSpot(key: ValueKey('glow-$s'))),
        ),
      if (look.ring && look.show == Show.hidden)
        Positioned.fromRect(rect: r.inflate(r.width * .18), child: IgnorePointer(child: DashedRing(key: ValueKey('ring-$s')))),
      if (look.show != Show.hidden && (look.word == Word.left || look.word == Word.right))
        Positioned(
          left: r.center.dx - r.width * .4 + (look.word == Word.left ? -r.width * .1 : r.width * .1),
          top: r.top - r.height * .62,
          width: r.width * .8,
          height: r.width * .64,
          child: IgnorePointer(child: Art(look.word == Word.left ? 'ui/arrow_left' : 'ui/arrow_right', key: ValueKey('arrow-$s'))),
        ),
    ];
  }

  Widget _hit(int s, FurnitureData f, double k) {
    final (x, y, w, h) = f.hit;
    return Positioned(
      left: (slotX[s] + x) * k,
      top: (floorY + y) * k,
      width: w * k,
      height: h * k,
      child: Semantics(
        key: ValueKey('spot-$s'),
        container: true,
        button: true,
        label: f.zh,
        excludeSemantics: true,
        onTap: () => onTap!(s),
        child: Pressable(onTap: () => onTap!(s), sound: null, child: const SizedBox.expand()),
      ),
    );
  }
}

/// Darkens a picture as the lights go out (a soft night blue, not black).
class _Dim extends StatelessWidget {
  const _Dim(this.d, this.child);

  final double d;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (d <= .001) return child;
    return ColorFiltered(colorFilter: ColorFilter.mode(Color.lerp(Colors.white, Inks.nightTint, d)!, BlendMode.modulate), child: child);
  }
}

/// One slot: the furniture's layers and the thing between them, shaking together on a miss.
class _Slot extends StatelessWidget {
  const _Slot({required this.slot, required this.f, required this.look, required this.k, required this.dark});

  final int slot;
  final FurnitureData f;
  final SpotLook look;
  final double k;
  final double dark;

  @override
  Widget build(BuildContext context) {
    final (ax, ay, aw, ah) = f.art;
    final x0 = slotX[slot];
    Widget layer(String suffix) => Positioned(
          left: (x0 + ax) * k,
          top: (floorY + ay) * k,
          width: aw * k,
          height: ah * k,
          child: _Dim(dark, Art('${_style(f)}/f_${f.id}$suffix', fit: BoxFit.fill)),
        );
    final t = look.thing;
    final before = f.word == Word.under || f.word == Word.behind;
    final lid = f.door?.kind == DoorKind.lid;
    Widget? thingW;
    if (t != null && look.show != Show.hidden && !(lid && look.door == DoorState.closed)) {
      final (tx, ty, ts) = f.thing;
      // A thing in a chest rises out of it when the lid opens (and only peeps over the rim).
      final rise = lid ? (look.door == DoorState.ajar ? ts * .34 : 0.0) : 0.0;
      thingW = AnimatedPositioned(
        duration: const Duration(milliseconds: 350),
        left: (x0 + tx - ts / 2) * k,
        top: (floorY + ty - ts / 2 + rise) * k,
        width: ts * k,
        height: ts * k,
        child: Opacity(
          opacity: look.show == Show.peek && f.door == null ? .55 : 1,
          child: Hop(trigger: look.hop, height: 12 * k, child: ThingView(key: ValueKey('thing-$slot-${t.id}'), thing: t, pose: look.show == Show.peek ? Pose.none : look.pose, size: ts * k)),
        ),
      );
    }
    return Wiggle(
      trigger: look.wiggle,
      amount: .035,
      child: Stack(clipBehavior: Clip.none, children: [
        if (before && thingW != null) thingW,
        layer(''),
        if (!before && thingW != null) thingW,
        if (f.layers.front) layer('_front'),
        if (f.door != null) _door(f.door!, x0),
      ]),
    );
  }

  String _style(FurnitureData f) {
    for (final e in palaceRooms.entries) {
      for (final r in e.value) {
        if (r.furniture.contains(f.id)) return e.key.style.name;
      }
    }
    return Style.box.name;
  }

  Widget _door(Door d, double x0) {
    final angle = switch (look.door) { DoorState.closed => 0.0, DoorState.ajar => d.kind == DoorKind.lid ? .55 : .62, DoorState.open => d.kind == DoorKind.lid ? 1.15 : 1.3 };
    return Positioned(
      left: (x0 + d.x) * k,
      top: (floorY + d.y) * k,
      width: d.w * k,
      height: d.h * k,
      child: Stack(clipBehavior: Clip.none, children: [
        // Light through the crack.
        if (look.door == DoorState.ajar)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                key: ValueKey('crack-$slot'),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8 * k),
                  gradient: RadialGradient(colors: [Inks.yellow.withValues(alpha: .85), Inks.yellow.withValues(alpha: 0)]),
                ),
              ),
            ),
          ),
        Positioned.fill(
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: angle),
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutBack,
            builder: (_, a, child) => Transform(
              alignment: d.kind == DoorKind.lid ? Alignment.bottomCenter : Alignment.centerLeft,
              transform: Matrix4.identity()
                ..setEntry(3, 2, .004 / k)
                ..rotateX(d.kind == DoorKind.lid ? a : 0)
                ..rotateY(d.kind == DoorKind.lid ? 0 : -a),
              child: child,
            ),
            child: _Dim(dark, Art('${_style(f)}/f_${f.id}_door', fit: BoxFit.fill)),
          ),
        ),
      ]),
    );
  }
}

class _GlowSpot extends StatefulWidget {
  const _GlowSpot({super.key});

  @override
  State<_GlowSpot> createState() => _GlowSpotState();
}

class _GlowSpotState extends State<_GlowSpot> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, _) => DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [Inks.yellow.withValues(alpha: .5 + .25 * _c.value), Inks.yellow.withValues(alpha: .18), Inks.yellow.withValues(alpha: 0)], stops: const [0, .6, 1]),
          ),
        ),
      );
}

/// A thing to remember, doing its pose (docs/design.md 「好笑的畫面」): asleep with Z z, dancing,
/// shivering in the cold, having a bath, peeking.
class ThingView extends StatefulWidget {
  const ThingView({super.key, required this.thing, this.pose = Pose.none, required this.size});

  final Thing thing;
  final Pose pose;
  final double size;

  @override
  State<ThingView> createState() => _ThingViewState();
}

class _ThingViewState extends State<ThingView> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(ThingView old) {
    super.didUpdateWidget(old);
    if (old.pose != widget.pose) _sync();
  }

  void _sync() {
    if (widget.pose == Pose.none) {
      _c.stop();
      _c.value = 0;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final pic = Art(widget.pose == Pose.sleep ? widget.thing.asleep : widget.thing.picture);
    if (widget.pose == Pose.none) return pic;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) {
        final t = _c.value;
        final wave = math.sin(t * 2 * math.pi);
        Widget body = child!;
        switch (widget.pose) {
          case Pose.dance:
            body = Transform.translate(offset: Offset(0, -math.max(0, wave) * s * .12), child: Transform.rotate(angle: math.sin(t * 4 * math.pi) * .22, child: body));
          case Pose.shiver:
            body = Transform.translate(offset: Offset(math.sin(t * 2 * math.pi * 10) * s * .035, 0), child: body);
          case Pose.bath:
            body = Transform.rotate(angle: wave * .08, child: body);
          case Pose.peek:
            body = Transform.translate(offset: Offset(0, wave * s * .05), child: body);
          case Pose.sleep:
            body = Transform.scale(scale: 1 + wave * .025, child: body);
          case Pose.none:
            break;
        }
        return Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(child: body),
          Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _PosePainter(widget.pose, t)))),
        ]);
      },
      child: pic,
    );
  }
}

/// What goes with a pose: Z z over a sleeper, cold lines by a shiverer, bubbles in a bath.
class _PosePainter extends CustomPainter {
  _PosePainter(this.pose, this.t);

  final Pose pose;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    switch (pose) {
      case Pose.sleep:
        for (var i = 0; i < 3; i++) {
          final p = (t + i / 3) % 1;
          final tp = TextPainter(
            text: TextSpan(text: i == 0 ? 'Z' : 'z', style: TextStyle(fontSize: s * (.22 + .06 * (2 - i)), fontWeight: FontWeight.w700, color: const Color(0xFF7C8DB5).withValues(alpha: 1 - p), fontFamily: InkTheme.font)),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, Offset(s * (.72 + .18 * p), -s * (.05 + .45 * p)));
        }
      case Pose.shiver:
        final paint = Paint()
          ..color = const Color(0xFF7FB6E0)
          ..strokeWidth = math.max(1.2, s * .04)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
        for (final dx in [-.12, 1.06]) {
          final x = s * dx;
          final path = Path()
            ..moveTo(x, s * .25)
            ..quadraticBezierTo(x - s * .05, s * .38, x, s * .5)
            ..moveTo(x + (dx < 0 ? -s * .06 : s * .06), s * .32)
            ..quadraticBezierTo(x + (dx < 0 ? -s * .11 : s * .01), s * .45, x + (dx < 0 ? -s * .06 : s * .06), s * .58);
          canvas.drawPath(path, paint);
        }
      case Pose.bath:
        for (var i = 0; i < 4; i++) {
          final p = (t + i / 4) % 1;
          final c = Offset(s * (.15 + .22 * i), s * (.9 - .7 * p));
          canvas.drawCircle(c, s * (.05 + .02 * (i % 2)), Paint()..color = Colors.white.withValues(alpha: .85 * (1 - p)));
          canvas.drawCircle(c, s * (.05 + .02 * (i % 2)), Paint()
            ..color = const Color(0xFF7FB6E0).withValues(alpha: .6 * (1 - p))
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1);
        }
      default:
        break;
    }
  }

  @override
  bool shouldRepaint(_PosePainter old) => old.t != t || old.pose != pose;
}
