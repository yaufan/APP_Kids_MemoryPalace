import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/content.dart';
import '../../core/rounds.dart';
import '../../core/seasons.dart';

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

/// One room of a palace, drawn in its style (docs/art.md): the background and its weather, the
/// place on the wall, the furniture in its four slots, the things hiding with them, doors that
/// close, open a crack and open, and the lights that go out ([dark] 0 to 1). [layout]: the places
/// in use (content.dart's numbers; null: the four pieces of furniture). Each place is touched with
/// the first finger only.
class RoomView extends StatelessWidget {
  const RoomView({super.key, required this.room, required this.looks, this.layout, this.dark = 0, this.onTap, this.weather = Weather.sunny});

  final RoomPlan room;

  /// Place -> how it looks (a place not given: empty, door closed).
  final Map<int, SpotLook> looks;
  final Set<int>? layout;
  final double dark;
  final void Function(int place)? onTap;
  final Weather weather;

  static Set<int> plain(RoomPlan room) => {for (var s = 0; s < math.min(4, room.furniture.length); s++) s};

  /// The places a finger can touch: every piece of furniture (one not in use is just a miss), the
  /// second places and the wall in use.
  static List<int> touchable(RoomPlan room, Set<int> layout) => [
        for (var s = 0; s < math.min(4, room.furniture.length); s++) s,
        for (final p in layout.toList()..sort())
          if (p >= wallPlace) p,
      ];

