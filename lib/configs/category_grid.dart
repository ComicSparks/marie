import 'package:event/event.dart';

import '../basic/methods.dart';

const _titleKey = 'categoryShowTitle';
const _columnKey = 'categoryColumnCount';
const defaultCategoryColumns = 4;

bool _showTitle = false;
int _columnCount = defaultCategoryColumns;
final categoryGridEvent = Event();

int clampCategoryColumns(int value) {
  if (value < 1) return 1;
  if (value > 10) return 10;
  return value;
}

Future<void> initCategoryGrid() async {
  final title = await methods.loadProperty(k: _titleKey);
  _showTitle = title == 'true';
  final raw = int.tryParse(await methods.loadProperty(k: _columnKey));
  _columnCount = raw == null ? defaultCategoryColumns : clampCategoryColumns(raw);
}

bool get categoryShowTitle => _showTitle;

int get categoryColumnCount => _columnCount;

Future<void> setCategoryShowTitle(bool value) async {
  await methods.saveProperty(k: _titleKey, v: '$value');
  _showTitle = value;
  categoryGridEvent.broadcast();
}

Future<void> setCategoryColumnCount(int value) async {
  final next = clampCategoryColumns(value);
  await methods.saveProperty(k: _columnKey, v: '$next');
  _columnCount = next;
  categoryGridEvent.broadcast();
}
