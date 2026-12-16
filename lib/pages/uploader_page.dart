import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';

import '../basic/api.dart';
import '../basic/nav.dart';
import '../i18n/i18n.dart';
import '../theme/colors.dart';
import '../widgets/cards.dart';
import '../widgets/controls.dart';
import '../widgets/net_image.dart';

/// Works by one uploader (`user_albums`, cursor paged).
class UploaderPage extends StatefulWidget {
  final int uid;
  final String name;
  final String avatar;

  const UploaderPage({super.key, required this.uid, required this.name, this.avatar = ''});

  @override
  State<UploaderPage> createState() => _UploaderPageState();
}

class _UploaderPageState extends State<UploaderPage> {
  final List<Album> _list = [];
  String _cursor = '';
  bool _ended = false;
  bool _loading = false;
  Object? _error;
  String _name = '';
  String _avatar = '';
  int _tougao = 0;

  @override
  void initState() {
    super.initState();
    _name = widget.name;
    _avatar = widget.avatar;
    _load();
  }

  Future<void> _load() async {
    if (_loading || _ended) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await apiGet('user_albums', query: {
        'uid': widget.uid,
        'limit': 20,
        if (_cursor.isNotEmpty) 'cursor': _cursor,
      }, cacheSeconds: 300);
      final user = r['user'];
      if (!mounted) return;
      setState(() {
        if (user is Map) {
          _name = asStr(user['name']).isNotEmpty ? asStr(user['name']) : _name;
          _avatar = asStr(user['avatar']).isNotEmpty ? asStr(user['avatar']) : _avatar;
          _tougao = asInt(user['tougao']);
        }
        final list = Album.listOf(r['list']);
        _list.addAll(list);
        _cursor = asStr(r['nextCursor']);
        _ended = r['ended'] == true || list.isEmpty || _cursor.isEmpty;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SubPage(
      title: _name,
      body: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.extentAfter < 500) _load();
          return false;
        },
        child: ListView(
          padding: EdgeInsets.fromLTRB(11, 4, 11, 24 + MediaQuery.paddingOf(context).bottom),
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(3, 0, 3, 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  ClipOval(
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: _avatar.isEmpty
                          ? Container(color: c.card2, child: Icon(Ionicons.person, size: 24, color: c.mute))
                          : NetImage(_avatar),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.text)),
                        if (_tougao > 0)
                          Text(t('已投稿 {n} 部作品', {'n': _tougao}), style: TextStyle(fontSize: 12, color: c.mute)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            CategoryGrid(albums: _list, onTap: (a) => openDetail(context, a)),
            if (_error != null)
              ErrorView(text: '$_error', onRetry: _load)
            else if (_loading)
              const LoadingFooter()
            else if (_ended && _list.isEmpty)
              EmptyView(text: t('暫無內容'))
            else if (_ended)
              const EndFooter(),
          ],
        ),
      ),
    );
  }
}
