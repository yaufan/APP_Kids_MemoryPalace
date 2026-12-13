import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../core/game.dart';
import '../../core/providers.dart';

/// 家長看進步 (docs/design.md, 0.2): a page in parent mode only. A small picture of 「一次記得住幾
/// 樣（沒偷看）」 for this month (and last month in grey), and the position word most often peeked
/// at, with something to play at home. Plain words, no score, no percentage, no ranking; it is
/// only on this phone and never sends anything.
class GrowPage extends ConsumerWidget {
  const GrowPage({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider);
    final now = ref.read(clockProvider)();
    final last = DateTime(now.year, now.month - 1);
    final days = g.bestByDay(now), before = g.bestByDay(now, months: 1);
    final peeked = g.peekedWords(now);
    const note = TextStyle(fontSize: 14, height: 1.5, color: Inks.inkSoft);
    Widget card(List<Widget> children, {Key? key}) => Padding(
          key: key,
          padding: const EdgeInsets.only(bottom: 16),
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            child: Padding(padding: const EdgeInsets.fromLTRB(18, 14, 18, 14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children)),
          ),
        );
    final most = peeked.isEmpty ? 1 : peeked.first.$2;
    return Scaffold(
      backgroundColor: Inks.parentBg,
      appBar: AppBar(
        backgroundColor: Inks.parentBg,
        title: const Text('${Strings.parentTitle}・${Strings.growTitle}'),
        leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), tooltip: Strings.back, onPressed: onDone),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
        card(key: const ValueKey('grow-chart'), [
          Text(Strings.growChart(now.month), style: const TextStyle(fontSize: 15, color: Inks.inkSoft, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(Strings.growLine(Game.usual(days), Game.usual(before), now.month, last.month),
              key: const ValueKey('grow-line'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          AspectRatio(
            aspectRatio: 1.7,
            child: CustomPaint(key: const ValueKey('grow-paint'), painter: GrowChart(days: days, before: before, today: now.day, monthDays: DateUtils.getDaysInMonth(now.year, now.month))),
          ),
          const SizedBox(height: 6),
          Row(children: [
            _legend(Inks.teal, Strings.growLegendNow),
            const SizedBox(width: 16),
            _legend(const Color(0xFFC9BBAA), Strings.growLegendBefore),
          ]),
          const SizedBox(height: 6),
          const Text(Strings.growChartNote, style: note),
        ]),
        card(key: const ValueKey('grow-words'), [
          const Text(Strings.peekTitle, style: TextStyle(fontSize: 15, color: Inks.inkSoft, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          if (peeked.isEmpty) const Text(Strings.peekEmpty, key: ValueKey('peek-empty'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          if (peeked.isNotEmpty) ...[
            Text(Strings.peekWord(peeked.first.$1), key: const ValueKey('peek-word'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final (i, (w, n)) in peeked.take(5).indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(key: ValueKey('peek-${w.name}'), children: [
                  SizedBox(width: 52, child: Text(w.zh, style: const TextStyle(fontSize: 17))),
                  Expanded(
                    child: LayoutBuilder(builder: (_, box) {
                      final bar = math.max(10.0, (box.maxWidth - 110) * n / most);
                      return Row(children: [
                        Container(width: bar, height: 16, decoration: BoxDecoration(color: i == 0 ? Inks.orange : const Color(0xFFD9CCBC), borderRadius: BorderRadius.circular(8))),
                        const SizedBox(width: 8),
                        Flexible(child: Text(Strings.peekCount(n), maxLines: 1, overflow: TextOverflow.fade, softWrap: false, style: note)),
                      ]);
                    }),
                  ),
                ]),
              ),
            const SizedBox(height: 10),
            Container(
              key: const ValueKey('grow-tip'),
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFFE3F2EF), borderRadius: BorderRadius.circular(14)),
              child: Text(Strings.tip(peeked.first.$1), style: const TextStyle(fontSize: 16, height: 1.5, color: Color(0xFF2F6A62))),
            ),
          ],
        ]),
        const Text(Strings.growNote, style: note),
      ]),
    );
  }

  Widget _legend(Color c, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 13, color: Inks.inkSoft)),
      ]);
}

/// The little picture: days of the month along, 2 to 6 things up; one dot for each day played,
/// this month joined by a line, last month in grey behind it, and a dashed line on today.
class GrowChart extends CustomPainter {
  GrowChart({required this.days, required this.before, required this.today, required this.monthDays});

  final Map<int, int> days, before;
  final int today, monthDays;

  static const low = 2, high = 6;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 44.0, bottom = 24.0, top = 8.0, right = 8.0;
    final w = size.width - left - right, h = size.height - top - bottom;
    double x(int d) => left + w * (d - 1) / (monthDays - 1);
    double y(int n) => top + h * (high - n.clamp(low, high)) / (high - low);
    final grid = Paint()
      ..color = const Color(0xFFEDE3D6)
      ..strokeWidth = 1;
    void label(String s, Offset at, {bool centre = false}) {
      final tp = TextPainter(text: TextSpan(text: s, style: const TextStyle(fontFamily: InkTheme.font, fontSize: 12, color: Inks.inkSoft)), textDirection: TextDirection.ltr)..layout();
      tp.paint(canvas, at - Offset(centre ? tp.width / 2 : tp.width, tp.height / 2));
    }

    for (var n = low; n <= high; n++) {
      canvas.drawLine(Offset(left, y(n)), Offset(size.width - right, y(n)), grid);
      label('$n 樣', Offset(left - 6, y(n)));
    }
    for (final d in [for (final d in const [1, 8, 15, 22, 29]) if (d <= monthDays) d]) {
      label('$d 日', Offset(x(d), size.height - bottom / 2), centre: true);
    }
    // Today.
    final tx = x(today);
    for (var yy = top; yy < top + h; yy += 8) {
      canvas.drawLine(Offset(tx, yy), Offset(tx, math.min(yy + 4, top + h)), Paint()
        ..color = const Color(0xFFC9BBAA)
        ..strokeWidth = 1.2);
    }
    void series(Map<int, int> m, Color c, double r) {
      final ds = m.keys.where((d) => d <= monthDays).toList()..sort();
      if (ds.isEmpty) return;
      final line = Paint()
        ..color = c
        ..strokeWidth = 2.4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      final path = Path()..moveTo(x(ds.first), y(m[ds.first]!));
      for (final d in ds.skip(1)) {
        path.lineTo(x(d), y(m[d]!));
      }
      canvas.drawPath(path, line);
      final dot = Paint()..color = c;
      for (final d in ds) {
        canvas.drawCircle(Offset(x(d), y(m[d]!)), r, dot);
      }
    }

    series(before, const Color(0xFFD9CCBC), 3.5);
    series(days, Inks.teal, 4.5);
  }

  @override
  bool shouldRepaint(GrowChart old) => old.days != days || old.before != before || old.today != today || old.monthDays != monthDays;
}
