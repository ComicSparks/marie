import 'package:flutter/material.dart';

import '../theme/colors.dart';

class FloatingTabItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const FloatingTabItem(this.label, this.icon, this.activeIcon);
}

/// Official floating bottom bar: centered pill, 54 high, sliding 68-wide indicator.
class FloatingTabBar extends StatelessWidget {
  final List<FloatingTabItem> items;
  final int index;
  final ValueChanged<int> onChanged;
  final Set<int> badges;

  static const double height = 54;
  static const double _item = 68;
  static const double _inset = 10;

  const FloatingTabBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.badges = const {},
  });

  /// Space content should leave at the bottom so it is not covered.
  static double reserved(BuildContext context) =>
      height + 16 + MediaQuery.paddingOf(context).bottom;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final width = _inset * 2 + _item * items.length;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: c.hairline, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: c.dark ? .35 : .08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          AnimatedPositioned(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            left: _inset - 1 + _item * index,
            top: 6,
            bottom: 6,
            width: _item,
            child: Container(
              decoration: BoxDecoration(
                color: c.selectedBg,
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: _inset - 1),
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(i),
                    child: SizedBox(
                      width: _item,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(
                                i == index ? items[i].activeIcon : items[i].icon,
                                size: 20,
                                color: i == index ? c.blue : c.sub,
                              ),
                              if (badges.contains(i))
                                const Positioned(
                                  top: -2,
                                  right: -5,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(color: Color(0xFFEF4444), shape: BoxShape.circle),
                                    child: SizedBox(width: 7, height: 7),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            items[i].label,
                            style: TextStyle(
                              fontSize: 10.5,
                              height: 1.2,
                              fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
                              color: i == index ? c.blue : c.sub,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
