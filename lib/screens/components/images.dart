import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_svg/svg.dart';
import 'dart:io';
import 'dart:ui' as ui;
import '../../basic/commons.dart';
import '../../basic/methods.dart';
import '../file_photo_view_screen.dart';

const coverWidth = 300;
const coverHeight = 400;

class ComicImageProvider extends ImageProvider<ComicImageProvider> {
  final String url;
  final double scale;
  final bool process;

  ComicImageProvider({required this.url, this.scale = 1.0, this.process = false});

  @override
  ImageStreamCompleter loadImage(ComicImageProvider key, ImageDecoderCallback decode) {
    return MultiFrameImageStreamCompleter(
      codec: _loadAsync(key, decode),
      scale: key.scale,
    );
  }

  @override
  Future<ComicImageProvider> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture<ComicImageProvider>(this);
  }

  Future<ui.Codec> _loadAsync(ComicImageProvider key, ImageDecoderCallback decode) async {
    assert(key == this);
    final lc = (await methods.cacheImage(url, process: process)).localPath;
    final bytes = await File(lc).readAsBytes();
    if (bytes.isEmpty) {
      PaintingBinding.instance.imageCache.evict(key);
      throw StateError('$url is empty and cannot be loaded as an image.');
    }
    return decode(await ui.ImmutableBuffer.fromUint8List(bytes));
  }

  @override
  bool operator ==(Object other) {
    if (other.runtimeType != runtimeType) return false;
    final ComicImageProvider typedOther = other as ComicImageProvider;
    return url == typedOther.url && scale == typedOther.scale && process == typedOther.process;
  }

  @override
  int get hashCode => Object.hash(url, scale, process);

  @override
  String toString() => '$runtimeType('
      ' comicId: ${describeIdentity(url)},'
      ' scale: $scale'
      ')';
}

//
class ComicImage extends StatefulWidget {
  final String url;
  final double? width;
  final double? height;
  final Function(Size size)? onTrueSize;
  final List<TextMenu>? addLongPressMenus;
  final bool ignoreFormat;
  final bool process;

  const ComicImage({
    required this.url,
    this.width,
    this.height,
    this.onTrueSize,
    this.addLongPressMenus,
    this.ignoreFormat = false,
    this.process = false,
    Key? key,
  }) : super(key: key);

  @override
  State<StatefulWidget> createState() => _ComicImageState();
}

/// 图片处理设置变了，丢掉已经取到的路径和解码结果。
void resetComicImages() {
  _comicImageFetches.clear();
  _comicImageData.clear();
  PaintingBinding.instance.imageCache.clear();
}

final Map<String, Future<String>> _comicImageFetches = {};
final Map<String, ({String path, int width, int height})> _comicImageData = {};

class _ComicImageState extends State<ComicImage>
    with AutomaticKeepAliveClientMixin {
  late Future<String> _future;
  String? _path;

  @override
  bool get wantKeepAlive => true;

  String get _cacheKey => '${widget.ignoreFormat}:${widget.process}:${widget.url}';

  @override
  void initState() {
    super.initState();
    _bind();
  }

  @override
  void didUpdateWidget(covariant ComicImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url ||
        oldWidget.ignoreFormat != widget.ignoreFormat ||
        oldWidget.process != widget.process) {
      _bind();
    }
  }

  void _bind() {
    final cached = _comicImageData[_cacheKey];
    if (cached != null) {
      _path = cached.path;
      _future = Future.value(cached.path);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.onTrueSize?.call(
          Size(cached.width.toDouble(), cached.height.toDouble()),
        );
      });
      return;
    }
    _path = null;
    _future = _init();
  }

  void _retry() {
    setState(_bind);
  }

  Future<String> _init() {
    final key = _cacheKey;
    final fetch = _comicImageFetches.putIfAbsent(key, () async {
      final cache = await methods.cacheImage(
        widget.url,
        ignoreFormat: widget.ignoreFormat,
        process: widget.process,
      );
      final saved = (
        path: cache.localPath,
        width: cache.width,
        height: cache.height,
      );
      _comicImageData[key] = saved;
      return saved.path;
    });
    return fetch.then((path) {
      final cached = _comicImageData[key];
      _path = path;
      if (cached != null) {
        widget.onTrueSize?.call(
          Size(cached.width.toDouble(), cached.height.toDouble()),
        );
      }
      return path;
    }, onError: (Object error, StackTrace stack) {
      // 失败的不留着，重试时重新取。
      if (identical(_comicImageFetches[key], fetch)) _comicImageFetches.remove(key);
      return Future<String>.error(error, stack);
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final path = _path ?? _comicImageData[_cacheKey]?.path;
    if (path != null) {
      return buildFile(
        path,
        widget.width,
        widget.height,
        addLongPressMenus: widget.addLongPressMenus,
      );
    }
    return pathFutureImage(_future, widget.width, widget.height,
        addLongPressMenus: widget.addLongPressMenus, onRetry: _retry);
  }
}

class TextMenu {
  final String text;
  final void Function() action;

  TextMenu(this.text, this.action);
}

Widget pathFutureImage(Future<String> future, double? width, double? height,
    {BoxFit fit = BoxFit.cover,
    BuildContext? context,
    List<TextMenu>? addLongPressMenus,
    VoidCallback? onRetry}) {
  return FutureBuilder(
      future: future,
      builder: (BuildContext context, AsyncSnapshot<String> snapshot) {
        if (snapshot.hasError) {
          print("${snapshot.error}");
          print("${snapshot.stackTrace}");
          if (snapshot.connectionState == ConnectionState.done) {
            return buildError(width, height, error: snapshot.error, onRetry: onRetry);
          }
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return buildLoading(width, height);
        }
        return buildFile(
          snapshot.data!,
          width,
          height,
          fit: fit,
          context: context,
          addLongPressMenus: addLongPressMenus,
        );
      });
}

// 通用方法

Widget buildSvg(String source, double? width, double? height,
    {Color? color, double? margin}) {
  var widget = Container(
    width: width,
    height: height,
    padding: margin != null ? EdgeInsets.all(10) : null,
    child: Center(
      child: SvgPicture.asset(
        source,
        width: width,
        height: height,
        color: color,
      ),
    ),
  );
  return GestureDetector(onLongPress: () {}, child: widget);
}

Widget buildMock(double? width, double? height) {
  var widget = Container(
    width: width,
    height: height,
    padding: EdgeInsets.all(10),
    child: Center(
      child: SvgPicture.asset(
        'lib/assets/unknown.svg',
        width: width,
        height: height,
        color: Colors.grey.shade600,
      ),
    ),
  );
  return GestureDetector(onLongPress: () {}, child: widget);
}

/// 去掉异常类型前缀，只留给用户看的内容。
String errorText(Object error) {
  var text = '$error'.trim();
  final wrapped = RegExp(r'^\w*(?:Exception|Error)\((.*)\)$', dotAll: true).firstMatch(text);
  if (wrapped != null) text = wrapped.group(1)!;
  text = text.replaceFirst(RegExp(r'^\w*(?:Exception|Error): '), '');
  final trace = text.indexOf('\n\nStack backtrace');
  return (trace < 0 ? text : text.substring(0, trace)).trim();
}

/// 出错的位置显示具体原因和重试按钮。位置太小（封面）时只显示图标。
Widget buildError(double? width, double? height, {Object? error, VoidCallback? onRetry}) {
  return SizedBox(
    width: width,
    height: height,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final shortest = constraints.biggest.shortestSide;
        final roomy = shortest.isInfinite || shortest >= 160;
        final Widget child;
        if (error == null || !roomy) {
          child = Icon(
            Icons.error_outline,
            size: shortest.isInfinite ? null : shortest.clamp(0.0, 48.0),
            color: Colors.grey,
          );
        } else {
          child = Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 36, color: Colors.grey),
                const SizedBox(height: 10),
                Text(
                  errorText(error),
                  textAlign: TextAlign.center,
                  maxLines: 6,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
                if (onRetry != null) ...[
                  const SizedBox(height: 4),
                  // 只有图标可点，其余位置仍归阅读器的点击翻页和菜单。
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onRetry,
                    child: const Padding(
                      padding: EdgeInsets.all(12),
                      child: Icon(Icons.refresh, size: 28, color: Colors.grey),
                    ),
                  ),
                ],
              ],
            ),
          );
        }
        return Center(child: child);
      },
    ),
  );
}

