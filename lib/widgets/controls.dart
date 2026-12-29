import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';

import '../i18n/i18n.dart';
import '../theme/colors.dart';
import 'tap.dart';

enum PillKind { normal, primary, danger }

/// h30 rounded pill (profile card actions).
class Pill extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final PillKind kind;

  const Pill(this.label, {super.key, this.onTap, this.kind = PillKind.normal});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final (bg, fg, border) = switch (kind) {
      PillKind.primary => (c.blue, Colors.white, Colors.transparent),
      PillKind.danger => (c.dark ? MC.dangerSoftDark : MC.dangerSoftLight, MC.danger, Colors.transparent),
      PillKind.normal => (c.card, c.sub, c.hairline),
    };
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Tap(
        onTap: onTap,
        radius: BorderRadius.circular(15),
        color: bg,
        child: Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: border),
          ),
          child: Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: fg)),
        ),
      ),
    );
  }
}

enum BtnKind { normal, primary, danger }

/// h28 outlined button used inside shelf rows.
class Btn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final BtnKind kind;

  const Btn(this.label, {super.key, this.onTap, this.kind = BtnKind.normal});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final (border, fg) = switch (kind) {
      BtnKind.primary => (c.blue, c.blue),
      BtnKind.danger => (const Color(0xFFFCA5A5), MC.danger),
      BtnKind.normal => (c.hairline, c.sub),
    };
    return Tap(
      onTap: onTap,
      radius: BorderRadius.circular(8),
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: border),
        ),
        child: Center(
          widthFactor: 1,
          child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
        ),
      ),
    );
  }
}

/// h32 card chip: funnel + label + chevron (category / rank filter).
class FilterButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final double maxWidth;
  final bool active;

  const FilterButton({
    super.key,
    required this.label,
    this.onTap,
    this.maxWidth = 160,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tap(
      onTap: onTap,
      radius: BorderRadius.circular(9),
      color: c.card,
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Ionicons.funnel_outline, size: 12, color: c.blue),
            const SizedBox(width: 4),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.blue),
              ),
            ),
            const SizedBox(width: 2),
            AnimatedRotation(
              turns: active ? .5 : 0,
              duration: const Duration(milliseconds: 180),
              child: Icon(Ionicons.chevron_down, size: 13, color: c.blue),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small toolbar chip with an icon and optional label.
class ToolChip extends StatelessWidget {
  final IconData icon;
  final String? label;
  final VoidCallback? onTap;
  final Color? color;
  final bool filled;

  const ToolChip({super.key, required this.icon, this.label, this.onTap, this.color, this.filled = true});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fg = color ?? c.icon;
    return Tap(
      onTap: onTap,
      radius: BorderRadius.circular(9),
      color: filled ? c.card : Colors.transparent,
      child: Container(
        height: 32,
        constraints: const BoxConstraints(minWidth: 32),
        padding: EdgeInsets.symmetric(horizontal: label == null ? 6 : 10),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: label == null ? 19 : 15, color: fg),
            if (label != null) ...[
              const SizedBox(width: 4),
              Text(label!, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: fg)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Segmented control: `card` track, blue selected block.
class Segmented<T> extends StatelessWidget {
  final List<(T, String, IconData?)> items;
  final T value;
  final ValueChanged<T> onChanged;

  const Segmented({super.key, required this.items, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          for (final it in items)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(it.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 38,
                  decoration: BoxDecoration(
                    color: it.$1 == value ? c.blue : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (it.$3 != null) ...[
                        Icon(it.$3, size: 15, color: it.$1 == value ? Colors.white : c.sub),
                        const SizedBox(width: 5),
                      ],
                      Flexible(
                        child: Text(
                          it.$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: it.$1 == value ? Colors.white : c.sub,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Settings / profile row: tinted 34×34 icon box, label, value and chevron.
class RowCard extends StatelessWidget {
  final IconData? icon;
  final Color? color;
  final String label;
  final String? sub;
  final String? value;
  final Widget? trailing;
  final bool dot;
  final bool chevron;
  final VoidCallback? onTap;
  final double height;

  const RowCard({
    super.key,
    this.icon,
    this.color,
    required this.label,
    this.sub,
    this.value,
    this.trailing,
    this.dot = false,
    this.chevron = true,
    this.onTap,
    this.height = 56,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tap(
      onTap: onTap,
      color: c.card,
      child: Container(
        constraints: BoxConstraints(minHeight: height),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            if (icon != null) ...[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: (color ?? c.blue).withValues(alpha: 0x1A / 255),
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 19, color: color ?? c.blue),
              ),
              const SizedBox(width: 13),
            ] else
              const SizedBox(width: 47),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: TextStyle(fontSize: 15, color: c.text)),
                  if (sub != null && sub!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(sub!, style: TextStyle(fontSize: 12, color: c.mute)),
                    ),
                ],
              ),
            ),
            if (dot)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(right: 6),
                decoration: const BoxDecoration(color: MC.danger, shape: BoxShape.circle),
              ),
            if (value != null)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Text(
                  value!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.mute),
                ),
              ),
            if (trailing != null) trailing!,
            if (chevron && trailing == null) Icon(Ionicons.chevron_forward, size: 18, color: c.iconMute),
          ],
        ),
      ),
    );
  }
}

/// Rounded card group with hairline separators indented to the labels.
class CardGroup extends StatelessWidget {
  final List<Widget> children;

  const CardGroup({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        items.add(Container(
          color: c.card,
          padding: const EdgeInsets.only(left: 63),
          child: Container(height: 0.6, color: c.hairline),
        ));
      }
      items.add(children[i]);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Column(mainAxisSize: MainAxisSize.min, children: items),
    );
  }
}

