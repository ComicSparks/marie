import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';
import 'package:marie/src/rust/api/wax.dart' as rust;

import '../basic/api.dart';
import '../basic/commons.dart';
import '../i18n/i18n.dart';
import '../theme/colors.dart';
import '../widgets/controls.dart';

/// 書架管理: create, rename and delete favourite folders.
class FavclassPage extends StatefulWidget {
  const FavclassPage({super.key});

  @override
  State<FavclassPage> createState() => _FavclassPageState();
}

class _FavclassPageState extends State<FavclassPage> {
  List<Map<String, dynamic>> _list = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await apiGet('favclass', query: {'aid': 0});
      if (mounted) setState(() => _list = asMapList(r['list'] ?? r['data']));
    } catch (e) {
      if (mounted) showToast(context, '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      await rust.clearApiCache();
      await _load();
    } catch (e) {
      if (mounted) showToast(context, '$e');
    }
  }

  Future<void> _add() async {
    final name = await displayTextInputDialog(context, title: t('新建書架'));
    if (name == null || name.trim().isEmpty) return;
    _run(() => apiPost('favclass_add', {'name': name.trim()}));
  }

  Future<void> _edit(Map<String, dynamic> m) async {
    final action = await showChoiceSheet<String>(
      context,
      title: asStr(m['name']),
      items: [('rename', t('重命名')), ('delete', t('刪除'))],
    );
    if (!mounted) return;
    if (action == 'rename') {
      final name = await displayTextInputDialog(context, title: t('重命名'), src: asStr(m['name']));
      if (name == null || name.trim().isEmpty) return;
      _run(() => apiPost('favclass_edit', {'id': m['id'], 'name': name.trim()}));
    } else if (action == 'delete') {
      if (await confirmSheet(context, t('確定刪除?'), danger: true, ok: t('刪除'))) {
        _run(() => apiPost('favclass_del', {'id': m['id']}));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SubPage(
      title: t('書架管理'),
      actions: [
        GestureDetector(
          onTap: _add,
          child: SizedBox(width: 40, height: 40, child: Icon(Ionicons.add, size: 24, color: c.text)),
        ),
      ],
      body: _loading
          ? const LoadingFooter()
          : ListView(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
              children: [
                if (_list.isEmpty)
                  EmptyView(text: t('暫無內容'))
                else
                  CardGroup(children: [
                    for (final m in _list)
                      RowCard(
                        icon: Ionicons.folder_outline,
                        color: const Color(0xFF2F7DF6),
                        label: asStr(m['name']),
                        value: m['count'] == null ? null : '${m['count']}',
                        onTap: () => _edit(m),
                      ),
                  ]),
              ],
            ),
    );
  }
}
