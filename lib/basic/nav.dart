import 'package:flutter/material.dart';
import 'package:marie/src/rust/api/types.dart';
import 'package:marie/src/rust/api/wax.dart' as rust;

import '../pages/detail_page.dart';
import '../pages/search_page.dart';
import '../reader/comic_reader_screen.dart';
import '../screens/pro_screen.dart';
import 'api.dart';
import 'methods.dart';

Future<T?> push<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

Future<void> openDetail(BuildContext context, Album album) => push(context, DetailPage(album: album));

Future<void> openSearch(BuildContext context, {String keyword = ''}) =>
    push(context, SearchPage(initialKeyword: keyword));

Future<void> openDonate(BuildContext context) => push(context, const ProScreen());

/// Opens the Wax reader; finished downloads are read from disk.
Future<void> openReader(
  BuildContext context,
  ComicSimple comic, {
  int initRank = 0,
  List<ComicSimple> chapters = const [],
  int chapterIndex = 0,
  ComicSimple? series,
  int commentCount = 0,
}) async {
  if (series == null) {
    try {
      await methods.saveViewInfo(comic);
    } catch (_) {}
  }
  var offline = false;
  try {
    offline = await methods.hasDownload(comic.id);
  } catch (_) {}
  if (!context.mounted) return;
  await push(
    context,
    ComicReaderScreen(
      comic: comic,
      initRank: initRank,
      chapters: chapters,
      chapterIndex: chapterIndex,
      series: series,
      commentCount: commentCount,
      loadResult: () async {
        if (offline) {
          final pages = (await methods.downloadPages(comic.id)).pages;
          if (pages.isNotEmpty) {
            return ComicPagesResult(
              pages: pages.map((e) => ComicPage(caption: e.caption, url: e.url)).toList(),
            );
          }
        }
        return methods.comicPages(comic.id);
      },
    ),
  );
}

/// Ids of comics in the local download table, for 「已緩存」 badges.
final ValueNotifier<Set<int>> downloadedIds = ValueNotifier({});

Future<void> refreshDownloadedIds() async {
  try {
    final r = await rust.downloads();
    downloadedIds.value = r.downloads.map((e) => e.id).toSet();
  } catch (_) {}
}