  /// The place under [local] (a point in a room [w] wide), or null.
  static int? placeAt(RoomPlan room, Offset local, double w, {Set<int>? layout}) {
    final k = w / roomW;
    final lay = layout ?? plain(room);
    for (final p in touchable(room, lay).reversed) {
      final h = hitOf(room, p, lay);
      if (h == null) continue;
      final r = Rect.fromLTWH(h.$1 * k, h.$2 * k, h.$3 * k, h.$4 * k).inflate(isSecond(p) || p == wallPlace ? 0 : 4);
      if (r.contains(local)) return p;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        final k = w / roomW;
        final lay = layout ?? plain(room);
        final n = math.min(4, room.furniture.length);
        return SizedBox(
          width: w,
          height: w * roomH / roomW,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: dark),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeInOut,
            builder: (context, d, _) => Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(child: _Dim(d, Art(room.bg, fit: BoxFit.fill))),
              if (shows(room, weather)) Positioned.fill(child: IgnorePointer(child: _Dim(d, _WeatherLayer(key: ValueKey('weather-${weather.name}'), room: room, weather: weather)))),
              if (room.wall != null) Positioned.fill(child: _Wall(wall: room.wall!, look: looks[wallPlace] ?? const SpotLook(), k: k, dark: d)),
              for (var s = 0; s < n; s++) Positioned.fill(child: _Slot(slot: s, f: furniture(room.furniture[s]), look: looks[s] ?? const SpotLook(), second: looks[secondPlace + s], k: k, dark: d)),
              for (final p in {...lay, ...looks.keys}.toList()..sort())
                if (placeIn(room, p) case final pl?) ..._marks(p, pl, looks[p] ?? const SpotLook(), k),
              if (onTap != null)
                for (final p in touchable(room, lay))
                  if (hitOf(room, p, lay) case final h?) _hit(p, h, k),
            ]),
          ),
        );
      });

  Rect _thingRect(HidePlace pl, double k) {
    final (x, y, size) = pl.thing;
    return Rect.fromCenter(center: Offset(x * k, y * k), width: size * k, height: size * k);
  }

  List<Widget> _marks(int s, HidePlace pl, SpotLook look, double k) {
    final r = _thingRect(pl, k);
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

  Widget _hit(int p, (double, double, double, double) h, double k) {
    final name = placeIn(room, p)?.zh ?? '';
    return Positioned(
      left: h.$1 * k,
      top: h.$2 * k,
      width: h.$3 * k,
      height: h.$4 * k,
      child: Semantics(
        key: ValueKey('spot-$p'),
        container: true,
        button: true,
        label: isSecond(p) || (p < wallPlace && (layout ?? const {}).contains(secondPlace + p)) ? '$name${placeIn(room, p)!.word.zh}' : name,
        excludeSemantics: true,
        onTap: () => onTap!(p),
        child: Pressable(onTap: () => onTap!(p), sound: null, child: const SizedBox.expand()),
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

/// A thing in a place: coming out, peeking, hopping when found.
Widget _thingAt(String key, Thing t, SpotLook look, (double, double, double) at, double k, {double rise = 0, bool faint = false}) {
  final (tx, ty, ts) = at;
  return AnimatedPositioned(
    duration: const Duration(milliseconds: 350),
    left: (tx - ts / 2) * k,
    top: (ty - ts / 2 + rise) * k,
    width: ts * k,
    height: ts * k,
    child: Opacity(
      opacity: faint ? .55 : 1,
      child: Hop(trigger: look.hop, height: 12 * k, child: ThingView(key: ValueKey('thing-$key-${t.id}'), thing: t, pose: look.show == Show.peek ? Pose.none : look.pose, size: ts * k)),
    ),
  );
}

/// 牆上的位置: the picture up on the wall and its thing (behind a frame, in a bubble, on a shelf).
class _Wall extends StatelessWidget {
  const _Wall({required this.wall, required this.look, required this.k, required this.dark});

  final WallPlace wall;
  final SpotLook look;
  final double k;
  final double dark;

  @override
  Widget build(BuildContext context) {
    final (x, y, w, h) = wall.box;
    final art = Positioned(left: x * k, top: y * k, width: w * k, height: h * k, child: _Dim(dark, Art(wall.art, fit: BoxFit.fill)));
    final t = look.thing;
    final thingW = t != null && look.show != Show.hidden ? _thingAt('$wallPlace', t, look, wall.thing, k, faint: look.show == Show.peek) : null;
    return Wiggle(
      trigger: look.wiggle,
      amount: .035,
      child: Stack(clipBehavior: Clip.none, children: [
        if (wall.before && thingW != null) thingW,
        art,
        if (!wall.before && thingW != null) thingW,
      ]),
    );
  }
}

/// One slot: the furniture's layers and the things between them (its own place's and its second
/// place's), shaking together on a miss.
class _Slot extends StatelessWidget {
  const _Slot({required this.slot, required this.f, required this.look, this.second, required this.k, required this.dark});

  final int slot;
  final FurnitureData f;
  final SpotLook look;

  /// The second place's look (中 and 大), if in use.
  final SpotLook? second;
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
      thingW = _thingAt('$slot', t, look, (x0 + tx, floorY + ty, ts), k, rise: rise, faint: look.show == Show.peek && f.door == null);
    }
    final sec = f.second, l2 = second;
    Widget? secondW;
    if (sec != null && l2 != null && l2.thing != null && l2.show != Show.hidden) {
      final (tx, ty, ts) = sec.thing;
      secondW = _thingAt('${secondPlace + slot}', l2.thing!, l2, (x0 + tx, floorY + ty, ts), k, faint: l2.show == Show.peek);
    }
    final secondBefore = sec?.word == Word.under;
    return Wiggle(
      trigger: look.wiggle + (l2?.wiggle ?? 0),
      amount: .035,
      child: Stack(clipBehavior: Clip.none, children: [
        if (before && thingW != null) thingW,
        if (secondBefore && secondW != null) secondW,
        layer(''),
        if (!before && thingW != null) thingW,
        if (!secondBefore && secondW != null) secondW,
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

/// 四季和天氣 (0.2): rain or snow falling slowly through the windows (indoors) or over the whole sky
/// (outdoors), never over a place to touch (it is drawn under the furniture and lets every touch
/// through); 過年 hangs lanterns and two red 斗方.
class _WeatherLayer extends StatefulWidget {
  const _WeatherLayer({super.key, required this.room, required this.weather});

  final RoomPlan room;
  final Weather weather;

  @override
  State<_WeatherLayer> createState() => _WeatherLayerState();
}

class _WeatherLayerState extends State<_WeatherLayer> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.weather == Weather.newYear) return Art('${widget.room.style}/newyear', key: const ValueKey('newyear'), fit: BoxFit.fill);
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) => CustomPaint(key: ValueKey(widget.weather.name), painter: _WeatherPainter(widget.room, widget.weather, _c.value)),
    );
  }
}

class _WeatherPainter extends CustomPainter {
  _WeatherPainter(this.room, this.weather, this.t);

  final RoomPlan room;
  final Weather weather;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / roomW;
    final areas = room.sky == Sky.outdoor ? [(10.0, 10.0, 380.0, 180.0)] : room.windows;
    final rain = weather == Weather.rain;
    for (final (x, y, w, h) in areas) {
      final r = Rect.fromLTWH(x * k, y * k, w * k, h * k);
      canvas.save();
      canvas.clipRRect(RRect.fromRectAndRadius(r, Radius.circular(8 * k)));
      canvas.drawRect(r, Paint()..color = rain ? const Color(0x55607090) : const Color(0x50E6EEF8));
      final n = math.max(3, (w * h / 900).round());
      final stroke = Paint()
        ..color = const Color(0xCCEAF4FC)
        ..strokeWidth = 1.6 * k
        ..strokeCap = StrokeCap.round;
      final flake = Paint()..color = const Color(0xF0FFFFFF);
      for (var i = 0; i < n; i++) {
        final fx = x + ((i * 37.0 + 11) % w);
        final speed = rain ? 1.0 : .35;
        final fy = y + ((i * 53.0 + t * h * 6 * speed) % (h + 16)) - 8;
        if (rain) {
          canvas.drawLine(Offset(fx * k, fy * k), Offset((fx - 3) * k, (fy + 9) * k), stroke);
        } else {
          final sway = math.sin((t * 6 + i) * math.pi) * 3;
          canvas.drawCircle(Offset((fx + sway) * k, fy * k), (i % 3 == 0 ? 2.6 : 1.9) * k, flake);
        }
      }
      canvas.restore();
    }
    // Snow on the ground outdoors.
    if (!rain && room.sky == Sky.outdoor) {
      final white = Paint()..color = const Color(0xCCFFFFFF);
      for (final (cx, rx) in [(70.0, 60.0), (190.0, 70.0), (320.0, 64.0)]) {
        canvas.drawOval(Rect.fromCenter(center: Offset(cx * k, 284 * k), width: rx * 2 * k, height: 14 * k), white);
      }
    }
  }

  @override
  bool shouldRepaint(_WeatherPainter old) => old.t != t || old.weather != weather || old.room != room;
}

/// One hiding place on its own, as a picture card shows it (明天還記得嗎？ at 小小): the piece of
/// furniture with its front and closed door, or the thing on the wall.
class PlacePicture extends StatelessWidget {
  const PlacePicture({super.key, required this.room, required this.place, this.size = 120});

  final RoomPlan room;
  final int place;
  final double size;

  @override
  Widget build(BuildContext context) {
    final style = room.style;
    if (place == wallPlace) {
      final w = room.wall!;
      return SizedBox(width: size, height: size, child: Art(w.art));
    }
    final f = furniture(room.furniture[slotOf(place)!]);
    final (ax, ay, aw, ah) = f.art;
    final k = size / math.max(aw, ah);
    final d = f.door;
    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: SizedBox(
          width: aw * k,
          height: ah * k,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(child: Art('$style/f_${f.id}', fit: BoxFit.fill)),
            if (f.layers.front) Positioned.fill(child: Art('$style/f_${f.id}_front', fit: BoxFit.fill)),
            if (d != null) Positioned(left: (d.x - ax) * k, top: (d.y - ay) * k, width: d.w * k, height: d.h * k, child: Art('$style/f_${f.id}_door', fit: BoxFit.fill)),
          ]),
        ),
      ),
    );
  }
}
