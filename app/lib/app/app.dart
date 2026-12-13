import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/content.dart';
import '../core/game.dart';
import '../core/providers.dart';
import '../features/ask/ask_screen.dart';
import '../features/hello/hello_screen.dart';
import '../features/map/map_screen.dart';
import '../features/parent/parent_gate.dart';
import '../features/parent/parent_screen.dart';
import '../features/play/play_screen.dart';
import '../features/rest/rest_screen.dart';
import 'strings.dart';
import 'theme.dart';
import 'widgets.dart';

/// Every page there is: the map, the first time, the rest, parent mode, the question about what
/// was hidden last time, and every way to play in every palace.
final _pages = {
  '/', '/hello', '/rest', '/parent', '/ask',
  for (final p in Palace.values)
    for (final m in Mode.values) '/${p.name}/${m.name}',
};

(Palace, Mode)? playOf(String path) {
  final parts = path.split('/');
  if (parts.length != 3) return null;
  final p = Palace.values.asNameMap()[parts[1]], m = Mode.values.asNameMap()[parts[2]];
  return p == null || m == null ? null : (p, m);
}

final routerProvider = Provider<GoRouter>((ref) {
  final g = ref.read(gameProvider);
  final resting = g.resting(ref.read(clockProvider)());
  final router = GoRouter(
    initialLocation: !g.setUp ? '/hello' : (resting ? '/rest' : '/'),
    // Always start here, whatever page another app asks the phone to open.
    overridePlatformDefaultLocation: true,
    redirect: (_, state) {
      final at = state.uri.path;
      // A page that does not exist (a link from another app) is the map.
      if (!_pages.contains(at)) return '/';
      if (at == '/parent') return ParentPass.take() ? null : '/';
      if (at == '/rest' || at == '/hello') return null;
      final g = ref.read(gameProvider);
      if (at == '/ask') return g.toAsk(ref.read(clockProvider)()).isEmpty ? '/' : null;
      final play = playOf(at);
      // A palace or a way to play a parent turned off (or in the full version only, or not for
      // this age) never opens.
      if (play != null && (!g.settings.enabled(play.$1) || !g.settings.modeOn(play.$2))) return '/';
      return null;
    },
    // The phone's back key never closes the app: on the map, the first page and at the rest it
    // does nothing; anywhere else it goes to the map (as the screen's own home button does).
    routes: [
      GoRoute(path: '/', builder: (_, _) => const BackKey(child: MapScreen())),
      GoRoute(path: '/hello', builder: (_, _) => const BackKey(child: HelloScreen())),
      for (final p in Palace.values)
        for (final m in Mode.values)
          GoRoute(
            path: '/${p.name}/${m.name}',
            builder: (context, s) => BackKey(onBack: () => GoRouter.of(context).go('/'), child: PlayScreen(key: ValueKey(s.uri.toString()), palace: p, mode: m)),
          ),
      GoRoute(path: '/ask', builder: (context, _) => BackKey(onBack: () => GoRouter.of(context).go('/'), child: const AskScreen())),
      GoRoute(path: '/rest', builder: (_, _) => const BackKey(child: RestScreen())),
      // Parent mode closes by itself after five minutes without a touch; its own back key closes
      // the arranging of 「我的家」 first.
      GoRoute(
        path: '/parent',
        builder: (context, _) {
          void home() => GoRouter.of(context).go('/');
          return ParentIdle(onIdle: home, child: const ParentScreen());
        },
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class PalaceApp extends ConsumerWidget {
  const PalaceApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(gameProvider.select((g) => g.settings));
    // Each switch silences only its own sound (the voice is checked in speak()).
    ref.read(soundsProvider)
      ..music = settings.music
      ..effects = settings.sounds;
    return MaterialApp.router(
      title: Strings.appName,
      debugShowCheckedModeBanner: false,
      theme: InkTheme.light(),
      locale: const Locale('zh', 'TW'),
      supportedLocales: const [Locale('zh', 'TW')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
      builder: (_, child) => RestGuard(child: child ?? const SizedBox()),
    );
  }
}

/// Keeps the parent's play time (docs/design.md 「每次玩多久」): when the
/// sitting has gone on for the minutes they set, dusk falls, 松果 goes to
/// sleep and the child is sent to find where things are at home; an hour
/// later (or when a parent says so) play can go on. A round being played is
/// finished first (at most two minutes more). Away from the app for ten minutes counts as a
/// rest, closed or in the background: the sitting is kept on the phone, so
/// the app closed and opened again goes on with it. Time on the parent gate,
/// in parent mode or in the background is not the child's play time, and a
/// phone clock moved back gives no extra time. Parent mode left in the
/// background is closed, so a child finds the map. It also counts today's
/// minutes for parent mode.
class RestGuard extends ConsumerStatefulWidget {
  const RestGuard({super.key, required this.child});

  final Widget child;

  static const check = Duration(seconds: 2);
  static const awayIsRest = Sitting.goesOn;

  /// How long a round being played may go on after the time is up.
  static const finishRound = Duration(minutes: 2);

  /// Played seconds are saved this often.
  static const saveEvery = 30;

  @override
  ConsumerState<RestGuard> createState() => _RestGuardState();
}

class _RestGuardState extends ConsumerState<RestGuard> {
  Timer? _timer;
  AppLifecycleListener? _life;
  DateTime? _away;

  /// When parent mode was opened (its time is given back to the child).
  DateTime? _parentSince;

  /// The phone's clock at the last check (to see it moved back).
  DateTime? _last;
  var _unsaved = 0;

  @override
  void initState() {
    super.initState();
    ref.read(sessionStartProvider);
    parentGateShowing.addListener(_gate);
    _timer = Timer.periodic(RestGuard.check, (_) => _check());
    _life = AppLifecycleListener(
      onHide: () {
        _save();
        _away = ref.read(clockProvider)();
        // Parent mode is not left open for a child to find: the map, and the
        // gate has to be answered again.
        final router = ref.read(routerProvider);
        if (router.state.matchedLocation.startsWith('/parent')) {
          ParentPass.take();
          router.go('/');
        }
      },
      onShow: () {
        final away = _away;
        _away = null;
        if (away != null) _back(away);
        _check();
      },
    );
  }

  /// Back from the background, gone since [away]: ten minutes or more is a
  /// rest (a new sitting); less is not the child's play time either, so the
  /// sitting goes on where it was (a clock moved back meanwhile makes
  /// [gone] negative and takes that back too).
  void _back(DateTime away) {
    final now = ref.read(clockProvider)();
    final gone = now.difference(away);
    _last = now;
    if (gone >= RestGuard.awayIsRest) {
      ref.read(sessionStartProvider.notifier).restart();
      if (_parentSince != null) _parentSince = now;
    } else if (gone.isNegative) {
      _clockBack(gone);
    } else {
      _moveSitting(gone);
    }
    _recall(now);
  }

  /// 明天還記得嗎？: what the child hid on an earlier day is asked about the first time the map
  /// shows after midnight, also when the phone kept the app in the background overnight
  /// (docs/design.md 「明天還記得嗎？」). Hiding not asked within three days is let go.
  void _recall(DateTime now) {
    final router = ref.read(routerProvider);
    if (router.state.matchedLocation != '/' || parentGateShowing.value > 0) return;
    if (!askNow(ref, now)) return;
    router.go('/ask');
  }

  /// Moves the sitting (and parent mode's start, so its time is not given
  /// back twice) by [d].
  void _moveSitting(Duration d) {
    ref.read(sessionStartProvider.notifier).shift(d);
    final p = _parentSince;
    if (p != null) _parentSince = p.add(d);
  }

  /// The phone's clock went back by [d] (negative): the sitting and the
  /// rest move back with it, so it gives no extra play time and the rest
  /// still lasts its hour.
  void _clockBack(Duration d) {
    _moveSitting(d);
    final rest = ref.read(gameProvider).restSince;
    if (rest != null) ref.read(gameProvider.notifier).change((g) => g.copyWith(restSince: rest.add(d)));
  }

  /// The parent gate's time is parent time from the moment it opens until
  /// it closes (unless it opened parent mode).
  void _gate() {
    if (_away != null) return;
    if (parentGateShowing.value > 0) {
      _parentSince ??= ref.read(clockProvider)();
      return;
    }
    // (The gate closes while the screens are being put up: just after.)
    Future.microtask(() {
      if (!mounted || _away != null || parentGateShowing.value > 0) return;
      if (ref.read(routerProvider).state.matchedLocation.startsWith('/parent')) return;
      _parentOver(ref.read(clockProvider)());
    });
  }

  /// Parent time is over: given back to the child.
  void _parentOver(DateTime now) {
    final parentSince = _parentSince;
    if (parentSince == null) return;
    _parentSince = null;
    final d = now.difference(parentSince);
    if (!d.isNegative) ref.read(sessionStartProvider.notifier).shift(d);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _life?.dispose();
    parentGateShowing.removeListener(_gate);
    super.dispose();
  }

  /// Saves the seconds played, and the sitting: how much play time it has
  /// used (parent mode's time not yet given back left out) and when.
  void _save() {
    final now = ref.read(clockProvider)();
    final s = _unsaved;
    _unsaved = 0;
    var used = now.difference(ref.read(sessionStartProvider));
    final p = _parentSince;
    if (p != null && now.isAfter(p)) used -= now.difference(p);
    final sitting = Sitting(used.isNegative ? Duration.zero : used, now);
    ref.read(gameProvider.notifier).change((g) {
      final played = s > 0 ? g.played(now, s) : g;
      // Resting: there is no sitting to go on with.
      return g.restSince != null ? played : played.copyWith(sitting: sitting);
    });
  }

  void _check() {
    // Nothing while the app is out of sight (its timer can go on in the
    // background): that time is not played, and it is given back on return.
    if (!mounted || _away != null) return;
    final now = ref.read(clockProvider)();
    // The phone's clock moved back: the sitting moves back with it.
    final last = _last;
    _last = now;
    if (last != null && now.isBefore(last)) _clockBack(now.difference(last));
    final g = ref.read(gameProvider);
    final router = ref.read(routerProvider);
    final path = router.state.matchedLocation;
    // The parent gate (on top of the map or the rest) and the first page (a
    // parent choosing the age) are parent time too.
    final parent = path.startsWith('/parent') || path == '/hello' || parentGateShowing.value > 0;
    final playing = !parent && path != '/rest';
    if (playing) {
      _unsaved += RestGuard.check.inSeconds;
      if (_unsaved >= RestGuard.saveEvery) _save();
    }
    if (parent) {
      _parentSince ??= now;
      return;
    }
    _parentOver(now);
    if (g.restSince != null) {
      if (g.resting(now)) {
        if (path != '/rest') router.go('/rest');
        return;
      }
      ref.read(gameProvider.notifier).change((g) => g.playOn());
      ref.read(sessionStartProvider.notifier).restart();
      if (path == '/rest') router.go('/');
      return;
    }
    if (path == '/rest') return;
    final over = now.difference(ref.read(sessionStartProvider)) - Duration(minutes: g.settings.minutes);
    if (!over.isNegative) {
      // A round being played is finished first (at most two minutes more).
      if (ref.read(roundBusyProvider).busy && over < RestGuard.finishRound) return;
      _save();
      ref.read(gameProvider.notifier).change((g) => g.rest(now));
      router.go('/rest');
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Whether 松果 asks about what the child hid now: there is something to ask, the child is not
/// resting, and it was not asked yet today (once a day, the first time the map shows). Marks it
/// asked, and lets go of what is too old to ask.
bool askNow(WidgetRef ref, DateTime now) {
  // (Hidden things not asked within three days are let go here.)
  if (ref.read(gameProvider) case final g when !identical(g.forgetOld(now), g)) ref.read(gameProvider.notifier).change((g) => g.forgetOld(now));
  final g = ref.read(gameProvider);
  if (g.resting(now) || g.toAsk(now).isEmpty) return false;
  return ref.read(onceProvider).add('recall-${Days.key(now)}');
}
