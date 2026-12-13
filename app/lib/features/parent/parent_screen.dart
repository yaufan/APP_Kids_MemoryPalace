import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../app/version.dart';
import '../../app/widgets.dart';
import '../../core/content.dart';
import '../../core/game.dart';
import '../../core/providers.dart';
import '../../core/seasons.dart';
import '../play/room_view.dart';
import 'grow_page.dart';

/// Parent mode (after the gate, docs/design.md 「家長模式」): the level, the play time (with the 國健署
/// advice), how many things, the ways to play and the palaces, silly pictures, 左邊右邊, the cards,
/// the sounds; gentle progress (輕鬆記得住 3 樣；有時候 4 樣, never a score), the words said, the
/// 回真實生活 diary and all 30 cards; 排「我的家」; the full version.
class ParentScreen extends ConsumerStatefulWidget {
  const ParentScreen({super.key});

  @override
  ConsumerState<ParentScreen> createState() => _ParentScreenState();
}

class _ParentScreenState extends ConsumerState<ParentScreen> {
  var _arranging = false;
  var _growing = false;

  void _home() => context.go('/');

  @override
  Widget build(BuildContext context) => BackKey(
        onBack: () => _arranging || _growing ? setState(() => _arranging = _growing = false) : _home(),
        child: _arranging
            ? HomeArranger(onDone: () => setState(() => _arranging = false))
            : _growing
                ? GrowPage(onDone: () => setState(() => _growing = false))
                : _settings(),
      );

