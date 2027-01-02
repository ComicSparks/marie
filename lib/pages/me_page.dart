import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';
import 'package:marie/src/rust/api/wax.dart' as rust;

import '../basic/commons.dart';
import '../basic/nav.dart';
import '../configs/always_enter_browser.dart';
import '../configs/android_display_mode.dart';
import '../configs/category_grid.dart';
import '../configs/list_mode.dart';
import '../configs/passed.dart';
import '../configs/login_state.dart';
import '../configs/recommend_links.dart';
import '../configs/themes.dart';
import '../configs/versions.dart';
import '../i18n/i18n.dart';
import '../theme/colors.dart';
import '../widgets/controls.dart';
import '../widgets/floating_tab_bar.dart';
import '../widgets/net_image.dart';
import 'about_page.dart';
import 'block_page.dart';
import 'download_settings_page.dart';
import 'line_check_page.dart';
import 'reader_settings_page.dart';

/// 「我的」: account, network, appearance, then the rest of settings.
class MePage extends StatefulWidget {
  const MePage({super.key});

  @override
  State<MePage> createState() => _MePageState();
}

class _MePageState extends State<MePage> {
  @override
  void initState() {
    super.initState();
    loginEvent.subscribe(_rebuild);
    recommendLinksEvent.subscribe(_rebuild);
    versionEvent.subscribe(_rebuild);
    listModeEvent.subscribe(_rebuild);
    categoryGridEvent.subscribe(_rebuild);
  }

  @override
  void dispose() {
    loginEvent.unsubscribe(_rebuild);
    recommendLinksEvent.unsubscribe(_rebuild);
    versionEvent.unsubscribe(_rebuild);
    listModeEvent.unsubscribe(_rebuild);
    categoryGridEvent.unsubscribe(_rebuild);
    super.dispose();
  }

  void _rebuild(_) {
    if (mounted) setState(() {});
  }

