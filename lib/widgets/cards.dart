import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';

import '../basic/api.dart';
import '../configs/category_grid.dart';
import '../i18n/i18n.dart';
import '../theme/colors.dart';
import 'net_image.dart';
import 'tap.dart';

/// Chapter chips: 2 columns on phones, more as the row gets wider.
/// [contentWidth] is the width inside the horizontal padding.
int chapterGridColumns(double contentWidth) {
  const gap = 8.0;
  const minWidth = 156.0;
  if (contentWidth <= 0) return 2;
  final cols = ((contentWidth + gap) / (minWidth + gap)).floor();
  return cols < 2 ? 2 : cols;
}

double chapterChipWidth(double contentWidth, int columns) =>
    (contentWidth - 8 * (columns - 1)) / columns;

/// 合集 / 連載中 / 完結 chips.
class SeriesTags extends StatelessWidget {
  final bool isSeries;
  final int status;
  final bool small;

  const SeriesTags({super.key, required this.isSeries, this.status = 0, this.small = true});

  @override
  Widget build(BuildContext context) {
    if (!isSeries) return const SizedBox.shrink();
    Widget tag(String text, Color color) => Container(
          height: small ? 15 : 18,
          padding: EdgeInsets.symmetric(horizontal: small ? 4 : 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            boxShadow: const [BoxShadow(color: Color(0x4D000000), blurRadius: 2, offset: Offset(0, 1))],
          ),
          child: Text(
            text,
            style: TextStyle(
              color: Colors.white,
              fontSize: small ? 9 : 10.5,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
        );
    return IgnorePointer(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          tag(t('合集'), const Color(0xFF8B5CF6)),
          const SizedBox(width: 3),
          status == 2 ? tag(t('完結'), MC.success) : tag(t('連載中'), const Color(0xFF2F7DF6)),
        ],
      ),
    );
  }
}

/// Home section header with a blue bar and 「更多」.
class Section extends StatelessWidget {
  final String title;
  final VoidCallback? onMore;
  final Widget child;

  const Section({super.key, required this.title, required this.child, this.onMore});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(left: 14, right: 14, top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 18,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(color: c.blue, borderRadius: BorderRadius.circular(2)),
                ),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: c.text),
                  ),
                ),
                if (onMore != null)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onMore,
                    child: Row(
                      children: [
                        Text(t('更多'), style: TextStyle(fontSize: 13, color: c.mute)),
                        Icon(Ionicons.chevron_forward, size: 15, color: c.mute),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Detail-page section header (smaller bar and title).
class DetailSection extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final Widget child;

  const DetailSection({super.key, required this.title, required this.child, this.trailing});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 15,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(color: c.blue, borderRadius: BorderRadius.circular(2)),
              ),
              Expanded(
                child: Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.text)),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

const _bottomShade = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Colors.transparent, Color.fromRGBO(0, 0, 0, 0.8)],
);

const _topShade = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color.fromRGBO(0, 0, 0, 0.55), Colors.transparent],
);

/// 3-per-row home card: cover, bottom shade with pages/time, single-line title.
class MangaMiniCard extends StatelessWidget {
  final Album album;
  final VoidCallback onTap;

