import 'package:flutter/material.dart';

/// The app's colours: soft pastels on cream (design/art/kit.py), a warm dark brown for words,
/// never pure black.
abstract final class Inks {
  static const ink = Color(0xFF4A3B33);
  static const inkSoft = Color(0xFF8A786B);
  static const paper = Color(0xFFFBF3E6);
  static const cream = Color(0xFFFFF7E8);
  static const white = Color(0xFFFFFDF8);
  static const red = Color(0xFFE77F70);
  static const coral = Color(0xFFEE9C84);
  static const pink = Color(0xFFF5BAC6);
  static const orange = Color(0xFFF3A66E);
  static const yellow = Color(0xFFF7D468);
  static const green = Color(0xFF8AC487);
  static const teal = Color(0xFF71C2B8);
  static const sky = Color(0xFFB4DAF4);
  static const blue = Color(0xFF72A5E0);
  static const lilac = Color(0xFFBBABE1);
  static const kraft = Color(0xFFD9B585);
  static const night = Color(0xFF2E3560);
  static const nightTint = Color(0xFF6A71A8);
  static const dusk1 = Color(0xFF3E3A66);
  static const dusk2 = Color(0xFFE29A86);
  static const parentBg = Color(0xFFF5EFE6);
  static const line = Color(0xFFE8DCC8);

  /// A slightly darker edge of [c].
  static Color edge(Color c) => Color.lerp(c, ink, .35)!;
}

abstract final class InkTheme {
  /// jf open 粉圓 (OFL): a rounded typeface made in Taiwan.
  static const font = 'Huninn';

  static ThemeData light() {
    final base = ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: Inks.teal, surface: Inks.paper),
      scaffoldBackgroundColor: Inks.paper,
      fontFamily: font,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
    return base.copyWith(textTheme: base.textTheme.apply(bodyColor: Inks.ink, displayColor: Inks.ink, fontFamily: font));
  }
}
