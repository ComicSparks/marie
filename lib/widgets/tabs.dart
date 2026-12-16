import 'package:flutter/material.dart';

import '../theme/colors.dart';

/// Text tabs with a sliding 20×3 blue bar (official `AnimatedTabs` / home `AnimatedTab`).
class AnimatedTabs extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final double fontSize;
  final double gap;
  final EdgeInsetsGeometry padding;
  final Set<int> badges;

  const AnimatedTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.fontSize = 17,
    this.gap = 28,
    this.padding = const EdgeInsets.symmetric(horizontal: 18),
    this.badges = const {},
  });

  const AnimatedTabs.home({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  })  : fontSize = 14.5,
        gap = 20,
        padding = EdgeInsets.zero,
        badges = const {};

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final scaler = MediaQuery.textScalerOf(context);
    final style = TextStyle(fontSize: fontSize, fontWeight: FontWeight.w700, height: 1.2);
    final widths = labels.map((l) {
      final tp = TextPainter(
        text: TextSpan(text: l, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      return tp.width;
    }).toList();
    double left = 0;
    for (var i = 0; i < index && i < widths.length; i++) {
      left += widths[i] + gap;
    }
    final barLeft = left + (widths.isEmpty ? 0 : widths[index.clamp(0, widths.length - 1)]) / 2 - 10;
    return Padding(
      padding: padding,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < labels.length; i++)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(i),
                  child: Padding(
                    padding: EdgeInsets.only(right: i == labels.length - 1 ? 0 : gap),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 180),
                          style: style.copyWith(color: i == index ? c.text : c.mute),
                          child: Text(labels[i]),
                        ),
                        if (badges.contains(i))
                          const Positioned(top: -1, right: -7, child: _TabDot()),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            left: barLeft,
            bottom: -8,
            child: Container(
              width: 20,
              height: 3,
              decoration: BoxDecoration(color: c.blue, borderRadius: BorderRadius.circular(2)),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabDot extends StatelessWidget {
  const _TabDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 7,
      height: 7,
      decoration: const BoxDecoration(color: Color(0xFFEF4444), shape: BoxShape.circle),
    );
  }
}
