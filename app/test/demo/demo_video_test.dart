// Records a demo video of 記憶小宮殿 being played: a scripted child (a white
// dot where the finger is) with a caption under the phone screen; the music
// and sounds the app asked for are written down and mixed in afterwards by
// tools/demo_audio.py.
//
//   flutter test test/demo/demo_video_test.dart --dart-define=DEMO=true
//   python3 ../tools/demo_audio.py
//
// Needs ffmpeg; writes build/demo/demo.mp4, chapters.txt and sounds.txt.
// Skipped in normal test runs.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memory_palace/app/app.dart';
import 'package:memory_palace/app/strings.dart';
import 'package:memory_palace/core/content.dart';
import 'package:memory_palace/features/play/play_screen.dart';
import 'package:memory_palace/core/game.dart';
import 'package:memory_palace/core/seasons.dart';
import 'package:memory_palace/core/providers.dart';
import 'package:memory_palace/core/sounds.dart';
import 'package:memory_palace/core/store.dart';
import 'package:memory_palace/core/voice.dart';
import 'package:memory_palace/features/parent/parent_gate.dart';

import '../helpers.dart' show loadFonts;
import '../play.dart';

const _phone = Size(390, 844);
const _captionHeight = 84.0;
const _fps = 10;
const _demo = bool.fromEnvironment('DEMO');

/// The music and the sounds asked for, with the frame they were asked at.
class _Recording implements Sounds {
  _Recording(this.frame);

  final int Function() frame;
  final lines = <String>[];
  final _holders = MusicHolders();
  Music? _playing;

  @override
  set music(bool on) {}

  @override
  set effects(bool on) {}

  @override
  void play(String sfx) => lines.add('${frame()} sfx $sfx');

  @override
  void hold(Object owner, Music? music) {
    _holders.hold(owner, music);
    _changed();
  }

  @override
  void release(Object owner) {
    _holders.release(owner);
    _changed();
  }

  void _changed() {
    final now = _holders.current;
    if (now == _playing) return;
    _playing = now;
    lines.add('${frame()} music ${now?.file ?? '-'}');
  }
}

