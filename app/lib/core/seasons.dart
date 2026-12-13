/// 四季和天氣 (docs/design.md, 0.2): only the backdrop changes (the furniture, the places and the
/// things stay the same, so a round is never harder). It follows the real calendar, with no
/// network: 過年 about two weeks around the Lunar New Year, sometimes snow in December to February
/// (Taiwan hardly ever has snow: 「好玩的冬天」), otherwise mostly sunny with some rain. A parent
/// can turn it off or keep one.
library;

import 'content.dart';

enum Weather {
  sunny('晴天'),
  rain('下雨'),
  snow('下雪'),
  newYear('過年');

  const Weather(this.zh);

  final String zh;
}

/// What a parent chose: follow the calendar, off (always sunny), or always one.
enum Seasons {
  auto('跟著日子'),
  off('關掉'),
  sunny('晴天'),
  rain('下雨'),
  snow('下雪'),
  newYear('過年');

  const Seasons(this.zh);

  final String zh;

  Weather? get fixed => switch (this) {
        sunny => Weather.sunny,
        rain => Weather.rain,
        snow => Weather.snow,
        newYear => Weather.newYear,
        _ => null,
      };
}

/// The first day of the Lunar New Year (正月初一), from the calendar (no network). A year not in
/// the table has no 過年 (the table goes to 2045).
const lunarNewYear = <int, (int, int)>{
  2024: (2, 10), 2025: (1, 29), 2026: (2, 17), 2027: (2, 6), 2028: (1, 26), 2029: (2, 13), 2030: (2, 3),
  2031: (1, 23), 2032: (2, 11), 2033: (1, 31), 2034: (2, 19), 2035: (2, 8), 2036: (1, 28), 2037: (2, 15),
  2038: (2, 4), 2039: (1, 24), 2040: (2, 12), 2041: (2, 1), 2042: (1, 22), 2043: (2, 10), 2044: (1, 30),
  2045: (2, 17),
};

/// 過年 lasts from a week before 初一 to a week after (除夕 and the holidays, the lanterns up).
const newYearDays = 7;

bool isNewYear(DateTime day) {
  final d = DateTime.utc(day.year, day.month, day.day);
  for (final y in [day.year, day.year + 1]) {
    final ny = lunarNewYear[y];
    if (ny == null) continue;
    final diff = d.difference(DateTime.utc(y, ny.$1, ny.$2)).inDays;
    if (diff.abs() <= newYearDays) return true;
  }
  return false;
}

/// The day's weather from the calendar: the same all day (a hash of the date, no randomness that
/// changes when the app opens again).
Weather weatherOn(DateTime day) {
  if (isNewYear(day)) return Weather.newYear;
  final n = DateTime.utc(day.year, day.month, day.day).difference(DateTime.utc(2000)).inDays;
  final h = ((n * 2654435761) & 0x7fffffff) % 100;
  final winter = day.month == 12 || day.month <= 2;
  if (winter && h < 20) return Weather.snow;
  if (h >= 75) return Weather.rain;
  return Weather.sunny;
}

/// The weather [palace] shows on [day] with a parent's [choice]: the calendar or the one kept, in
/// any palace the child can play (the free version's 我的家 too; the others come with the full
/// version anyway).
Weather weatherFor(Seasons choice, DateTime day) => switch (choice) {
      Seasons.auto => weatherOn(day),
      Seasons.off => Weather.sunny,
      _ => choice.fixed!,
    };

/// Whether a room shows [w] at all (under the sea it neither rains nor snows; 過年 decorates).
bool shows(RoomPlan room, Weather w) => switch (w) {
      Weather.sunny => false,
      Weather.newYear => true,
      _ => room.sky == Sky.outdoor || (room.sky == Sky.indoor && room.windows.isNotEmpty),
    };
