import 'package:flutter/material.dart';

import '../theme/colors.dart';

/// Shrinks the child while pressed, like the official `Pressable` cards.
class PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;

  const PressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = 0.96,
  });

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Ripple tap target clipped to [radius].
class Tap extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius? radius;
  final Color? color;

  const Tap({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.radius,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? Colors.transparent,
      borderRadius: radius,
      clipBehavior: radius == null ? Clip.none : Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        splashColor: MC.ripple,
        highlightColor: MC.ripple,
        child: child,
      ),
    );
  }
}

List<BoxShadow> softShadow(double opacity, {double blur = 6, Offset offset = const Offset(0, 2)}) => [
      BoxShadow(
        color: MC.shadow.withValues(alpha: opacity),
        blurRadius: blur,
        offset: offset,
      ),
    ];
