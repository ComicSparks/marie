import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';

import '../basic/api.dart';
import '../basic/categories.dart';
import '../basic/methods.dart';
import '../basic/nav.dart';
import '../configs/list_mode.dart';
import '../i18n/i18n.dart';
import '../theme/colors.dart';
import '../widgets/album_feed.dart';
import '../widgets/cards.dart';

class SearchFilter {
  final Set<int> cate;
  final Set<int> xcate;
  final List<String> u;
  final List<String> xu;
  final List<String> tag;
  final List<String> xtag;

  const SearchFilter({
    this.cate = const {},
    this.xcate = const {},
    this.u = const [],
    this.xu = const [],
    this.tag = const [],
    this.xtag = const [],
  });

  int get count => cate.length + xcate.length + u.length + xu.length + tag.length + xtag.length;

  String apply(String kw) {
    String q(String v) => v.contains(' ') ? '"$v"' : v;
    return [
      kw.trim(),
      ...cate.map((e) => 'cate:$e'),
      ...xcate.map((e) => '-cate:$e'),
      ...u.map((e) => 'u:${q(e)}'),
      ...xu.map((e) => '-u:${q(e)}'),
      ...tag.map((e) => 'tag:"$e"'),
      ...xtag.map((e) => '-tag:"$e"'),
    ].where((e) => e.isNotEmpty).join(' ');
  }
}

class SearchPage extends StatefulWidget {
  final String initialKeyword;

  const SearchPage({super.key, this.initialKeyword = ''});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  late final _ctl = TextEditingController(text: widget.initialKeyword);
  final _focus = FocusNode();
  String _kw = '';
  String _sort = 'new';
  SearchFilter _filter = const SearchFilter();
  bool _grid = cachedGrid('search', fallback: true);
  List<String> _history = [];
  List<String> _hot = [];
  List<String> _related = [];
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _loadHot();
    loadGrid('search', fallback: true).then((v) => mounted ? setState(() => _grid = v) : null);
    if (widget.initialKeyword.isNotEmpty) {
      _submit(widget.initialKeyword);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctl.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    try {
      final raw = await methods.loadProperty(k: 'searchHistory');
      if (raw.isNotEmpty && mounted) setState(() => _history = List<String>.from(jsonDecode(raw) as List));
    } catch (_) {}
  }

  Future<void> _saveHistory() => methods.saveProperty(k: 'searchHistory', v: jsonEncode(_history));

  Future<void> _loadHot() async {
    try {
      final r = await apiGet('suggest', query: {'kw': ''}, cacheSeconds: 3600);
      final list = (r['list'] as List? ?? const []).map((e) => e is Map ? asStr(e['kw'] ?? e['name']) : '$e').toList();
      if (mounted) setState(() => _hot = list.where((e) => e.isNotEmpty).take(20).toList());
    } catch (_) {}
  }

  void _onChanged(String v) {
    setState(() {});
    _debounce?.cancel();
    if (v.trim().isEmpty) {
      setState(() => _related = []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 280), () async {
      try {
        final r = await apiGet('suggest', query: {'kw': v.trim()}, cacheSeconds: 600);
        final list = (r['list'] as List? ?? const []).map((e) => e is Map ? asStr(e['kw'] ?? e['name']) : '$e').toList();
        if (mounted && _ctl.text.trim() == v.trim()) setState(() => _related = list.take(12).toList());
      } catch (_) {}
    });
  }

  void _submit(String v) {
    final kw = v.trim();
    if (kw.isEmpty && _filter.count == 0) return;
    _focus.unfocus();
    _ctl.text = kw;
    setState(() {
      _kw = kw;
      _related = [];
      if (kw.isNotEmpty) {
        _history.remove(kw);
        _history.insert(0, kw);
        if (_history.length > 20) _history = _history.sublist(0, 20);
      }
    });
    _saveHistory();
  }

