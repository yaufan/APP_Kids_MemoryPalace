import 'dart:math' as math;

import 'content.dart';
import 'level.dart';
import 'rounds.dart';

/// What a parent set (parent mode).
class Settings {
  const Settings({
    this.level = Level.mid,
    this.minutes = 30,
    this.adapt = true,
    this.fixed,
    this.silly = true,
    this.leftRight = false,
    this.modes = const {...Mode.values},
    this.palaces = const {...Palace.values},
    this.cards = true,
    this.voice = true,
    this.slow = false,
    this.music = true,
    this.sounds = true,
    this.full = true,
  });

  final Level level;

  /// How long one sitting may be before a rest (docs/design.md 「每次玩多久」: 30 by default).
  final int minutes;

  /// 數量自己慢慢加 (on), or always [fixed] things.
  final bool adapt;
  final int? fixed;

  /// 好笑的樣子.
  final bool silly;

  /// 左邊、右邊 (only at 大, off unless a parent turns it on).
  final bool leftRight;

  /// The ways to play a parent left on (at least one of 在哪裡？ and 這裡有什麼？).
  final Set<Mode> modes;
  final Set<Palace> palaces;

  /// The 回真實生活 card after each round and at the rest.
  final bool cards;
  final bool voice;
  final bool slow;
  final bool music;
  final bool sounds;

  /// The full version (everything); on while testing.
  final bool full;

  static const minuteChoices = [10, 15, 20, 30, 45, 60];

  bool open(Palace p) => full || Palace.free.contains(p);

  bool modeOpen(Mode m) => full || Mode.free.contains(m);

  /// A palace a child can go into: on, and in this version.
  bool enabled(Palace p) => palaces.contains(p) && open(p);

  /// A way to play this level plays: on, in this version, old enough.
  bool modeOn(Mode m) => modes.contains(m) && modeOpen(m) && m.forLevel(level);

  /// 左邊、右邊 are said (大 only).
  bool get sayLeftRight => leftRight && level == Level.big;

  static Set<Mode> tidyModes(Set<Mode> s) => s.contains(Mode.where) || s.contains(Mode.what) ? {...s} : {...s, Mode.where};

  static Set<Palace> tidyPalaces(Set<Palace> s) => s.contains(Palace.home) ? {...s} : (s.isEmpty ? {Palace.home} : {...s});

  Settings copyWith({
    Level? level,
    int? minutes,
    bool? adapt,
    int? fixed,
    bool clearFixed = false,
    bool? silly,
    bool? leftRight,
    Set<Mode>? modes,
    Set<Palace>? palaces,
    bool? cards,
    bool? voice,
    bool? slow,
    bool? music,
    bool? sounds,
    bool? full,
  }) =>
      Settings(
        level: level ?? this.level,
        minutes: minutes ?? this.minutes,
        adapt: adapt ?? this.adapt,
        fixed: clearFixed ? null : (fixed ?? this.fixed),
        silly: silly ?? this.silly,
        leftRight: leftRight ?? this.leftRight,
        modes: tidyModes(modes ?? this.modes),
        palaces: tidyPalaces(palaces ?? this.palaces),
        cards: cards ?? this.cards,
        voice: voice ?? this.voice,
        slow: slow ?? this.slow,
        music: music ?? this.music,
        sounds: sounds ?? this.sounds,
        full: full ?? this.full,
      );

  Map<String, dynamic> toJson() => {
        'level': level.name,
        'minutes': minutes,
        'adapt': adapt,
        if (fixed != null) 'fixed': fixed,
        'silly': silly,
        'leftRight': leftRight,
        'modes': [for (final m in Mode.values) if (modes.contains(m)) m.name],
        'palaces': [for (final p in Palace.values) if (palaces.contains(p)) p.name],
        'cards': cards,
        'voice': voice,
        'slow': slow,
        'music': music,
        'sounds': sounds,
        'full': full,
      };

