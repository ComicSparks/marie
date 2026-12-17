import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:ionicons/ionicons.dart';

import '../basic/api.dart';
import '../basic/categories.dart';
import '../basic/nav.dart';
import '../configs/list_mode.dart';
import '../i18n/i18n.dart';

import '../theme/colors.dart';
import '../widgets/album_feed.dart';
import '../widgets/cards.dart';
import '../widgets/controls.dart';
import '../widgets/floating_tab_bar.dart';
import '../widgets/pager.dart';
import '../widgets/tabs.dart';
import '../widgets/tap.dart';

const _sections = [
  ('最新更新', 0),
  ('同人誌', 5),
  ('單行本', 6),
  ('雜誌&短篇', 7),
  ('寫真&Cosplay', 3),
  ('韓漫', 19),
  ('3D&漫畫', 22),
  ('AI圖集', 37),
];

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;
  int _cateId = 0;
  String _rankType = 'week';
  int _rankCate = 0;
  bool _cateGrid = true;
  bool _rankGrid = false;
  bool _collapsed = false;
  String? _panel;

  @override
  void initState() {
    super.initState();
    loadCateTree().then((_) => mounted ? setState(() {}) : null);
    loadGrid('home-cate', fallback: true).then((v) => mounted ? setState(() => _cateGrid = v) : null);
    loadGrid('home-rank', fallback: false).then((v) => mounted ? setState(() => _rankGrid = v) : null);
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0) return false;
    if (n is UserScrollNotification) {
      if (n.direction == ScrollDirection.reverse && n.metrics.pixels > 40 && !_collapsed) {
        setState(() => _collapsed = true);
      } else if (n.direction == ScrollDirection.forward && _collapsed) {
        setState(() => _collapsed = false);
      }
    } else if (n is ScrollUpdateNotification && n.metrics.pixels <= 0 && _collapsed) {
      setState(() => _collapsed = false);
    }
    return false;
  }

  void _openCate(int id) {
    setState(() {
      _cateId = id;
      _tab = 1;
      _panel = null;
    });
  }

  Widget _layoutToggle(bool grid, VoidCallback onTap) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 32,
        height: 32,
        child: Icon(grid ? Ionicons.list : Ionicons.grid_outline, size: 20, color: context.c.icon),
      ),
    );
  }

  Widget _searchPill() {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
      child: GestureDetector(
        onTap: () => openSearch(context),
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(color: c.searchPill, borderRadius: BorderRadius.circular(999)),
          child: Row(
            children: [
              Icon(Ionicons.search, size: 17, color: c.mute),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t('搜尋漫畫、作者、作品名'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: c.mute),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Style toggle and category filter, packed to the right of the home tabs.
  /// Kept out of the tab's own width so switching pages does not resize the tabs.
  Widget _tabTools() {
    final ranking = _tab == 2;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _layoutToggle(ranking ? _rankGrid : _cateGrid, () {
          if (ranking) {
            setState(() => _rankGrid = !_rankGrid);
            saveGrid('home-rank', _rankGrid);
          } else {
            setState(() => _cateGrid = !_cateGrid);
            saveGrid('home-cate', _cateGrid);
          }
        }),
        const SizedBox(width: 6),
        FilterButton(
          label: ranking ? (_rankCate == 0 ? t('全部') : cateLabel(_rankCate, t)) : cateLabel(_cateId, t),
          active: _panel == (ranking ? 'rank' : 'cate'),
          maxWidth: 120,
          onTap: () => setState(() {
            final id = ranking ? 'rank' : 'cate';
            _panel = _panel == id ? null : id;
          }),
        ),
      ],
    );
  }

  Widget _filterRow() {
    if (_tab != 2) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
      child: RankTabs(
        value: _rankType,
        onChanged: (v) => setState(() => _rankType = v),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final top = MediaQuery.paddingOf(context).top;
    final bottom = FloatingTabBar.reserved(context);
    return Scaffold(
      backgroundColor: c.bg,
      body: Column(
        children: [
          SizedBox(height: top),
          ClipRect(
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              alignment: Alignment.bottomCenter,
              heightFactor: _collapsed ? 0 : 1,
              child: _searchPill(),
            ),
          ),
          SizedBox(
            height: 46,
            child: Padding(
              padding: const EdgeInsets.only(left: 18, right: 10),
              child: Row(
                children: [
                  AnimatedTabs.home(
                    labels: [t('首頁'), t('分類'), t('排行榜')],
                    index: _tab,
                    onChanged: (i) => setState(() {
                      _tab = i;
                      _panel = null;
                    }),
                  ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: _tab == 0
                          ? const SizedBox.shrink()
                          : FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: _tabTools(),
                            ),
                    ),
                  ),
                  ClipRect(
                    child: AnimatedAlign(
                      alignment: Alignment.centerLeft,
                      widthFactor: _collapsed ? 1 : 0,
                      duration: const Duration(milliseconds: 160),
                      child: IgnorePointer(
                        ignoring: !_collapsed,
                        child: AnimatedOpacity(
                          opacity: _collapsed ? 1 : 0,
                          duration: const Duration(milliseconds: 160),
                          child: GestureDetector(
                            onTap: () => openSearch(context),
                            child: SizedBox(
                              width: 38,
                              height: 38,
                              child: Icon(Ionicons.search, size: 21, color: c.icon),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          _filterRow(),
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: _onScroll,
                    child: IndexedStack(
                      index: _tab,
                      children: [
                        _HomeSections(bottomInset: bottom, onMore: _openCate),
                        AlbumFeed(
                          key: ValueKey('home-cate-$_cateId'),
                          memoryKey: 'cat:$_cateId',
                          onDonate: () => openDonate(context),
                          bottomInset: bottom,
                          padding: EdgeInsets.symmetric(horizontal: _cateGrid ? 11 : 14),
                          emptyText: t('該分類暫無內容'),
                          loader: (page) async => AlbumPage.fromJson(
                            await apiGet('albums', query: {'cate_id': _cateId, 'page': page, 'limit': 20}, cacheSeconds: 600),
                            page,
                          ),
                          builder: (context, list) => _cateGrid
                              ? ValueListenableBuilder<Set<int>>(
                                  valueListenable: downloadedIds,
                                  builder: (context, ids, _) => CategoryGrid(
                                    albums: list,
                                    cached: ids,
                                    onTap: (a) => openDetail(context, a),
                                  ),
                                )
                              : Column(
                                  children: [
                                    for (final a in list) MangaListRow(album: a, onTap: () => openDetail(context, a)),
                                  ],
                                ),
                        ),
                        AlbumFeed(
                          key: ValueKey('home-rank-$_rankType-$_rankCate'),
                          memoryKey: 'rank:$_rankType:$_rankCate',
                          onDonate: () => openDonate(context),
                          bottomInset: bottom,
                          padding: EdgeInsets.symmetric(horizontal: _rankGrid ? 11 : 14),
                          emptyText: t('暫無排行數據'),
                          emptyIcon: Ionicons.podium_outline,
                          loader: (page) async => AlbumPage.fromJson(
                            await apiGet(
                              'ranking',
                              query: {'type': _rankType, 'cate_id': _rankCate, 'page': page},
                              cacheSeconds: 600,
                            ),
                            page,
                          ),
                          builder: (context, list) => _rankGrid
                              ? CategoryGrid(albums: list, showRank: true, onTap: (a) => openDetail(context, a))
                              : Column(
                                  children: [
                                    for (final a in list) RankRow(album: a, onTap: () => openDetail(context, a)),
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_panel != null) ...[
                  Positioned.fill(
                    child: GestureDetector(
                      onTap: () => setState(() => _panel = null),
                      child: const ColoredBox(color: Color.fromRGBO(0, 0, 0, 0.16)),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    right: 12,
                    top: 0,
                    child: CategoryPanel(
                      selected: _panel == 'rank' ? _rankCate : _cateId,
                      onSelect: (id) => setState(() {
                        if (_panel == 'rank') {
                          _rankCate = id;
                        } else {
                          _cateId = id;
                        }
                        _panel = null;
                      }),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Dropdown panel: main categories on the left, subcategories on the right.
class CategoryPanel extends StatefulWidget {
  final int selected;
  final ValueChanged<int> onSelect;

  const CategoryPanel({super.key, required this.selected, required this.onSelect});

  @override
  State<CategoryPanel> createState() => _CategoryPanelState();
}

class _CategoryPanelState extends State<CategoryPanel> with SingleTickerProviderStateMixin {
  late int _main;
  late final AnimationController _anim =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 180))..forward();

  @override
  void initState() {
    super.initState();
    _main = cateTree.firstWhere(
      (m) => m.id == widget.selected || m.subs.any((s) => s.id == widget.selected),
      orElse: () => cateTree.first,
    ).id;
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final main = cateTree.firstWhere((m) => m.id == _main, orElse: () => cateTree.first);
    final subs = [CateNode(main.id, '全部'), ...main.subs];
    return FadeTransition(
      opacity: _anim,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, -0.04), end: Offset.zero).animate(
          CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic),
        ),
        child: Container(
          height: 340,
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.hairline),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: .14), blurRadius: 14, offset: const Offset(0, 8)),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            children: [
              Container(
                width: 140,
                color: c.card2,
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  children: [
                    for (final m in cateTree)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (m.subs.isEmpty) {
                            widget.onSelect(m.id);
                          } else {
                            setState(() => _main = m.id);
                          }
                        },
                        child: Container(
                          height: 44,
                          color: m.id == _main ? c.card : Colors.transparent,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Row(
                            children: [
                              Container(
                                width: 3,
                                height: 14,
                                margin: const EdgeInsets.only(right: 8),
                                decoration: BoxDecoration(
                                  color: m.id == _main ? c.blue : Colors.transparent,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  m.id == 0 ? t('全部分類') : t(m.name),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: m.id == _main ? FontWeight.w700 : FontWeight.w500,
                                    color: m.id == _main ? c.blue : c.text,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  children: [
                    for (final s in subs)
                      Tap(
                        onTap: () => widget.onSelect(s.id),
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  t(s.name),
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: s.id == widget.selected ? c.blue : c.text,
                                    fontWeight: s.id == widget.selected ? FontWeight.w600 : FontWeight.w400,
                                  ),
                                ),
                              ),
                              if (s.id == widget.selected) Icon(Ionicons.checkmark, size: 16, color: c.blue),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeSections extends StatefulWidget {
  final double bottomInset;
  final ValueChanged<int> onMore;

  const _HomeSections({required this.bottomInset, required this.onMore});

  @override
  State<_HomeSections> createState() => _HomeSectionsState();
}

class _HomeSectionsState extends State<_HomeSections> with AutomaticKeepAliveClientMixin {
  final Map<int, List<Album>> _data = {};
  final Map<int, Object> _errors = {};

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load(false);
  }

  Future<void> _load(bool force) async {
    await Future.wait(_sections.map((s) async {
      try {
        final r = await apiGet(
          'albums',
          query: {'cate_id': s.$2, 'page': 1, 'limit': 20},
          cacheSeconds: force ? 1 : 600,
        );
        if (!mounted) return;
        setState(() {
          _data[s.$2] = Album.listOf(r['list']).take(6).toList();
          _errors.remove(s.$2);
        });
      } catch (e) {
        if (mounted) setState(() => _errors[s.$2] = e);
      }
    }));
  }

  Widget _skeleton() {
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth * 0.315;
      return Wrap(
        spacing: (box.maxWidth - w * 3) / 2,
        runSpacing: 14,
        children: [
          for (var i = 0; i < 6; i++)
            SizedBox(
              width: w,
              child: Column(
                children: [
                  SkeletonBox(width: w, height: w / 0.75),
                  const SizedBox(height: 8),
                  SkeletonBox(width: w * .8, height: 10, radius: 4),
                ],
              ),
            ),
        ],
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final c = context.c;
    return RefreshIndicator(
      color: c.blue,
      backgroundColor: c.card,
      onRefresh: () => _load(true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(bottom: widget.bottomInset),
        children: [
          for (final s in _sections)
            Section(
              title: t(s.$1),
              onMore: () => widget.onMore(s.$2),
              child: _data[s.$2] != null
                  ? MiniCardWrap(albums: _data[s.$2]!, onTap: (a) => openDetail(context, a))
                  : _errors[s.$2] != null
                      ? GestureDetector(
                          onTap: () => _load(true),
                          child: Container(
                            height: 80,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(8)),
                            child: Text(t('載入失敗,點擊重試'), style: TextStyle(fontSize: 12.5, color: c.mute)),
                          ),
                        )
                      : _skeleton(),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
