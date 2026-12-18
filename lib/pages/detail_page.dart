import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ionicons/ionicons.dart';
import 'package:marie/src/rust/api/types.dart';
import 'package:marie/src/rust/api/wax.dart' as rust;

import '../basic/api.dart';
import '../basic/nav.dart';
import '../configs/host.dart';
import '../configs/login_state.dart';
import '../i18n/i18n.dart';
import '../theme/colors.dart';
import '../widgets/cards.dart';
import '../widgets/comment_row.dart';
import '../widgets/controls.dart';
import '../widgets/net_image.dart';
import '../widgets/tap.dart';
import 'comments_page.dart';
import 'tag_page.dart';
import 'uploader_page.dart';

class DetailPage extends StatefulWidget {
  final Album album;

  const DetailPage({super.key, required this.album});

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  final _scroll = ScrollController();
  bool _scrolled = false;
  Map<String, dynamic>? _d;
  Object? _error;
  bool _faved = false;
  bool _favBusy = false;
  int _favCount = 0;
  List<Album> _chapters = [];
  int _chapterTotal = 0;
  int? _resume;
  int _resumeChapter = -1;
  List<Album> _alsoRead = [];
  List<Album> _tagRec = [];
  List<Album> _hot = [];
  ComicDownloadDto? _download;
  Timer? _dlTimer;

  Album get a => widget.album;

