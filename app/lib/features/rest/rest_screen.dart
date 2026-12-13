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
import '../../core/sounds.dart';
import '../parent/parent_gate.dart';

/// The play time is up (docs/design.md 「休息」): dusk, 松果 curls up in its tree hole, 「換你去做了！
/// 去找找家裡的東西放在哪裡吧！」 and today's 回真實生活 card (unless a parent turned the cards off),
/// with 「我們做了」 (into the parent's diary) and 「下次」. Only a parent (through the gate) or an
/// hour's wait lets play go on.
class RestScreen extends ConsumerStatefulWidget {
  const RestScreen({super.key});

  @override
  ConsumerState<RestScreen> createState() => _RestScreenState();
}

class _RestScreenState extends ConsumerState<RestScreen> with HushOnLeave {
  var _answered = false;

  /// The day the rest's card was shown, and the card: the same card all through the rest, and
  /// into the diary on the day it was shown, even if midnight comes in between.
  late final DateTime _shown = ref.read(clockProvider)();
  late final LifeCard _card = Game.restCard(_shown, ref.read(gameProvider).settings.level);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      sfx(ref, 'night');
      speak(ref, Strings.restSay);
    });
  }

  Future<void> _parent() async {
    if (!await showParentGate(context, pass: false) || !mounted) return;
    ref.read(gameProvider.notifier).change((g) => g.playOn());
    ref.read(sessionStartProvider.notifier).restart();
    context.go('/');
  }

  void _answer(bool did) {
    if (did) {
      ref.read(gameProvider.notifier).change((x) => x.keep(_card, Days.key(_shown), done: true));
      speak(ref, Strings.keepIt);
    }
    setState(() => _answered = true);
  }

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(gameProvider);
    final card = g.settings.cards ? _card : null;
    return WithMusic(
      music: Music.rest,
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Inks.dusk1, Inks.dusk2])),
          child: SafeArea(
            child: LayoutBuilder(builder: (context, box) {
              final w = math.min(box.maxWidth, 600.0);
              final hh = box.maxHeight;
              return Center(
                child: SizedBox(
                  width: w,
                  child: Stack(children: [
                    for (final (x, y, s) in [(.08, .04, 18.0), (.3, .1, 14.0), (.55, .03, 16.0), (.14, .22, 12.0), (.62, .17, 12.0), (.88, .26, 16.0)])
                      Positioned(left: w * x, top: hh * y, width: s, height: s, child: Bob(amount: 2, phase: x, child: const Art('ui/star'))),
                    Positioned(right: w * .06, top: 12, width: w * .16, height: w * .16, child: const Art('ui/moon')),
                    Positioned(
                      right: w * .02,
                      bottom: 0,
                      width: w * .5,
                      height: w * .75,
                      child: Stack(clipBehavior: Clip.none, children: [
                        const Positioned.fill(child: Art('ui/tree')),
                        Positioned(left: w * .5 * .34, top: w * .75 * .56, width: w * .5 * .32, height: w * .5 * .24, child: const Art('squirrel/curl')),
                        Positioned(left: w * .5 * .6, top: w * .75 * .46, child: Text('Z z z', style: TextStyle(fontSize: w * .045, fontWeight: FontWeight.w700, color: Colors.white.withValues(alpha: .85)))),
                      ]),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      top: hh * .08,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                        decoration: softBox(Inks.cream, radius: 24),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Text(Strings.restTitle, style: TextStyle(fontSize: math.min(30, w * .075), fontWeight: FontWeight.w700, color: Inks.red)),
                          const SizedBox(height: 4),
                          const Text(Strings.restLine, textAlign: TextAlign.center, style: TextStyle(fontSize: 19, height: 1.45, fontWeight: FontWeight.w700)),
                          if (card != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: softBox(Inks.paper, radius: 16, shadow: false),
                              child: Column(children: [
                                Row(children: [
                                  SizedBox(width: 58, height: 58, child: Art(card.picture)),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      Text('${Strings.lifeTitle}：${card.title}', style: const TextStyle(fontSize: 14, color: Inks.teal, fontWeight: FontWeight.w700)),
                                      Text(card.text, key: const ValueKey('rest-card'), style: const TextStyle(fontSize: 16, height: 1.4)),
                                    ]),
                                  ),
                                ]),
                                if (!_answered) ...[
                                  const SizedBox(height: 10),
                                  Row(children: [
                                    Expanded(child: PillButton(label: Strings.weDid, color: Inks.teal, height: 46, onTap: () => _answer(true))),
                                    const SizedBox(width: 10),
                                    Expanded(child: PillButton(label: Strings.later, color: Inks.cream, height: 46, onTap: () => _answer(false))),
                                  ]),
                                ],
                              ]),
                            ),
                          ],
                        ]),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      bottom: 12,
                      child: Semantics(
                        container: true,
                        button: true,
                        label: Strings.parent,
                        excludeSemantics: true,
                        onTap: _parent,
                        child: Pressable(
                          onTap: _parent,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                            decoration: softBox(Inks.cream.withValues(alpha: .92), radius: 22, shadow: false),
                            child: const Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(Icons.lock_outline_rounded, color: Inks.inkSoft, size: 20),
                              SizedBox(width: 6),
                              Text(Strings.restParent, style: TextStyle(fontSize: 15, color: Inks.inkSoft)),
                            ]),
                          ),
                        ),
                      ),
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