  Widget _profile() {
    final c = context.c;
    final logged = isLogin;
    final avatar = loginAvatar;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          ClipOval(
            child: SizedBox(
              width: 52,
              height: 52,
              child: logged && avatar.isNotEmpty
                  ? NetImage(avatar)
                  : Container(color: c.card2, child: Icon(Ionicons.person, size: 26, color: c.mute)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  loginState == LoginState.logging
                      ? '…'
                      : (logged ? loginDisplayName : t('未登錄')),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: c.text),
                ),
                const SizedBox(height: 3),
                Text(
                  logged
                      ? t('賬號：{a}', {'a': loginAccount})
                      : t('登入後可收藏、評論、私信').replaceAll(RegExp(r'[、,，]\s*私信'), ''),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, color: c.mute),
                ),
              ],
            ),
          ),
          if (logged)
            Pill(
              t('登出'),
              kind: PillKind.danger,
              onTap: () async {
                if (await confirmSheet(context, t('確定要登出嗎？'), ok: t('登出'), danger: true)) {
                  await logoutAccount();
                }
              },
            )
          else if (loginState != LoginState.logging) ...[
            Pill(t('登錄'), kind: PillKind.primary, onTap: () => openLogin(context)),
            Pill(t('註冊'), onTap: () => openLogin(context, register: true)),
          ],
        ],
      ),
    );
  }

  Future<void> _clearCache() async {
    if (!await confirmSheet(context, t('清除圖片緩存'), message: t('將清除已緩存的封面/圖片(離線下載的漫畫不受影響)'), ok: t('清除'))) {
      return;
    }
    try {
      await rust.autoClean(expire: 0);
      await rust.clearApiCache();
      PaintingBinding.instance.imageCache.clear();
      if (mounted) showToast(context, t('圖片緩存已清除'));
    } catch (e) {
      if (mounted) showToast(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final links = currentRecommendLinks();
    return Scaffold(
      backgroundColor: c.bg,
      body: ListView(
        padding: EdgeInsets.fromLTRB(14, MediaQuery.paddingOf(context).top + 8, 14, FloatingTabBar.reserved(context) + 12),
        children: [
          if (links.isNotEmpty) ...[
            GroupLabel(t('推薦')),
            CardGroup(children: [
              for (final e in links.entries)
                RowCard(
                  icon: Ionicons.paper_plane_outline,
                  color: const Color(0xFF229ED9),
                  label: e.key,
                  onTap: () => openUrl(e.value),
                ),
            ]),
          ],
          GroupLabel(t('賬號和網絡')),
          _profile(),
          const SizedBox(height: 12),
          CardGroup(children: [
            RowCard(
              icon: Ionicons.swap_horizontal_outline,
              color: const Color(0xFF0EA5E9),
              label: t('線路檢測與切換'),
              onTap: () => push(context, const LineCheckPage()),
            ),
            RowCard(
              icon: Ionicons.eye_off_outline,
              color: const Color(0xFF8B5CF6),
              label: t('內容屏蔽(過濾投稿者/標籤)'),
              onTap: () => requireLogin(context, () => push(context, const BlockPage())),
            ),
          ]),
          GroupLabel(t('外觀')),
          Segmented<Appearance>(
            value: currentAppearance,
            onChanged: setAppearance,
            items: [
              (Appearance.system, t('跟隨系統'), Ionicons.phone_portrait_outline),
              (Appearance.light, t('亮色模式'), Ionicons.sunny_outline),
              (Appearance.dark, t('暗色模式'), Ionicons.moon_outline),
            ],
          ),
          const SizedBox(height: 12),
          Segmented<ListMode>(
            value: currentListMode,
            onChanged: setListMode,
            items: [
              (ListMode.scroll, t('無限捲動'), Ionicons.arrow_down_outline),
              (ListMode.paged, t('分頁'), Ionicons.document_text_outline),
            ],
          ),
          const SizedBox(height: 12),
          CardGroup(children: [
            RowCard(
              icon: Ionicons.text_outline,
              color: const Color(0xFF2F7DF6),
              label: t('網格顯示標題'),
              chevron: false,
              trailing: IgnorePointer(
                child: Switch(
                  value: categoryShowTitle,
                  onChanged: (_) {},
                ),
              ),
              onTap: () async {
                await setCategoryShowTitle(!categoryShowTitle);
                if (mounted) setState(() {});
              },
            ),
            RowCard(
              icon: Ionicons.grid_outline,
              color: const Color(0xFF8B5CF6),
              label: t('網格每行列數'),
              value: '$categoryColumnCount',
              onTap: () async {
                final v = await showChoiceSheet<int>(
                  context,
                  title: t('網格每行列數'),
                  selected: categoryColumnCount,
                  items: [for (var n = 1; n <= 10; n++) (n, '$n')],
                );
                if (v != null) await setCategoryColumnCount(v);
                if (mounted) setState(() {});
              },
            ),
          ]),
          const SizedBox(height: 12),
          CardGroup(children: [
            RowCard(
              icon: Ionicons.language_outline,
              color: const Color(0xFF2F7DF6),
              label: t('語言'),
              value: currentLangLabel,
              onTap: () async {
                final v = await showChoiceSheet<String>(
                  context,
                  title: t('語言'),
                  selected: currentLang,
                  items: [for (final l in marieLanguages) (l.$1, l.$2)],
                );
                if (v != null) await setLang(v);
              },
            ),
          ]),
          GroupLabel(t('系統設定')),
          CardGroup(children: [
            RowCard(
              icon: Ionicons.book_outline,
              color: const Color(0xFF2F7DF6),
              label: t('閱讀器設置'),
              onTap: () => push(context, const ReaderSettingsPage()),
            ),
            RowCard(
              icon: Ionicons.cloud_download_outline,
              color: const Color(0xFF10B981),
              label: t('離線下載設定'),
              onTap: () => push(context, const DownloadSettingsPage()),
            ),
            RowCard(
              icon: Ionicons.trash_outline,
              color: const Color(0xFFF59E0B),
              label: t('清除圖片緩存'),
              onTap: _clearCache,
            ),
          ]),
          GroupLabel(t('其他')),
          CardGroup(children: [
            if (displayModeSupported)
              RowCard(
                icon: Ionicons.speedometer_outline,
                color: const Color(0xFF6B7280),
                label: t('屏幕刷新率'),
                value: displayModeCaption(),
                onTap: () async {
                  await chooseDisplayMode(context);
                  if (mounted) setState(() {});
                },
              ),
            RowCard(
              icon: Ionicons.globe_outline,
              color: const Color(0xFF6B7280),
              label: t('每次進入都是瀏覽器'),
              chevron: false,
              trailing: IgnorePointer(
                child: Switch(
                  value: currentAlwaysEnterBrowser(),
                  onChanged: (_) {},
                ),
              ),
              onTap: () async {
                await setAlwaysEnterBrowser(!currentAlwaysEnterBrowser());
                if (mounted) setState(() {});
              },
            ),
            RowCard(
              icon: Ionicons.refresh_outline,
              color: const Color(0xFF6B7280),
              label: t('重置瀏覽器'),
              onTap: () async {
                await clearPassed();
                if (!context.mounted) return;
                showToast(context, t('下次啟動會回到瀏覽器'));
              },
            ),
          ]),
          const SizedBox(height: 12),
          CardGroup(children: [
            RowCard(
              icon: Ionicons.flash_outline,
              color: const Color(0xFFEC4899),
              label: t('發電'),
              onTap: () => openDonate(context),
            ),
            RowCard(
              icon: Ionicons.information_circle_outline,
              color: const Color(0xFF6B7280),
              label: t('關於'),
              dot: updateBadgeVisible(),
              onTap: () => push(context, const AboutPage()),
            ),
          ]),
        ],
      ),
    );
  }
}