  factory Settings.fromJson(Map<String, dynamic> j) {
    bool flag(String k, bool d) => j[k] is bool ? j[k] as bool : d;
    final m = j['minutes'], fx = j['fixed'], mo = j['modes'], pa = j['palaces'];
    return Settings(
      level: Level.values.asNameMap()[j['level']] ?? Level.mid,
      minutes: m is int && minuteChoices.contains(m) ? m : 30,
      adapt: flag('adapt', true),
      fixed: fx is int && fx >= Level.least && fx <= 6 ? fx : null,
      silly: flag('silly', true),
      leftRight: flag('leftRight', false),
      modes: mo is List ? tidyModes({for (final n in mo) ?Mode.values.asNameMap()[n]}) : const {...Mode.values},
      palaces: pa is List ? tidyPalaces({for (final n in pa) ?Palace.values.asNameMap()[n]}) : const {...Palace.values},
      cards: flag('cards', true),
      voice: flag('voice', true),
      slow: flag('slow', false),
      music: flag('music', true),
      sounds: flag('sounds', true),
      full: flag('full', true),
    );
  }
}

/// 「我的家」 as a parent arranged it (docs/design.md 「排我的家」): 3 to 5 rooms in the order walked,
/// four pieces of furniture each.
class HomeLayout {
  const HomeLayout(this.rooms);

  factory HomeLayout.preset() => HomeLayout([for (final k in homeRoomKinds.take(4)) k]);

  final List<RoomPlan> rooms;

  static const fewest = 3, most = 5;

  Map<String, dynamic> toJson() => {
        'rooms': [for (final r in rooms) {'kind': r.id, 'furniture': r.furniture}],
      };

  static HomeLayout fromJson(dynamic j) {
    if (j is! Map || j['rooms'] is! List) return HomeLayout.preset();
    final out = <RoomPlan>[];
    for (final r in j['rooms'] as List) {
      if (r is! Map) continue;
      final kind = homeRoomKinds.where((k) => k.id == r['kind']).firstOrNull;
      final f = r['furniture'];
      if (kind == null || f is! List || f.length != 4 || out.any((o) => o.id == kind.id)) continue;
      if (!f.every((x) => x is String && homeCatalog.contains(x))) continue;
      out.add(kind.withFurniture([for (final x in f) x as String]));
    }
    return out.length >= fewest && out.length <= most ? HomeLayout(out) : HomeLayout.preset();
  }
}

/// A thing the child hid itself (自己藏, 大), asked about the next time the app opens.
class Hidden {
  const Hidden(this.palace, this.room, this.slot, this.furniture, this.thing, this.day);

  final Palace palace;

  /// The room's id and the slot, and what furniture was there (to see it is still the same).
  final String room;
  final int slot;
  final String furniture;
  final String thing;
  final String day;

  Map<String, dynamic> toJson() => {'palace': palace.name, 'room': room, 'slot': slot, 'furniture': furniture, 'thing': thing, 'day': day};

  static Hidden? fromJson(dynamic j) {
    if (j is! Map) return null;
    final p = Palace.values.asNameMap()[j['palace']];
    final s = j['slot'];
    if (p == null || j['room'] is! String || s is! int || s < 0 || s > 3 || j['furniture'] is! String || j['day'] is! String) return null;
    if (thingById('${j['thing']}') == null || !furnitureData.containsKey(j['furniture'])) return null;
    return Hidden(p, j['room'] as String, s, j['furniture'] as String, j['thing'] as String, j['day'] as String);
  }
}

/// One round played (for parent mode's gentle progress): its day, level, how many things, peeks.
class RoundLog {
  const RoundLog(this.day, this.level, this.n, this.peeks);

  final String day;
  final Level level;
  final int n;
  final int peeks;

  Map<String, dynamic> toJson() => {'day': day, 'level': level.name, 'n': n, 'peeks': peeks};

  static RoundLog? fromJson(dynamic j) {
    if (j is! Map || j['day'] is! String || Days.parse(j['day'] as String) == null) return null;
    final l = Level.values.asNameMap()[j['level']], n = j['n'], p = j['peeks'];
    if (l == null || n is! int || p is! int || n < 1 || n > 6 || p < 0) return null;
    return RoundLog(j['day'] as String, l, n, math.min(p, n));
  }
}

/// 輕鬆記得住 (docs/design.md 「家長模式」): a round with no peek remembers its number; the most
/// both of the last two rounds at a number remembered is 「輕鬆」, the most any did is 「有時候」.
class Remembered {
  const Remembered(this.easy, this.sometimes);

  final int? easy;
  final int? sometimes;

