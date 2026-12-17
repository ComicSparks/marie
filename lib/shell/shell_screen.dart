import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';

import '../basic/nav.dart';
import '../configs/is_pro.dart';
import '../configs/themes.dart';
import '../configs/versions.dart';
import '../i18n/i18n.dart';
import '../pages/home_page.dart';
import '../pages/me_page.dart';
import '../pages/shelf_page.dart';
import '../widgets/floating_tab_bar.dart';

/// Root tabs (首頁 / 書架 / 我的) with the official floating bar.
class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _index = 0;
  final _loaded = <int>{0};

  @override
  void initState() {
    super.initState();
    themeEvent.subscribe(_rebuild);
    versionEvent.subscribe(_onVersion);
    proEvent.subscribe(_rebuild);
    refreshDownloadedIds();
    WidgetsBinding.instance.addPostFrameCallback((_) => _onVersion(null));
  }

  @override
  void dispose() {
    themeEvent.unsubscribe(_rebuild);
    versionEvent.unsubscribe(_onVersion);
    proEvent.unsubscribe(_rebuild);
    super.dispose();
  }

  void _rebuild(_) => setState(() {});

  void _onVersion(_) {
    if (!mounted) return;
    setState(() {});
    versionPop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Positioned.fill(
            child: IndexedStack(
              index: _index,
              children: [
                const HomePage(),
                _loaded.contains(1) ? const ShelfPage() : const SizedBox.shrink(),
                _loaded.contains(2) ? const MePage() : const SizedBox.shrink(),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 10 + MediaQuery.paddingOf(context).bottom,
            child: Center(
              child: FloatingTabBar(
                index: _index,
                onChanged: (i) => setState(() {
                  _index = i;
                  _loaded.add(i);
                }),
                badges: updateBadgeVisible() ? const {2} : const {},
                items: [
                  FloatingTabItem(t('首頁'), Ionicons.compass_outline, Ionicons.compass),
                  FloatingTabItem(t('書架'), Ionicons.library_outline, Ionicons.library),
                  FloatingTabItem(t('我的'), Ionicons.person_outline, Ionicons.person),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
