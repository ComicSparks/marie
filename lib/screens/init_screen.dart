import 'package:flutter/material.dart';
import 'package:marie/configs/host.dart';
import 'package:marie/configs/is_pro.dart';
import 'package:marie/configs/no_reader_anime.dart';
import 'package:marie/configs/pager_column_number.dart';
import 'package:marie/configs/pager_controller_mode.dart';
import 'package:marie/configs/pager_view_mode.dart';
import 'package:marie/configs/recommend_links.dart';

import '../configs/always_enter_browser.dart';
import '../configs/passed.dart';
import '../configs/android_display_mode.dart';
import '../configs/content_convert.dart';
import '../configs/image_upscale.dart';
import '../configs/android_version.dart';
import '../configs/app_orientation.dart';
import '../configs/auto_clean.dart';
import '../configs/download_foreground_notice.dart';
import '../configs/download_thread_count.dart';
import '../configs/full_screen_page_number.dart';
import '../configs/drag_region_lock.dart';
import '../configs/gesture_speed.dart';
import '../configs/login_state.dart';
import '../configs/reader_controller_type.dart';
import '../configs/reader_direction.dart';
import '../configs/reader_scroll_by_screen_percentage.dart';
import '../configs/reader_two_page_direction.dart';
import '../configs/reader_type.dart';
import '../configs/reader_side_inset.dart';
import '../configs/reader_image_gap.dart';
import '../configs/reader_wheel.dart';
import '../configs/reader_zoom_scale.dart';
import '../configs/show_viewed_mark.dart';
import '../configs/two_page_direction.dart';
import '../configs/themes.dart';
import '../configs/versions.dart';
import '../configs/view_log_clean.dart';
import '../configs/volume_controller.dart';
import '../configs/webtoon_scroll_mode.dart';
import '../configs/category_grid.dart';
import '../configs/list_mode.dart';
import '../i18n/i18n.dart';
import '../screens/unlock_browser_screen.dart';
import '../shell/shell_screen.dart';
import '../theme/colors.dart';

class InitScreen extends StatefulWidget {
  const InitScreen({Key? key}) : super(key: key);

  @override
  State<StatefulWidget> createState() => _InitScreenState();
}

class _InitScreenState extends State<InitScreen> {
  Future _init() async {
    await initAndroidVersion();
    await initAndroidDisplayMode();
    await initAutoClean();
    await initViewLogClean();
    await initReaderControllerType();
    await initReaderDirection();
    await initReaderType();
    await initWebToonScrollMode();
    await initReaderScrollByScreenPercentage();
    await initReaderZoomScale();
    await initReaderSideInset();
    await initReaderImageGap();
    await initReaderWheel();
    await initDragRegionLock();
    await initGestureSpeed();
    await initFullScreenPageNumber();
    await initShowViewedMark();
    await initTwoPageDirection();
    await initReaderTwoPageDirection();
    await initVersion();
    await initTheme();
    await initI18n();
    await initListMode();
    await initCategoryGrid();
    await initPagerColumnCount();
    await initPagerControllerMode();
    await initPagerViewMode();
    await initHost();
    await initRecommendLinks();
    await initVolumeController();
    await initNoReaderAnime();
    await reloadIsPro();
    await initDownloadThreadCount();
    await initDownloadForegroundNotice();
    await initAppOrientation();
    await initContentConvert();
    await initImageUpscale();
    autoCheckNewVersion();
    await initLogin();
    await initAlwaysEnterBrowser();
    await initPassed();
    Future.delayed(Duration.zero, () async {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (BuildContext context) {
          if (!currentPassed()) {
            return const UnlockBrowserScreen();
          }
          return const ShellScreen();
        }),
      );
    });
  }

  @override
  void initState() {
    _init();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.c.bg,
      body: Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2, color: context.c.mute),
        ),
      ),
    );
  }
}
