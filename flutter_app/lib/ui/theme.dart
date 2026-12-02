import 'package:flutter/material.dart';

const accent = Color(0xFFF59E0B);

class Palette {
  final Color bg;
  final Color surface;
  final Color raised;
  final Color line;
  final Color text;
  final Color sub;
  final Color muted;
  final Color gain;
  final Color loss;
  const Palette(this.bg, this.surface, this.raised, this.line, this.text, this.sub, this.muted, this.gain, this.loss);
}

const lightPalette = Palette(Color(0xFFEEF2F6), Colors.white, Color(0xFFF1F5F9), Color(0xFFE2E8F0), Color(0xFF0F172A),
    Color(0xFF475569), Color(0xFF64748B), Color(0xFF047857), Color(0xFFD1304A));
const darkPalette = Palette(Color(0xFF0B1220), Color(0xFF131C2E), Color(0xFF1A2438), Color(0xFF263149), Color(0xFFF1F5F9),
    Color(0xFFB6C2D4), Color(0xFF8493AA), Color(0xFF34D399), Color(0xFFFB7185));

Palette pal(BuildContext c) => Theme.of(c).brightness == Brightness.dark ? darkPalette : lightPalette;

const coinColors = [
  Color(0xFF6AA6FF),
  Color(0xFFF7931A),
  Color(0xFF34D399),
  Color(0xFFE879F9),
  Color(0xFFFACC15),
  Color(0xFF22D3EE),
  Color(0xFFFB7185),
  Color(0xFFA3E635),
  Color(0xFFC084FC),
  Color(0xFF2DD4BF),
];

ThemeData buildTheme(Brightness b) {
  final p = b == Brightness.dark ? darkPalette : lightPalette;
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    scaffoldBackgroundColor: p.bg,
    colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: b).copyWith(surface: p.surface, primary: accent, onPrimary: Colors.black),
    canvasColor: p.surface,
    dividerColor: p.line,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.raised,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    ),
  );
}