  Widget _settings() {
    final g = ref.watch(gameProvider);
    final s = g.settings;
    final game = ref.read(gameProvider.notifier);
    final now = ref.read(clockProvider)();

    Widget section(String title, List<Widget> children, {Key? key}) => Padding(
          key: key,
          padding: const EdgeInsets.only(bottom: 16),
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontSize: 15, color: Inks.inkSoft, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                ...children,
              ]),
            ),
          ),
        );

    Widget toggle(String label, bool value, void Function(bool)? set, {Key? key, String? note}) => SwitchListTile(
          key: key,
          contentPadding: EdgeInsets.zero,
          title: Text(label, style: const TextStyle(fontSize: 17)),
          subtitle: note == null ? null : Text(note, style: const TextStyle(fontSize: 13, color: Inks.inkSoft)),
          value: value,
          onChanged: set,
        );

    Widget chips<T>(List<T> values, T selected, String Function(T) label, void Function(T) pick, String keyOf) => Wrap(spacing: 8, runSpacing: 8, children: [
          for (final v in values)
            ChoiceChip(
              key: ValueKey('$keyOf-${v is Enum ? v.name : v}'),
              label: Text(label(v), style: const TextStyle(fontSize: 16)),
              selected: v == selected,
              onSelected: (_) => pick(v),
              selectedColor: const Color(0xFFF6D9A8),
              showCheckmark: false,
            ),
        ]);

    const note = TextStyle(fontSize: 14, height: 1.5, color: Inks.inkSoft);
    final (thisWeek, lastWeek) = g.remembered(now);
    final words = g.wordsSaid(now);
    final count = g.paceOf(s.level).clampTo(s.level);

    return Scaffold(
      backgroundColor: Inks.parentBg,
      appBar: AppBar(
        backgroundColor: Inks.parentBg,
        title: const Text(Strings.parentTitle),
        leading: IconButton(icon: const Icon(Icons.close_rounded), tooltip: Strings.back, onPressed: _home),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
        section(Strings.progressTitle, key: const ValueKey('progress'), [
          Text(Strings.rememberedLine(thisWeek, lastWeek), key: const ValueKey('remembered'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text(Strings.progressNote, style: note),
          const SizedBox(height: 10),
          const Text(Strings.wordsTitle, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          if (words.isEmpty) const Text(Strings.wordsEmpty, style: note),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final (w, _) in words.take(6))
              Container(
                key: ValueKey('word-${w.name}'),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(color: const Color(0xFFD7EFEA), borderRadius: BorderRadius.circular(14)),
                child: Text(w.zh, style: const TextStyle(fontSize: 15)),
              ),
          ]),
          const SizedBox(height: 10),
          Text(Strings.today(g.log(now).seconds ~/ 60), style: const TextStyle(fontSize: 16)),
          Text(Strings.visited([for (final p in Palace.values) if (g.visited.contains(p)) p]), style: const TextStyle(fontSize: 16)),
          if (g.toAsk(now).isNotEmpty) Text(Strings.pending(g.toAsk(now).length), style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 10),
          OutlinedButton.icon(key: const ValueKey('grow'), onPressed: () => setState(() => _growing = true), icon: const Icon(Icons.show_chart_rounded), label: const Text(Strings.growButton)),
        ]),
        section(Strings.levelTitle, [
          chips(Level.values, s.level, Strings.levelLine, (v) => game.settings((x) => x.copyWith(level: v)), 'level'),
          const SizedBox(height: 10),
          const Text(Strings.levelNote, style: note),
        ]),
        section(Strings.playTime, [
          chips(Settings.minuteChoices, s.minutes, Strings.minutes, (v) => game.settings((x) => x.copyWith(minutes: v)), 'minutes'),
          const SizedBox(height: 10),
          const Text(Strings.playTimeNote, key: ValueKey('hpa'), style: note),
          if (g.resting(now)) ...[
            const SizedBox(height: 10),
            const Text(Strings.resting, style: TextStyle(fontSize: 16)),
            const SizedBox(height: 6),
            FilledButton(
              key: const ValueKey('play-on'),
              onPressed: () {
                game.change((g) => g.playOn());
                ref.read(sessionStartProvider.notifier).restart();
                context.go('/');
              },
              child: const Text(Strings.playOn),
            ),
          ],
        ]),
        section(Strings.countTitle, [
          toggle(Strings.adapt, s.adapt, (v) => game.settings((x) => v ? x.copyWith(adapt: true) : x.copyWith(adapt: false, fixed: count)), key: const ValueKey('adapt'), note: Strings.adaptNote),
          if (!s.adapt) ...[
            chips([for (var n = Level.least; n <= s.level.most; n++) n], (s.fixed ?? count).clamp(Level.least, s.level.most), Strings.fixedCount, (v) => game.settings((x) => x.copyWith(fixed: v)), 'fixed'),
            const SizedBox(height: 6),
            const Text(Strings.fixedNote, style: note),
          ],
        ]),
        section(Strings.modesTitle, [
          const Text(Strings.modesNote, style: note),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final m in Mode.values)
              FilterChip(
                key: ValueKey('mode-on-${m.name}'),
                avatar: s.modeOpen(m) ? null : const Icon(Icons.lock_rounded, size: 16),
                label: Text(Strings.modeLevel(m), style: const TextStyle(fontSize: 16)),
                selected: s.modes.contains(m),
                onSelected: (on) => game.settings((x) => x.copyWith(modes: on ? {...x.modes, m} : ({...x.modes}..remove(m)))),
                selectedColor: const Color(0xFFDCEBD5),
              ),
          ]),
        ]),
        section(Strings.palacesTitle, [
          const Text(Strings.palacesNote, style: note),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final p in Palace.values)
              FilterChip(
                key: ValueKey('palace-on-${p.name}'),
                avatar: s.open(p) ? null : const Icon(Icons.lock_rounded, size: 16),
                label: Text(p.zh, style: const TextStyle(fontSize: 16)),
                selected: s.palaces.contains(p),
                onSelected: p == Palace.home ? null : (on) => game.settings((x) => x.copyWith(palaces: on ? {...x.palaces, p} : ({...x.palaces}..remove(p)))),
                selectedColor: const Color(0xFFDCEBD5),
              ),
          ]),
          const SizedBox(height: 10),
          OutlinedButton.icon(key: const ValueKey('arrange'), onPressed: () => setState(() => _arranging = true), icon: const Icon(Icons.home_work_rounded), label: const Text(Strings.arrangeButton)),
        ]),
        section(Strings.seasonsTitle, key: const ValueKey('seasons'), [
          chips(Seasons.values, s.seasons, (v) => v.zh, (v) => game.settings((x) => x.copyWith(seasons: v)), 'seasons'),
          const SizedBox(height: 10),
          Text('${Strings.seasonsNote}${s.seasons == Seasons.auto ? Strings.seasonsToday(weatherFor(s.seasons, now)) : ''}', style: note),
        ]),
        section(Strings.helpTitle, [
          toggle(Strings.silly, s.silly, (v) => game.settings((x) => x.copyWith(silly: v)), key: const ValueKey('silly'), note: Strings.sillyNote),
          toggle(Strings.leftRight, s.leftRight, s.level == Level.big ? (v) => game.settings((x) => x.copyWith(leftRight: v)) : null,
              key: const ValueKey('left-right'), note: s.level == Level.big ? Strings.leftRightNote : Strings.leftRightOff),
          toggle(Strings.cards, s.cards, (v) => game.settings((x) => x.copyWith(cards: v)), key: const ValueKey('cards'), note: Strings.cardsNote),
        ]),
        section(Strings.soundTitle, [
          toggle(Strings.voice, s.voice, (v) => game.settings((x) => x.copyWith(voice: v)), key: const ValueKey('voice')),
          toggle(Strings.slow, s.slow, (v) => game.settings((x) => x.copyWith(slow: v)), key: const ValueKey('slow')),
          toggle(Strings.music, s.music, (v) => game.settings((x) => x.copyWith(music: v)), key: const ValueKey('music')),
          toggle(Strings.effects, s.sounds, (v) => game.settings((x) => x.copyWith(sounds: v)), key: const ValueKey('effects')),
        ]),
        section(Strings.diaryTitle, key: const ValueKey('diary'), [
          if (g.diary.isEmpty) const Text(Strings.diaryEmpty, style: note),
          for (var i = g.diary.length - 1; i >= 0 && i >= g.diary.length - 20; i--)
            if (cardById(g.diary[i].card) case final card?)
              CheckboxListTile(
                key: ValueKey('diary-$i'),
                contentPadding: EdgeInsets.zero,
                value: g.diary[i].done,
                onChanged: (v) => game.change((x) => x.tick(i, v ?? false)),
                secondary: SizedBox(width: 40, height: 40, child: Art(card.picture)),
                title: Text(card.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                subtitle: Text('${g.diary[i].day}・${card.text}', style: const TextStyle(fontSize: 13, color: Inks.inkSoft)),
              ),
          ExpansionTile(
            key: const ValueKey('all-cards'),
            tilePadding: EdgeInsets.zero,
            title: const Text(Strings.allCards, style: TextStyle(fontSize: 16)),
            children: [
              for (final c in lifeCards)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: SizedBox(width: 36, height: 36, child: Art(c.picture)),
                  title: Text(c.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  subtitle: Text(c.text, style: const TextStyle(fontSize: 13)),
                ),
            ],
          ),
        ]),
        section(Strings.fullVersion, [
          const Text(Strings.fullNote, style: note),
          toggle(Strings.fullSwitch, s.full, (v) => game.settings((x) => x.copyWith(full: v)), key: const ValueKey('full')),
        ]),
        section(Strings.about, [
          const Text(Strings.privacy, style: TextStyle(fontSize: 15, height: 1.5)),
          const SizedBox(height: 6),
          Text(Strings.version(appVersion), style: note),
        ]),
      ]),
    );
  }
}

