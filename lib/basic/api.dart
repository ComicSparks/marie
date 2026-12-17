import 'dart:convert';

import 'package:marie/src/rust/api/types.dart';
import 'package:marie/src/rust/api/wax.dart' as rust;

class ProLimitException implements Exception {
  const ProLimitException();

  @override
  String toString() => 'PRO_LIMIT';
}

bool isProLimit(Object? e) => e is ProLimitException || '$e'.contains('PRO_LIMIT');

Map<String, dynamic> _decode(String raw) {
  final v = jsonDecode(raw);
  if (v is Map<String, dynamic>) return v;
  return {'data': v};
}

Future<Map<String, dynamic>> apiGet(
  String act, {
  Map<String, Object?> query = const {},
  int cacheSeconds = 0,
}) async {
  try {
    final raw = await rust.apiGet(
      act: act,
      queryJson: jsonEncode(query),
      cacheSeconds: cacheSeconds,
    );
    return _decode(raw);
  } catch (e) {
    if (isProLimit(e)) throw const ProLimitException();
    rethrow;
  }
}

Future<Map<String, dynamic>> apiPost(String act, Map<String, Object?> form) async {
  final raw = await rust.apiPost(act: act, formJson: jsonEncode(form));
  return _decode(raw);
}

int asInt(Object? v, [int d = 0]) {
  if (v is int) return v;
  if (v is double) return v.toInt();
  if (v is String) return int.tryParse(v) ?? d;
  if (v is bool) return v ? 1 : 0;
  return d;
}

String asStr(Object? v) => v == null ? '' : '$v';

List<Map<String, dynamic>> asMapList(Object? v) =>
    v is List ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : const [];

class Album {
  final int id;
  final String title;
  final String cover;
  final int cateId;
  final String category;
  final int pages;
  final int comments;
  final String time;
  final bool isSeries;
  final int seriesStatus;
  final int favs;
  final int rank;
  final int chapters;
  final String author;
  final String favTime;
  final String shelf;

  const Album({
    required this.id,
    required this.title,
    required this.cover,
    this.cateId = 0,
    this.category = '',
    this.pages = 0,
    this.comments = 0,
    this.time = '',
    this.isSeries = false,
    this.seriesStatus = 0,
    this.favs = 0,
    this.rank = 0,
    this.chapters = 0,
    this.author = '',
    this.favTime = '',
    this.shelf = '',
  });

  factory Album.fromJson(Map<String, dynamic> j) => Album(
        id: asInt(j['id'] ?? j['aid']),
        title: asStr(j['title']),
        cover: asStr(j['cover']),
        cateId: asInt(j['cate_id']),
        category: asStr(j['category'] ?? j['cate_name']),
        pages: asInt(j['pages']),
        comments: asInt(j['comments']),
        time: asStr(j['time']),
        isSeries: asInt(j['is_series']) == 1,
        seriesStatus: asInt(j['series_status']),
        favs: asInt(j['favs'] ?? j['fav_count']),
        rank: asInt(j['rank']),
        chapters: asInt(j['chapters'] ?? j['chapter_count']),
        author: asStr(j['author']),
        favTime: asStr(j['favTime'] ?? j['fav_time']),
        shelf: asStr(j['shelf']),
      );

  ComicSimple toSimple() => ComicSimple(id: id, cover: cover, title: title, favouriteId: 0);

  static List<Album> listOf(Object? v) => asMapList(v).map(Album.fromJson).toList();
}

/// One page of a paged list act.
class AlbumPage {
  final List<Album> list;
  final int page;
  final int pages;
  final bool ended;

  const AlbumPage(this.list, this.page, this.pages, this.ended);

  factory AlbumPage.fromJson(Map<String, dynamic> j, int requested) {
    final list = Album.listOf(j['list']);
    final page = asInt(j['page'], requested);
    var pages = asInt(j['pages']);
    if (pages <= 0) {
      final total = asInt(j['total'] ?? j['count']);
      if (total > 0) pages = (total / 20).ceil();
    }
    final ended = j['ended'] == true || list.isEmpty || (pages > 0 && page >= pages);
    if (pages <= 0) pages = ended ? page : page + 1;
    return AlbumPage(list, page, pages, ended);
  }
}

String formatCount(int n) {
  if (n >= 10000) return '${(n / 10000).toStringAsFixed(n >= 100000 ? 0 : 1)}w';
  if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k';
  return '$n';
}

String formatBytes(int b) {
  if (b >= 1 << 30) return '${(b / (1 << 30)).toStringAsFixed(2)} GB';
  if (b >= 1 << 20) return '${(b / (1 << 20)).toStringAsFixed(1)} MB';
  return '${(b / 1024).toStringAsFixed(0)} KB';
}
