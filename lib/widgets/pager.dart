import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ionicons/ionicons.dart';

import '../i18n/i18n.dart';
import '../theme/colors.dart';
import 'tap.dart';

/// Bottom pager pill: 「‹ 上一頁」 · p / n · 「下一頁 ›」.
class Pager extends StatelessWidget {
  final int page;
  final int pages;
  final ValueChanged<int> onPage;

  const Pager({super.key, required this.page, required this.pages, required this.onPage});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final canPrev = page > 1;
    final canNext = page < pages;
    Widget side(String text, bool enabled, VoidCallback onTap) => Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? onTap : null,
            child: Center(
              child: Text(
                text,
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: enabled ? c.text : c.iconMute),
              ),
            ),
          ),
        );
    return Container(
      height: 42,
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.hairline),
        boxShadow: softShadow(0.06),
      ),
      child: Row(
        children: [
          side('‹ ${t('上一頁')}', canPrev, () => onPage(page - 1)),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () async {
              final p = await showJumpSheet(context, page: page, pages: pages);
              if (p != null && p != page) onPage(p);
            },
            child: Container(
              constraints: const BoxConstraints(minWidth: 96),
              alignment: Alignment.center,
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(
                    text: '$page',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.blue),
                  ),
                  TextSpan(text: ' / $pages', style: TextStyle(fontSize: 13, color: c.sub)),
                ]),
              ),
            ),
          ),
          side('${t('下一頁')} ›', canNext, () => onPage(page + 1)),
        ],
      ),
    );
  }
}

/// Compact 「第 p / n 頁」 chip in headers.
class CompactPager extends StatelessWidget {
  final int page;
  final int pages;
  final ValueChanged<int> onPage;

  const CompactPager({super.key, required this.page, required this.pages, required this.onPage});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tap(
      radius: BorderRadius.circular(999),
      color: c.card,
      onTap: () async {
        final p = await showJumpSheet(context, page: page, pages: pages);
        if (p != null && p != page) onPage(p);
      },
      child: Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(t('第 {p} / {n} 頁', {'p': page, 'n': pages}), style: TextStyle(fontSize: 12, color: c.sub)),
            const SizedBox(width: 2),
            Icon(Ionicons.chevron_down, size: 12, color: c.sub),
          ],
        ),
      ),
    );
  }
}

Future<int?> showJumpSheet(BuildContext context, {required int page, required int pages}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    barrierColor: const Color.fromRGBO(0, 0, 0, 0.45),
    builder: (_) => _JumpSheet(page: page, pages: pages),
  );
}

class _JumpSheet extends StatefulWidget {
  final int page;
  final int pages;

  const _JumpSheet({required this.page, required this.pages});

  @override
  State<_JumpSheet> createState() => _JumpSheetState();
}

class _JumpSheetState extends State<_JumpSheet> {
  late final _ctl = TextEditingController(text: '${widget.page}');

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _go([int? p]) {
    final v = p ?? int.tryParse(_ctl.text.trim());
    if (v == null) return;
    Navigator.of(context).pop(v.clamp(1, widget.pages));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final chips = <int>{};
    for (var d = -3; d <= 3; d++) {
      final p = widget.page + d * (widget.pages > 50 ? 5 : 1);
      if (p >= 1 && p <= widget.pages) chips.add(p);
    }
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(t('跳到第幾頁'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.text)),
                  const SizedBox(width: 6),
                  Text('(1 – ${widget.pages})', style: TextStyle(fontSize: 12, color: c.sub)),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(12)),
                      alignment: Alignment.center,
                      child: TextField(
                        controller: _ctl,
                        autofocus: true,
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        onSubmitted: (_) => _go(),
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.text),
                        decoration: const InputDecoration(border: InputBorder.none, isCollapsed: true),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: _go,
                    child: Container(
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: c.blue, borderRadius: BorderRadius.circular(12)),
                      child: Text(t('前往'), style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in chips)
                    GestureDetector(
                      onTap: () => _go(p),
                      child: Container(
                        width: 56,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: p == widget.page ? c.selectedBg : c.card2,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$p',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: p == widget.page ? c.blue : c.text,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => _go(1),
                    child: Text(t('第一頁'), style: TextStyle(fontSize: 13, color: c.sub)),
                  ),
                  GestureDetector(
                    onTap: () => _go(widget.pages),
                    child: Text(t('最後一頁'), style: TextStyle(fontSize: 13, color: c.sub)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 日榜 / 週榜 / 月榜 segments plus a category filter button.
class RankTabs extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  final String? filterLabel;
  final VoidCallback? onFilter;

  const RankTabs({super.key, required this.value, required this.onChanged, this.filterLabel, this.onFilter});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    const items = [('day', '日榜'), ('week', '週榜'), ('month', '月榜')];
    return Row(
        children: [
          Expanded(
            child: Container(
              height: 32,
              decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(9)),
              child: LayoutBuilder(builder: (context, box) {
                final w = box.maxWidth / items.length;
                final idx = items.indexWhere((e) => e.$1 == value).clamp(0, 2);
                return Stack(
                  children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      left: w * idx + 3,
                      top: 3,
                      bottom: 3,
                      width: w - 6,
                      child: Container(
                        decoration: BoxDecoration(color: c.softBlue, borderRadius: BorderRadius.circular(7)),
                      ),
                    ),
                    Row(
                      children: [
                        for (final it in items)
                          Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => onChanged(it.$1),
                              child: Center(
                                child: Text(
                                  t(it.$2),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: it.$1 == value ? c.blue : c.sub,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              }),
            ),
          ),
          if (onFilter != null) ...[
            const SizedBox(width: 8),
            Tap(
              onTap: onFilter,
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
                      constraints: const BoxConstraints(maxWidth: 84),
                      child: Text(
                        filterLabel ?? t('全部'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.blue),
                      ),
                    ),
                    Icon(Ionicons.chevron_down, size: 13, color: c.blue),
                  ],
                ),
              ),
            ),
          ],
        ],
    );
  }
}
