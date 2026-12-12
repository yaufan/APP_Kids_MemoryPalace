import 'dart:math' as math;

import 'content.dart';

/// The right number of things for a child at one level (docs/design.md 「數量怎麼慢慢加」): two easy
/// rounds in a row (a peek or none) and the next round has one more; a round peeked at for half
/// the things or more has one fewer (never below two). The child is never told: 松果 just brings
/// out one more thing.
class Pace {
  const Pace(this.count, [this.easyRun = 0]);

  factory Pace.start(Level l) => Pace(l.start);

  final int count;

  /// Easy rounds in a row.
  final int easyRun;

  /// A round with [peeks] peeks out of [n] things is easy.
  static bool easy(int n, int peeks) => peeks <= 1;

  static bool hard(int n, int peeks) => peeks * 2 >= n && peeks > 0;

  /// After a round at [level] of [n] things with [peeks] peeks.
  Pace after(Level level, int n, int peeks) {
    if (hard(n, peeks)) return Pace(math.max(Level.least, math.min(count, level.most) - 1));
    if (!easy(n, peeks)) return Pace(clampTo(level));
    final run = easyRun + 1;
    if (run >= 2) return Pace(math.min(level.most, clampTo(level) + 1));
    return Pace(clampTo(level), run);
  }

  int clampTo(Level l) => count.clamp(Level.least, l.most);

  /// 小小 has 下面 too once it is easy at three things.
  bool easyAtMost(Level l) => clampTo(l) >= l.most;

  Map<String, dynamic> toJson() => {'count': count, 'run': easyRun};

  static Pace? fromJson(dynamic j) {
    if (j is! Map || j['count'] is! int) return null;
    final r = j['run'];
    return Pace((j['count'] as int).clamp(Level.least, 6), r is int ? r.clamp(0, 1) : 0);
  }
}
