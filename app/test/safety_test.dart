import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memory_palace/app/strings.dart';
import 'package:memory_palace/core/content.dart';
import 'package:memory_palace/core/game.dart';
import 'package:memory_palace/core/sounds.dart';
import 'package:memory_palace/features/parent/parent_gate.dart';

import 'helpers.dart';

/// Privacy, the parent gate and the free version (docs/design.md: no network, no permissions,
/// nothing leaves the phone, parent mode only through the gate).
void main() {
  test('the app asks for no permissions and takes no links from other apps', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, isNot(contains('uses-permission')), reason: 'no internet, camera, microphone, location…');
    expect(manifest, contains('android:name="flutter_deeplinking_enabled" android:value="false"'));
    expect(manifest, contains('android:label="記憶小宮殿"'));
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, contains('<key>FlutterDeepLinkingEnabled</key>\n\t<false/>'));
    expect(plist, contains('<string>記憶小宮殿</string>'));
    expect(plist, isNot(contains('UsageDescription')), reason: 'no camera, microphone… prompts');
    expect(File('pubspec.yaml').readAsStringSync(), isNot(contains('source: system')));
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('applicationId = "com.yaufan.memorypalace"'));
    expect(gradle, contains('System.getenv("MEMORY_PALACE_KEYSTORE")'));
    expect(gradle, contains('System.getenv("MEMORY_PALACE_KEYSTORE_PASSWORD")'));
    expect(gradle, contains('keyAlias = "kidspaint"'));
    expect(File('android/app/src/main/kotlin/com/yaufan/memory_palace/MainActivity.kt').readAsStringSync(), contains('package com.yaufan.memory_palace'));
    expect(File('lib/app/app.dart').readAsStringSync(), contains('overridePlatformDefaultLocation: true'));
  });

  test('the phone\'s speech engine can be found, and nothing is backed up or moved to another phone', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('<action android:name="android.intent.action.TTS_SERVICE" />'), reason: 'Android 11+ hides the speech engine otherwise');
    expect(manifest, contains('android:allowBackup="false"'));
    expect(manifest, contains('android:fullBackupContent="false"'));
    expect(manifest, contains('android:dataExtractionRules="@xml/data_extraction_rules"'));
    final rules = File('android/app/src/main/res/xml/data_extraction_rules.xml').readAsStringSync();
    for (final part in ['cloud-backup', 'device-transfer']) {
      final m = RegExp('<$part>(.*?)</$part>', dotAll: true).firstMatch(rules);
      expect(m, isNotNull, reason: part);
      for (final domain in ['root', 'file', 'database', 'sharedpref', 'external']) {
        expect(m![1], contains('<exclude domain="$domain" />'), reason: '$part leaves out $domain');
      }
    }
  });

  test('CI stops an APK that asks for a permission, and checks the signing key and names', () {
    for (final w in ['app.yml', 'release.yml']) {
      final flow = File('../.github/workflows/$w').readAsStringSync();
      for (final p in ['INTERNET', 'LOCATION', 'AD_ID', 'CAMERA', 'RECORD_AUDIO', 'READ_CONTACTS', 'READ_MEDIA_', 'READ_EXTERNAL_STORAGE']) {
        expect(flow, contains(p), reason: '$w stops an APK that asks for $p');
      }
      expect(flow, contains('TEST_KEY_SHA256: 69a4e28c011a4dd37048f43a2d244173250d28c0ff0c723fffbbd229bc57235d'), reason: 'the same test key as the siblings');
      expect(flow, contains('MEMORY_PALACE_KEYSTORE'));
      expect(flow, contains('memory-palace-'));
      expect(flow, isNot(contains('counting')));
    }
    expect(File('../.github/workflows/release.yml').readAsStringSync(), contains('記憶小宮殿'));
  });

  test('sounds play on the media stream (heard on vibrate), never taking the audio focus', () {
    expect(soundContext.android.usageType, AndroidUsageType.media);
    expect(soundContext.android.contentType, AndroidContentType.music);
    expect(soundContext.android.audioFocus, AndroidAudioFocus.none, reason: 'sounds never stop one another or the voice');
    expect(soundContext.iOS.category, AVAudioSessionCategory.ambient);
    final code = File('lib/core/sounds.dart').readAsStringSync();
    expect(code, isNot(contains('respectSilence: true')));
    expect(code, contains('audioContext: soundContext'));
    expect(code, contains('setAudioContext(soundContext)'));
  });

  testWidgets('parent mode and unknown pages cannot be opened without the gate', (tester) async {
    final app = await TestApp.start(tester);
    app.go('/parent');
    await app.settle();
    expect(app.location, '/', reason: 'no pass from the gate');
    ParentPass.grant();
    app.go('/parent');
    await app.settle();
    expect(app.location, '/parent', reason: 'right after the gate');
    app.go('/');
    await app.settle();
    app.go('/parent');
    await app.settle();
    expect(app.location, '/', reason: 'the pass is used up');
    app.go('/nowhere');
    await app.settle();
    expect(app.location, '/');
    app.go('/ask');
    await app.settle();
    expect(app.location, '/', reason: 'nothing to ask about');
    await app.end();
  });

  testWidgets('the parent gate asks a sum written in characters and locks after three misses', (tester) async {
    final app = await TestApp.start(tester);
    await app.tapLabel(Strings.parent, ms: 600);
    await app.settle(800);
    expect(find.textContaining('加'), findsOneWidget);
    for (var i = 0; i < 6 && find.textContaining('請等').evaluate().isEmpty; i++) {
      await tester.tap(find.byKey(const ValueKey('gate-key-0')));
      await app.settle(100);
    }
    expect(find.textContaining('請等'), findsOneWidget);
    expect(app.location, '/');
    await app.end();
  });

  testWidgets('the free version: only 我的家, closed doors, no shop for the child', (tester) async {
    final app = await TestApp.start(tester, game: const Game(settings: Settings(full: false, level: Level.big)));
    for (final p in Palace.values.where((p) => p != Palace.home)) {
      app.go('/${p.name}/where');
      await app.settle();
      expect(app.location, '/', reason: '$p is in the full version');
      expect(find.descendant(of: find.byKey(ValueKey('palace-${p.name}')), matching: find.byKey(const ValueKey('door-closed'))), findsOneWidget);
    }
    await tester.tap(find.byKey(const ValueKey('palace-zoo')));
    await app.settle();
    expect(app.location, '/');
    expect(app.voice.said.last, Strings.lockedPalace);
    expect(find.byKey(const ValueKey('mode-where')), findsNothing, reason: 'no ways to play, no shop: only 松果\'s line');
    await tester.tap(find.byKey(const ValueKey('palace-home')));
    await app.settle();
    expect(find.byKey(const ValueKey('mode-where')), findsOneWidget);
    expect(find.byKey(const ValueKey('mode-what')), findsOneWidget);
    expect(find.byKey(const ValueKey('mode-route')), findsNothing, reason: 'the route is in the full version');
    expect(find.byKey(const ValueKey('mode-self')), findsNothing);
    expect(find.byKey(const ValueKey('mode-missing')), findsOneWidget, reason: '少了什麼 is free in 我的家');
    expect(find.byKey(const ValueKey('mode-swap')), findsNothing, reason: '誰換位置了 is in the full version');
    app.go('/home/swap');
    await app.settle();
    expect(app.location, '/');
    app.go('/home/route');
    await app.settle();
    expect(app.location, '/');
    await app.end();
  });

  testWidgets('palaces and ways to play a parent turned off never come back, at any level', (tester) async {
    final app = await TestApp.start(tester, game: const Game(settings: Settings(level: Level.big, palaces: {Palace.home, Palace.sea}, modes: {Mode.what, Mode.self, Mode.swap})));
    expect(find.byKey(const ValueKey('palace-zoo')), findsNothing);
    expect(find.byKey(const ValueKey('palace-sea')), findsOneWidget);
    app.go('/zoo/what');
    await app.settle();
    expect(app.location, '/');
    app.go('/sea/where');
    await app.settle();
    expect(app.location, '/');
    await tester.tap(find.byKey(const ValueKey('palace-sea')));
    await app.settle();
    expect(find.byKey(const ValueKey('mode-where')), findsNothing);
    expect(find.byKey(const ValueKey('mode-route')), findsNothing);
    expect(find.byKey(const ValueKey('mode-what')), findsOneWidget);
    expect(find.byKey(const ValueKey('mode-self')), findsOneWidget);
    expect(find.byKey(const ValueKey('mode-swap')), findsOneWidget);
    expect(find.byKey(const ValueKey('mode-missing')), findsNothing);
    // Ways to play are for their ages only.
    app.change((g) => g.withSettings(g.settings.copyWith(level: Level.small)));
    await app.settle();
    app.go('/sea/swap');
    await app.settle();
    expect(app.location, '/', reason: '誰換位置了 is for 中 and 大');
    await app.end();
  });

  testWidgets('the rest ends after an hour; a clock moved back neither ends it early nor locks the app', (tester) async {
    final app = await TestApp.start(tester);
    app.change((g) => g.rest(app.now));
    await app.settle(2600);
    expect(app.location, '/rest');
    app.go('/');
    await app.settle(2600);
    expect(app.location, '/rest', reason: 'still resting');
    app.now = app.now.subtract(const Duration(hours: 3));
    await app.settle(2600);
    expect(app.location, '/rest', reason: 'the clock went back: the rest goes on, no extra play');
    app.now = app.now.add(const Duration(minutes: 55));
    await app.settle(2600);
    expect(app.location, '/rest');
    app.now = app.now.add(const Duration(minutes: 6));
    await app.settle(2600);
    expect(app.location, '/', reason: 'it ends an hour after it began, not three hours later');
    expect(app.game.restSince, isNull);
    await app.end();
    // The clock went back while the app was closed: the rest starts its hour again, never for ever.
    final t0 = DateTime(2026, 12, 12, 10);
    final closed = await TestApp.start(tester, game: Game(restSince: t0.add(const Duration(hours: 5))), now: t0);
    expect(closed.location, '/rest');
    closed.now = closed.now.add(const Duration(minutes: 59));
    await closed.settle(2600);
    expect(closed.location, '/rest');
    closed.now = closed.now.add(const Duration(minutes: 2));
    await closed.settle(2600);
    expect(closed.location, '/', reason: 'not locked until the clock catches up');
    await closed.end();
  });

  testWidgets('a rest survives closing the app', (tester) async {
    final t0 = DateTime(2026, 12, 12, 10);
    final app = await TestApp.start(tester, game: Game(restSince: t0.subtract(const Duration(minutes: 20))), now: t0);
    expect(app.location, '/rest', reason: 'opened again during the rest');
    await app.end();
  });

  testWidgets('a new phone asks a parent for the age first; that time is not play time', (tester) async {
    final app = await TestApp.start(tester, game: Game.fresh);
    expect(app.location, '/hello');
    app.now = app.now.add(const Duration(minutes: 40));
    await app.settle(2600);
    expect(app.location, '/hello', reason: 'a parent reading is not the child playing');
    await app.tapLabel(Strings.levelLine(Level.mid), ms: 800);
    expect(app.location, '/');
    expect(app.game.setUp, isTrue);
    await app.end();
  });
}
