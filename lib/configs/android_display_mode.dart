/// 屏幕刷新率。Android 切换 Display.Mode，iOS 列出本机上限。

import 'dart:io';

import 'package:flutter/material.dart';
import '../basic/methods.dart';
import '../i18n/i18n.dart';
import '../widgets/controls.dart';
import 'android_version.dart';

const _propertyName = "androidDisplayMode";
List<String> _modes = [];
String _androidDisplayMode = "";

bool get displayModeSupported {
  if (Platform.isAndroid) return androidVersion >= 23;
  return Platform.isIOS;
}

Future initAndroidDisplayMode() async {
  if (!displayModeSupported) return;
  _androidDisplayMode = await methods.loadProperty(k: _propertyName);
  _modes = await methods.loadDisplayModes();
  await _changeMode();
}

Future _changeMode() async {
  await methods.setDisplayMode(_applyValue(_androidDisplayMode));
}

int? _fpsOf(String mode) {
  if (mode.isEmpty) return null;
  final tagged = RegExp(r'fps\s*=\s*([0-9.]+)').firstMatch(mode);
  if (tagged != null) return double.tryParse(tagged.group(1)!)?.round();
  return int.tryParse(mode.replaceAll(RegExp(r'[^0-9]'), ''));
}

int _areaOf(String mode) {
  final w = RegExp(r'width\s*=\s*([0-9]+)').firstMatch(mode);
  final h = RegExp(r'height\s*=\s*([0-9]+)').firstMatch(mode);
  if (w == null || h == null) return 0;
  return int.parse(w.group(1)!) * int.parse(h.group(1)!);
}

List<int> supportedRefreshRates() {
  final rates = <int>{};
  for (final mode in _modes) {
    final fps = _fpsOf(mode);
    if (fps != null && fps > 0) rates.add(fps);
  }
  final list = rates.toList()..sort();
  return list;
}

String _modeForFps(int fps) {
  String? best;
  var bestArea = -1;
  for (final mode in _modes) {
    if (_fpsOf(mode) != fps) continue;
    final area = _areaOf(mode);
    if (best == null || area > bestArea) {
      best = mode;
      bestArea = area;
    }
  }
  return best ?? '$fps';
}

String _applyValue(String stored) {
  if (stored.isEmpty) return '';
  if (_modes.contains(stored)) return stored;
  final fps = _fpsOf(stored);
  if (fps == null) return stored;
  return _modeForFps(fps);
}

String displayModeCaption() {
  if (_androidDisplayMode.isEmpty) return t('跟隨系統');
  final fps = _fpsOf(_androidDisplayMode);
  if (fps == null) return _androidDisplayMode;
  return t('{n} Hz', {'n': fps});
}

Future<void> chooseDisplayMode(BuildContext context) async {
  if (!displayModeSupported) return;
  if (_modes.isEmpty) {
    _modes = await methods.loadDisplayModes();
  }
  if (!context.mounted) return;
  final rates = supportedRefreshRates();
  final selected = _androidDisplayMode.isEmpty ? '' : '${_fpsOf(_androidDisplayMode) ?? ''}';
  final picked = await showChoiceSheet<String>(
    context,
    title: t('屏幕刷新率'),
    selected: selected,
    items: [
      ('', t('跟隨系統')),
      for (final fps in rates) ('$fps', t('{n} Hz', {'n': fps})),
    ],
  );
  if (picked == null) return;
  _androidDisplayMode = picked;
  await methods.saveProperty(k: _propertyName, v: picked);
  await _changeMode();
}
