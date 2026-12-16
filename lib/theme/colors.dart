import 'package:flutter/material.dart';

/// Palette from the official `useColors()` hook.
@immutable
class MarieColors extends ThemeExtension<MarieColors> {
  final bool dark;
  final Color bg;
  final Color card;
  final Color card2;
  final Color text;
  final Color sub;
  final Color mute;
  final Color hairline;
  final Color icon;
  final Color iconMute;
  final Color blue;

  const MarieColors({
    required this.dark,
    required this.bg,
    required this.card,
    required this.card2,
    required this.text,
    required this.sub,
    required this.mute,
    required this.hairline,
    required this.icon,
    required this.iconMute,
    required this.blue,
  });

  static const darkPalette = MarieColors(
    dark: true,
    bg: Color(0xFF0F1115),
    card: Color(0xFF1B1D22),
    card2: Color(0xFF262A31),
    text: Color(0xFFE6E8EB),
    sub: Color(0xFF9AA0A6),
    mute: Color(0xFF6B7280),
    hairline: Color(0xFF2C2F36),
    icon: Color(0xFFC4C8CF),
    iconMute: Color(0xFF4B5159),
    blue: Color(0xFF3B86F7),
  );

  static const lightPalette = MarieColors(
    dark: false,
    bg: Color(0xFFF4F5F7),
    card: Color(0xFFFFFFFF),
    card2: Color(0xFFF3F4F6),
    text: Color(0xFF111827),
    sub: Color(0xFF6B7280),
    mute: Color(0xFF9CA3AF),
    hairline: Color(0xFFE6E8EC),
    icon: Color(0xFF374151),
    iconMute: Color(0xFFD1D5DB),
    blue: Color(0xFF2F7DF6),
  );

  /// Highlight behind the selected tab / segment.
  Color get selectedBg =>
      dark ? const Color.fromRGBO(59, 134, 247, 0.28) : const Color.fromRGBO(47, 125, 246, 0.16);

  /// Light blue fill used by rank segments and soft buttons.
  Color get softBlue =>
      dark ? const Color.fromRGBO(59, 134, 247, 0.22) : const Color(0xFFE8F0FE);

  /// Search pill background on the home header.
  Color get searchPill => dark ? card2 : const Color(0xFFE4E6ED);

  /// Reader chrome panels.
  Color get readerPanel =>
      dark ? const Color.fromRGBO(30, 41, 59, 0.97) : const Color.fromRGBO(255, 255, 255, 0.98);

  Color get progressTrack =>
      dark ? const Color.fromRGBO(255, 255, 255, 0.14) : const Color.fromRGBO(0, 0, 0, 0.09);

  static MarieColors of(BuildContext context) =>
      Theme.of(context).extension<MarieColors>() ?? darkPalette;

  @override
  MarieColors copyWith() => this;

  @override
  MarieColors lerp(ThemeExtension<MarieColors>? other, double t) {
    if (other is! MarieColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return MarieColors(
      dark: t < .5 ? dark : other.dark,
      bg: l(bg, other.bg),
      card: l(card, other.card),
      card2: l(card2, other.card2),
      text: l(text, other.text),
      sub: l(sub, other.sub),
      mute: l(mute, other.mute),
      hairline: l(hairline, other.hairline),
      icon: l(icon, other.icon),
      iconMute: l(iconMute, other.iconMute),
      blue: l(blue, other.blue),
    );
  }
}

class MC {
  static const danger = Color(0xFFEF4444);
  static const dangerSoftLight = Color(0xFFFEF2F3);
  static const dangerSoftDark = Color.fromRGBO(239, 68, 68, 0.16);
  static const pink = Color(0xFFEC4899);
  static const heart = Color(0xFFFF5C8A);
  static const rose = Color(0xFFF43F5E);
  static const success = Color(0xFF16A34A);
  static const cachedBadge = Color.fromRGBO(22, 163, 74, 0.72);
  static const warn = Color(0xFFF59E0B);
  static const amber = Color(0xFFD97706);
  static const ripple = Color.fromRGBO(127, 127, 127, 0.12);
  static const shadow = Color(0xFF94A3B8);
}

extension MarieContext on BuildContext {
  MarieColors get c => MarieColors.of(this);
}
