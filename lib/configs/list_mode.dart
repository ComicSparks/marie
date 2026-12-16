import 'package:event/event.dart';

import '../basic/methods.dart';

/// Official 列表模式: 無限捲動 / 分頁. Default paged.
enum ListMode { scroll, paged }

const _propertyName = 'listMode';
ListMode _mode = ListMode.paged;
final listModeEvent = Event();

Future<void> initListMode() async {
  final raw = await methods.loadProperty(k: _propertyName);
  _mode = raw == ListMode.scroll.name ? ListMode.scroll : ListMode.paged;
}

ListMode get currentListMode => _mode;

Future<void> setListMode(ListMode mode) async {
  await methods.saveProperty(k: _propertyName, v: mode.name);
  _mode = mode;
  listModeEvent.broadcast();
}

/// Last page seen per list, so paged lists reopen where the user left.
final Map<String, int> _pageMemory = {};

Future<int> rememberedPage(String key) async {
  final hit = _pageMemory[key];
  if (hit != null) return hit;
  final v = int.tryParse(await methods.loadProperty(k: 'listPage:$key')) ?? 1;
  _pageMemory[key] = v < 1 ? 1 : v;
  return _pageMemory[key]!;
}

Future<void> rememberPage(String key, int page) async {
  _pageMemory[key] = page;
  await methods.saveProperty(k: 'listPage:$key', v: '$page');
}

/// Grid or list layout per surface (home tabs, search, shelf).
final Map<String, bool> _gridMemory = {};

Future<bool> loadGrid(String key, {bool fallback = true}) async {
  final hit = _gridMemory[key];
  if (hit != null) return hit;
  final raw = await methods.loadProperty(k: 'grid:$key');
  return _gridMemory[key] = raw.isEmpty ? fallback : raw == 'true';
}

bool cachedGrid(String key, {bool fallback = true}) => _gridMemory[key] ?? fallback;

Future<void> saveGrid(String key, bool grid) async {
  _gridMemory[key] = grid;
  await methods.saveProperty(k: 'grid:$key', v: '$grid');
}
