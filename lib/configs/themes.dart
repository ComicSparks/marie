import 'package:event/event.dart';
import 'package:flutter/material.dart';

import '../basic/methods.dart';

/// Official appearance segment: 跟隨系統 / 亮色模式 / 暗色模式. Marie defaults to dark.
enum Appearance { system, light, dark }

const _propertyName = "appearance";
Appearance _appearance = Appearance.dark;

Event themeEvent = Event();

Future initTheme() async {
  final raw = await methods.loadProperty(k: _propertyName);
  _appearance = Appearance.values.firstWhere(
    (e) => e.name == raw,
    orElse: () => Appearance.dark,
  );
}

Appearance get currentAppearance => _appearance;

ThemeMode get themeMode {
  switch (_appearance) {
    case Appearance.system:
      return ThemeMode.system;
    case Appearance.light:
      return ThemeMode.light;
    case Appearance.dark:
      return ThemeMode.dark;
  }
}

Future setAppearance(Appearance value) async {
  await methods.saveProperty(k: _propertyName, v: value.name);
  _appearance = value;
  themeEvent.broadcast();
}