  static Remembered of(Iterable<RoundLog> rounds) {
    final byN = <int, List<RoundLog>>{};
    for (final r in rounds) {
      byN.putIfAbsent(r.n, () => []).add(r);
    }
    int? easy, some;
    for (final e in byN.entries) {
      final last = e.value.length >= 2 ? e.value.sublist(e.value.length - 2) : e.value;
      if (last.length == 2 && last.every((r) => r.peeks == 0)) easy = math.max(easy ?? 0, e.key);
      if (e.value.any((r) => r.peeks == 0)) some = math.max(some ?? 0, e.key);
    }
    return Remembered(easy, some != null && (easy == null || some > easy) ? some : null);
  }
}

/// A 回真實生活 card taken (「好！」 or 「我們做了」), for parent mode's diary.
class DiaryEntry {
  const DiaryEntry(this.card, this.day, {this.done = false});

  final String card;
  final String day;
  final bool done;

  Map<String, dynamic> toJson() => {'card': card, 'day': day, 'done': done};

  static DiaryEntry? fromJson(dynamic j) {
    if (j is! Map || j['card'] is! String || cardById(j['card'] as String) == null) return null;
    if (j['day'] is! String || Days.parse(j['day'] as String) == null) return null;
    return DiaryEntry(j['card'] as String, j['day'] as String, done: j['done'] == true);
  }
}

/// What was played today (parent mode).
class DayLog {
  const DayLog(this.day, {this.seconds = 0});

  final String day;
  final int seconds;

  Map<String, dynamic> toJson() => {'day': day, 'seconds': seconds};

  static DayLog? fromJson(dynamic j) {
    if (j is! Map || j['day'] is! String || Days.parse(j['day'] as String) == null) return null;
    final s = j['seconds'];
    return DayLog(j['day'] as String, seconds: s is int && s > 0 ? s : 0);
  }
}

abstract final class Days {
  static String key(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static DateTime? parse(String k) {
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(k);
    if (m == null) return null;
    final d = DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
    return key(d) == k ? d : null;
  }

  static int number(DateTime d) => DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(2000)).inDays;

  /// Whether [day] is within the [days] days up to [now] (today counts).
  static bool within(String day, DateTime now, int days) {
    final d = parse(day);
    if (d == null) return false;
    final ago = number(now) - number(d);
    return ago >= 0 && ago < days;
  }
}

/// The sitting going on when the app was last in sight (docs/design.md 「每次玩多久」): the play
/// time used so far, and when. Opened again within [goesOn], it goes on; later it is a new sitting.
class Sitting {
  const Sitting(this.used, this.seen);

  final Duration used;
  final DateTime seen;

  static const goesOn = Duration(minutes: 10);

  /// When the sitting began, opened again at [now]. A clock moved back gives no extra time.
  DateTime? startAt(DateTime now) => now.difference(seen) >= goesOn ? null : now.subtract(used);

  Map<String, dynamic> toJson() => {'used': used.inSeconds, 'seen': seen.toIso8601String()};

  static Sitting? fromJson(dynamic j) {
    if (j is! Map || j['used'] is! int || j['seen'] is! String) return null;
    final seen = DateTime.tryParse(j['seen'] as String);
    if (seen == null) return null;
    return Sitting(Duration(seconds: math.max(0, math.min(j['used'] as int, 24 * 3600))), seen);
  }
}

/// The parent gate's wrong answers (kept): three in a row and it waits 1 minute, then 5, then 15.
class GateLock {
  const GateLock({this.misses = 0, this.waits = 0, this.since});

  final int misses;
  final int waits;
  final DateTime? since;

  static const maxMisses = 3;
  static const lengths = [Duration(minutes: 1), Duration(minutes: 5), Duration(minutes: 15)];

  Duration get length => lengths[(waits - 1).clamp(0, lengths.length - 1)];

  /// Waiting at [now]. A clock moved back (before the wait began) is no wait.
  bool locked(DateTime now) {
    final s = since;
    if (s == null) return false;
    final d = now.difference(s);
    return !d.isNegative && d < length;
  }

  Duration left(DateTime now) => locked(now) ? since!.add(length).difference(now) : Duration.zero;

  GateLock miss(DateTime now) => misses + 1 >= maxMisses ? GateLock(waits: math.min(waits + 1, 99), since: now) : GateLock(misses: misses + 1, waits: waits, since: since);

  Map<String, dynamic> toJson() => {'misses': misses, 'waits': waits, if (since != null) 'since': since!.toIso8601String()};