  const MangaMiniCard({super.key, required this.album, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final meta = album.isSeries && album.chapters > 0
        ? t('{n}話', {'n': album.chapters})
        : [if (album.pages > 0) '${album.pages}P', if (album.time.isNotEmpty) album.time].join(' · ');
    return PressableScale(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(6),
          boxShadow: softShadow(0.06),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 0.75,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  NetImage(album.cover),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: FractionallySizedBox(
                      widthFactor: 1,
                      child: LayoutBuilder(
                        builder: (context, box) => Container(
                          height: box.maxWidth / 0.75 * 0.36,
                          decoration: const BoxDecoration(gradient: _bottomShade),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 6,
                    bottom: 21,
                    child: SeriesTags(isSeries: album.isSeries, status: album.seriesStatus),
                  ),
                  Positioned(
                    left: 6,
                    right: 6,
                    bottom: 5,
                    child: Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 7, 6, 8),
              child: Text(
                album.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Wraps cards three per row at 31.5% width with space-between.
class MiniCardWrap extends StatelessWidget {
  final List<Album> albums;
  final void Function(Album) onTap;

  const MiniCardWrap({super.key, required this.albums, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth * 0.315;
      final gap = (box.maxWidth - w * 3) / 2;
      return Wrap(
        spacing: gap,
        runSpacing: 14,
        children: [
          for (final a in albums)
            SizedBox(width: w, child: MangaMiniCard(album: a, onTap: () => onTap(a))),
        ],
      );
    });
  }
}

/// Grid card used by 分類 / 排行榜 / search lists.
class CategoryCard extends StatelessWidget {
  final Album album;
  final VoidCallback onTap;
  final bool showRank;
  final bool cached;
  final bool showTitle;

  const CategoryCard({
    super.key,
    required this.album,
    required this.onTap,
    this.showRank = false,
    this.cached = false,
    this.showTitle = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return PressableScale(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(6),
          boxShadow: softShadow(0.08),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 0.75,
              child: LayoutBuilder(builder: (context, box) {
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    NetImage(album.cover),
                    if (showTitle) ...[
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 0,
                        height: box.maxHeight * 0.32,
                        child: const DecoratedBox(decoration: BoxDecoration(gradient: _topShade)),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: box.maxHeight * 0.3,
                        child: const DecoratedBox(decoration: BoxDecoration(gradient: _bottomShade)),
                      ),
                      Positioned(
                        left: 7,
                        top: 6,
                        child: showRank && album.rank > 0
                            ? _RankBadge(album.rank)
                            : Text(
                                album.isSeries && album.chapters > 0
                                    ? t('{n}話', {'n': album.chapters})
                                    : (album.pages > 0 ? '${album.pages}P' : ''),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                      if (album.category.isNotEmpty)
                        Positioned(
                          right: 7,
                          top: 6,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: box.maxWidth * 0.72),
                            child: Text(
                              album.category,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      Positioned(
                        left: 7,
                        bottom: 24,
                        child: SeriesTags(isSeries: album.isSeries, status: album.seriesStatus),
                      ),
                      Positioned(
                        left: 7,
                        right: 7,
                        bottom: 6,
                        child: Row(
                          children: [
                            if (album.favs > 0) ...[
                              const Icon(Ionicons.heart, size: 11, color: MC.heart),
                              const SizedBox(width: 3),
                              Text(
                                formatCount(album.favs),
                                style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w600),
                              ),
                            ] else if (album.time.isNotEmpty)
                              Text(
                                album.time,
                                style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w600),
                              ),
                            const Spacer(),
                            if (cached) const CachedBadge(),
                          ],
                        ),
                      ),
                    ] else if (showRank && album.rank > 0)
                      Positioned(
                        left: 7,
                        top: 6,
                        child: _RankBadge(album.rank),
                      ),
                  ],
                );
              }),
            ),
            if (showTitle)
              Padding(
                padding: const EdgeInsets.fromLTRB(7, 7, 7, 9),
                child: Text(
                  album.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, height: 1.3, fontWeight: FontWeight.w600, color: c.text),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RankBadge extends StatelessWidget {
  final int rank;

  const _RankBadge(this.rank);

  @override
  Widget build(BuildContext context) {
    final color = switch (rank) {
      1 => const Color(0xFFF59E0B),
      2 => const Color(0xFF94A3B8),
      3 => const Color(0xFFD97706),
      _ => const Color.fromRGBO(0, 0, 0, 0.5),
    };
    return Container(
      constraints: const BoxConstraints(minWidth: 18),
      height: 18,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(9)),
      child: Text(
        '$rank',
        style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800),
      ),
    );
  }
}

/// 「已緩存」 green badge.
class CachedBadge extends StatelessWidget {
  const CachedBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 18,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(color: MC.cachedBadge, borderRadius: BorderRadius.circular(4)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Ionicons.arrow_down_circle, size: 11, color: Colors.white),
          const SizedBox(width: 2),
          Text(
            t('已緩存'),
            style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// Grid of [CategoryCard]s. Column count and cover details follow category grid settings.
class CategoryGrid extends StatefulWidget {
  final List<Album> albums;
  final void Function(Album) onTap;
  final bool showRank;
  final Set<int> cached;

  const CategoryGrid({
    super.key,
    required this.albums,
    required this.onTap,
    this.showRank = false,
    this.cached = const {},
  });

  @override
  State<CategoryGrid> createState() => _CategoryGridState();
}

class _CategoryGridState extends State<CategoryGrid> {
  @override
  void initState() {
    super.initState();
    categoryGridEvent.subscribe(_rebuild);
  }

  @override
  void dispose() {
    categoryGridEvent.unsubscribe(_rebuild);
    super.dispose();
  }

  void _rebuild(_) {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final cols = categoryColumnCount;
    final showTitle = categoryShowTitle;
    final rows = <Widget>[];
    for (var i = 0; i < widget.albums.length; i += cols) {
      rows.add(Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var j = 0; j < cols; j++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 3, right: 3, bottom: 6),
                child: i + j < widget.albums.length
                    ? CategoryCard(
                        album: widget.albums[i + j],
                        showRank: widget.showRank,
                        cached: widget.cached.contains(widget.albums[i + j].id),
                        showTitle: showTitle,
                        onTap: () => widget.onTap(widget.albums[i + j]),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
        ],
      ));
    }
    return Column(children: rows);
  }
}

/// List row: 60×80 cover, two-line title, meta and author.
class MangaListRow extends StatelessWidget {
  final Album album;
  final VoidCallback onTap;

  const MangaListRow({super.key, required this.album, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final meta = [
      if (album.isSeries && album.chapters > 0) t('{n}話', {'n': album.chapters}) else if (album.pages > 0) '${album.pages}P',
      if (album.category.isNotEmpty) album.category,
    ].join(' · ');
    return PressableScale(
      scale: 0.98,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(8)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NetImage(album.cover, width: 60, height: 80, radius: BorderRadius.circular(6)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    album.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13.5, height: 18 / 13.5, fontWeight: FontWeight.w600, color: c.text),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Flexible(
                        child: Text(meta, maxLines: 1, style: TextStyle(fontSize: 11.5, color: c.mute)),
                      ),
                      if (album.isSeries) ...[
                        const SizedBox(width: 6),
                        SeriesTags(isSeries: true, status: album.seriesStatus),
                      ],
                    ],
                  ),
                  if (album.time.isNotEmpty || album.author.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      album.author.isNotEmpty ? album.author : album.time,
                      maxLines: 1,
                      style: TextStyle(fontSize: 11, color: c.mute),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ranking list row with an italic rank number and favourites.
class RankRow extends StatelessWidget {
  final Album album;
  final VoidCallback onTap;

  const RankRow({super.key, required this.album, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final rankColor = switch (album.rank) {
      1 => const Color(0xFFF59E0B),
      2 => const Color(0xFF94A3B8),
      3 => const Color(0xFFD97706),
      _ => c.mute,
    };
    return PressableScale(
      scale: 0.98,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(8)),
        child: Row(
          children: [
            SizedBox(
              width: 32,
              child: Text(
                '${album.rank}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: album.rank <= 3 ? 20 : 16,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w800,
                  color: rankColor,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: NetImage(album.cover, width: 54, height: 72, radius: BorderRadius.circular(6)),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    album.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13.5, height: 18 / 13.5, fontWeight: FontWeight.w600, color: c.text),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    [if (album.pages > 0) '${album.pages}P', if (album.category.isNotEmpty) album.category].join(' · '),
                    style: TextStyle(fontSize: 11.5, color: c.mute),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(Ionicons.heart, size: 11, color: MC.rose),
                      const SizedBox(width: 3),
                      Text(
                        t('{n} 收藏', {'n': formatCount(album.favs)}),
                        style: TextStyle(fontSize: 11.5, color: c.sub),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
