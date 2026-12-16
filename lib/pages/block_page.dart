import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';
import 'package:marie/src/rust/api/wax.dart' as rust;

import '../basic/api.dart';
import '../i18n/i18n.dart';
import '../theme/colors.dart';
import '../widgets/controls.dart';

/// 內容屏蔽: uploaders (max 10) and tags (max 20), synced with the site.
class BlockPage extends StatefulWidget {
  const BlockPage({super.key});

  @override
  State<BlockPage> createState() => _BlockPageState();
}

class _BlockPageState extends State<BlockPage> {
  List<Map<String, dynamic>> _uploaders = [];
  List<String> _tags = [];
  bool _loading = true;
  final _userCtl = TextEditingController();
  final _tagCtl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _userCtl.dispose();
    _tagCtl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await apiGet('block_get');
      if (!mounted) return;
      setState(() {
        _uploaders = asMapList(r['uploaders']);
        _tags = (r['tags'] is List ? r['tags'] as List : const []).map((e) => e is Map ? asStr(e['tag'] ?? e['name']) : '$e').toList();
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        showToast(context, '$e');
      }
    }
  }

  Future<void> _run(String act, Map<String, Object?> form) async {
    try {
      await apiPost(act, form);
      await rust.clearApiCache();
      await _load();
    } catch (e) {
      if (mounted) showToast(context, '$e');
    }
  }

  Widget _addRow(TextEditingController ctl, String hint, VoidCallback onAdd) {
    final c = context.c;
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(10)),
            child: TextField(
              controller: ctl,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => onAdd(),
              style: TextStyle(fontSize: 14, color: c.text),
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: hint,
                hintStyle: TextStyle(fontSize: 13.5, color: c.mute),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: ctl.text.trim().isEmpty ? null : onAdd,
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: ctl.text.trim().isEmpty ? (c.dark ? const Color(0xFF3A3F47) : const Color(0xFFCBD5E1)) : c.blue,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(t('添加'), style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w600)),
          ),
        ),
      ],
    );
  }

  Widget _chip(String text, VoidCallback onDelete) {
    final c = context.c;
    return Container(
      height: 30,
      padding: const EdgeInsets.only(left: 12, right: 6),
      decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(15)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, style: TextStyle(fontSize: 13, color: c.text)),
          const SizedBox(width: 2),
          GestureDetector(onTap: onDelete, child: Icon(Ionicons.close_circle, size: 17, color: c.mute)),
        ],
      ),
    );
  }

  Widget _card(List<Widget> children) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: context.c.card, borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SubPage(
      title: t('內容屏蔽'),
      body: _loading
          ? const LoadingFooter()
          : ListView(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
              children: [
                GroupLabel(t('屏蔽投稿者(最多 10)')),
                _card([
                  _addRow(_userCtl, t('輸入投稿者暱稱'), () {
                    final v = _userCtl.text.trim();
                    _userCtl.clear();
                    _run('block_add_user', {'name': v});
                  }),
                  const SizedBox(height: 10),
                  if (_uploaders.isEmpty)
                    Text(t('暫無屏蔽的投稿者'), style: TextStyle(fontSize: 12.5, color: c.mute))
                  else
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final u in _uploaders)
                        _chip(asStr(u['name'] ?? u['nickname']), () => _run('block_del_user', {'uid': u['uid'] ?? u['id']})),
                    ]),
                ]),
                GroupLabel(t('屏蔽標籤(最多 20)')),
                _card([
                  _addRow(_tagCtl, t('輸入要屏蔽的標籤'), () {
                    final v = _tagCtl.text.trim();
                    _tagCtl.clear();
                    _run('block_add_tag', {'tag': v});
                  }),
                  const SizedBox(height: 10),
                  if (_tags.isEmpty)
                    Text(t('暫無屏蔽的標籤'), style: TextStyle(fontSize: 12.5, color: c.mute))
                  else
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final tag in _tags) _chip(tag, () => _run('block_del_tag', {'tag': tag})),
                    ]),
                ]),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
                  child: Text(
                    t('屏蔽後,首頁與分類列表將不再顯示這些投稿者/標籤的作品。設定與網頁版同步。'),
                    style: TextStyle(fontSize: 12, height: 1.5, color: c.mute),
                  ),
                ),
              ],
            ),
    );
  }
}