  static GateLock fromJson(dynamic j) {
    if (j is! Map) return const GateLock();
    final m = j['misses'], w = j['waits'], s = j['since'];
    return GateLock(misses: m is int ? m.clamp(0, maxMisses - 1) : 0, waits: w is int ? w.clamp(0, 99) : 0, since: s is String ? DateTime.tryParse(s) : null);
  }
}

/// Everything kept on the phone. One small file (store.dart).
class Game {
  const Game({
    this.settings = const Settings(),
    this.setUp = true,
    this.paces = const {},
    this.rounds = const [],
    this.words = const {},
    this.visited = const {},
    this.home,
    this.hidden = const [],
    this.nextCard = 0,
    this.diary = const [],
    this.today,
    this.restSince,
    this.sitting,
    this.gate = const GateLock(),
  });

  /// A phone that never played: the parent chooses the child's age first.
  static const fresh = Game(setUp: false);

  final Settings settings;

  /// The age was chosen (the first time the app opens).
  final bool setUp;

  /// The right number of things at each level.
  final Map<Level, Pace> paces;

  /// The rounds played lately (oldest first).
  final List<RoundLog> rounds;

  /// Position words said each day (parent mode: 常說的方位詞).
  final Map<String, Map<Word, int>> words;

  /// Palaces played (a nut at their door on the map: only a decoration, never fewer).
  final Set<Palace> visited;

  /// 「我的家」 as arranged (null: the preset apartment).
  final HomeLayout? home;

  /// What the child hid itself, asked about the next time the app opens.
  final List<Hidden> hidden;
  final int nextCard;
  final List<DiaryEntry> diary;
  final DayLog? today;
  final DateTime? restSince;
  final Sitting? sitting;
  final GateLock gate;

  static const restLength = Duration(hours: 1);
  static const maxDiary = 60, maxRounds = 120, wordDays = 14;

  /// Resting at [now]. A clock moved back to before the rest began is still the rest (RestGuard
  /// then starts its hour again from now, so it never ends early and never locks the app).
  bool resting(DateTime now) {
    final since = restSince;
    if (since == null) return false;
    return now.difference(since) < restLength;
  }

  Game copyWith({
    Settings? settings,
    bool? setUp,
    Map<Level, Pace>? paces,
    List<RoundLog>? rounds,
    Map<String, Map<Word, int>>? words,
    Set<Palace>? visited,
    HomeLayout? home,
    List<Hidden>? hidden,
    int? nextCard,
    List<DiaryEntry>? diary,
    DayLog? today,
    DateTime? restSince,
    bool clearRest = false,
    Sitting? sitting,
    bool clearSitting = false,
    GateLock? gate,
  }) =>
      Game(
        settings: settings ?? this.settings,
        setUp: setUp ?? this.setUp,
        paces: paces ?? this.paces,
        rounds: rounds ?? this.rounds,
        words: words ?? this.words,
        visited: visited ?? this.visited,
        home: home ?? this.home,
        hidden: hidden ?? this.hidden,
        nextCard: nextCard ?? this.nextCard,
        diary: diary ?? this.diary,
        today: today ?? this.today,
        restSince: clearRest ? null : (restSince ?? this.restSince),
        sitting: clearSitting ? null : (sitting ?? this.sitting),
        gate: gate ?? this.gate,
      );

  /// New settings. A new level clears what the child hid (its places may not be in the new level).
  Game withSettings(Settings s) => copyWith(settings: s, hidden: s.level != settings.level ? const [] : hidden);

  // ---- the palaces' rooms

  HomeLayout get homeLayout => home ?? HomeLayout.preset();

  /// [p]'s rooms, in route order (「我的家」 as a parent arranged it).
  List<RoomPlan> roomsOf(Palace p) => p == Palace.home ? homeLayout.rooms : palaceRooms[p]!;

  /// 「我的家」 arranged anew: things hidden in a room that changed (or went) are forgotten.
  Game withHome(HomeLayout h) {
    bool keep(Hidden x) {
      if (x.palace != Palace.home) return true;
      final before = homeLayout.rooms.where((r) => r.id == x.room).firstOrNull;
      final after = h.rooms.where((r) => r.id == x.room).firstOrNull;
      return before != null && after != null && before.same(after);
    }

    return copyWith(home: h, hidden: [for (final x in hidden) if (keep(x)) x]);
  }

  // ---- the right number of things

  Pace paceOf(Level l) => paces[l] ?? Pace.start(l);

