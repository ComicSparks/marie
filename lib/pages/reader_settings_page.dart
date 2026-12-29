import 'dart:io';

import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';

import '../configs/content_convert.dart';
import '../configs/full_screen_page_number.dart';
import '../configs/image_upscale.dart';
import '../configs/no_reader_anime.dart';
import '../configs/reader_controller_type.dart';
import '../configs/reader_direction.dart';
import '../configs/reader_image_gap.dart';
import '../configs/reader_side_inset.dart';
import '../configs/reader_type.dart';
import '../configs/reader_wheel.dart';
import '../configs/show_viewed_mark.dart';
import '../configs/two_page_direction.dart';
import '../configs/view_log_clean.dart';
import '../configs/volume_controller.dart';
import '../configs/webtoon_scroll_mode.dart';
import '../i18n/i18n.dart';
import '../theme/colors.dart';
import '../widgets/controls.dart';

/// Wax reader settings laid out as Marie card groups.
class ReaderSettingsPage extends StatefulWidget {
  const ReaderSettingsPage({super.key});

  @override
  State<ReaderSettingsPage> createState() => _ReaderSettingsPageState();
}

class _ReaderSettingsPageState extends State<ReaderSettingsPage> {
  RowCard _row(IconData icon, Color color, String label, String value, Future Function(BuildContext) choose) {
    return RowCard(
      icon: icon,
      color: color,
      label: label,
      value: value,
      onTap: () async {
        await choose(context);
        if (mounted) setState(() {});
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xFF2F7DF6);
    const purple = Color(0xFF8B5CF6);
    const green = Color(0xFF10B981);
    return SubPage(
      title: t('閱讀器設置'),
      body: ListView(
        padding: EdgeInsets.fromLTRB(14, 4, 14, 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          GroupLabel(t('閱讀')),
          CardGroup(children: [
            _row(Ionicons.book_outline, blue, '阅读模式', readerTypeName(currentReaderType, context), chooseReaderType),
            _row(Ionicons.swap_horizontal_outline, blue, '阅读方向', readerDirectionName(currentReaderDirection, context),
                chooseReaderDirection),
            _row(Ionicons.game_controller_outline, purple, '控制器', currentReaderControllerTypeName(),
                chooseReaderControllerType),
            _row(Ionicons.albums_outline, green, '双页方向', twoPageDirectionName(currentTwoPageDirection),
                chooseTwoPageDirection),
            _row(Ionicons.reorder_four_outline, green, 'WebToon 滚动方式', webToonScrollModeName(currentWebToonScrollMode),
                chooseWebToonScrollMode),
            _row(Ionicons.resize_outline, green, '两侧留白', readerSideInsetModeName(), chooseReaderSideInsetMode),
            _row(Icons.mouse_outlined, green, '鼠标滚轮', readerWheelModeName(), chooseReaderWheelMode),
            _row(Ionicons.document_text_outline, green, '全屏页码', fullScreenPageNumberPositionName,
                chooseFullScreenPageNumberPosition),
          ]),
          GroupLabel('WebToon 图片间距'),
          _TileCard(
            builder: (setState) => [const ReaderImageGapSettings()],
          ),
          GroupLabel(t('圖片處理')),
          _TileCard(
            builder: (setState) => imageUpscaleTiles(context, setState, reader: false).skip(1).toList(),
          ),
          GroupLabel(t('更多閱讀設定')),
          _TileCard(
            builder: (setState) => [
              noReaderAnimeSetting(),
              if (Platform.isAndroid) volumeControllerSetting(),
              showViewedMarkSetting(),
              contentConvertSetting(),
              viewLogCleanSetting(),
            ],
          ),
        ],
      ),
    );
  }
}

/// Card wrapper for Wax `ListTile` settings.
class _TileCard extends StatefulWidget {
  final List<Widget> Function(void Function(void Function())) builder;

  const _TileCard({required this.builder});

  @override
  State<_TileCard> createState() => _TileCardState();
}

class _TileCardState extends State<_TileCard> {
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final tiles = widget.builder(setState);
    return Material(
      color: c.card,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) Divider(height: .6, thickness: .6, indent: 16, color: c.hairline),
            tiles[i],
          ],
        ],
      ),
    );
  }
}

/// Exposed for other settings pages.
class SettingsTileCard extends StatelessWidget {
  final List<Widget> Function(void Function(void Function())) builder;

  const SettingsTileCard({super.key, required this.builder});

  @override
  Widget build(BuildContext context) => _TileCard(builder: builder);
}
