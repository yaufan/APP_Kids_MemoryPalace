import 'content.dart';
import 'rounds.dart';

/// What 松果 says (docs/design.md 「語音」): short lines, the position word at the end of the place
/// and said every time a thing is found. Numbers are written in characters, so the phone's voice
/// never reads a digit.
abstract final class Say {
  static const _digits = ['零', '一', '二', '三', '四', '五', '六', '七', '八', '九', '十'];

  /// 1 一, 2 二 … 10 十 (a stop's number: 第二站).
  static String count(int n) => n >= 0 && n <= 10 ? _digits[n] : '$n';

  /// Before a measure word, 2 is 兩.
  static String amount(int n) => n == 2 ? '兩' : count(n);

  /// 「一根香蕉」.
  static String one(Thing t) => '一${t.unit}${t.zh}';

  /// Where a thing is: 「鞋櫃裡面」.
  static String place(HidePlace f, Word w) => '${f.zh}${w.zh}';

  /// The thing hidden, plain or silly: 「香蕉在鞋櫃裡面。」「香蕉在鞋櫃裡面睡覺！」「皮球躲在盆栽後面！」
  static String hidden(Thing t, HidePlace f, Word w, Pose p) => switch (p) {
        Pose.none => '${t.zh}在${place(f, w)}。',
        Pose.peek => '${t.zh}躲在${place(f, w)}！',
        _ => '${t.zh}在${place(f, w)}${p.zh}！',
      };

  /// Found: 「對！香蕉在鞋櫃裡面！」 (the word said again, every time).
  static String found(Thing t, HidePlace f, Word w) => '對！${t.zh}在${place(f, w)}！';

  static String whereIs(Thing t) => '${t.zh}在哪裡？';

  /// 這裡有什麼？: 「沙發上面是什麼？」; 大 sometimes asks it the other way: 「誰在沙發旁邊？」
  static String whatIs(HidePlace f, Word w, {bool who = false}) => who ? '誰在${place(f, w)}？' : '${place(f, w)}是什麼？';

  static String notHere(Thing t) => '${t.zh}不在這裡。';

  /// A hint after the first miss (中 and 大): the room, a door, or the word.
  static String clue(Thing t, {String? room, bool door = false, Word? word}) {
    if (room != null) return '${t.zh}在$room喔！';
    if (door) return '${t.zh}在有門的地方喔！';
    return '${t.zh}在東西的${word!.zh}喔！';
  }

  /// The route: 「第三站：電鍋。這裡藏了什麼？」
  static String stop(int i, HidePlace f) => '第${count(i + 1)}站：${f.zh}。這裡藏了什麼？';

  /// The things brought back, in order: 「香蕉、襪子、小鴨！」
  static String inOrder(List<Thing> ts) => '照順序念一次：${ts.map((t) => t.zh).join('、')}！';

  /// 明天還記得嗎？: how long ago a thing was hidden (1 昨天, 2 前天, more 「三天前」).
  static String daysAgo(int days) => switch (days) { <= 1 => '昨天', 2 => '前天', _ => '${count(days)}天前' };

  /// 「昨天藏的蘋果在哪裡呢？」
  static String askHidden(Thing t, int days) => '${daysAgo(days)}藏的${t.zh}在哪裡呢？';

  /// 少了什麼？ found: 「對！少了小鴨！」
  static String missingFound(Thing t) => '對！少了${t.zh}！';

  /// 少了什麼？ at 大: 「小鴨剛剛在哪裡？」
  static String wasWhere(Thing t) => '${t.zh}剛剛在哪裡？';

  /// Back where it was: 「小鴨回到沙發上面了！」
  static String backTo(Thing t, HidePlace f, Word w) => '${t.zh}回到${place(f, w)}了！';

  /// 誰換位置了？ one found: 「對！帽子換位置了！」
  static String swapOne(Thing t) => '對！${t.zh}換位置了！';

  /// Both found: 「帽子和蘋果換回來了！」
  static String swapBack(Thing a, Thing b) => '${a.zh}和${b.zh}換回來了！';

  /// Whether [line] has a digit in it (the voice must never get one).
  static bool hasDigit(String line) => RegExp(r'[0-9０-９]').hasMatch(line);
}
