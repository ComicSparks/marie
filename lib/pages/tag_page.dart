import 'package:flutter/material.dart';

import '../basic/api.dart';
import '../basic/nav.dart';
import '../configs/list_mode.dart';
import '../widgets/album_feed.dart';
import '../widgets/cards.dart';
import '../widgets/controls.dart';
import 'package:ionicons/ionicons.dart';

import '../theme/colors.dart';

class TagPage extends StatefulWidget {
  final String tag;

  const TagPage({super.key, required this.tag});

  @override
  State<TagPage> createState() => _TagPageState();
}

class _TagPageState extends State<TagPage> {
  bool _grid = cachedGrid('tag', fallback: true);

  @override
  Widget build(BuildContext context) {
    return SubPage(
      title: '# ${widget.tag}',
      actions: [
        GestureDetector(
          onTap: () {
            setState(() => _grid = !_grid);
            saveGrid('tag', _grid);
          },
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(_grid ? Ionicons.list : Ionicons.grid_outline, size: 20, color: context.c.icon),
          ),
        ),
      ],
      body: AlbumFeed(
        memoryKey: 'tag:${widget.tag}',
        onDonate: () => openDonate(context),
        bottomInset: MediaQuery.paddingOf(context).bottom + 16,
        padding: EdgeInsets.symmetric(horizontal: _grid ? 11 : 14),
        loader: (page) async => AlbumPage.fromJson(
          await apiGet('albums', query: {'tag': widget.tag, 'page': page, 'limit': 20}, cacheSeconds: 600),
          page,
        ),
        builder: (context, list) => _grid
            ? CategoryGrid(albums: list, onTap: (a) => openDetail(context, a))
            : Column(children: [for (final a in list) MangaListRow(album: a, onTap: () => openDetail(context, a))]),
      ),
    );
  }
}
