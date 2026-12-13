import '../core/content.dart';
import '../core/game.dart';
import '../core/seasons.dart';
import '../core/speech.dart';

/// Everything the app says and shows, in Traditional Chinese (Taiwan). Lines the voice says have
/// their numbers in characters (Say), never digits.
abstract final class Strings {
  static const appName = '記憶小宮殿';

  // The first time: a parent chooses the age.
  static const helloTitle = '你好！我是松果';
  static const helloAsk = '請爸爸媽媽選小朋友的年齡';
  static const helloNote = '之後可以在家長模式改。';
  static const helloSay = '你好！我是松果，我最會藏東西了！';

  // The map (home).
  static const hello = '我是松果！今天去哪裡藏東西？';
  static const where = '今天去哪裡藏東西？';
  static const chirp = '吱吱！我是松果。';
  static const lockedPalace = '這裡還沒開門喔。';
  static const parent = '家長';
  static const home = '回地圖';
  static const again = '再聽一次';
  static const back = '回去';
  static const close = '關起來';
  static String pickMode(Palace p) => '在${p.zh}要玩什麼？';

  // A round.
  static String title(Palace p, RoomPlan? r) => r == null ? p.zh : '${p.zh}・${r.zh}';
  static const hideIntro = '看好囉！我要把東西藏起來。';
  static const routeIntro = '跟著我走一圈，每一站藏一樣東西。';
  static String bringOut(Thing t) => '${Say.one(t)}！';
  static const remember = '要記住';
  static const rememberAsk = '記住了嗎？記住了就按「記住了！」';
  static const remembered = '記住了！';
  static const lightsOut = '關燈囉！大家躲起來了。';
  static const foundRow = '找回來';
  static const basketRow = '帶回來了';
  static const hmm = '咦？再想想看。';
  static const oops = '我也忘了，偷看一下好了！';
  static const peekDoor = '門開了一點點，看到了嗎？';
  static const peekLight = '那邊亮亮的，看到了嗎？';
  static const nextStop = '下一站是哪裡？';
  static const stopHere = '下一站在這裡！';
  static const allFound = '全部找回來了！謝謝你幫我想起來！';
  static const askAgain = '剛剛偷看的，再想一次：';
  static const playAgain = '再玩一次';
  static const ok = '好！';
  static const later = '下次';
  static const weDid = '我們做了';
  static const lifeTitle = '回真實生活';
  static const keepIt = '好！記得去做做看喔！';

  // 少了什麼？ and 誰換位置了？
  static const lookIntro = '看清楚房間裡有什麼喔！';
  static const lookSwapIntro = '看清楚，每樣東西在哪裡喔！';
  static const blink = '閉上眼睛……關燈囉！';
  static const missingAsk = '燈亮了！少了什麼呢？';
  static const swapAsk = '燈亮了！有兩樣東西偷偷換位置了，是誰呢？';
  static const swapMore = '還有誰？';
  static const notMoved = '咦？這個沒有動喔。';
  static const missingClue = '看看房間，哪裡空空的？';
  static const swapClue = '換位置的東西在跳一跳喔！';
  static const peekBefore = '我也忘了，看一下剛剛的樣子！';
  static const before = '剛剛';
  static const wasHere = '它剛剛在這裡！';
  static const missingDone = '全部回來了！你記得整個房間耶！';
  static const swapDone = '全部回到原來的地方了！你的眼睛好厲害！';

  // 明天還記得嗎？
  static const selfIntro = '藏一樣給明天的你！選一樣東西，再點你想藏的地方。';
  static const selfIntroMany = '藏東西給明天的你！選一樣東西，再點你想藏的地方。';
  static const selfPickFirst = '先選一樣東西喔！';
  static const selfTaken = '這裡已經有東西了，換一個地方吧！';
  static const selfDone = '藏好了！明天見面我會問你喔！';

  // The question the next day.
  static const askTitle = '又見面了！';
  static const askIntro = '又見面了！我們昨天藏了東西，你還記得嗎？';
  static const askDone = '你記了一整天耶！好厲害！';
  static String askRoom(Palace p, RoomPlan r) => '${p.zh}・${r.zh}';

  // The rest.
  static const restTitle = '換你去做了！';
  static const restLine = '去找找家裡的東西放在哪裡吧！';
  static const restSay = '松果要睡覺了。換你去做了！去找找家裡的東西放在哪裡吧！';
  static const restParent = '請爸爸媽媽解開';