  Widget _chip(String text, VoidCallback onTap) {
    final c = context.c;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8, bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(999)),
        child: Text(text, style: TextStyle(fontSize: 13, color: c.sub)),
      ),
    );
  }

  Widget _idle() {
    final c = context.c;
    final showRelated = _ctl.text.trim().isNotEmpty && _related.isNotEmpty;
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.all(14),
      children: [
        if (showRelated) ...[
          Text(t('相關詞'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.sub)),
          const SizedBox(height: 6),
          for (final r in _related)
            InkWell(
              onTap: () => _submit(r),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(children: [
                  Icon(Ionicons.search, size: 15, color: c.mute),
                  const SizedBox(width: 10),
                  Expanded(child: Text(r, style: TextStyle(fontSize: 14, color: c.text))),
                ]),
              ),
            ),
        ] else ...[
          if (_history.isNotEmpty) ...[
            Row(children: [
              Expanded(child: Text(t('歷史搜索'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.sub))),
              GestureDetector(
                onTap: () {
                  setState(() => _history = []);
                  _saveHistory();
                },
                child: Row(children: [
                  Icon(Ionicons.trash_outline, size: 14, color: c.mute),
                  const SizedBox(width: 3),
                  Text(t('清除'), style: TextStyle(fontSize: 12.5, color: c.mute)),
                ]),
              ),
            ]),
            const SizedBox(height: 10),
            Wrap(children: [for (final h in _history) _chip(h, () => _submit(h))]),
            const SizedBox(height: 18),
          ],
          if (_hot.isNotEmpty) ...[
            Text(t('熱門搜索'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.sub)),
            const SizedBox(height: 6),
            Wrap(children: [for (final h in _hot) _chip(h, () => _submit(h))]),
          ],
        ],
      ],
    );
  }

  Widget _toolbar() {
    final c = context.c;
    const sorts = [('new', '最新'), ('hot', '熱門'), ('fav', '收藏')];
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 34,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(10)),
              child: Row(
                children: [
                  for (final s in sorts)
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _sort = s.$1),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _sort == s.$1 ? c.softBlue : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            t(s.$2),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _sort == s.$1 ? c.blue : c.sub,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _openFilter,
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: _filter.count > 0 ? c.softBlue : c.card,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(_filter.count > 0 ? Ionicons.funnel : Ionicons.funnel_outline,
                      size: 14, color: _filter.count > 0 ? c.blue : c.sub),
                  const SizedBox(width: 4),
                  Text(t('篩選'),
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _filter.count > 0 ? c.blue : c.sub)),
                  if (_filter.count > 0) ...[
                    const SizedBox(width: 4),
                    Container(
                      constraints: const BoxConstraints(minWidth: 16),
                      height: 16,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: c.blue, borderRadius: BorderRadius.circular(8)),
                      child: Text('${_filter.count}',
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openFilter() async {
    final r = await showModalBottomSheet<SearchFilter>(
      context: context,
      isScrollControlled: true,
      barrierColor: const Color.fromRGBO(0, 0, 0, 0.45),
      builder: (_) => _FilterPanel(value: _filter),
    );
    if (r != null) setState(() => _filter = r);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final searching = _kw.isNotEmpty || _filter.count > 0;
    final query = _filter.apply(_kw);
    return Scaffold(
      backgroundColor: c.bg,
      body: Column(
        children: [
          SizedBox(height: MediaQuery.paddingOf(context).top),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.of(context).maybePop(),
                  child: SizedBox(width: 36, height: 40, child: Icon(Ionicons.chevron_back, size: 26, color: c.text)),
                ),
                Expanded(
                  child: Container(
                    height: 38,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(color: c.searchPill, borderRadius: BorderRadius.circular(999)),
                    child: Row(
                      children: [
                        Icon(Ionicons.search, size: 16, color: c.mute),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _ctl,
                            focusNode: _focus,
                            textInputAction: TextInputAction.search,
                            onChanged: _onChanged,
                            onSubmitted: _submit,
                            onTap: () => setState(() {}),
                            style: TextStyle(fontSize: 14, color: c.text),
                            decoration: InputDecoration(
                              isCollapsed: true,
                              border: InputBorder.none,
                              hintText: t('搜尋漫畫、作者、作品名'),
                              hintStyle: TextStyle(fontSize: 14, color: c.mute),
                            ),
                          ),
                        ),
                        if (_ctl.text.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              _ctl.clear();
                              setState(() {
                                _related = [];
                                _kw = '';
                              });
                              _focus.requestFocus();
                            },
                            child: Icon(Ionicons.close_circle, size: 16, color: c.mute),
                          ),
                      ],
                    ),
                  ),
                ),
                if (searching)
                  GestureDetector(
                    onTap: () {
                      setState(() => _grid = !_grid);
                      saveGrid('search', _grid);
                    },
                    child: SizedBox(
                      width: 34,
                      height: 40,
                      child: Icon(_grid ? Ionicons.list : Ionicons.grid_outline, size: 20, color: c.icon),
                    ),
                  ),
                GestureDetector(
                  onTap: () => _submit(_ctl.text),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    child: Text(t('搜尋'), style: const TextStyle(fontSize: 14, color: Color(0xFF2F7DF6), fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
          if (!searching || _focus.hasFocus && _ctl.text.trim() != _kw)
            Expanded(child: _idle())
          else ...[
            _toolbar(),
            Expanded(
              child: AlbumFeed(
                key: ValueKey('search|$query|$_sort'),
                memoryKey: 'search:$query|$_sort',
                onDonate: () => openDonate(context),
                bottomInset: MediaQuery.paddingOf(context).bottom + 16,
                padding: EdgeInsets.symmetric(horizontal: _grid ? 11 : 14),
                emptyText: t('沒有找到相關內容'),
                emptyIcon: Ionicons.sad_outline,
                loader: (page) async => AlbumPage.fromJson(
                  await apiGet('search', query: {'kw': query, 'page': page, 'sort': _sort}, cacheSeconds: 300),
                  page,
                ),
                builder: (context, list) => _grid
                    ? CategoryGrid(albums: list, onTap: (a) => openDetail(context, a))
                    : Column(children: [for (final a in list) MangaListRow(album: a, onTap: () => openDetail(context, a))]),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterPanel extends StatefulWidget {
  final SearchFilter value;

  const _FilterPanel({required this.value});

  @override
  State<_FilterPanel> createState() => _FilterPanelState();
}

class _FilterPanelState extends State<_FilterPanel> {
  late Set<int> _cate = {...widget.value.cate};
  late Set<int> _xcate = {...widget.value.xcate};
  late final _u = TextEditingController(text: widget.value.u.join(','));
  late final _xu = TextEditingController(text: widget.value.xu.join(','));
  late final _tag = TextEditingController(text: widget.value.tag.join(','));
  late final _xtag = TextEditingController(text: widget.value.xtag.join(','));

  @override
  void dispose() {
    for (final c in [_u, _xu, _tag, _xtag]) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> _split(TextEditingController c) =>
      c.text.split(RegExp(r'[,，]')).map((e) => e.trim()).where((e) => e.isNotEmpty).toSet().toList();

  SearchFilter get _value => SearchFilter(
        cate: _cate,
        xcate: _xcate,
        u: _split(_u),
        xu: _split(_xu),
        tag: _split(_tag),
        xtag: _split(_xtag),
      );

  Widget _field(String label, String hint, TextEditingController ctl) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t(label), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.text)),
          const SizedBox(height: 6),
          Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(10)),
            child: TextField(
              controller: ctl,
              onChanged: (_) => setState(() {}),
              style: TextStyle(fontSize: 13.5, color: c.text),
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: t(hint),
                hintStyle: TextStyle(fontSize: 13, color: c.mute),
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
    final mains = cateTree.where((e) => e.id != 0).toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                  children: [
                    Text(t('篩選'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.text)),
                    const SizedBox(height: 6),
                    Text(
                      t('分類:點一下「只看」(藍色),再點「屏蔽」(紅色),再點恢復。數字是目前結果裡的篇數'),
                      style: TextStyle(fontSize: 11.5, height: 1.4, color: c.mute),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final m in mains)
                          GestureDetector(
                            onTap: () => setState(() {
                              if (_cate.contains(m.id)) {
                                _cate.remove(m.id);
                                _xcate.add(m.id);
                              } else if (_xcate.contains(m.id)) {
                                _xcate.remove(m.id);
                              } else {
                                _cate.add(m.id);
                              }
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: _cate.contains(m.id)
                                    ? c.softBlue
                                    : _xcate.contains(m.id)
                                        ? (c.dark ? const Color.fromRGBO(239, 68, 68, 0.16) : const Color(0xFFFDECEC))
                                        : c.card2,
                                border: Border.all(
                                  color: _xcate.contains(m.id)
                                      ? (c.dark ? const Color.fromRGBO(239, 68, 68, 0.45) : const Color(0xFFF3C1C1))
                                      : Colors.transparent,
                                ),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                t(m.name),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: _cate.contains(m.id)
                                      ? c.blue
                                      : _xcate.contains(m.id)
                                          ? (c.dark ? const Color(0xFFF87171) : const Color(0xFFC0392B))
                                          : c.sub,
                                  decoration: _xcate.contains(m.id) ? TextDecoration.lineThrough : null,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    _field('只看投稿者', '暱稱或用戶ID,逗號隔開', _u),
                    _field('屏蔽投稿者', '暱稱或用戶ID,逗號隔開', _xu),
                    _field('只看標籤', '完整標籤,逗號隔開', _tag),
                    _field('屏蔽標籤', '完整標籤,逗號隔開', _xtag),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.of(context).pop(const SearchFilter()),
                        child: Container(
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: c.hairline),
                          ),
                          child: Text(t('重置'), style: TextStyle(fontSize: 14.5, color: c.sub)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: GestureDetector(
                        onTap: () => Navigator.of(context).pop(_value),
                        child: Container(
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: c.blue, borderRadius: BorderRadius.circular(12)),
                          child: Text(
                            t('套用({n})', {'n': _value.count}),
                            style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w700),
                          ),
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
