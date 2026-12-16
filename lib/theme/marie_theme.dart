import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'colors.dart';

const _transitions = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: CupertinoPageTransitionsBuilder(),
    TargetPlatform.fuchsia: CupertinoPageTransitionsBuilder(),
    TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
    TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
    TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
  },
);

ThemeData buildMarieTheme(MarieColors c) {
  final brightness = c.dark ? Brightness.dark : Brightness.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: c.blue,
    brightness: brightness,
  ).copyWith(
    primary: c.blue,
    onPrimary: Colors.white,
    secondary: c.blue,
    surface: c.card,
    onSurface: c.text,
    surfaceContainerHighest: c.card2,
    outline: c.hairline,
    outlineVariant: c.hairline,
    error: MC.danger,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.bg,
    canvasColor: c.bg,
    cardColor: c.card,
    dividerColor: c.hairline,
    splashFactory: InkRipple.splashFactory,
    highlightColor: Colors.transparent,
    splashColor: MC.ripple,
    hoverColor: MC.ripple,
    pageTransitionsTheme: _transitions,
    extensions: [c],
    textTheme: Typography.material2021(platform: TargetPlatform.android)
        .black
        .apply(bodyColor: c.text, displayColor: c.text),
    iconTheme: IconThemeData(color: c.icon),
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      foregroundColor: c.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: c.text),
      systemOverlayStyle: c.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    ),
    listTileTheme: ListTileThemeData(
      iconColor: c.icon,
      textColor: c.text,
      titleTextStyle: TextStyle(fontSize: 15, color: c.text),
      subtitleTextStyle: TextStyle(fontSize: 12, color: c.mute),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      titleTextStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.text),
      contentTextStyle: TextStyle(fontSize: 14, color: c.sub),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.card,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: c.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: TextStyle(fontSize: 14, color: c.text),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Colors.white : c.mute,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.blue : c.card2,
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: c.blue,
      inactiveTrackColor: c.progressTrack,
      thumbColor: c.blue,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.blue),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.blue,
      selectionColor: c.blue.withValues(alpha: .3),
      selectionHandleColor: c.blue,
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      border: InputBorder.none,
      hintStyle: TextStyle(color: c.mute),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: c.dark ? c.card2 : const Color(0xFF111827),
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13.5),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
  );
}

final ThemeData marieDarkTheme = buildMarieTheme(MarieColors.darkPalette);
final ThemeData marieLightTheme = buildMarieTheme(MarieColors.lightPalette);