  // The parent gate.
  static const callParent = '請爸爸媽媽來';
  static const parentGateTitle = '家長關卡';
  static String gateQuestion(String a, String b) => '$a 加 $b 等於多少？';
  static String gateWait(int s) => '答錯太多次了，請等 ${s ~/ 60} 分 ${s % 60} 秒再試。';
  static const gateRules = '答對才能進家長模式。';
  static const wrongAnswer = '不對喔，換一題。';
  static const backspace = '刪掉';
  static const cancel = '取消';

  // Parent mode.
  static const parentTitle = '家長模式';
  static const levelTitle = '難度（小朋友的年齡）';
  static String levelLine(Level l) => '${l.zh}（${l.ages}）';
  static const levelNote = '小小：只用點、一個房間、兩三樣東西，點錯一次就偷看。中：一兩個房間，有照路線走、誰換位置了，有時候一樣家具有兩個地方（床上面、床底下）。大：兩到四個房間，牆上多一個位置（架子、相框、時鐘）。換難度會清掉小朋友藏給明天、還沒問的東西。';
  static const playTime = '每次玩多久';
  static String minutes(int m) => '$m 分鐘';
  static const playTimeNote = '國健署建議：2 歲以上每天看螢幕不超過 1 小時。時間到了，正在玩的那一輪可以玩完（最多再 2 分鐘），然後松果去睡覺。';
  static const resting = '現在是休息時間。';
  static const playOn = '讓小朋友繼續玩';
  static const countTitle = '一輪幾樣東西';
  static const adapt = '數量自己慢慢加';
  static const adaptNote = '從 2 樣開始，記得輕鬆才多一樣；偷看很多就少一樣。不告訴小朋友，也不會出現「升級」。';
  static String fixedCount(int n) => '$n 樣';
  static const fixedNote = '關掉「自己慢慢加」時，每輪固定這麼多樣。';
  static const modesTitle = '玩法';
  static const modesNote = '關掉的玩法不會出現。「誰換位置了」和「照路線走」從「中」開始。「明天還記得嗎」是小朋友自己藏，過了半夜第一次打開時松果才問；三天沒問就清掉。';
  static String modeLevel(Mode m) => m.from == Level.small ? m.zh : '${m.zh}（${m.from.zh}起）';
  static const palacesTitle = '宮殿';
  static const palacesNote = '關掉的宮殿不會在地圖上出現（我的家一定留著）。';
  static const silly = '好笑的樣子';
  static const sillyNote = '香蕉在鞋櫃裡面睡覺、小鴨在冰箱裡面發抖……好笑和一般的大約一半一半。關掉就只是放著。';
  static const leftRight = '左邊、右邊';
  static const leftRightNote = '只在大難度。打開後「旁邊」會說成左邊或右邊，畫面上一定有箭頭。';
  static const leftRightOff = '只有大難度才有。';
  static const cards = '回真實生活卡';
  static const cardsNote = '每輪玩完和休息時出一張，帶小朋友把練習帶回生活裡。';
  static const allCards = '全部 30 張卡片';
  static const helpTitle = '設定';
  static const soundTitle = '聲音';
  static const voice = '松果說話';
  static const slow = '說慢一點';
  static const music = '音樂';
  static const effects = '音效';
  static const progressTitle = '最近一週（溫和的進度）';
  static String rememberedLine(Remembered now, Remembered before) {
    if (now.easy == null && now.sometimes == null) return '這週還沒有玩完一輪。';
    final a = now.easy != null ? '輕鬆記得住 ${now.easy} 樣' : '還在熟悉中';
    final b = now.sometimes != null ? '；有時候 ${now.sometimes} 樣' : '';
    final c = before.easy != null ? '（上週是 ${before.easy} 樣）' : '';
    return '$a$b$c';
  }

