import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';

import '../configs/onnx_models.dart';
import '../configs/versions.dart';
import '../i18n/i18n.dart';
import '../theme/colors.dart';
import '../widgets/controls.dart';

class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    versionEvent.subscribe(_rebuild);
  }

  @override
  void dispose() {
    versionEvent.unsubscribe(_rebuild);
    super.dispose();
  }

  void _rebuild(_) {
    if (mounted) setState(() {});
  }

  Future<void> _check() async {
    setState(() => _checking = true);
    try {
      await autoCheckNewVersion();
      if (mounted && latestVersion() == null) {
        showToast(context, t('已是最新版本 v{v}', {'v': currentVersion().replaceFirst('v', '')}));
      }
    } catch (_) {
      if (mounted) showToast(context, t('檢查失敗,請檢查網絡後重試'));
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final latest = latestVersion();
    final info = latestVersionInfo();
    return SubPage(
      title: t('關於'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 20, 14, 24),
        children: [
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.asset('lib/assets/icon.png', width: 76, height: 76),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text('Marie', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: c.text)),
          ),
          const SizedBox(height: 4),
          Center(child: Text(currentVersion(), style: TextStyle(fontSize: 13, color: c.mute))),
          const SizedBox(height: 24),
          CardGroup(children: [
            RowCard(
              icon: Ionicons.information_circle_outline,
              color: const Color(0xFF6B7280),
              label: t('當前版本'),
              value: currentVersion(),
              chevron: false,
            ),
            RowCard(
              icon: Ionicons.refresh_outline,
              color: const Color(0xFF0EA5E9),
              label: t('檢查更新'),
              value: _checking ? t('檢查中…') : (latest ?? ''),
              dot: updateBadgeVisible(),
              onTap: _checking ? null : _check,
            ),
            if (latest != null)
              RowCard(
                icon: Ionicons.cloud_download_outline,
                color: const Color(0xFF10B981),
                label: t('前往下載'),
                value: latest,
                onTap: openRelease,
              ),
            if (onnxNotice != null)
              RowCard(
                icon: Ionicons.color_wand_outline,
                color: const Color(0xFF8B5CF6),
                label: onnxNotice!,
                chevron: false,
              ),
          ]),
          if (latest != null && info != null && info.isNotEmpty) ...[
            GroupLabel(t('有新版本')),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(14)),
              child: Text(info, style: TextStyle(fontSize: 13.5, height: 1.6, color: c.sub)),
            ),
          ],
        ],
      ),
    );
  }
}