  bool get _isSeries => asInt(_d?['is_series']) == 1 || a.isSeries;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final s = _scroll.offset > 8;
      if (s != _scrolled) setState(() => _scrolled = s);
    });
    _load();
    _loadProgress();
    _loadDownload();
  }

  @override
  void dispose() {
    _dlTimer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final d = await apiGet('detail', query: {'aid': a.id}, cacheSeconds: isLogin ? 0 : 300);
      if (!mounted) return;
      setState(() {
        _d = d;
        _faved = d['faved'] == true || asInt(d['faved']) == 1;
        _favCount = asInt(d['fav_count']);
      });
      if (_isSeries) _loadChapters();
      _loadRecs();
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _loadChapters() async {
    try {
      final r = await apiGet('chapters', query: {'sid': a.id, 'page': 1, 'limit': 500, 'order': 'asc'}, cacheSeconds: 300);
      if (!mounted) return;
      setState(() {
        _chapters = Album.listOf(r['list']);
        _chapterTotal = asInt(r['total'], _chapters.length);
      });
    } catch (_) {}
  }

  Future<void> _loadRecs() async {
    Future<List<Album>> get(String act, Map<String, Object?> q) async {
      try {
        return Album.listOf((await apiGet(act, query: q, cacheSeconds: 1800))['list']).take(6).toList();
      } catch (_) {
        return [];
      }
    }

    final r = await Future.wait([
      get('also_read', {'aid': a.id, 'limit': 6}),
      get('tag_rec', {'aid': a.id, 'limit': 6}),
      get('ranking', {'type': 'week', 'cate_id': asInt(_d?['cate_id']), 'page': 1}),
    ]);
    if (!mounted) return;
    setState(() {
      _alsoRead = r[0];
      _tagRec = r[1];
      _hot = r[2].where((e) => e.id != a.id).take(6).toList();
    });
  }

  Future<void> _loadProgress() async {
    try {
      if (await rust.hasComicViewLog(comicId: a.id)) {
        final p = await rust.loadComicViewLog(comicId: a.id);
        if (mounted) setState(() => _resume = p);
      }
    } catch (_) {}
  }

  Future<void> _loadDownload() async {
    try {
      final r = await rust.downloads();
      final hit = r.downloads.where((e) => e.id == a.id).toList();
      if (!mounted) return;
      setState(() => _download = hit.isEmpty ? null : hit.first);
      _dlTimer?.cancel();
      if (_download != null && _download!.status == 0) {
        _dlTimer = Timer(const Duration(seconds: 2), _loadDownload);
      }
    } catch (_) {}
  }

  ComicSimple get _simple => ComicSimple(
        id: a.id,
        cover: asStr(_d?['cover']).isNotEmpty ? asStr(_d!['cover']) : a.cover,
        title: asStr(_d?['title']).isNotEmpty ? asStr(_d!['title']) : a.title,
        favouriteId: 0,
      );

  int get _commentCount => asInt(_d?['cmt_count'] ?? _d?['comments'], a.comments);

  Future<void> _read({int? chapterIndex}) async {
    if (_isSeries) {
      if (_chapters.isEmpty) return;
      final idx = chapterIndex ?? (_resumeChapter >= 0 ? _resumeChapter : 0);
      final ch = _chapters[idx.clamp(0, _chapters.length - 1)];
      await openReader(
        context,
        ch.toSimple(),
        chapters: _chapters.map((e) => e.toSimple()).toList(),
        chapterIndex: idx,
        series: _simple,
        commentCount: _commentCount,
      );
      setState(() => _resumeChapter = idx);
    } else {
      await openReader(context, _simple, initRank: _resume ?? 0, commentCount: _commentCount);
      if (isLogin) {
        rust.loadComicViewLog(comicId: a.id).then((p) {
          apiPost('read_mark', {'aid': a.id, 'page': p + 1}).catchError((_) => <String, dynamic>{});
        }).catchError((_) {});
      }
    }
    _loadProgress();
  }

  Future<void> _toggleFav() async {
    await requireLogin(context, () async {
      if (_favBusy) return;
      setState(() => _favBusy = true);
      try {
        if (_faved) {
          await apiPost('fav_del', {'aid': a.id});
          setState(() {
            _faved = false;
            _favCount = (_favCount - 1).clamp(0, 1 << 30);
          });
        } else {
          var favcid = 0;
          try {
            final r = await apiGet('favclass', query: {'aid': a.id});
            final list = asMapList(r['list'] ?? r['data']);
            if (list.length > 1 && mounted) {
              final v = await showChoiceSheet<int>(
                context,
                title: t('加入書架'),
                items: [for (final m in list) (asInt(m['id']), asStr(m['name']))],
              );
              if (v == null) return;
              favcid = v;
            } else if (list.length == 1) {
              favcid = asInt(list.first['id']);
            }
          } catch (_) {}
          await apiPost('fav_add', {'aid': a.id, 'favcid': favcid});
          setState(() {
            _faved = true;
            _favCount++;
          });
        }
        rust.clearApiCache();
      } catch (e) {
        if (mounted) showToast(context, '$e');
      } finally {
        if (mounted) setState(() => _favBusy = false);
      }
    });
  }

  Future<void> _downloadTap() async {
    if (_download != null) {
      if (_download!.status == 1) {
        showToast(context, t('已緩存'));
      }
      return;
    }
    try {
      final comics = _isSeries ? _chapters.map((e) => e.toSimple()).toList() : [_simple];
      if (comics.isEmpty) return;
      await rust.pushToDownloads(host: host, comics: comics);
      if (mounted) showToast(context, t('已加入下載隊列'));
      refreshDownloadedIds();
      _loadDownload();
    } catch (e) {
      if (mounted) showToast(context, '$e');
    }
  }

  void _openComments() {
    push(context, CommentsPage(aid: a.id, title: _simple.title));
  }

  // ------------------------------------------------------------ UI

  Widget _topBar() {
    final c = context.c;
    return Container(
      padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
      decoration: BoxDecoration(
        color: c.bg,
        border: Border(bottom: BorderSide(color: _scrolled ? c.hairline : Colors.transparent, width: .6)),
      ),
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            const SizedBox(width: 4),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).maybePop(),
              child: SizedBox(width: 44, height: 44, child: Icon(Ionicons.chevron_back, size: 27, color: c.text)),
            ),
            Expanded(
              child: AnimatedOpacity(
                opacity: _scrolled ? 1 : 0,
                duration: const Duration(milliseconds: 150),
                child: Text(
                  _simple.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.text),
                ),
              ),
            ),
            GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: _simple.title));
                showToast(context, t('已複製'));
              },
              child: SizedBox(width: 44, height: 44, child: Icon(Ionicons.copy_outline, size: 20, color: c.icon)),
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    final c = context.c;
    final d = _d ?? {};
    final author = asStr(d['author']);
    final category = asStr(d['category']).isNotEmpty ? asStr(d['category']) : a.category;
    final pages = asInt(d['pages'], a.pages);
    final meta = [
      if (category.isNotEmpty) category,
      if (_isSeries) t('{n}話', {'n': _chapterTotal}) else if (pages > 0) '${pages}P',
      t('{n} 收藏', {'n': formatCount(_favCount)}),
    ].join(' · ');
    String status;
    if (_isSeries) {
      status = _resumeChapter >= 0 ? t('讀到第{n}話', {'n': _resumeChapter + 1}) : t('未讀');
    } else if (_resume != null) {
      status = pages > 0 && _resume! + 1 >= pages
          ? t('已讀完')
          : t('看過 · 讀到 {p} / {t} 頁', {'p': _resume! + 1, 't': pages});
    } else {
      status = t('未讀');
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .2), blurRadius: 8, offset: const Offset(0, 4))],
            ),
            child: NetImage(_simple.cover, width: 104, height: 138, radius: BorderRadius.circular(10)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(
                  _simple.title,
                  maxLines: 3,
                  style: TextStyle(fontSize: 15.5, height: 21 / 15.5, fontWeight: FontWeight.w600, color: c.text),
                ),
                if (author.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: () => _openUploader(),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(author, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12.5, color: c.blue)),
                        ),
                        Icon(Ionicons.chevron_forward, size: 12, color: c.blue),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Text(meta, style: TextStyle(fontSize: 12, color: c.sub)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Ionicons.checkmark_circle_outline, size: 13, color: _resume != null || _resumeChapter >= 0 ? MC.success : c.mute),
                    const SizedBox(width: 3),
                    Flexible(child: Text(status, style: TextStyle(fontSize: 12, color: c.sub))),
                  ],
                ),
                if (asStr(d['time']).isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(t('更新 {time}', {'time': asStr(d['time'])}), style: TextStyle(fontSize: 11.5, color: c.mute)),
                ],
                if (_isSeries) ...[
                  const SizedBox(height: 6),
                  SeriesTags(isSeries: true, status: asInt(d['series_status'], a.seriesStatus), small: false),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actions() {
    final c = context.c;
    final pages = asInt(_d?['pages'], a.pages);
    String label;
    if (_isSeries) {
      label = _resumeChapter >= 0 ? t('繼續閱讀 第{n}話', {'n': _resumeChapter + 1}) : t('開始閱讀');
    } else if (_resume != null && _resume! > 0 && (pages == 0 || _resume! + 1 < pages)) {
      label = t('繼續閱讀 · 第{resumeP}頁', {'resumeP': _resume! + 1});
    } else {
      label = t('開始閱讀');
    }
    final dl = _download;
    Widget dlIcon;
    if (dl == null) {
      dlIcon = const Icon(Ionicons.download_outline, size: 20, color: MC.success);
    } else if (dl.status == 1) {
      dlIcon = const Icon(Ionicons.checkmark_done, size: 20, color: MC.success);
    } else if (dl.pageCount > 0 && dl.pageDown > 0) {
      dlIcon = Text('${(dl.pageDown * 100 / dl.pageCount).floor()}%',
          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: MC.success));
    } else {
      dlIcon = const Icon(Ionicons.time_outline, size: 20, color: MC.amber);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: Tap(
              onTap: _d == null ? null : () => _read(),
              radius: BorderRadius.circular(12),
              color: const Color(0xFF3B82F6),
              child: SizedBox(
                height: 46,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Ionicons.book, size: 18, color: Colors.white),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: _toggleFav,
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: c.dark ? const Color.fromRGBO(236, 72, 153, 0.18) : const Color(0xFFFDE7EF),
                border: Border.all(color: c.dark ? const Color.fromRGBO(236, 72, 153, 0.4) : const Color(0xFFF9C9DC)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(_faved ? Ionicons.heart : Ionicons.heart_outline, size: 21, color: MC.pink),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: _downloadTap,
            child: Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.dark ? const Color.fromRGBO(22, 163, 74, 0.18) : const Color(0xFFE6F7EC),
                border: Border.all(color: c.dark ? const Color.fromRGBO(22, 163, 74, 0.4) : const Color(0xFFBFE9CD)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: dlIcon,
            ),
          ),
        ],
      ),
    );
  }

  void _openUploader() {
    final d = _d ?? {};
    final uid = asInt(d['uid']);
    if (uid <= 0) return;
    push(context, UploaderPage(uid: uid, name: asStr(d['author']), avatar: asStr(d['author_avatar'])));
  }

  Widget _chapterSection() {
    final c = context.c;
    return DetailSection(
      title: t('章節目錄'),
      trailing: _chapters.length > 6
          ? GestureDetector(
              onTap: _openChapterSheet,
              child: Row(children: [
                Text(t('展開'), style: TextStyle(fontSize: 12.5, color: c.mute)),
                Icon(Ionicons.chevron_forward, size: 14, color: c.mute),
              ]),
            )
          : null,
      child: _chapters.isEmpty
          ? Text(t('這個合集還沒有章節'), style: TextStyle(fontSize: 13, color: c.mute))
          : LayoutBuilder(
              builder: (context, box) {
                final columns = chapterGridColumns(box.maxWidth);
                final chipWidth = chapterChipWidth(box.maxWidth, columns);
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < _chapters.length && i < 6; i++) _chapterChip(i, chipWidth),
                  ],
                );
              },
            ),
    );
  }

  String _chapterLabel(int i) {
    final title = _chapters[i].title;
    if (title.isEmpty) return t('第{n}話', {'n': i + 1});
    return title;
  }

  Widget _chapterChip(int i, double width) {
    final c = context.c;
    final active = i == _resumeChapter;
    return GestureDetector(
      onTap: () => _read(chapterIndex: i),
      child: Container(
        width: width,
        height: 68,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? c.selectedBg : c.card,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          _chapterLabel(i),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.5, height: 1.25, color: active ? c.blue : c.text),
        ),
      ),
    );
  }

  void _openChapterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      barrierColor: const Color.fromRGBO(0, 0, 0, 0.45),
      builder: (ctx) {
        final c = ctx.c;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * .7),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                  child: Row(children: [
                    Text(t('章節目錄'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.text)),
                    const SizedBox(width: 6),
                    Text('($_chapterTotal)', style: TextStyle(fontSize: 12, color: c.sub)),
                  ]),
                ),
                Flexible(
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final columns = chapterGridColumns(box.maxWidth - 32);
                      return GridView.builder(
                        shrinkWrap: true,
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          mainAxisExtent: 68,
                        ),
                        itemCount: _chapters.length,
                        itemBuilder: (_, i) => GestureDetector(
                          onTap: () {
                            Navigator.of(ctx).pop();
                            _read(chapterIndex: i);
                          },
                          child: Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: i == _resumeChapter ? c.selectedBg : c.card2,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _chapterLabel(i),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.25,
                                color: i == _resumeChapter ? c.blue : c.text,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<String> get _tags {
    final raw = _d?['tags'];
    if (raw is List) {
      return raw.map((e) => e is Map ? asStr(e['name'] ?? e['tag']) : '$e').where((e) => e.isNotEmpty).toList();
    }
    if (raw is String && raw.isNotEmpty) return raw.split(RegExp(r'[,，\s]+')).where((e) => e.isNotEmpty).toList();
    return [];
  }

  Widget _uploaderCard() {
    final c = context.c;
    final d = _d ?? {};
    final author = asStr(d['author']);
    if (author.isEmpty) return const SizedBox.shrink();
    final avatar = asStr(d['author_avatar']);
    return DetailSection(
      title: t('投稿者'),
      child: Tap(
        onTap: _openUploader,
        radius: BorderRadius.circular(14),
        color: c.card,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipOval(
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: avatar.isEmpty
                      ? Container(color: c.card2, child: Icon(Ionicons.person, size: 20, color: c.mute))
                      : NetImage(avatar),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(author, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.text)),
                    if (asInt(d['author_tougao']) > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(t('已投稿 {n} 部作品', {'n': asInt(d['author_tougao'])}),
                            style: TextStyle(fontSize: 11.5, color: c.mute)),
                      ),
                  ],
                ),
              ),
              Icon(Ionicons.chevron_forward, size: 18, color: c.iconMute),
            ],
          ),
        ),
      ),
    );
  }

  Widget _commentsSection() {
    final c = context.c;
    final preview = _d?['cmt_preview'];
    final list = asMapList(preview is Map ? preview['list'] : preview).map(CommentItem.fromJson).toList();
    final count = _commentCount;
    return DetailSection(
      title: count > 0 ? t('評論 ({n})', {'n': count}) : t('評論'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(t('還沒有評論，來搶沙發吧～'), style: TextStyle(fontSize: 13, color: c.mute)),
            )
          else
            for (final it in list.take(3)) CommentRow(item: it, preview: true),
          const SizedBox(height: 10),
          Tap(
            onTap: _openComments,
            radius: BorderRadius.circular(10),
            color: c.dark ? const Color.fromRGBO(47, 125, 246, 0.16) : const Color(0xFFF1F5FD),
            child: SizedBox(
              height: 42,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Ionicons.chatbubble_ellipses_outline, size: 15, color: c.blue),
                  const SizedBox(width: 6),
                  Text(
                    count > list.length ? t('查看全部 {cCount} 則評論', {'cCount': count}) : t('進入評論區 · 發表評論'),
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: c.blue),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _recs(String title, List<Album> list) {
    if (list.isEmpty) return const SizedBox.shrink();
    return DetailSection(
      title: title,
      child: MiniCardWrap(albums: list, onTap: (x) => openDetail(context, x)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget body;
    if (_error != null && _d == null) {
      final gone = '$_error'.contains('404') || '$_error'.contains('不存在');
      body = gone
          ? EmptyView(text: t('作品不存在或已下架'), icon: Ionicons.alert_circle_outline)
          : ErrorView(text: '$_error', onRetry: _load);
    } else {
      final desc = asStr(_d?['desc']);
      body = ListView(
        controller: _scroll,
        padding: EdgeInsets.only(top: 8, bottom: 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          _header(),
          _actions(),
          if (_d == null) const LoadingFooter(),
          if (_d != null) ...[
            if (_isSeries) _chapterSection(),
            if (desc.isNotEmpty)
              DetailSection(
                title: t('簡介'),
                child: SelectableText(desc, style: TextStyle(fontSize: 13.5, height: 21 / 13.5, color: c.sub)),
              ),
            if (_tags.isNotEmpty)
              DetailSection(
                title: t('標籤'),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final tag in _tags)
                      GestureDetector(
                        onTap: () => push(context, TagPage(tag: tag)),
                        onLongPress: () => openSearch(context, keyword: tag),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                          decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(999)),
                          child: Text(tag, style: TextStyle(fontSize: 12.5, color: c.sub)),
                        ),
                      ),
                  ],
                ),
              ),
            _uploaderCard(),
            _commentsSection(),
            _recs(t('看過這本的人也看了'), _alsoRead),
            _recs(t('相似標籤推薦'), _tagRec),
            _recs(t('熱門推薦'), _hot),
          ],
        ],
      );
    }
    return Scaffold(
      backgroundColor: c.bg,
      body: Column(children: [_topBar(), Expanded(child: body)]),
    );
  }
}