  static const progressNote = '一輪裡一次都沒偷看，就算記得住這個數量；最近兩次都記得住的最多樣數是「輕鬆記得住」。不是分數，也不和別人比。';
  static const wordsTitle = '常說的方位詞';
  static const wordsEmpty = '這週還沒有。';
  static String today(int minutes) => '今天玩了 $minutes 分鐘。';
  static String visited(Iterable<Palace> ps) => ps.isEmpty ? '還沒有去過宮殿。' : '去過：${ps.map((p) => p.zh).join('、')}';
  static String pending(int n) => n == 0 ? '' : '小朋友藏了 $n 樣給明天，過了半夜第一次打開時松果會問。';
  static const diaryTitle = '我們做了（回真實生活）';
  static const diaryEmpty = '還沒有。玩完一輪按「好！」或休息時按「我們做了」，會記在這裡。';
  static const arrangeTitle = '排「我的家」';
  static const arrangeButton = '排「我的家」';
  static const arrangeNote = '照家裡的樣子排：先依走路的順序點 3～5 個房間，再替每個位置選家具（31 樣，沒有相機，用現成的家具）。排好的家和真的家對得起來，回真實生活時可以說「就像 APP 裡的鞋櫃」。改了房間，小朋友在那個房間藏給明天的東西會清掉。';
  static const arrangeRooms = '1. 房間和走的順序（3～5 間）';
  static String arrangeSlots(String room) => '2. $room裡有什麼（從左到右）';
  static String slotName(int i) => const ['左邊', '中間偏左', '中間偏右', '右邊'][i];
  static const arrangeSave = '好了';
  static const arrangeReset = '換回預設的公寓';
  static String hides(FurnitureData f) => f.second == null ? '藏在${f.word.zh}' : '藏在${f.word.zh}、${f.second!.word.zh}';
  static const fullVersion = '完整版';
  static const fullNote = '免費版只有「我的家」，玩「在哪裡？」「這裡有什麼？」「少了什麼？」，也有四季和天氣。完整版：阿嬤家、動物園、城堡、海底、夜市，照路線走一圈、誰換位置了、明天還記得嗎、排我的家。購買只在這裡（測試版先全部打開）。';
  static const fullSwitch = '完整版（測試用）';
  // 四季和天氣.
  static const seasonsTitle = '四季和天氣';
  static const seasonsNote = '只換房間的背景：晴天、下雨、下雪、過年（春聯、燈籠）。跟著日子時，農曆過年前後兩週是過年；12～2 月偶爾下雪（台灣很少下雪，當成好玩的冬天）；其他時候大多晴天、偶爾下雨。家具、藏的地方和東西都一樣，不會變難。';

  static String seasonsToday(Weather w) => '今天是${w.zh}。';

  // 家長看進步.
  static const growTitle = '看進步';
  static const growButton = '看進步（這個月和上個月）';
  static const growNote = '只存在這支手機裡，小朋友看不到，也不會通知。不是分數，也不和別人比。';
  static String growChart(int month) => '$month 月：一次記得住幾樣（沒偷看）';
  static String growLine(int? now, int? before, int month, int lastMonth) {
    if (now == null && before == null) return '這兩個月還沒有玩完一輪「在哪裡、這裡有什麼、照路線走」。';
    final a = now == null ? '$month 月還沒有玩' : '$month 月常常記得住 $now 樣';
    final b = before == null ? '' : '（$lastMonth 月常常 $before 樣）';
    return '$a$b';
  }

  static const growChartNote = '每個點是玩過的一天：那天一輪裡一次都沒偷看、記得最多的樣數。灰色是上個月。';
  static const growLegendNow = '這個月';
  static const growLegendBefore = '上個月';
  static const peekTitle = '這個月比較常找不到的方位詞';
  static const peekEmpty = '這個月都找得到，沒有偷看。';
  static String peekCount(int n) => '偷看 $n 次';
  static String peekWord(Word w) => '「${w.zh}」還在練習';
  static String tip(Word w) => switch (w) {
        Word.inside => '在家試試看：把小東西放進杯子裡面、盒子裡面，一起說「在裡面！」',
        Word.on => '在家試試看：把熊熊放在椅子上面、書上面，一起說「在上面！」',
        Word.under => '在家試試看：把小車藏在桌子下面、毯子下面，一起說「在下面！」',
        Word.beside => '在家試試看：請小朋友站在沙發旁邊、媽媽旁邊，一起說「在旁邊！」',
        Word.behind => '在家試試看：把襪子藏在枕頭後面，一起說「在後面！」',
        Word.front => '在家試試看：把鞋子排在門前面，一起說「在前面！」',
        Word.middle => '在家試試看：三個杯子排一排，把球放在中間那個，一起說「在中間！」',
        Word.left || Word.right => '在家試試看：左手拿蘋果、右手拿香蕉，換手再說一次。',
      };

  static const about = '關於';
  static const privacy = '記憶小宮殿不連網、不定位、沒有廣告、沒有帳號，也不要任何權限（不用相機、不用麥克風）。所有紀錄只存在這支手機裡，不會備份或傳出去。';
  static String version(String v) => '版本 $v';
}
