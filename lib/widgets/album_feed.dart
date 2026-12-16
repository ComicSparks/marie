import 'package:flutter/material.dart';

import '../basic/api.dart';
import '../configs/list_mode.dart';
import '../i18n/i18n.dart';
import '../theme/colors.dart';
import 'controls.dart';
import 'pager.dart';

typedef AlbumLoader = Future<AlbumPage> Function(int page);
typedef AlbumBodyBuilder = Widget Function(BuildContext context, List<Album> albums);

/// Loads a paged act and shows it either as infinite scroll or with a [Pager],
/// following the global 列表模式. Non-donors stop at page 5 with a [LimitCard].
class AlbumFeed extends StatefulWidget {
  final String memoryKey;
  final AlbumLoader loader;
  final AlbumBodyBuilder builder;
  final List<Widget> headerSlivers;
  final ScrollController? controller;
  final String? emptyText;
  final IconData? emptyIcon;
  final EdgeInsets padding;
  final double bottomInset;
  final VoidCallback onDonate;
  final ValueChanged<AlbumPage>? onLoaded;

  const AlbumFeed({
    super.key,
    required this.memoryKey,
    required this.loader,
    required this.builder,
    required this.onDonate,
    this.headerSlivers = const [],
    this.controller,
    this.emptyText,
    this.emptyIcon,
    this.padding = const EdgeInsets.symmetric(horizontal: 14),
    this.bottomInset = 0,
    this.onLoaded,
  });

  @override
  State<AlbumFeed> createState() => AlbumFeedState();
}

class AlbumFeedState extends State<AlbumFeed> {
  late ScrollController _scroll = widget.controller ?? ScrollController();
  final List<Album> _items = [];
  int _page = 1;
  int _pages = 1;
  bool _loading = false;
  bool _ended = false;
  bool _limited = false;
  Object? _error;
  bool _first = true;
  int _token = 0;

  ListMode get _mode => currentListMode;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    listModeEvent.subscribe(_onMode);
    _start();
  }

  @override
  void didUpdateWidget(covariant AlbumFeed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _scroll.removeListener(_onScroll);
      if (oldWidget.controller == null) _scroll.dispose();
      _scroll = widget.controller ?? ScrollController();
      _scroll.addListener(_onScroll);
    }
    if (oldWidget.memoryKey != widget.memoryKey) _start();
  }

  @override
  void dispose() {
    listModeEvent.unsubscribe(_onMode);
    _scroll.removeListener(_onScroll);
    if (widget.controller == null) _scroll.dispose();
    super.dispose();
  }

  void _onMode(_) => _start();

  Future<void> _start() async {
    final page = _mode == ListMode.paged ? await rememberedPage(widget.memoryKey) : 1;
    if (!mounted) return;
    setState(() {
      _items.clear();
      _page = page;
      _pages = page;
      _ended = false;
      _limited = false;
      _error = null;
      _first = true;
    });
    await _load(page, replace: true);
  }

  Future<void> reload() => _load(_mode == ListMode.paged ? _page : 1, replace: true);

  Future<void> _load(int page, {bool replace = false}) async {
    final token = ++_token;
    setState(() {
      _loading = true;
      _error = null;
      if (replace) _limited = false;
    });
    try {
      final r = await widget.loader(page);
      if (!mounted || token != _token) return;
      widget.onLoaded?.call(r);
      setState(() {
        if (replace) _items.clear();
        _items.addAll(r.list.where((a) => replace || !_items.any((b) => b.id == a.id)));
        _page = r.page;
        _pages = r.pages < r.page ? r.page : r.pages;
        _ended = r.ended;
        _first = false;
      });
      if (_mode == ListMode.paged) rememberPage(widget.memoryKey, _page);
    } catch (e) {
      if (!mounted || token != _token) return;
      setState(() {
        _first = false;
        if (isProLimit(e)) {
          _limited = true;
          if (replace) {
            _items.clear();
            _page = page;
            if (_pages < page) _pages = page;
          }
        } else {
          _error = e;
        }
      });
    } finally {
      if (mounted && token == _token) setState(() => _loading = false);
    }
  }

  void _onScroll() {
    if (_mode != ListMode.scroll || _loading || _ended || _limited || _error != null) return;
    if (!_scroll.hasClients) return;
    if (_scroll.position.extentAfter < 600) _load(_page + 1);
  }

  void _goPage(int p) {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _load(p, replace: true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final slivers = <Widget>[...widget.headerSlivers];
    if (_mode == ListMode.paged && !_first && _pages > 1) {
      slivers.add(SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
          child: Align(
            alignment: Alignment.centerRight,
            child: CompactPager(page: _page, pages: _pages, onPage: _goPage),
          ),
        ),
      ));
    }
    if (_first && _loading) {
      slivers.add(const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.only(top: 80), child: LoadingFooter())));
    } else if (_items.isEmpty && _error != null) {
      slivers.add(SliverToBoxAdapter(
        child: ErrorView(text: '$_error', onRetry: reload),
      ));
    } else if (_items.isEmpty && _limited) {
      slivers.add(SliverToBoxAdapter(child: LimitCard(onDonate: widget.onDonate)));
    } else if (_items.isEmpty && !_loading) {
      slivers.add(SliverToBoxAdapter(
        child: EmptyView(text: widget.emptyText ?? t('暫無內容'), icon: widget.emptyIcon),
      ));
    } else {
      slivers.add(SliverPadding(
        padding: widget.padding,
        sliver: SliverToBoxAdapter(
          child: AnimatedOpacity(
            opacity: _mode == ListMode.paged && _loading ? .45 : 1,
            duration: const Duration(milliseconds: 150),
            child: widget.builder(context, _items),
          ),
        ),
      ));
      if (_mode == ListMode.scroll) {
        slivers.add(SliverToBoxAdapter(
          child: _limited
              ? LimitCard(onDonate: widget.onDonate)
              : _error != null
                  ? ErrorView(text: '$_error', onRetry: () => _load(_page + 1))
                  : _ended
                      ? const EndFooter()
                      : const LoadingFooter(),
        ));
      }
    }
    if (_mode == ListMode.paged && !_first && (_pages > 1 || _page > 1)) {
      if (_limited && _items.isNotEmpty) {
        slivers.add(SliverToBoxAdapter(child: LimitCard(onDonate: widget.onDonate)));
      }
      slivers.add(SliverToBoxAdapter(
        child: Pager(page: _page, pages: _pages, onPage: _goPage),
      ));
    }
    slivers.add(SliverToBoxAdapter(child: SizedBox(height: widget.bottomInset)));
    return RefreshIndicator(
      color: c.blue,
      backgroundColor: c.card,
      onRefresh: reload,
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: slivers,
      ),
    );
  }
}
