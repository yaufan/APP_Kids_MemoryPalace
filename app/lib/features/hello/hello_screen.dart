import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/content.dart';
import '../../core/providers.dart';
import '../../core/sounds.dart';

/// The first time the app opens (docs/design.md 「給誰」): 松果 says hello and a parent chooses the
/// child's age (the level); it can be changed later in parent mode.
class HelloScreen extends ConsumerStatefulWidget {
  const HelloScreen({super.key});

  @override
  ConsumerState<HelloScreen> createState() => _HelloScreenState();
}

class _HelloScreenState extends ConsumerState<HelloScreen> with HushOnLeave {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) speak(ref, Strings.helloSay);
    });
  }

  void _choose(Level l) {
    ref.read(gameProvider.notifier).change((g) => g.withSettings(g.settings.copyWith(level: l)).copyWith(setUp: true));
    ref.read(sessionStartProvider.notifier).restart();
    context.go('/');
  }

  @override
  Widget build(BuildContext context) => WithMusic(
        music: Music.map,
        child: Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: ListView(padding: const EdgeInsets.all(20), children: [
                  const Center(child: Bob(child: Squirrel(size: 120, mood: 'happy'))),
                  const SizedBox(height: 8),
                  const Text(Strings.helloTitle, textAlign: TextAlign.center, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 16),
                  const Text(Strings.helloAsk, textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Inks.inkSoft)),
                  const SizedBox(height: 14),
                  for (final l in Level.values) ...[
                    PillButton(label: Strings.levelLine(l), color: [Inks.yellow, Inks.teal, Inks.coral][l.index], expand: true, onTap: () => _choose(l)),
                    const SizedBox(height: 12),
                  ],
                  const Text(Strings.helloNote, textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: Inks.inkSoft)),
                ]),
              ),
            ),
          ),
        ),
      );
}