/// 排「我的家」 (docs/design.md): the rooms in the order walked (3 to 5), and for each room the
/// furniture in its four places, from the preset list. Saved with 「好了」; a changed room forgets
/// what the child hid in it.
class HomeArranger extends ConsumerStatefulWidget {
  const HomeArranger({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  ConsumerState<HomeArranger> createState() => _HomeArrangerState();
}

class _HomeArrangerState extends ConsumerState<HomeArranger> {
  late List<RoomPlan> _rooms = [...ref.read(gameProvider).homeLayout.rooms];
  late String _room = _rooms.first.id;
  int? _slot;

  RoomPlan? get _current => _rooms.where((r) => r.id == _room).firstOrNull;

  void _toggleRoom(RoomPlan kind) {
    setState(() {
      final i = _rooms.indexWhere((r) => r.id == kind.id);
      if (i >= 0) {
        if (_rooms.length <= HomeLayout.fewest) return;
        _rooms.removeAt(i);
        if (_room == kind.id) _room = _rooms.first.id;
      } else {
        if (_rooms.length >= HomeLayout.most) return;
        _rooms.add(kind);
        _room = kind.id;
      }
      _slot = null;
    });
  }

  void _setFurniture(String f) {
    final r = _current;
    final slot = _slot;
    if (r == null || slot == null) return;
    setState(() {
      final list = [...r.furniture]..[slot] = f;
      _rooms = [for (final x in _rooms) x.id == r.id ? r.withFurniture(list) : x];
      _slot = null;
    });
  }

  void _save() {
    ref.read(gameProvider.notifier).change((g) => g.withHome(HomeLayout(List.unmodifiable(_rooms))));
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final r = _current;
    const note = TextStyle(fontSize: 14, height: 1.5, color: Inks.inkSoft);
    return Scaffold(
      backgroundColor: Inks.parentBg,
      appBar: AppBar(
        backgroundColor: Inks.parentBg,
        title: const Text(Strings.arrangeTitle),
        leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), tooltip: Strings.back, onPressed: widget.onDone),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
        const Text(Strings.arrangeNote, style: note),
        const SizedBox(height: 12),
        const Text(Strings.arrangeRooms, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 6, children: [
          for (final kind in homeRoomKinds)
            () {
              final i = _rooms.indexWhere((x) => x.id == kind.id);
              return FilterChip(
                key: ValueKey('room-kind-${kind.id}'),
                avatar: i >= 0 ? CircleAvatar(backgroundColor: Inks.teal, child: Text('${i + 1}', style: const TextStyle(fontSize: 13, color: Colors.white))) : null,
                label: Text(kind.zh, style: const TextStyle(fontSize: 16)),
                selected: i >= 0,
                showCheckmark: false,
                onSelected: (_) => _toggleRoom(kind),
                selectedColor: const Color(0xFFDCEBD5),
              );
            }(),
        ]),
        const SizedBox(height: 10),
        Wrap(spacing: 8, children: [
          for (final x in _rooms)
            ChoiceChip(
              key: ValueKey('edit-room-${x.id}'),
              label: Text(x.zh),
              selected: x.id == _room,
              onSelected: (_) => setState(() {
                _room = x.id;
                _slot = null;
              }),
            ),
        ]),
        if (r != null) ...[
          const SizedBox(height: 12),
          Text(Strings.arrangeSlots(r.zh), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          ClipRRect(borderRadius: BorderRadius.circular(16), child: RoomView(room: r, looks: const {}, onTap: (s) => setState(() => _slot = s))),
          const SizedBox(height: 8),
          Row(children: [
            for (var s = 0; s < r.furniture.length; s++)
              Expanded(
                child: GestureDetector(
                  key: ValueKey('slot-$s'),
                  onTap: () => setState(() => _slot = s),
                  child: Container(
                    margin: const EdgeInsets.all(3),
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: _slot == s ? Inks.orange : Inks.line, width: _slot == s ? 3 : 1.5)),
                    child: Column(children: [
                      Text(Strings.slotName(s), style: const TextStyle(fontSize: 12, color: Inks.inkSoft)),
                      Text(furniture(r.furniture[s]).zh, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      Text(Strings.hides(furniture(r.furniture[s])), style: const TextStyle(fontSize: 12, color: Inks.inkSoft)),
                    ]),
                  ),
                ),
              ),
          ]),
          if (_slot != null) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final id in homeCatalog)
                GestureDetector(
                  key: ValueKey('pick-$id'),
                  onTap: () => _setFurniture(id),
                  child: Container(
                    width: 76,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Inks.line)),
                    child: Column(children: [
                      SizedBox(width: 60, height: 56, child: Art('box/f_$id')),
                      Text(furniture(id).zh, style: const TextStyle(fontSize: 13)),
                    ]),
                  ),
                ),
            ]),
          ],
        ],
        const SizedBox(height: 16),
        FilledButton(key: const ValueKey('arrange-save'), onPressed: _save, child: const Text(Strings.arrangeSave)),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => setState(() {
            _rooms = [...HomeLayout.preset().rooms];
            _room = _rooms.first.id;
            _slot = null;
          }),
          child: const Text(Strings.arrangeReset),
        ),
      ]),
    );
  }
}
