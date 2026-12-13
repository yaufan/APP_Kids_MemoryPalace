import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app.dart';
import '../../app/map_layout.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/content.dart';
import '../../core/providers.dart';
import '../../core/sounds.dart';
import '../parent/parent_gate.dart';

/// The map (docs/design.md 「地圖（首頁）」): the six palaces along a little road, 松果 asking where
/// to hide things today, the parent's lock. A palace in the full version shows a closed door: 松果
/// only says 「這裡還沒開門喔」 (never a shop). A palace played has a nut at its door. Touching a
/// palace shows its ways to play. The first time the map shows on a new day, 松果 asks about what
/// the child hid on an earlier day (docs/design.md 「明天還記得嗎？」).
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> with HushOnLeave {
  String _line = Strings.where;
  String _mood = 'smile';
  Palace? _picking;
  final _shake = <Palace, int>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final once = ref.read(onceProvider);
      // The first map of a new day asks about what was hidden on an earlier day.
      if (askNow(ref, ref.read(clockProvider)())) {
        once.add('hello');
        context.go('/ask');
        return;
      }
      if (once.add('hello')) _say(Strings.hello);
    });
  }

  Future<void> _say(String line, {String mood = 'talk'}) {
    setState(() {
      _line = line;
      _mood = mood;
    });
    return speak(ref, line);
  }

  void _open(Palace p) {
    final s = ref.read(gameProvider).settings;
    if (!s.open(p)) {
      setState(() => _shake[p] = (_shake[p] ?? 0) + 1);
      sfx(ref, 'wobble');
      _say(Strings.lockedPalace, mood: 'oops');
      return;
    }
    sfx(ref, 'open');
    setState(() => _picking = p);
    _say(Strings.pickMode(p));
  }

  Future<void> _parent() async {
    if (!await showParentGate(context) || !mounted) return;
    context.go('/parent');
  }

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(gameProvider);
    final s = g.settings;
    return WithMusic(
      music: Music.map,
      child: Scaffold(
        body: ColoredBox(
          color: const Color(0xFFE3F2DA),
          child: SafeArea(
            child: LayoutBuilder(builder: (context, box) {
              final b = math.min(1.3, math.max(.82, box.maxWidth / 390));
              final bar = 118.0 * b;
              final w = math.min(box.maxWidth, (box.maxHeight - bar) * mapAspect);
              final h = w / mapAspect;
              final k = w / 390;
              return Stack(children: [
                Column(children: [
                  Expanded(
                    child: Center(
                      child: SizedBox(
                        width: w,
                        height: h,
                        child: Stack(clipBehavior: Clip.none, children: [
                          const Positioned.fill(child: Art('ui/map', fit: BoxFit.fill)),
                          Positioned(top: 10 * k, left: 0, right: 0, child: Center(child: Text(Strings.appName, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 30 * k, fontWeight: FontWeight.w700, color: Inks.ink)))),
                          for (final p in Palace.values)
                            if (s.palaces.contains(p)) _palace(p, s.open(p), g.visited.contains(p), w, h, k),
                        ]),
                      ),
                    ),
                  ),
                  SizedBox(
                    height: bar,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                      child: Align(alignment: Alignment.bottomLeft, child: SquirrelSays(text: _line, mood: _mood, size: 66 * b, onTap: _chirp)),
                    ),
                  ),
                ]),
                Positioned(left: 10, top: 8, child: RoundButton(label: Strings.parent, icon: Icons.lock_outline_rounded, size: 42, onTap: _parent, color: Inks.cream)),
                if (_picking != null) Positioned.fill(child: _modes(_picking!)),
              ]);
            }),
          ),
        ),
      ),
    );
  }

  void _chirp() {
    sfx(ref, 'chirp');
    _say(_line == Strings.chirp ? Strings.where : _line, mood: 'talk');
  }

  Widget _palace(Palace p, bool open, bool visited, double w, double h, double k) {
    final (x, y) = mapSpots[p.name]!;
    void go() => _open(p);
    return Positioned(
      left: x * w - 70 * k,
      top: y * h - 56 * k,
      width: 140 * k,
      height: 132 * k,
      child: Semantics(
        key: ValueKey('palace-${p.name}'),
        container: true,
        button: true,
        label: p.zh,
        excludeSemantics: true,
        onTap: go,
        child: Pressable(
          onTap: go,
          sound: null,
          child: Wiggle(
            trigger: _shake[p] ?? 0,
            child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
              Positioned(left: 10 * k, right: 10 * k, top: 0, height: 110 * k, child: Opacity(opacity: open ? 1 : .55, child: Art('ui/palace_${p.name}'))),
              if (!open) Positioned(top: 26 * k, width: 52 * k, height: 60 * k, child: const Art('ui/door_closed', key: ValueKey('door-closed'))),
              if (visited) Positioned(right: 14 * k, top: 76 * k, width: 24 * k, height: 24 * k, child: Art('ui/nut', key: ValueKey('nut-${p.name}'))),
              Positioned(bottom: 0, child: Label(text: p.zh, size: 16 * math.min(1.2, k))),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _modes(Palace p) {
    final s = ref.read(gameProvider).settings;
    final modes = [for (final m in Mode.values) if (s.modeOn(m)) m];
    // (Six ways to play fit three in a row on a tablet, two on a phone.)
    final many = modes.length > 4;
    return Panel(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          SizedBox(width: 64, height: 58, child: Art('ui/palace_${p.name}')),
          const SizedBox(width: 8),
          Expanded(child: Text(Strings.pickMode(p), style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700))),
          RoundButton(label: Strings.close, icon: Icons.close_rounded, size: 42, onTap: () => setState(() => _picking = null)),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [
          for (final m in modes)
            Semantics(
              key: ValueKey('mode-${m.name}'),
              container: true,
              button: true,
              label: m.zh,
              excludeSemantics: true,
              onTap: () => context.go('/${p.name}/${m.name}'),
              child: Pressable(
                onTap: () => context.go('/${p.name}/${m.name}'),
                child: Container(
                  width: many ? 120 : 132,
                  padding: EdgeInsets.all(many ? 8 : 10),
                  decoration: softBox(Inks.white, radius: 22),
                  child: Column(children: [
                    SizedBox(width: many ? 64 : 76, height: many ? 64 : 76, child: Art('ui/${m.icon}')),
                    const SizedBox(height: 4),
                    Text(m.zh, textAlign: TextAlign.center, style: TextStyle(fontSize: many ? 16 : 17, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
            ),
        ]),
      ]),
    );
  }
}