/// 失败后可以重试的图片。
class RetryImage extends StatefulWidget {
  final ImageProvider image;
  final double? width;
  final double? height;
  final BoxFit? fit;
  final FilterQuality filterQuality;

  const RetryImage({
    required this.image,
    this.width,
    this.height,
    this.fit,
    this.filterQuality = FilterQuality.medium,
    super.key,
  });

  @override
  State<RetryImage> createState() => _RetryImageState();
}

class _RetryImageState extends State<RetryImage> {
  int _round = 0;

  Future<void> _retry() async {
    await widget.image.evict();
    if (mounted) setState(() => _round++);
  }

  @override
  Widget build(BuildContext context) {
    return Image(
      key: ValueKey(_round),
      image: widget.image,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      filterQuality: widget.filterQuality,
      errorBuilder: (context, error, stack) =>
          buildError(widget.width, widget.height, error: error, onRetry: _retry),
    );
  }
}

Widget buildLoading(double? width, double? height) {
  double? size;
  if (width != null && height != null) {
    size = width < height ? width : height;
  }
  return SizedBox(
    width: width,
    height: height,
    child: Center(
      child: Icon(
        Icons.downloading,
        size: size,
        color: Colors.grey.withAlpha(150),
      ),
    ),
  );
}

Widget buildFile(String file, double? width, double? height,
    {BoxFit fit = BoxFit.cover,
    BuildContext? context,
    List<TextMenu>? addLongPressMenus}) {
  var image = Image(
    image: FileImage(File(file)),
    width: width,
    height: height,
    errorBuilder: (a, b, c) {
      print("$b");
      print("$c");
      return buildError(width, height, error: b);
    },
    fit: fit,
  );
  if (context == null) return image;
  return GestureDetector(
    onLongPress: () async {
      var chooseList = ['预览图片', '保存图片'];
      if (addLongPressMenus != null) {
        for (var value in addLongPressMenus) {
          chooseList.add(value.text);
        }
      }
      String? choose = await chooseListDialog(
        context,
        title: '请选择',
        values: chooseList,
      );
      if (choose == null) {
        return;
      }
      switch (choose) {
        case '预览图片':
          Navigator.of(context).push(MaterialPageRoute(
            builder: (context) => FilePhotoViewScreen(file),
          ));
          return;
        case '保存图片':
          saveImageFileToGallery(context, file);
          return;
      }
      if (addLongPressMenus != null) {
        for (var value in addLongPressMenus) {
          if (value.text == choose) {
            value.action();
            return;
          }
        }
      }
    },
    child: image,
  );
}

class HorizontalStretchComicImage extends StatelessWidget {
  final String url;
  final Size originSize;

  const HorizontalStretchComicImage(
      {required this.url, required this.originSize, Key? key})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        var width = constraints.maxWidth;
        var height =
            constraints.maxWidth * originSize.height / originSize.width;
        return ComicImage(url: url, width: width, height: height);
      },
    );
  }
}
