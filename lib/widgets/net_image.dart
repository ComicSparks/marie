import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';

import '../screens/components/images.dart';
import '../theme/colors.dart';

/// Cover image through the Rust image cache, fading in on a `card2` placeholder.
class NetImage extends StatefulWidget {
  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? radius;

  const NetImage(
    this.url, {
    super.key,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.radius,
  });

  @override
  State<NetImage> createState() => _NetImageState();
}

class _NetImageState extends State<NetImage> {
  int _retry = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget child;
    if (widget.url.isEmpty) {
      child = Container(color: c.card2);
    } else {
      child = Image(
        key: ValueKey('${widget.url}#$_retry'),
        image: ComicImageProvider(url: widget.url),
        fit: widget.fit,
        width: widget.width,
        height: widget.height,
        gaplessPlayback: true,
        frameBuilder: (context, child, frame, sync) {
          if (sync) return child;
          return Stack(
            fit: StackFit.passthrough,
            children: [
              Container(color: c.card2),
              AnimatedOpacity(
                opacity: frame == null ? 0 : 1,
                duration: const Duration(milliseconds: 220),
                child: child,
              ),
            ],
          );
        },
        errorBuilder: (context, error, stack) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            ComicImageProvider(url: widget.url).evict();
            setState(() => _retry++);
          },
          child: Container(
            color: c.card2,
            alignment: Alignment.center,
            child: Icon(Ionicons.image_outline, size: 22, color: c.iconMute),
          ),
        ),
      );
    }
    child = SizedBox(width: widget.width, height: widget.height, child: child);
    if (widget.radius != null) {
      child = ClipRRect(borderRadius: widget.radius!, child: child);
    }
    return child;
  }
}
