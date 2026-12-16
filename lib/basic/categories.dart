import 'api.dart';

class CateNode {
  final int id;
  final String name;
  final List<CateNode> subs;

  const CateNode(this.id, this.name, [this.subs = const []]);
}

const _fallback = [
  CateNode(0, '全部'),
  CateNode(5, '同人誌', [CateNode(12, '日語'), CateNode(16, 'English'), CateNode(1, '漢化'), CateNode(2, 'CG畫集')]),
  CateNode(6, '單行本', [CateNode(13, '日語'), CateNode(17, 'English'), CateNode(9, '漢化')]),
  CateNode(7, '雜誌&短篇', [CateNode(14, '日語'), CateNode(18, 'English'), CateNode(10, '漢化')]),
  CateNode(3, '寫真&Cosplay'),
  CateNode(19, '韓漫', [CateNode(38, '合集'), CateNode(21, '生肉'), CateNode(20, '漢化')]),
  CateNode(22, '3D&漫畫', [CateNode(23, '漢化'), CateNode(24, '其他')]),
  CateNode(37, 'AI圖集'),
];

List<CateNode> _tree = _fallback;

List<CateNode> get cateTree => _tree;

Future<List<CateNode>> loadCateTree() async {
  try {
    final r = await apiGet('category_tree', cacheSeconds: 86400);
    final list = asMapList(r['tree']);
    if (list.isNotEmpty) {
      _tree = list
          .map((m) => CateNode(
                asInt(m['id']),
                asStr(m['name']),
                asMapList(m['subs']).map((s) => CateNode(asInt(s['id']), asStr(s['name']))).toList(),
              ))
          .toList();
      if (!_tree.any((e) => e.id == 0)) _tree = [const CateNode(0, '全部'), ..._tree];
    }
  } catch (_) {}
  return _tree;
}

/// Label for a category id, e.g. 「同人誌 · 漢化」.
String cateLabel(int id, String Function(String) tr) {
  for (final m in _tree) {
    if (m.id == id) return id == 0 ? tr('全部分類') : tr(m.name);
    for (final s in m.subs) {
      if (s.id == id) return '${tr(m.name)} · ${tr(s.name)}';
    }
  }
  return tr('全部分類');
}