void main() {
  testWidgets('demo video', skip: !_demo, (tester) async {
    await tester.runAsync(loadFonts);
    tester.view.physicalSize = Size(_phone.width * 3, (_phone.height + _captionHeight) * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    var frameCount = 0;
    var now = DateTime(2026, 12, 12, 10);
    final track = _Recording(() => frameCount);
    final finger = ValueNotifier<Offset?>(null);
    final caption = ValueNotifier<String>('');
    // A new generation is the app closed and opened again (the question about last time).
    final generation = ValueNotifier<(int, Game)>((0, const Game(settings: Settings(level: Level.small))));
    final key = GlobalKey();
    final store = MemoryStore();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Column(children: [
          SizedBox.fromSize(
            size: _phone,
            child: MediaQuery(
              data: const MediaQueryData(size: _phone, devicePixelRatio: 3, padding: EdgeInsets.only(top: 24)),
              child: Stack(children: [
                ValueListenableBuilder(
                  valueListenable: generation,
                  builder: (_, gen, _) => ProviderScope(
                    key: ValueKey(gen.$1),
                    overrides: [
                      storeProvider.overrideWithValue(store),
                      savedGameProvider.overrideWithValue(gen.$2),
                      soundsProvider.overrideWithValue(track),
                      voiceProvider.overrideWithValue(const SilentVoice()),
                      randomProvider.overrideWithValue(math.Random(7 + gen.$1)),
                      clockProvider.overrideWithValue(() => now),
                    ],
                    child: const PalaceApp(),
                  ),
                ),
                IgnorePointer(child: ValueListenableBuilder(valueListenable: finger, builder: (_, at, _) => _Finger(at))),
              ]),
            ),
          ),
          SizedBox(
            width: _phone.width,
            height: _captionHeight,
            child: ColoredBox(
              color: const Color(0xFF6E5A8A),
              child: Center(
                child: ValueListenableBuilder(
                  valueListenable: caption,
                  builder: (_, text, _) => Text(text, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Huninn', color: Colors.white, fontSize: 17, height: 1.35)),
                ),
              ),
            ),
          ),
        ]),
      ),
    ));

    final rec = (await tester.runAsync(() => _Recorder.start(key)))!;
    final marks = <String>[];
    void mark(String name) => marks.add('$name $frameCount');
    Future<void> frames(int n) async {
      for (var i = 0; i < n; i++) {
        frameCount++;
        await tester.runAsync(() async {
          await rec.capture();
          await Future<void>.delayed(const Duration(milliseconds: 15));
        });
        await tester.pump(const Duration(milliseconds: 1000 ~/ _fps));
      }
    }

    Future<void> seconds(double s) => frames((s * _fps).round());
    Future<void> touch(Offset at) async {
      finger.value = at;
      await frames(2);
      await tester.tapAt(at);
      await frames(2);
      finger.value = null;
    }

    Future<void> label(String l) async {
      final f = find.bySemanticsLabel(l);
      if (f.evaluate().isEmpty || !tester.getRect(f.last).overlaps(Offset.zero & _phone)) {
        await tester.scrollUntilVisible(f, 120, scrollable: find.byType(Scrollable).first);
        await tester.ensureVisible(f.last);
        await frames(3);
      }
      await touch(tester.getCenter(f.last));
    }

    Future<void> tapKey(String id) => touch(tester.getCenter(find.byKey(ValueKey(id)).last));
    ProviderContainer container() => ProviderScope.containerOf(tester.element(find.byType(PalaceApp)));
    void change(Game Function(Game) f) => container().read(gameProvider.notifier).change(f);

    final player = Player(tester, tap: (f) => touch(tester.getCenter(f.last)), wait: (ms) => seconds(ms / 1000));
    Future<void> home() async {
      await label(Strings.home);
      await seconds(1.2);
    }

    Future<void> go(Palace p, Mode m) async {
      await tapKey('palace-${p.name}');
      await seconds(1.4);
      await tapKey('mode-${m.name}');
      await seconds(.8);
    }

    Future<void> finishRound() async {
      final st = tester.state<PlayScreenState>(find.byType(PlayScreen));
      if (st.phase == Phase.card) {
        await seconds(2.5);
        await label(Strings.ok);
        await seconds(1.5);
      }
      await home();
    }

    // The map.
    mark('map');
    caption.value = '記憶小宮殿：2 歲半～6 歲\n幫松鼠「松果」想起東西藏在哪裡';
    await seconds(3.5);
    caption.value = '六個宮殿，三種可愛的畫風\n紙箱屋、氣球屋、刺繡布章';
    await seconds(3);

    // 小小: 在哪裡？ in 我的家 (紙箱屋), with a miss: the door opens a crack.
    mark('where_small');
    caption.value = '小小（2 歲半～3 歲半）：在哪裡？\n松果把東西藏好，每樣東西一句話、一個好笑的樣子';
    await go(Palace.home, Mode.where);
    await player.watch(midway: () async {
      caption.value = '小小只用點：藏好再「躲貓貓」一次\n讓小朋友看懂東西還在裡面';
      await seconds(1);
    });
    caption.value = '關燈了！門一扇一扇關上\n點錯沒有叉叉：對的門開一條縫（偷看一下）';
    await player.findAll(mistakes: true);
    caption.value = '每輪玩完一張「回真實生活」卡';
    await finishRound();

    // 0.2: 少了什麼？ in 我的家 at 小小.
    mark('missing');
    caption.value = '新的玩法「少了什麼？」（三個難度，免費版也有）\n先看整個房間，記住有什麼';
    await go(Palace.home, Mode.missing);
    await player.watch();
    caption.value = '燈關一下再打開：有一樣不見了！\n另一張圖是剛剛沒有的東西，要記得剛剛有什麼';
    await player.findWhole(mistakes: true);
    await finishRound();

    // 中: 這裡有什麼？ in 動物園 (氣球屋).
    mark('what');
    change((g) => g.withSettings(g.settings.copyWith(level: Level.mid)));
    caption.value = '中（3 歲半～4 歲半）：這裡有什麼？\n動物園是胖胖的氣球屋';
    await go(Palace.zoo, Mode.what);
    await player.watch();
    caption.value = '一個地方亮起來：「這裡是什麼？」三張選一張\n選錯的翻過去，再讓門開一條縫';
    await player.findAll(mistakes: true);
    await finishRound();

    // 0.2: 誰換位置了？ in 城堡 at 中.
    mark('swap');
    caption.value = '新的玩法「誰換位置了？」（中、大）\n燈關一下再打開，兩樣東西換了位置';
    await go(Palace.castle, Mode.swap);
    await player.watch();
    caption.value = '點那兩樣，點到的發亮；想不起來就看「剛剛」的照片\n兩樣都找到，它們跳回原位';
    await player.findWhole(mistakes: true);
    await finishRound();

    // 中: the route in 海底 (刺繡布章).
    mark('route');
    caption.value = '照路線走一圈（中、大）：海底是刺繡布章\n松果一站一站藏，關燈後一站一站帶回籃子';
    await go(Palace.sea, Mode.route);
    await player.watch();
    caption.value = '照順序帶回來，最後松果照順序念一次';
    await player.findAll();
    await finishRound();

    // 大: 在哪裡？ in several rooms of 夜市, with 左邊右邊, the wall, two places, snow.
    mark('where_big');
    change((g) => g.withSettings(g.settings.copyWith(level: Level.big, leftRight: true, seasons: Seasons.snow)));
    caption.value = '大（4 歲半～6 歲）：兩到四個房間\n牆上多一個地方；一樣家具有時兩個地方（上面、下面）';
    await go(Palace.market, Mode.where);
    await player.watch(midway: () async {
      caption.value = '四季和天氣：跟著真的日子，過年掛燈籠、冬天偶爾下雪\n（這裡家長固定成下雪）家具和位置都一樣';
      await seconds(1);
    });
    caption.value = '點錯先給提示（「在有門的地方喔」）\n再想不起來才偷看；偷看過的最後再問一次';
    await player.findAll(mistakes: true);
    await finishRound();
    change((g) => g.withSettings(g.settings.copyWith(seasons: Seasons.auto)));

    // 明天還記得嗎？ in 城堡, asked after midnight.
    mark('tomorrow');
    caption.value = '明天還記得嗎？（三個難度）小朋友自己藏\n小小 1 樣、中 1～2 樣、大 2～3 樣（可以藏在牆上）';
    await go(Palace.castle, Mode.self);
    await player.hide();
    caption.value = '「藏好了！明天見面我會問你喔！」今天不問';
    await finishRound();
    mark('ask');
    caption.value = '過了半夜，第一次看到地圖時：「又見面了！」\n「昨天藏的……在哪裡呢？」三天沒問就清掉';
    final saved = Game.fromJson(store.saved);
    now = now.add(const Duration(hours: 20));
    generation.value = (1, saved);
    await seconds(3.5);
    await player.answerAsk(mistakes: true);
    await seconds(2.5);

    // Parent mode.
    mark('parent');
    caption.value = '家長答對題目，才能進家長模式';
    const digits = {'零': 0, '一': 1, '二': 2, '三': 3, '四': 4, '五': 5, '六': 6, '七': 7, '八': 8, '九': 9};
    await label(Strings.parent);
    await seconds(1.2);
    final parts = (find.textContaining('加').evaluate().first.widget as Text).data!.split(' ');
    for (final d in '${digits[parts[0]]! + digits[parts[2]]!}'.split('')) {
      await touch(tester.getCenter(find.byKey(ValueKey('gate-key-$d'))));
      await frames(3);
    }
    await seconds(1.5);
    caption.value = '溫和的進度：「輕鬆記得住幾樣、有時候幾樣」\n不是分數，也不和別人比';
    await seconds(4);
    mark('grow');
    caption.value = '看進步：這個月和上個月「一次記得住幾樣」\n最常偷看的方位詞，和在家玩的點子';
    await tapKey('grow');
    await seconds(4.5);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await seconds(2.5);
    await touch(tester.getCenter(find.byIcon(Icons.arrow_back_rounded)));
    await seconds(1);
    await tester.drag(find.byType(ListView), const Offset(0, -700));
    caption.value = '每次玩多久（預設 30 分鐘）旁邊寫著國健署的建議\n四季和天氣：跟著日子、關掉或固定一種';
    await seconds(3.5);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('arrange')), 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.byKey(const ValueKey('arrange')));
    await tester.pump();
    await seconds(.5);
    caption.value = '排「我的家」：沒有相機，用現成的房間和家具\n照家裡的樣子排，路線就是按的順序';
    await tapKey('arrange');
    await seconds(4);
    await touch(tester.getCenter(find.byIcon(Icons.arrow_back_rounded)));
    await seconds(1);
    await touch(tester.getCenter(find.byIcon(Icons.close_rounded)));
    await seconds(1.5);

    // Rest.
    mark('rest');
    now = now.add(const Duration(minutes: 40));
    caption.value = '時間到了，松果鑽回樹洞睡覺\n「換你去做了！去找找家裡的東西放在哪裡吧！」';
    await seconds(6);
    caption.value = '';
    mark('end');
    await seconds(0.5);
    expect(ParentPass.take(), isFalse);
    await tester.runAsync(() async {
      await rec.finish();
      File('build/demo/chapters.txt').writeAsStringSync('${marks.join('\n')}\n');
      File('build/demo/sounds.txt').writeAsStringSync('fps $_fps\nframes $frameCount\n${track.lines.join('\n')}\n');
    });
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
  }, timeout: const Timeout(Duration(minutes: 40)));
}

