import 'dart:io';

import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';

import '../configs/auto_clean.dart';
import '../configs/download_foreground_notice.dart';
import '../configs/download_thread_count.dart';
import '../configs/is_pro.dart';
import '../i18n/i18n.dart';
import '../widgets/controls.dart';
import 'reader_settings_page.dart';

class DownloadSettingsPage extends StatefulWidget {
  const DownloadSettingsPage({super.key});

  @override
  State<DownloadSettingsPage> createState() => _DownloadSettingsPageState();
}

class _DownloadSettingsPageState extends State<DownloadSettingsPage> {
  @override
  Widget build(BuildContext context) {
    return SubPage(
      title: t('離線下載設定'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
        children: [
          GroupLabel(t('下載設定')),
          CardGroup(children: [
            RowCard(
              icon: Ionicons.flash_outline,
              color: const Color(0xFFF59E0B),
              label: t('下載線程'),
              sub: isPro ? null : '发电后可用多线程',
              value: '$downloadThreadCount',
              onTap: () async {
                await chooseDownloadThread(context);
                if (mounted) setState(() {});
              },
            ),
            RowCard(
              icon: Ionicons.trash_bin_outline,
              color: const Color(0xFF6B7280),
              label: '自动清理缓存',
              value: autoCleanName(context),
              onTap: () async {
                await chooseAutoClean(context);
                if (mounted) setState(() {});
              },
            ),
          ]),
          if (Platform.isAndroid) ...[
            const SizedBox(height: 12),
            SettingsTileCard(builder: (_) => [downloadForegroundNoticeSetting()]),
          ],
        ],
      ),
    );
  }
}
