import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';
import 'package:marie/src/rust/api/wax.dart' as rust;

import '../basic/api.dart';
import '../configs/login_state.dart';
import '../i18n/i18n.dart';
import '../theme/colors.dart';
import '../widgets/comment_row.dart';
import '../widgets/controls.dart';

const _emojis = [
  '😀', '😂', '🤣', '😊', '😍', '😘', '😎', '🤔', '😏', '😳', '😭', '😡', '🥵', '🥺', '😱', '🤤', //
  '👍', '👎', '👏', '🙏', '💪', '🤝', '👀', '🔥', '❤️', '💔', '💯', '🎉', '🌸', '🍑', '🍆', '💦',
];

class CommentsPage extends StatefulWidget {
  final int aid;
  final String title;

  const CommentsPage({super.key, required this.aid, this.title = ''});

  @override
  State<CommentsPage> createState() => _CommentsPageState();
}

class _CommentsPageState extends State<CommentsPage> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  final List<CommentItem> _list = [];
  String _sort = 'hot';
  int _page = 1;
  int _total = 0;
  bool _ended = false;
  bool _loading = false;
  bool _sending = false;
  bool _emoji = false;
  Object? _error;
  CommentItem? _replyTo;

  @override
  void initState() {
    super.initState();
    loginEvent.subscribe(_rebuild);
    _reload();
  }

  @override
  void dispose() {
    loginEvent.unsubscribe(_rebuild);
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _rebuild(_) {
    if (mounted) setState(() {});
  }

  Future<void> _reload() async {
    _list.clear();
    _page = 1;
    _ended = false;
    await _load();
  }

  Future<void> _load() async {
    if (_loading || _ended) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final raw = jsonDecode(await rust.comments(aid: widget.aid, sort: _sort, page: _page));
      final m = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{'list': raw};
      final list = asMapList(m['list']).map(CommentItem.fromJson).toList();
      if (!mounted) return;
      setState(() {
        _list.addAll(list.where((e) => !_list.any((x) => x.id == e.id)));
        _total = asInt(m['total'] ?? m['count'], _total);
        _ended = m['ended'] == true || list.isEmpty;
        _page++;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await rust.commentPost(aid: widget.aid, pid: _replyTo?.id ?? 0, content: text);
      _input.clear();
      _focus.unfocus();
      setState(() {
        _replyTo = null;
        _emoji = false;
      });
      if (mounted) showToast(context, t('發表成功'));
      await _reload();
    } catch (e) {
      if (mounted) showToast(context, '$e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _sortSwitch() {
    final c = context.c;
    Widget item(String v, String label) => GestureDetector(
          onTap: () {
            if (_sort == v) return;
            setState(() => _sort = v);
            _reload();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: _sort == v ? FontWeight.w700 : FontWeight.w500,
                color: _sort == v ? c.text : c.mute,
              ),
            ),
          ),
        );
    return Row(children: [item('hot', t('熱門')), Container(width: 1, height: 12, color: c.hairline), item('new', t('最新'))]);
  }

  Widget _bottomBar() {
    final c = context.c;
    final pad = MediaQuery.paddingOf(context).bottom;
    if (!isLogin) {
      return Container(
        padding: EdgeInsets.fromLTRB(12, 12, 12, 12 + pad),
        decoration: BoxDecoration(color: c.bg, border: Border(top: BorderSide(color: c.hairline, width: .6))),
        child: GestureDetector(
          onTap: () => openLogin(context),
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(999)),
            child: Text(t('登入後發表評論…'), style: TextStyle(fontSize: 13.5, color: c.mute)),
          ),
        ),
      );
    }
    final canSend = _input.text.trim().isNotEmpty && !_sending;
    return Container(
      padding: EdgeInsets.fromLTRB(10, 8, 10, 8 + (_emoji ? 0 : pad)),
      decoration: BoxDecoration(color: c.bg, border: Border(top: BorderSide(color: c.hairline, width: .6))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_replyTo != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6, left: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      t('回覆 @{replyTo}', {'replyTo': _replyTo!.author}),
                      style: TextStyle(fontSize: 12, color: c.mute),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => setState(() => _replyTo = null),
                    child: Icon(Ionicons.close, size: 16, color: c.mute),
                  ),
                ],
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              GestureDetector(
                onTap: () {
                  setState(() => _emoji = !_emoji);
                  if (_emoji) {
                    _focus.unfocus();
                  } else {
                    _focus.requestFocus();
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.only(right: 8, bottom: 6),
                  child: Icon(_emoji ? Ionicons.keypad_outline : Ionicons.happy_outline, size: 26, color: c.icon),
                ),
              ),
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(minHeight: 38, maxHeight: 90),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(12)),
                  child: TextField(
                    controller: _input,
                    focusNode: _focus,
                    maxLines: null,
                    onChanged: (_) => setState(() {}),
                    onTap: () => setState(() => _emoji = false),
                    style: TextStyle(fontSize: 14, color: c.text),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      hintText: _replyTo != null ? t('回覆 @{replyTo}', {'replyTo': _replyTo!.author}) : t('說點什麼…'),
                      hintStyle: TextStyle(fontSize: 14, color: c.mute),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: canSend ? _send : null,
                child: Container(
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: canSend ? c.blue : (c.dark ? const Color(0xFF3A3F47) : const Color(0xFFCBD5E1)),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _sending ? '…' : t('發送'),
                    style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
          if (_emoji)
            Padding(
              padding: EdgeInsets.only(top: 8, bottom: pad),
              child: SizedBox(
                height: 180,
                child: GridView.count(
                  crossAxisCount: 8,
                  children: [
                    for (final e in _emojis)
                      GestureDetector(
                        onTap: () {
                          final sel = _input.selection;
                          final text = _input.text;
                          final start = sel.isValid ? sel.start : text.length;
                          final end = sel.isValid ? sel.end : text.length;
                          _input.value = TextEditingValue(
                            text: text.replaceRange(start, end, e),
                            selection: TextSelection.collapsed(offset: start + e.length),
                          );
                          setState(() {});
                        },
                        child: Center(child: Text(e, style: const TextStyle(fontSize: 24))),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      backgroundColor: c.bg,
      body: Column(
        children: [
          SubPageBar(
            title: _total > 0 ? t('評論 ({n})', {'n': _total}) : t('評論'),
            hairline: true,
            actions: [_sortSwitch()],
          ),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.metrics.extentAfter < 400) _load();
                return false;
              },
              child: RefreshIndicator(
                color: c.blue,
                backgroundColor: c.card,
                onRefresh: _reload,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  children: [
                    for (final it in _list)
                      CommentRow(
                        item: it,
                        onReply: (target, root) => requireLogin(context, () {
                          setState(() => _replyTo = target);
                          _focus.requestFocus();
                        }),
                      ),
                    if (_error != null)
                      ErrorView(text: '$_error', onRetry: _load)
                    else if (_loading)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        child: Center(child: Text(t('載入中…'), style: TextStyle(fontSize: 12.5, color: c.mute))),
                      )
                    else if (_list.isEmpty)
                      EmptyView(text: t('還沒有評論，來搶沙發吧～'), icon: Ionicons.chatbubbles_outline)
                    else if (_ended)
                      EndFooter(text: t('沒有更多評論了')),
                  ],
                ),
              ),
            ),
          ),
          _bottomBar(),
        ],
      ),
    );
  }
}