class _Finger extends StatelessWidget {
  const _Finger(this.at);

  final Offset? at;

  @override
  Widget build(BuildContext context) {
    final p = at;
    if (p == null) return const SizedBox.expand();
    return Stack(children: [
      Positioned(
        left: p.dx - 22,
        top: p.dy - 22,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.55),
            border: Border.all(color: const Color(0xFF4A3B32).withValues(alpha: 0.5), width: 3),
          ),
        ),
      ),
    ]);
  }
}

/// Streams frames of [key]'s boundary into ffmpeg.
class _Recorder {
  _Recorder(this._key, this._ffmpeg);

  final GlobalKey _key;
  final Process _ffmpeg;

  static Future<_Recorder> start(GlobalKey key) async {
    Directory('build/demo').createSync(recursive: true);
    final size = Size(_phone.width * 2, (_phone.height + _captionHeight) * 2);
    final ffmpeg = await Process.start('ffmpeg', [
      '-y', '-loglevel', 'error',
      '-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', '${size.width.toInt()}x${size.height.toInt()}', '-r', '$_fps', '-i', '-',
      '-vf', 'fps=30', '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-crf', '24', '-movflags', '+faststart', 'build/demo/demo_silent.mp4',
    ]);
    ffmpeg.stderr.listen(stderr.add);
    return _Recorder(key, ffmpeg);
  }

  Future<void> capture() async {
    final boundary = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    _ffmpeg.stdin.add(bytes!.buffer.asUint8List());
    await _ffmpeg.stdin.flush();
  }

  Future<void> finish() async {
    await _ffmpeg.stdin.flush();
    await _ffmpeg.stdin.close();
    final code = await _ffmpeg.exitCode;
    if (code != 0) throw StateError('ffmpeg failed ($code)');
  }
}
