import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';

import '../theme/colors.dart';
import 'net_image.dart';
import 'tap.dart';

/// 「label：value」 line in shelf rows.
class Meta extends StatelessWidget {
  final String label;
  final String value;

  const Meta(this.label, this.value, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Text.rich(
        TextSpan(children: [
          TextSpan(text: '$label：', style: TextStyle(color: c.mute)),
          TextSpan(text: value, style: TextStyle(color: c.sub)),
        ]),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 11),
      ),
    );
  }
}

/// Plain 11.5 sub-coloured line in shelf rows (e.g. 「分類 · 時間」).
class MetaLine extends StatelessWidget {
  final String text;
  final bool strong;

  const MetaLine(this.text, {super.key, this.strong = false});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11.5,
          color: strong ? c.text : c.sub,
          fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    );
  }
}

class ProgressLine extends StatelessWidget {
  final double value;
  final Color? color;

  const ProgressLine(this.value, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      height: 4,
      margin: const EdgeInsets.only(top: 6),
      decoration: BoxDecoration(color: c.progressTrack, borderRadius: BorderRadius.circular(2)),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: value.clamp(0, 1),
        child: Container(
          decoration: BoxDecoration(color: color ?? c.blue, borderRadius: BorderRadius.circular(2)),
        ),
      ),
    );
  }
}

/// Shelf / download / history row: 100-wide cover, title, metas and buttons.
class ShelfRow extends StatelessWidget {
  final String cover;
  final String title;
  final List<Widget> metas;
  final List<Widget> buttons;
  final Widget? coverBadge;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool editing;
  final bool selected;

  const ShelfRow({
    super.key,
    required this.cover,
    required this.title,
    this.metas = const [],
    this.buttons = const [],
    this.coverBadge,
    this.onTap,
    this.onLongPress,
    this.editing = false,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(6),
        boxShadow: softShadow(0.08),
      ),
      child: Tap(
        radius: BorderRadius.circular(6),
        onTap: onTap,
        onLongPress: onLongPress,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (editing)
                Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: Icon(
                    selected ? Ionicons.checkbox : Ionicons.square_outline,
                    size: 20,
                    color: selected ? c.blue : c.iconMute,
                  ),
                ),
              SizedBox(
                width: 100,
                child: AspectRatio(
                  aspectRatio: 0.75,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      NetImage(cover, radius: const BorderRadius.horizontal(left: Radius.circular(6))),
                      if (coverBadge != null) Positioned(left: 5, bottom: 5, child: coverBadge!),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, height: 16 / 12.5, fontWeight: FontWeight.w600, color: c.text),
                      ),
                      const SizedBox(height: 3),
                      ...metas,
                      const Spacer(),
                      if (buttons.isNotEmpty && !editing)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Wrap(spacing: 8, runSpacing: 6, children: buttons),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
