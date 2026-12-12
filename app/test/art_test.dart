import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:memory_palace/app/map_layout.dart';
import 'package:memory_palace/core/content.dart';

/// Every picture and sound the program asks for exists (docs/art.md), and no picture uses what
/// flutter_svg cannot draw.
void main() {
  bool has(String path) => File('assets/art/$path.svg').existsSync();
  final code = [for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) if (f.path.endsWith('.dart')) f.readAsStringSync()].join('\n');

  test('every picture the screens ask for is drawn', () {
    final wanted = <String>{
      for (final m in RegExp(r"""Art\(\s*'([a-z_/0-9]+)'""").allMatches(code)) m.group(1)!,
      for (final m in RegExp(r"""'((?:ui|squirrel|things)/[a-z_0-9]+)'""").allMatches(code)) m.group(1)!,
      for (final t in things) ...[t.picture, t.asleep],
      for (final c in lifeCards) c.picture,
      for (final p in Palace.values) 'ui/palace_${p.name}',
      for (final m in Mode.values) 'ui/${m.icon}',
      for (final mood in ['smile', 'talk', 'happy', 'sleep', 'oops']) 'squirrel/$mood',
      for (final rs in palaceRooms.values)
        for (final r in rs) r.bg,
      for (final r in homeRoomKinds) r.bg,
    };
    expect(wanted.length, greaterThan(120));
    expect([for (final p in wanted) if (!has(p)) p], isEmpty, reason: 'draw these in design/art/');
  });

  test('every piece of furniture has its layers, in its palace\'s style', () {
    final style = <String, String>{};
    for (final e in palaceRooms.entries) {
      for (final r in e.value) {
        for (final f in r.furniture) {
          expect(style.putIfAbsent(f, () => e.key.style.name), e.key.style.name, reason: '$f is drawn in one style');
        }
      }
    }
    for (final f in homeCatalog) {
      style.putIfAbsent(f, () => 'box');
    }
    expect(style.length, furnitureData.length, reason: 'every piece is used');
    for (final e in style.entries) {
      final f = furniture(e.key);
      expect(has('${e.value}/f_${f.id}'), isTrue, reason: f.id);
      expect(has('${e.value}/f_${f.id}_front'), f.layers.front, reason: '${f.id} front');
      expect(has('${e.value}/f_${f.id}_door'), f.layers.door, reason: '${f.id} door');
    }
    // The three cute styles, two palaces each (the user's option B).
    for (final s in Style.values) {
      expect(Palace.values.where((p) => p.style == s).length, 2);
    }
  });

  test('the six palaces sit on the map', () {
    expect(mapSpots.keys.toSet(), {for (final p in Palace.values) p.name});
    for (final (x, y) in mapSpots.values) {
      expect(x, inInclusiveRange(.1, .9));
      expect(y, inInclusiveRange(.08, .92));
    }
  });

  test('no picture uses what flutter_svg cannot draw, and none is too big', () {
    final bad = <String>[];
    var n = 0;
    for (final f in Directory('assets/art').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.svg')) continue;
      n++;
      final text = f.readAsStringSync();
      if (f.lengthSync() > 90 * 1024) bad.add('${f.path} too big');
      for (final no in ['<filter', '<mask', '<style', 'style=', '<text', '<image', '<pattern', 'mix-blend']) {
        if (text.contains(no)) bad.add('${f.path} uses $no');
      }
      for (final m in RegExp(r'clip-path="url\(#([^)]+)\)"').allMatches(text)) {
        if (!text.contains('<clipPath id="${m.group(1)}">')) bad.add('${f.path} clips with a missing ${m.group(1)}');
      }
      if (!text.trimRight().endsWith('</svg>')) bad.add('${f.path} is cut off');
    }
    expect(n, greaterThan(250));
    expect(bad, isEmpty);
  });

  test('every sound the app plays is there, and none is made for nothing', () {
    final names = <String>{
      for (final m in RegExp(r"""(?:sfx\((?:ref, )?|_sfx\(|\.play\(|sound: |\.\.play\()'([a-z_0-9]+)'""").allMatches(code)) m.group(1)!,
      for (final t in things) t.sound,
      'tap', // every button's own sound (Pressable)
      'chirp', // 松果 (SquirrelSays)
      'snore', 'brr', 'splash', 'dance', // the silly poses
      'open', 'found', // the ask page
      for (final m in ['map', 'rest', 'home', 'grandma', 'zoo', 'castle', 'sea', 'market']) 'music_$m',
      for (final m in ['home', 'grandma', 'zoo', 'castle', 'sea', 'market']) 'music_${m}_dark',
    };
    expect(names.length, greaterThan(40));
    expect([for (final s in names) if (!File('assets/sounds/$s.wav').existsSync()) s], isEmpty);
    final files = {for (final f in Directory('assets/sounds').listSync()) f.uri.pathSegments.last.replaceAll('.wav', '')};
    expect(files.difference(names), isEmpty, reason: 'made but never played');
  });

  test('the font is there, with its licence', () {
    expect(File('assets/fonts/jf-openhuninn-2.1.ttf').existsSync(), isTrue);
    expect(File('assets/fonts/OFL-jf-openhuninn.txt').existsSync(), isTrue);
  });
}