  /// How many things the next round has.
  int countFor(Mode mode) {
    final l = settings.level;
    final c = settings.adapt ? paceOf(l).clampTo(l) : (settings.fixed ?? paceOf(l).count).clamp(Level.least, l.most);
    return mode == Mode.route ? routeStops(l, c) : (mode == Mode.self ? SelfHide.most : c);
  }

  /// 小小 hides 下面 too, once it is easy at three.
  bool easyNow() => paceOf(settings.level).easyAtMost(settings.level);

  /// A round of [n] things with [peeks] peeks was played to the end at [now] in [p].
  Game finished(Palace p, Mode mode, int n, int peeks, List<Word> said, DateTime now) {
    final l = settings.level;
    final day = Days.key(now);
    final paced = mode == Mode.self || !settings.adapt ? paces : {...paces, l: paceOf(l).after(l, n, peeks)};
    final logs = mode == Mode.self ? rounds : [...rounds, RoundLog(day, l, n, peeks)];
    return copyWith(
      paces: paced,
      rounds: logs.skip(math.max(0, logs.length - maxRounds)).toList(),
      visited: {...visited, p},
      words: _withWords(said, now),
    );
  }

  Map<String, Map<Word, int>> _withWords(List<Word> said, DateTime now) {
    final day = Days.key(now);
    final out = <String, Map<Word, int>>{
      for (final e in words.entries)
        if (Days.within(e.key, now, wordDays)) e.key: e.value,
    };
    final m = {...?out[day]};
    for (final w in said) {
      m[w] = math.min(9999, (m[w] ?? 0) + 1);
    }
    if (m.isNotEmpty) out[day] = m;
    return out;
  }

  /// The words said in the last [days] days, most first.
  List<(Word, int)> wordsSaid(DateTime now, {int days = 7}) {
    final sum = <Word, int>{};
    for (final e in words.entries) {
      if (!Days.within(e.key, now, days)) continue;
      for (final w in e.value.entries) {
        sum[w.key] = (sum[w.key] ?? 0) + w.value;
      }
    }
    final list = [for (final e in sum.entries) (e.key, e.value)]..sort((a, b) => b.$2 != a.$2 ? b.$2 - a.$2 : a.$1.index - b.$1.index);
    return list;
  }

  /// 輕鬆記得住 this week, and the week before.
  (Remembered, Remembered) remembered(DateTime now) {
    final thisWeek = [for (final r in rounds) if (Days.within(r.day, now, 7)) r];
    final lastWeek = [for (final r in rounds) if (Days.within(r.day, now, 14) && !Days.within(r.day, now, 7)) r];
    return (Remembered.of(thisWeek), Remembered.of(lastWeek));
  }

  // ---- 自己藏

  /// The child hid [items] (slot, furniture, thing) in [room] of [p]: kept for next time, at most
  /// three, the newest.
  Game hide(Palace p, String room, List<(int, String, String)> items, DateTime now) {
    final day = Days.key(now);
    final list = [...hidden, for (final (slot, f, t) in items) Hidden(p, room, slot, f, t, day)];
    return copyWith(hidden: list.skip(math.max(0, list.length - SelfHide.most)).toList());
  }

  /// What to ask about the next time the app opens (docs/design.md 「自己藏」): only at 大 with 自己藏
  /// on, only places still the same, at most three.
  List<Hidden> toAsk() {
    if (settings.level != Level.big || !settings.modeOn(Mode.self)) return const [];
    return [
      for (final h in hidden)
        if (settings.enabled(h.palace) && _stillThere(h)) h,
    ].take(SelfHide.most).toList();
  }

  bool _stillThere(Hidden h) {
    final room = roomsOf(h.palace).where((r) => r.id == h.room).firstOrNull;
    return room != null && h.slot < room.furniture.length && room.furniture[h.slot] == h.furniture;
  }

  /// A hidden thing was asked about (found, or peeked at): it is not asked again.
  Game asked(Hidden h) => copyWith(hidden: [for (final x in hidden) if (!identical(x, h) && !(x.thing == h.thing && x.room == h.room && x.slot == h.slot && x.palace == h.palace)) x]);

  // ---- 回真實生活

  LifeCard cardFor(Level level) {
    final cards = cardsFor(level);
    return cards[nextCard % cards.length];
  }

  Game cardShown() => copyWith(nextCard: (nextCard + 1) % 1000);

