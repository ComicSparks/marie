import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';
import 'package:marie/src/rust/api/types.dart';
import 'package:marie/src/rust/api/wax.dart' as rust;

import '../basic/api.dart';
import '../basic/nav.dart';
import '../configs/is_pro.dart';
import '../configs/list_mode.dart';
import '../configs/login_state.dart';
import '../configs/versions.dart';
import '../i18n/i18n.dart';
import '../screens/components/badge.dart';
import '../screens/exports_screen.dart';
import '../theme/colors.dart';
import '../widgets/album_feed.dart';
import '../widgets/cards.dart';
import '../widgets/controls.dart';
import '../widgets/floating_tab_bar.dart';
import '../widgets/shelf_row.dart';
import '../widgets/tabs.dart';
import 'about_page.dart';
import 'download_settings_page.dart';
import 'favclass_page.dart';
import 'me_page.dart';

class ShelfPage extends StatefulWidget {
  const ShelfPage({super.key});

  @override
  State<ShelfPage> createState() => _ShelfPageState();
}

class _ShelfPageState extends State<ShelfPage> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    versionEvent.subscribe(_rebuild);
    proEvent.subscribe(_rebuild);
  }

  @override
  void dispose() {
    versionEvent.unsubscribe(_rebuild);
    proEvent.unsubscribe(_rebuild);
    super.dispose();
  }

  void _rebuild(_) {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final bottom = FloatingTabBar.reserved(context);
    return Scaffold(
      backgroundColor: c.bg,
      body: Column(
        children: [
          SizedBox(height: MediaQuery.paddingOf(context).top),
          SizedBox(
            height: 50,
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(top: 4, bottom: 10),
                    child: AnimatedTabs(
                      labels: [t('我的書架'), t('離線下載'), t('瀏覽記錄'), t('我的')],
                      index: _tab,
                      badges: updateBadgeVisible() ? const {3} : const {},
                      onChanged: (i) => setState(() => _tab = i),
                    ),
                  ),
                ),
                if (_tab == 3) ...[
                  _HeaderIcon(
                    icon: Ionicons.flash_outline,
                    tooltip: t('發電'),
                    onTap: () => openDonate(context),
                  ),
                  VersionBadged(
                    child: _HeaderIcon(
                      icon: Ionicons.information_circle_outline,
                      tooltip: t('關於'),
                      onTap: () => push(context, const AboutPage()),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _tab,
              children: [
                _FavoritesTab(bottomInset: bottom),
                _DownloadsTab(bottomInset: bottom, active: _tab == 1),
                _HistoryTab(bottomInset: bottom, active: _tab == 2),
                MePage(bottomInset: bottom),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _HeaderIcon({required this.icon, required this.tooltip, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 22, color: context.c.icon)),
      ),
    );
  }
}

/// Toolbar row under the shelf tabs.
class _Toolbar extends StatelessWidget {
  final List<Widget> children;

  const _Toolbar({required this.children});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(children: children),
    );
  }
}

class _SearchBox extends StatelessWidget {
  final ValueChanged<String> onChanged;

  const _SearchBox({required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      height: 38,
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: [
          Icon(Ionicons.search_outline, size: 16, color: c.mute),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              autofocus: true,
              onChanged: onChanged,
              style: TextStyle(fontSize: 13.5, color: c.text),
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: t('搜索書架:標題、標籤或分類,空格分隔多個詞'),
                hintStyle: TextStyle(fontSize: 13, color: c.mute),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

bool _matches(String title, String query) {
  final words = query.toLowerCase().split(RegExp(r'\s+')).where((e) => e.isNotEmpty);
  final t = title.toLowerCase();
  return words.every(t.contains);
}

class _EditBar extends StatelessWidget {
  final int selected;
  final bool allSelected;
  final VoidCallback onToggleAll;
  final VoidCallback? onMove;
  final VoidCallback onDelete;
  final VoidCallback onDone;

  const _EditBar({
    required this.selected,
    required this.allSelected,
    required this.onToggleAll,
    required this.onDelete,
    required this.onDone,
    this.onMove,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return _Toolbar(children: [
      GestureDetector(
        onTap: onToggleAll,
        child: Text(allSelected ? t('取消全選') : t('全選'), style: TextStyle(fontSize: 13.5, color: c.blue)),
      ),
      const SizedBox(width: 12),
      Text(t('已選 {n}', {'n': selected}), style: TextStyle(fontSize: 13, color: c.sub)),
      const Spacer(),
      if (onMove != null)
        ToolChip(icon: Ionicons.albums_outline, label: t('移動'), onTap: selected == 0 ? null : onMove),
      const SizedBox(width: 6),
      ToolChip(icon: Ionicons.trash_outline, label: t('刪除'), color: MC.danger, onTap: selected == 0 ? null : onDelete),
      const SizedBox(width: 10),
      GestureDetector(
        onTap: onDone,
        child: Text(t('完成'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.blue)),
      ),
    ]);
  }
}

class _LoginHint extends StatelessWidget {
  const _LoginHint();

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 80),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Ionicons.library_outline, size: 42, color: c.iconMute),
            const SizedBox(height: 10),
            Text(t('登入後可收藏、評論、私信').replaceAll(RegExp(r'[、,，]\s*私信'), ''),
                style: TextStyle(fontSize: 13, color: c.mute)),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () => openLogin(context),
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: c.blue, borderRadius: BorderRadius.circular(999)),
                child: Text(t('登入'), style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- 我的書架

class _FavClass {
  final int id;
  final String name;

  const _FavClass(this.id, this.name);
}

class _FavoritesTab extends StatefulWidget {
  final double bottomInset;

  const _FavoritesTab({required this.bottomInset});

  @override
  State<_FavoritesTab> createState() => _FavoritesTabState();
}

class _FavoritesTabState extends State<_FavoritesTab> {
  final _feedKey = GlobalKey<AlbumFeedState>();
  List<_FavClass> _classes = [];
  int _cid = 0;
  bool _grid = false;
  bool _desc = true;
  bool _searching = false;
  String _query = '';
  bool _editing = false;
  final Set<int> _selected = {};
  List<Album> _shown = [];

  @override
  void initState() {
    super.initState();
    loginEvent.subscribe(_onLogin);
    loadGrid('shelf-fav', fallback: false).then((v) => mounted ? setState(() => _grid = v) : null);
    _loadClasses();
  }

  @override
  void dispose() {
    loginEvent.unsubscribe(_onLogin);
    super.dispose();
  }

  void _onLogin(_) {
    if (!mounted) return;
    setState(() {});
    if (isLogin) _loadClasses();
  }

  Future<void> _loadClasses() async {
    if (!isLogin) return;
    try {
      final r = await apiGet('favclass', query: {'aid': 0});
      final list = asMapList(r['list'] ?? r['data']);
      if (mounted) {
        setState(() => _classes = list.map((m) => _FavClass(asInt(m['id']), asStr(m['name']))).toList());
      }
    } catch (_) {}
  }

  String get _cidName {
    if (_cid == 0) return t('全部書架');
    return _classes.firstWhere((e) => e.id == _cid, orElse: () => _FavClass(_cid, t('默認書架'))).name;
  }

  Future<void> _chooseClass() async {
    final v = await showChoiceSheet<int>(
      context,
      title: t('書架'),
      selected: _cid,
      items: [(0, t('全部書架')), for (final c in _classes) (c.id, c.name)],
    );
    if (v != null && v != _cid) setState(() => _cid = v);
  }

  Future<void> _move() async {
    final v = await showChoiceSheet<int>(
      context,
      title: t('移動 {n} 項到書架', {'n': _selected.length}),
      items: [for (final c in _classes) (c.id, c.name)],
    );
    if (v == null) return;
    var failed = 0;
    for (final id in _selected) {
      try {
        await apiPost('fav_add', {'aid': id, 'favcid': v});
      } catch (_) {
        failed++;
      }
    }
    if (!mounted) return;
    if (failed > 0) showToast(context, t('{n} 項移動失敗,請稍後重試', {'n': failed}));
    setState(() {
      _editing = false;
      _selected.clear();
    });
    rust.clearApiCache();
    _feedKey.currentState?.reload();
  }

  Future<void> _delete(Iterable<int> ids) async {
    if (!await confirmSheet(context, t('確定刪除選中的 {n} 項?', {'n': ids.length}), danger: true, ok: t('刪除'))) {
      return;
    }
    for (final id in ids.toList()) {
      try {
        await apiPost('fav_del', {'aid': id});
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _editing = false;
      _selected.clear();
    });
    rust.clearApiCache();
    _feedKey.currentState?.reload();
  }

  Widget _body(List<Album> all) {
    var list = _query.isEmpty ? all : all.where((a) => _matches('${a.title} ${a.category}', _query)).toList();
    if (!_desc) list = list.reversed.toList();
    _shown = list;
    if (list.isEmpty) return EmptyView(text: t('暫無內容'));
    if (_grid && !_editing) {
      return CategoryGrid(albums: list, onTap: (a) => openDetail(context, a));
    }
    return Column(
      children: [
        for (final a in list)
          ShelfRow(
            cover: a.cover,
            title: a.title,
            editing: _editing,
            selected: _selected.contains(a.id),
            onTap: _editing
                ? () => setState(() => _selected.contains(a.id) ? _selected.remove(a.id) : _selected.add(a.id))
                : () => openDetail(context, a),
            onLongPress: () => setState(() {
              _editing = true;
              _selected.add(a.id);
            }),
            metas: [
              Meta(t('書架分類'), _cid == 0 ? t('全部書架') : _cidName),
              if (a.time.isNotEmpty) Meta(t('收藏時間'), a.time),
              if (a.category.isNotEmpty) Meta(t('分類'), a.category),
            ],
            buttons: [
              Btn(t('立即閱讀'), kind: BtnKind.primary, onTap: () => openReader(context, a.toSimple())),
              Btn(t('取消收藏'), kind: BtnKind.danger, onTap: () => _delete([a.id])),
            ],
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!isLogin) return const _LoginHint();
    return Column(
      children: [
        if (_editing)
          _EditBar(
            selected: _selected.length,
            allSelected: _shown.isNotEmpty && _selected.length == _shown.length,
            onToggleAll: () => setState(() {
              if (_selected.length == _shown.length) {
                _selected.clear();
              } else {
                _selected.addAll(_shown.map((e) => e.id));
              }
            }),
            onMove: _classes.isEmpty ? null : _move,
            onDelete: () => _delete(_selected),
            onDone: () => setState(() {
              _editing = false;
              _selected.clear();
            }),
          )
        else
          _Toolbar(children: [
            Flexible(child: FilterButton(label: _cidName, maxWidth: 110, onTap: _chooseClass)),
            const Spacer(),
            ToolChip(
              icon: Ionicons.swap_vertical_outline,
              filled: false,
              onTap: () => setState(() => _desc = !_desc),
            ),
            ToolChip(
              icon: _searching ? Ionicons.close_circle_outline : Ionicons.search_outline,
              filled: false,
              onTap: () => setState(() {
                _searching = !_searching;
                if (!_searching) _query = '';
              }),
            ),
            ToolChip(
              icon: _grid ? Ionicons.list : Ionicons.grid_outline,
              filled: false,
              onTap: () {
                setState(() => _grid = !_grid);
                saveGrid('shelf-fav', _grid);
              },
            ),
            ToolChip(icon: Ionicons.create_outline, filled: false, onTap: () => setState(() => _editing = true)),
            ToolChip(
              icon: Ionicons.options_outline,
              filled: false,
              onTap: () async {
                await push(context, const FavclassPage());
                _loadClasses();
              },
            ),
          ]),
        if (_searching) _SearchBox(onChanged: (v) => setState(() => _query = v)),
        Expanded(
          child: AlbumFeed(
            key: _feedKey,
            memoryKey: 'fav:$_cid',
            onDonate: () => openDonate(context),
            bottomInset: widget.bottomInset,
            padding: EdgeInsets.symmetric(horizontal: _grid && !_editing ? 11 : 14),
            loader: (page) async => AlbumPage.fromJson(
              await apiGet('favorites', query: {'page': page, if (_cid > 0) 'favcid': _cid}),
              page,
            ),
            builder: (context, list) => _body(list),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- 離線下載

class _DownloadsTab extends StatefulWidget {
  final double bottomInset;
  final bool active;

  const _DownloadsTab({required this.bottomInset, required this.active});

  @override
  State<_DownloadsTab> createState() => _DownloadsTabState();
}

class _DownloadsTabState extends State<_DownloadsTab> {
  List<ComicDownloadDto> _list = [];
  bool _loaded = false;
  int _status = -1;
  bool _searching = false;
  String _query = '';
  bool _editing = false;
  final Set<int> _selected = {};
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void didUpdateWidget(covariant _DownloadsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _refresh();
    _schedule();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _schedule() {
    _timer?.cancel();
    if (!widget.active) return;
    if (_list.any((e) => e.status == 0 && !e.deleting) || _list.any((e) => e.deleting)) {
      _timer = Timer(const Duration(seconds: 2), _refresh);
    }
  }

  Future<void> _refresh() async {
    try {
      final r = await rust.downloads();
      if (!mounted) return;
      setState(() {
        _list = r.downloads;
        _loaded = true;
      });
      downloadedIds.value = r.downloads.map((e) => e.id).toSet();
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
    _schedule();
  }

  List<ComicDownloadDto> get _filtered => _list.where((e) {
        if (_status >= 0 && e.status != _status) return false;
        if (_query.isNotEmpty && !_matches(e.title, _query)) return false;
        return true;
      }).toList();

  String _statusLabel(int s) => switch (s) {
        0 => t('下載中'),
        1 => t('已完成'),
        2 => t('失敗'),
        _ => t('全部狀態'),
      };

  Future<void> _delete(Iterable<int> ids) async {
    if (!await confirmSheet(context, t('確定刪除選中的 {n} 項?', {'n': ids.length}), danger: true, ok: t('刪除'))) {
      return;
    }
    for (final id in ids.toList()) {
      await rust.deleteDownloadById(id: id);
    }
    setState(() {
      _editing = false;
      _selected.clear();
    });
    _refresh();
  }

  void _read(ComicDownloadDto e) async {
    final simple = ComicSimple(id: e.id, cover: e.cover, title: e.title, favouriteId: 0);
    var rank = 0;
    try {
      rank = await rust.loadComicViewLog(comicId: e.id);
    } catch (_) {}
    if (mounted) openReader(context, simple, initRank: rank);
  }

  Widget _row(ComicDownloadDto e) {
    final done = e.status == 1;
    final failed = e.status == 2;
    final pct = e.pageCount > 0 ? e.pageDown / e.pageCount : 0.0;
    return ShelfRow(
      cover: e.cover,
      title: e.title,
      editing: _editing,
      selected: _selected.contains(e.id),
      coverBadge: done ? const CachedBadge() : null,
      onTap: _editing
          ? () => setState(() => _selected.contains(e.id) ? _selected.remove(e.id) : _selected.add(e.id))
          : () => openDetail(context, Album(id: e.id, title: e.title, cover: e.cover)),
      onLongPress: () => setState(() {
        _editing = true;
        _selected.add(e.id);
      }),
      metas: [
        Meta(t('下載進度'), '${e.pageDown} / ${e.pageCount} ${t('頁')}'),
        Meta(t('狀態'), e.deleting ? t('刪除中') : _statusLabel(e.status)),
        if (!done) ProgressLine(pct.toDouble(), color: failed ? MC.danger : null),
      ],
      buttons: [
        if (done || e.pageDown > 0) Btn(t('立即閱讀'), kind: BtnKind.primary, onTap: () => _read(e)),
        if (failed)
          Btn(t('重試下載'), onTap: () async {
            await rust.resetDownload();
            _refresh();
          }),
        if (e.status == 0) Btn(t('排隊中')),
        Btn(t('刪除緩存'), kind: BtnKind.danger, onTap: () => _delete([e.id])),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final list = _filtered;
    final failed = _list.where((e) => e.status == 2).length;
    return Column(
      children: [
        if (_editing)
          _EditBar(
            selected: _selected.length,
            allSelected: list.isNotEmpty && _selected.length == list.length,
            onToggleAll: () => setState(() {
              if (_selected.length == list.length) {
                _selected.clear();
              } else {
                _selected.addAll(list.map((e) => e.id));
              }
            }),
            onDelete: () => _delete(_selected),
            onDone: () => setState(() {
              _editing = false;
              _selected.clear();
            }),
          )
        else
          _Toolbar(children: [
            FilterButton(
              label: _statusLabel(_status),
              maxWidth: 90,
              onTap: () async {
                final v = await showChoiceSheet<int>(
                  context,
                  title: t('全部狀態'),
                  selected: _status,
                  items: [(-1, t('全部')), (0, t('下載中')), (1, t('已完成')), (2, t('失敗'))],
                );
                if (v != null) setState(() => _status = v);
              },
            ),
            const SizedBox(width: 6),
            if (failed > 0)
              Flexible(
                child: ToolChip(
                  icon: Ionicons.play_circle_outline,
                  label: t('繼續全部 {n} 項', {'n': failed}),
                  color: c.blue,
                  onTap: () async {
                    await rust.resetDownload();
                    _refresh();
                  },
                ),
              ),
            const Spacer(),
            ToolChip(
              icon: _searching ? Ionicons.close_circle_outline : Ionicons.search_outline,
              filled: false,
              onTap: () => setState(() {
                _searching = !_searching;
                if (!_searching) _query = '';
              }),
            ),
            ToolChip(
              icon: Ionicons.share_outline,
              filled: false,
              onTap: () => push(context, const ExportsScreen()),
            ),
            ToolChip(icon: Ionicons.create_outline, filled: false, onTap: () => setState(() => _editing = true)),
            ToolChip(
              icon: Ionicons.settings_outline,
              filled: false,
              onTap: () => push(context, const DownloadSettingsPage()),
            ),
          ]),
        if (_searching) _SearchBox(onChanged: (v) => setState(() => _query = v)),
        Expanded(
          child: RefreshIndicator(
            color: c.blue,
            backgroundColor: c.card,
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(14, 0, 14, widget.bottomInset),
              children: [
                if (_loaded && list.isEmpty) EmptyView(text: t('暫無內容'), icon: Ionicons.cloud_download_outline),
                for (final e in list) _row(e),
                if (list.isNotEmpty && !_editing)
                  Center(
                    child: TextButton.icon(
                      onPressed: () => _delete(list.map((e) => e.id)),
                      icon: const Icon(Ionicons.trash_outline, size: 15, color: MC.danger),
                      label: Text(t('清除全部'), style: const TextStyle(color: MC.danger, fontSize: 13)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- 瀏覽記錄

class _HistoryTab extends StatefulWidget {
  final double bottomInset;
  final bool active;

  const _HistoryTab({required this.bottomInset, required this.active});

  @override
  State<_HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<_HistoryTab> {
  final List<ComicSimple> _list = [];
  final Map<int, int> _progress = {};
  int _page = 1;
  int _maxPage = 1;
  bool _loading = false;
  bool _grid = false;
  bool _searching = false;
  String _query = '';
  bool _editing = false;
  final Set<int> _selected = {};

  @override
  void initState() {
    super.initState();
    loadGrid('shelf-history', fallback: false).then((v) => mounted ? setState(() => _grid = v) : null);
    _reload();
  }

  @override
  void didUpdateWidget(covariant _HistoryTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _reload();
  }

  Future<void> _reload() async {
    _list.clear();
    _page = 1;
    await _load(1);
  }

  Future<void> _load(int page) async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final r = await rust.fetchHistory(pageNumber: page);
      for (final c in r.comics) {
        try {
          _progress[c.id] = await rust.loadComicViewLog(comicId: c.id);
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        if (page == 1) _list.clear();
        _list.addAll(r.comics);
        _page = page;
        _maxPage = r.maxPage;
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _delete(Iterable<int> ids) async {
    if (!await confirmSheet(context, t('確定刪除選中的 {n} 項?', {'n': ids.length}), danger: true, ok: t('刪除'))) {
      return;
    }
    for (final id in ids.toList()) {
      await rust.clearHistoryById(id: id);
      if (isLogin) {
        try {
          await apiPost('history_del', {'aid': id});
        } catch (_) {}
      }
    }
    setState(() {
      _editing = false;
      _selected.clear();
    });
    _reload();
  }

  Future<void> _clearAll() async {
    if (!await confirmSheet(context, t('確定清除全部瀏覽記錄?(本機與服務器記錄都會清除)'), danger: true, ok: t('清除'))) {
      return;
    }
    await rust.clearHistory();
    if (isLogin) {
      try {
        await apiPost('history_clear', {});
      } catch (_) {}
    }
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final list = _query.isEmpty ? _list : _list.where((e) => _matches(e.title, _query)).toList();
    return Column(
      children: [
        if (_editing)
          _EditBar(
            selected: _selected.length,
            allSelected: list.isNotEmpty && _selected.length == list.length,
            onToggleAll: () => setState(() {
              if (_selected.length == list.length) {
                _selected.clear();
              } else {
                _selected.addAll(list.map((e) => e.id));
              }
            }),
            onDelete: () => _delete(_selected),
            onDone: () => setState(() {
              _editing = false;
              _selected.clear();
            }),
          )
        else
          _Toolbar(children: [
            Text(t('共 {n} 本', {'n': _list.length}), style: TextStyle(fontSize: 12.5, color: c.mute)),
            const Spacer(),
            ToolChip(
              icon: _searching ? Ionicons.close_circle_outline : Ionicons.search_outline,
              filled: false,
              onTap: () => setState(() {
                _searching = !_searching;
                if (!_searching) _query = '';
              }),
            ),
            ToolChip(
              icon: _grid ? Ionicons.list : Ionicons.grid_outline,
              filled: false,
              onTap: () {
                setState(() => _grid = !_grid);
                saveGrid('shelf-history', _grid);
              },
            ),
            ToolChip(icon: Ionicons.create_outline, filled: false, onTap: () => setState(() => _editing = true)),
            ToolChip(icon: Ionicons.trash_outline, color: MC.danger, filled: false, onTap: _clearAll),
          ]),
        if (_searching) _SearchBox(onChanged: (v) => setState(() => _query = v)),
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n is ScrollUpdateNotification &&
                  n.metrics.extentAfter < 400 &&
                  !_loading &&
                  _page < _maxPage) {
                _load(_page + 1);
              }
              return false;
            },
            child: RefreshIndicator(
              color: c.blue,
              backgroundColor: c.card,
              onRefresh: _reload,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(_grid && !_editing ? 11 : 14, 0, _grid && !_editing ? 11 : 14, widget.bottomInset),
                children: [
                  if (!_loading && list.isEmpty) EmptyView(text: t('暫無內容'), icon: Ionicons.time_outline),
                  if (_grid && !_editing)
                    CategoryGrid(
                      albums: list.map((e) => Album(id: e.id, title: e.title, cover: e.cover)).toList(),
                      onTap: (a) => openDetail(context, a),
                    )
                  else
                    for (final e in list)
                      ShelfRow(
                        cover: e.cover,
                        title: e.title,
                        editing: _editing,
                        selected: _selected.contains(e.id),
                        onTap: _editing
                            ? () => setState(
                                () => _selected.contains(e.id) ? _selected.remove(e.id) : _selected.add(e.id))
                            : () => openDetail(context, Album(id: e.id, title: e.title, cover: e.cover)),
                        onLongPress: () => setState(() {
                          _editing = true;
                          _selected.add(e.id);
                        }),
                        metas: [
                          Meta(t('閱讀進度'), t('讀至 {p} 頁', {'p': (_progress[e.id] ?? 0) + 1})),
                        ],
                        buttons: [
                          Btn(t('繼續閱讀'), kind: BtnKind.primary, onTap: () {
                            openReader(context, e, initRank: _progress[e.id] ?? 0).then((_) => _reload());
                          }),
                          Btn(t('刪除記錄'), kind: BtnKind.danger, onTap: () => _delete([e.id])),
                        ],
                      ),
                  if (_loading && _list.isNotEmpty) const LoadingFooter(),
                  if (!_loading && _list.isNotEmpty && _page >= _maxPage) const EndFooter(),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