/// Small grey label above a settings group.
class GroupLabel extends StatelessWidget {
  final String text;

  const GroupLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, top: 18, bottom: 8),
      child: Text(text, style: TextStyle(fontSize: 12.5, color: context.c.mute)),
    );
  }
}

/// Sub-page top bar: h48, 44×44 back button, 17/w700 title.
class SubPageBar extends StatelessWidget {
  final String title;
  final List<Widget> actions;
  final bool hairline;
  final VoidCallback? onBack;

  const SubPageBar({super.key, required this.title, this.actions = const [], this.hairline = false, this.onBack});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
      decoration: BoxDecoration(
        color: c.bg,
        border: Border(bottom: BorderSide(color: hairline ? c.hairline : Colors.transparent, width: .6)),
      ),
      child: SizedBox(
        height: 48,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            children: [
              SizedBox(
                width: 44,
                height: 44,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onBack ?? () => Navigator.of(context).maybePop(),
                  child: Icon(Ionicons.chevron_back, size: 26, color: c.text),
                ),
              ),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: c.text),
                ),
              ),
              ...actions,
              const SizedBox(width: 6),
            ],
          ),
        ),
      ),
    );
  }
}

/// Scaffold for secondary pages.
class SubPage extends StatelessWidget {
  final String title;
  final Widget body;
  final List<Widget> actions;
  final Color? background;
  final Widget? bottom;

  const SubPage({super.key, required this.title, required this.body, this.actions = const [], this.background, this.bottom});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background ?? context.c.bg,
      body: Column(
        children: [
          SubPageBar(title: title, actions: actions),
          Expanded(child: body),
          if (bottom != null) bottom!,
        ],
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  final String text;
  final IconData? icon;

  const EmptyView({super.key, required this.text, this.icon});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 42, color: c.dark ? c.iconMute : const Color(0xFFD1D5DB)),
            const SizedBox(height: 10),
          ],
          Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: c.mute)),
        ],
      ),
    );
  }
}

class EndFooter extends StatelessWidget {
  final String? text;

  const EndFooter({super.key, this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Center(
        child: Text(
          text ?? t('沒有更多了'),
          style: TextStyle(fontSize: 12, color: context.c.dark ? context.c.iconMute : const Color(0xFFC4C8CF)),
        ),
      ),
    );
  }
}

class LoadingFooter extends StatelessWidget {
  const LoadingFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2, color: context.c.mute),
        ),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  final String text;
  final VoidCallback onRetry;

  const ErrorView({super.key, required this.text, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Ionicons.cloud_offline_outline, size: 40, color: c.iconMute),
          const SizedBox(height: 10),
          Text(text, textAlign: TextAlign.center, maxLines: 3, style: TextStyle(fontSize: 13, color: c.mute)),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: onRetry,
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.blue, borderRadius: BorderRadius.circular(999)),
              child: Text(t('重試'), style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown instead of page 6+ for non-donors.
class LimitCard extends StatelessWidget {
  final VoidCallback onDonate;

  const LimitCard({super.key, required this.onDonate});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.hairline),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: MC.pink.withValues(alpha: .14), shape: BoxShape.circle),
            alignment: Alignment.center,
            child: const Icon(Ionicons.flash, size: 24, color: MC.pink),
          ),
          const SizedBox(height: 12),
          Text(t('未發電只能瀏覽前 5 頁'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.text)),
          const SizedBox(height: 6),
          Text(t('發電後可繼續瀏覽後續頁面'), style: TextStyle(fontSize: 12.5, color: c.mute)),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: onDonate,
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 28),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.blue, borderRadius: BorderRadius.circular(12)),
              child: Text(t('去發電'), style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Grey shimmer-less placeholder block.
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double? height;
  final double radius;

  const SkeletonBox({super.key, this.width, this.height, this.radius = 6});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: context.c.card2, borderRadius: BorderRadius.circular(radius)),
    );
  }
}

void showToast(BuildContext context, String text) {
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 2)));
}

/// Bottom sheet listing choices, styled like the official action sheets.
Future<T?> showChoiceSheet<T>(
  BuildContext context, {
  required String title,
  required List<(T, String)> items,
  T? selected,
}) {
  return showModalBottomSheet<T>(
    context: context,
    barrierColor: const Color.fromRGBO(0, 0, 0, 0.45),
    isScrollControlled: true,
    builder: (ctx) {
      final c = ctx.c;
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * .7),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                child: Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.text)),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: 12),
                  children: [
                    for (final it in items)
                      Tap(
                        onTap: () => Navigator.of(ctx).pop(it.$1),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 50),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  it.$2,
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: it.$1 == selected ? c.blue : c.text,
                                    fontWeight: it.$1 == selected ? FontWeight.w600 : FontWeight.w400,
                                  ),
                                ),
                              ),
                              if (it.$1 == selected) Icon(Ionicons.checkmark, size: 18, color: c.blue),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Confirm dialog in Marie style.
Future<bool> confirmSheet(BuildContext context, String title, {String? message, String? ok, bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final c = ctx.c;
      return AlertDialog(
        title: Text(title),
        content: message == null ? null : Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(t('取消'), style: TextStyle(color: c.sub)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(ok ?? t('確定'), style: TextStyle(color: danger ? MC.danger : c.blue, fontWeight: FontWeight.w600)),
          ),
        ],
      );
    },
  );
  return r == true;
}