  /// The rest's card for the day.
  static LifeCard restCard(DateTime now, Level level) {
    final cards = cardsFor(level);
    return cards[Days.number(now) % cards.length];
  }

  /// 「好！」 or 「我們做了」 for [card] shown on [day] (once a day per card).
  Game keep(LifeCard card, String day, {bool done = false}) {
    if (diary.any((e) => e.card == card.id && e.day == day)) return this;
    final list = [...diary, DiaryEntry(card.id, day, done: done)];
    return copyWith(diary: list.skip(math.max(0, list.length - maxDiary)).toList());
  }

  Game tick(int i, bool done) {
    if (i < 0 || i >= diary.length) return this;
    final e = diary[i];
    return copyWith(diary: [...diary]..[i] = DiaryEntry(e.card, e.day, done: done));
  }

  // ---- today

  DayLog log(DateTime now) {
    final d = today;
    return d != null && d.day == Days.key(now) ? d : DayLog(Days.key(now));
  }

  Game played(DateTime now, int seconds) {
    final d = log(now);
    return copyWith(today: DayLog(d.day, seconds: d.seconds + seconds));
  }

  Game rest(DateTime now) => copyWith(restSince: now, clearSitting: true);

  Game playOn() => copyWith(clearRest: true, clearSitting: true);

  Map<String, dynamic> toJson() => {
        'version': 1,
        'settings': settings.toJson(),
        'setUp': setUp,
        'paces': {for (final e in paces.entries) e.key.name: e.value.toJson()},
        'rounds': [for (final r in rounds) r.toJson()],
        'words': {
          for (final e in words.entries) e.key: {for (final w in e.value.entries) w.key.name: w.value},
        },
        'visited': [for (final p in Palace.values) if (visited.contains(p)) p.name],
        if (home != null) 'home': home!.toJson(),
        'hidden': [for (final h in hidden) h.toJson()],
        'nextCard': nextCard,
        'diary': [for (final e in diary) e.toJson()],
        if (today != null) 'today': today!.toJson(),
        if (restSince != null) 'restSince': restSince!.toIso8601String(),
        if (sitting != null) 'sitting': sitting!.toJson(),
        'gate': gate.toJson(),
      };

  /// Reads a saved game; anything broken or unknown is left out. Nothing saved: a fresh phone.
  factory Game.fromJson(Map<String, dynamic>? j) {
    if (j == null) return Game.fresh;
    final pa = j['paces'], ro = j['rounds'], wo = j['words'], vi = j['visited'], hi = j['hidden'], di = j['diary'], nc = j['nextCard'], rest = j['restSince'];
    return Game(
      settings: Settings.fromJson(j['settings'] is Map ? (j['settings'] as Map).cast<String, dynamic>() : const {}),
      setUp: j['setUp'] != false,
      paces: {
        if (pa is Map)
          for (final l in Level.values)
            if (Pace.fromJson(pa[l.name]) case final p?) l: Pace(p.count.clamp(Level.least, l.most), p.easyRun),
      },
      rounds: () {
        final list = [
          if (ro is List)
            for (final r in ro) ?RoundLog.fromJson(r),
        ];
        return list.skip(math.max(0, list.length - maxRounds)).toList();
      }(),
      words: {
        if (wo is Map)
          for (final e in wo.entries)
            if (e.key is String && Days.parse(e.key as String) != null && e.value is Map)
              e.key as String: {
                for (final w in (e.value as Map).entries)
                  if (Word.values.asNameMap()[w.key] case final word? when w.value is int && (w.value as int) > 0) word: math.min(9999, w.value as int),
              },
      },
      visited: {
        if (vi is List)
          for (final n in vi) ?Palace.values.asNameMap()[n],
      },
      home: j['home'] == null ? null : HomeLayout.fromJson(j['home']),
      hidden: [
        if (hi is List)
          for (final h in hi) ?Hidden.fromJson(h),
      ].take(SelfHide.most).toList(),
      nextCard: nc is int && nc >= 0 ? nc % 1000 : 0,
      diary: () {
        final list = [
          if (di is List)
            for (final e in di) ?DiaryEntry.fromJson(e),
        ];
        return list.skip(math.max(0, list.length - maxDiary)).toList();
      }(),
      today: DayLog.fromJson(j['today']),
      restSince: rest is String ? DateTime.tryParse(rest) : null,
      sitting: Sitting.fromJson(j['sitting']),
      gate: GateLock.fromJson(j['gate']),
    );
  }
}
