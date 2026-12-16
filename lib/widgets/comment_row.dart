import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ionicons/ionicons.dart';
import 'package:marie/src/rust/api/wax.dart' as rust;

import '../basic/api.dart';
import '../configs/login_state.dart';
import '../i18n/i18n.dart';
import '../theme/colors.dart';
import 'controls.dart';
import 'net_image.dart';

class CommentItem {
  final int id;
  final String author;
  final String avatar;
  final String content;
  final String time;
  final String replyTo;
  int likes;
  int dislikes;
  int myVote = 0;
  final int replyTotal;
  final List<CommentItem> replies;
  final List<CommentItem> repliesFull;

  CommentItem({
    required this.id,
    required this.author,
    required this.avatar,
    required this.content,
    required this.time,
    this.replyTo = '',
    this.likes = 0,
    this.dislikes = 0,
    this.replyTotal = 0,
    this.replies = const [],
    this.repliesFull = const [],
  });

  factory CommentItem.fromJson(Map<String, dynamic> j) {
    final author = j['author'];
    return CommentItem(
      id: asInt(j['id'] ?? j['plid']),
      author: author is Map ? asStr(author['name'] ?? author['nickname']) : asStr(author ?? j['nickname']),
      avatar: asStr(j['avatar'] ?? (author is Map ? author['avatar'] : null)),
      content: asStr(j['content']),
      time: asStr(j['time']),
      replyTo: asStr(j['reply_to']),
      likes: asInt(j['likes']),
      dislikes: asInt(j['dislikes']),
      replyTotal: asInt(j['reply_total']),
      replies: asMapList(j['replies']).map(CommentItem.fromJson).toList(),
      repliesFull: asMapList(j['replies_full']).map(CommentItem.fromJson).toList(),
    );
  }
}

/// Thumb up/down with count.
class VoteBtn extends StatelessWidget {
  final bool up;
  final bool active;
  final int count;
  final VoidCallback onTap;

  const VoteBtn({super.key, required this.up, required this.active, required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final color = active ? (up ? const Color(0xFF2F7DF6) : MC.danger) : c.mute;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(right: 14),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              up
                  ? (active ? Ionicons.thumbs_up : Ionicons.thumbs_up_outline)
                  : (active ? Ionicons.thumbs_down : Ionicons.thumbs_down_outline),
              size: 14,
              color: color,
            ),
            if (count > 0) ...[
              const SizedBox(width: 3),
              Text('$count', style: TextStyle(fontSize: 12, color: color)),
            ],
          ],
        ),
      ),
    );
  }
}

Future<void> _vote(BuildContext context, CommentItem item, int v, VoidCallback refresh) async {
  await requireLogin(context, () async {
    final prev = item.myVote;
    final next = prev == v ? 0 : v;
    if (prev == 1) item.likes--;
    if (prev == -1) item.dislikes--;
    if (next == 1) item.likes++;
    if (next == -1) item.dislikes++;
    item.myVote = next;
    refresh();
    try {
      await rust.commentVote(plid: item.id, vote: next == 0 ? v : next);
    } catch (e) {
      if (context.mounted) showToast(context, '$e');
    }
  });
}

class CommentRow extends StatefulWidget {
  final CommentItem item;
  final void Function(CommentItem target, CommentItem root)? onReply;
  final bool preview;

  const CommentRow({super.key, required this.item, this.onReply, this.preview = false});

  @override
  State<CommentRow> createState() => _CommentRowState();
}

class _CommentRowState extends State<CommentRow> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final item = widget.item;
    final full = item.repliesFull.isNotEmpty ? item.repliesFull : item.replies;
    final shown = _expanded ? full : item.replies;
    final total = item.replyTotal > 0 ? item.replyTotal : full.length;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.hairline, width: .6))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipOval(
            child: SizedBox(
              width: 36,
              height: 36,
              child: item.avatar.isEmpty
                  ? Container(color: c.card2, child: Icon(Ionicons.person, size: 20, color: c.mute))
                  : NetImage(item.avatar),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.author, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.sub)),
                const SizedBox(height: 4),
                GestureDetector(
                  onLongPress: () {
                    Clipboard.setData(ClipboardData(text: item.content));
                    showToast(context, t('已複製'));
                  },
                  child: Text(item.content, style: TextStyle(fontSize: 14, height: 20 / 14, color: c.text)),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(item.time, style: TextStyle(fontSize: 11.5, color: c.mute)),
                    const Spacer(),
                    VoteBtn(
                      up: true,
                      active: item.myVote == 1,
                      count: item.likes,
                      onTap: () => _vote(context, item, 1, () => setState(() {})),
                    ),
                    VoteBtn(
                      up: false,
                      active: item.myVote == -1,
                      count: item.dislikes,
                      onTap: () => _vote(context, item, -1, () => setState(() {})),
                    ),
                    if (widget.onReply != null)
                      GestureDetector(
                        onTap: () => widget.onReply!(item, item),
                        child: Text(t('回覆'), style: TextStyle(fontSize: 12.5, color: c.sub)),
                      ),
                  ],
                ),
                if (shown.isNotEmpty || total > 0)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(8)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final r in shown)
                          ReplyLine(
                            item: r,
                            onReply: widget.onReply == null ? null : () => widget.onReply!(r, item),
                          ),
                        if (!widget.preview && total > item.replies.length)
                          GestureDetector(
                            onTap: () => setState(() => _expanded = !_expanded),
                            child: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                _expanded ? t('收起 ▴') : t('查看全部 {n} 條回覆 ▾', {'n': total}),
                                style: const TextStyle(fontSize: 12.5, color: Color(0xFF2F7DF6)),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ReplyLine extends StatefulWidget {
  final CommentItem item;
  final VoidCallback? onReply;

  const ReplyLine({super.key, required this.item, this.onReply});

  @override
  State<ReplyLine> createState() => _ReplyLineState();
}

class _ReplyLineState extends State<ReplyLine> {
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final r = widget.item;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onReply,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(
                style: TextStyle(fontSize: 13, height: 19 / 13, color: c.text),
                children: [
                  TextSpan(text: r.author, style: TextStyle(color: c.sub, fontWeight: FontWeight.w600)),
                  if (r.replyTo.isNotEmpty) ...[
                    TextSpan(text: ' ${t('回覆')} ', style: TextStyle(color: c.mute)),
                    TextSpan(text: '@${r.replyTo}', style: const TextStyle(color: Color(0xFF0090FF))),
                  ],
                  TextSpan(text: '：', style: TextStyle(color: c.mute)),
                  TextSpan(text: r.content),
                ],
              ),
            ),
            Row(
              children: [
                Text(r.time, style: TextStyle(fontSize: 11, color: c.mute)),
                const Spacer(),
                VoteBtn(
                  up: true,
                  active: r.myVote == 1,
                  count: r.likes,
                  onTap: () => _vote(context, r, 1, () => setState(() {})),
                ),
                VoteBtn(
                  up: false,
                  active: r.myVote == -1,
                  count: r.dislikes,
                  onTap: () => _vote(context, r, -1, () => setState(() {})),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
