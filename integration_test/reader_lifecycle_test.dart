// 用真实的 Rust 和真实的阅读器走一遍：原图先出现，超分后换图，来回滚动不出错。
// 数据放在临时目录，不影响正在使用的数据。
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:integration_test/integration_test.dart';
import 'package:marie/basic/methods.dart';
import 'package:marie/configs/drag_region_lock.dart';
import 'package:marie/configs/full_screen_page_number.dart';
import 'package:marie/configs/gesture_speed.dart';
import 'package:marie/configs/image_upscale.dart';
import 'package:marie/configs/no_reader_anime.dart';
import 'package:marie/configs/reader_controller_type.dart';
import 'package:marie/configs/reader_direction.dart';
import 'package:marie/configs/reader_image_gap.dart';
import 'package:marie/configs/reader_scroll_by_screen_percentage.dart';
import 'package:marie/configs/reader_side_inset.dart';
import 'package:marie/configs/reader_two_page_direction.dart';
import 'package:marie/configs/reader_type.dart';
import 'package:marie/configs/reader_wheel.dart';
import 'package:marie/configs/reader_zoom_scale.dart';
import 'package:marie/configs/two_page_direction.dart';
import 'package:marie/configs/volume_controller.dart';
import 'package:marie/configs/webtoon_scroll_mode.dart';
import 'package:marie/configs/host.dart';
import 'package:marie/reader/comic_reader_screen.dart';
import 'package:marie/src/rust/api/types.dart';
import 'package:marie/src/rust/api/wax.dart';
import 'package:marie/src/rust/frb_generated.dart';
import 'package:marie/theme/marie_theme.dart';

const _count = 60;

/// 条纹图，每页颜色不同。第三页很矮。
List<int> _page(int index) {
  final height = index == 2 ? 300 : 1400;
  final image = img.Image(width: 1000, height: height);
  for (final p in image) {
    p
      ..r = (p.x ~/ 50) % 2 == 0 ? 230 : 40
      ..g = (index * 40) % 256
      ..b = (p.y ~/ 50) % 2 == 0 ? 200 : 60;
  }
  return img.encodeJpg(image, quality: 80);
}

/// 屏幕上每张图的文件。
List<String> _files(WidgetTester tester) => [
      for (final image in tester.widgetList<Image>(find.byType(Image)))
        ?_path(image.image),
    ];

String? _path(ImageProvider image) => image is FileImage ? image.file.path : null;

bool _processed(String path) => !!path.contains('/upscale/');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late HttpServer server;
  setUpAll(() async {
    await RustLib.init();
    root = await Directory.systemTemp.createTemp('reader-lifecycle');
    await initApplication(applicationDir: root.path);
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final index = int.parse(request.uri.pathSegments.last.split('.').first);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      request.response.headers.contentType = ContentType('image', 'jpeg');
      request.response.add(_page(index));
      await request.response.close();
    });
    host = 'http://127.0.0.1:${server.port}';
    await methods.saveProperty(k: 'imageProcessEngine', v: 'upscale');
    await methods.saveProperty(k: 'imageUpscaleMode', v: 'always');
    await methods.saveProperty(k: 'imageUpscaleType', v: 'lanczos3');
    await methods.saveProperty(k: 'imageUpscaleDevice', v: 'cpu');
    await initDragRegionLock();
    await initFullScreenPageNumber();
    await initGestureSpeed();
    await initImageUpscale();
    await initNoReaderAnime();
    await initReaderControllerType();
    await initReaderDirection();
    await initReaderImageGap();
    await initReaderScrollByScreenPercentage();
    await initReaderSideInset();
    await initReaderTwoPageDirection();
    await initReaderType();
    await initReaderWheel();
    await initReaderZoomScale();
    await initTwoPageDirection();
    await initVolumeController();
    await initWebToonScrollMode();
  });

  tearDownAll(() async {
    await server.close(force: true);
    await root.delete(recursive: true);
  });

  /// 等到 `done`，途中每次变化都记下来。
  Future<List<String>> watch(WidgetTester tester, bool Function(List<String> files) done) async {
    final seen = <String>[];
    final watch = Stopwatch()..start();
    while (watch.elapsed < const Duration(seconds: 60)) {
      await tester.pump(const Duration(milliseconds: 16));
      final files = _files(tester);
      final badge = find.text('超分中').evaluate().length;
      final state = files.isEmpty ? '加载' : '${_processed(files.first) ? '结果' : '原图'}${badge > 0 ? '+超分中' : ''}';
      if (seen.isEmpty || seen.last != state) seen.add(state);
      if (done(files)) return seen;
    }
    fail('超时：$seen');
  }

  bool settled(List<String> files) => files.isNotEmpty && files.every(_processed) && find.text('超分中').evaluate().isEmpty;

  Widget reader() => MaterialApp(
        theme: marieLightTheme,
        home: ComicReaderScreen(
          key: UniqueKey(),
          comic: const ComicSimple(id: 1, cover: '', title: 'test', favouriteId: 0),
          fullScreenOnInit: true,
          loadResult: () async => ComicPagesResult(pages: [
            for (var i = 0; i < _count; i++)
              ComicPage(caption: '$i', url: 'http://127.0.0.1:${server.port}/$i.jpg'),
          ]),
        ),
      );

  for (final type in ReaderType.values) {
    testWidgets('$type', (tester) async {
      await methods.saveProperty(k: 'readerType', v: type.toString());
      final album = '$type'.toLowerCase().contains('gallery');
      await methods.saveProperty(
        k: 'readerDirection',
        v: (album ? ReaderDirection.leftToRight : ReaderDirection.topToBottom).toString(),
      );
      await initReaderType();
      await initReaderDirection();
      final before = ProcessInfo.currentRss;
      for (final name in ['upscale']) {
        final folder = Directory('${root.path}/$name');
        if (folder.existsSync()) folder.deleteSync(recursive: true);
      }
      await tester.pumpWidget(reader());
      final stages = await watch(tester, settled);
      // ignore: avoid_print
      print('$type 首次：$stages');
      expect(stages.any((stage) => stage.startsWith('原图')), isTrue, reason: '$stages');
      expect(stages, isNot(contains('原图')));
      expect(stages.last, '结果');
      final start = _files(tester).first;

      // 往后翻再回来。
      final size = tester.getSize(find.byType(MaterialApp));
      final center = Offset(size.width / 2, size.height / 2);
      var peak = 0;
      final gallery = '$type'.toLowerCase().contains('gallery');
      for (var i = 0; i < 24; i++) {
        await tester.flingFrom(center, gallery ? const Offset(-300, 0) : const Offset(0, -500), 2500);
        for (var frame = 0; frame < 12; frame++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        if (ProcessInfo.currentRss > peak) peak = ProcessInfo.currentRss;
        expect(tester.takeException(), isNull);
      }
      await watch(tester, settled);
      expect(_files(tester), isNot(contains(start)));
      final cache = PaintingBinding.instance.imageCache;
      // ignore: avoid_print
      print('$type 内存：${before >> 20} -> 最高 ${peak >> 20} MB，解码缓存 ${cache.currentSizeBytes >> 20} MB，在用 ${cache.liveImageCount} 张');
      expect(cache.liveImageCount, lessThan(14));

      // 重新打开：处理过的一步显示。
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpWidget(reader());
      final again = await watch(tester, settled);
      // ignore: avoid_print
      print('$type 再次：$again');
      expect(again, isNot(contains(startsWith('原图'))));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 200));
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
