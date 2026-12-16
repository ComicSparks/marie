import 'package:flutter/gestures.dart';
import 'dart:async' show Future;
import 'package:event/event.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:marie/basic/methods.dart';

import '../basic/commons.dart';
import '../i18n/i18n.dart';
import '../screens/components/badge.dart';
import '../theme/colors.dart';
import 'is_pro.dart';

const _versionAssets = 'lib/assets/version.txt';
RegExp _versionExp = RegExp(r"^v\d+\.\d+.\d+$");

Future _openRelease() async {
  final url = _downloadUrl;
  if (url == null || url.isEmpty) {
    return;
  }
  openUrl(url);
}

late String _version;
String? _latestVersion;
String? _latestVersionInfo;
String? _downloadUrl;

const _muteKey = 'update_remind_mute';
String _mutedVersion = '';

Future initVersion() async {
  try {
    _version = (await rootBundle.loadString(_versionAssets)).trim();
  } catch (e) {
    _version = "dirty";
  }
  try {
    await methods.saveProperty(k: 'app_version', v: _version);
  } catch (_) {}
  try {
    _mutedVersion = await methods.loadProperty(k: _muteKey);
  } catch (_) {
    _mutedVersion = '';
  }
}

/// Red dot for an available update. A donor can mute the current version.
/// A forced upgrade always stays visible.
bool updateBadgeVisible() {
  final latest = _latestVersion;
  if (latest == null) return false;
  if (_isForceUpgrade(_version, latest)) return true;
  if (isPro && _mutedVersion == latest) return false;
  return true;
}

Future<void> muteUpdateReminder() async {
  final latest = _latestVersion;
  if (latest == null || !isPro || _isForceUpgrade(_version, latest)) return;
  _mutedVersion = latest;
  await methods.saveProperty(k: _muteKey, v: latest);
  versionEvent.broadcast();
}

var versionEvent = Event<EventArgs>();

String currentVersion() {
  return _version;
}

String? latestVersion() {
  return _latestVersion;
}

String? latestVersionInfo() {
  return _latestVersionInfo;
}

Future autoCheckNewVersion() {
  return _versionCheck();
}

bool dirtyVersion() {
  return !_versionExp.hasMatch(_version);
}

// maybe exception
Future _versionCheck() async {
  if (_versionExp.hasMatch(_version)) {
    final config = await methods.fetchWaxConfig();
    final latestVersion = (config["latestVersion"] ?? "").toString().trim();
    final changeLog = (config["changeLog"] ?? "").toString();
    final downloadUrl = (config["downloadUrl"] ?? "").toString().trim();
    _downloadUrl = downloadUrl.isEmpty ? null : downloadUrl;

    final compare = _compareSemVer(latestVersion, _version);
    if (compare > 0) {
      _latestVersion = latestVersion;
      _latestVersionInfo = changeLog;
    } else {
      _latestVersion = null;
      _latestVersionInfo = null;
    }
  } // else dirtyVersion
  versionEvent.broadcast();
}

String formatDateTimeToDateTime(DateTime c) {
  try {
    return "${add0(c.year, 4)}-${add0(c.month, 2)}-${add0(c.day, 2)} ${add0(c.hour, 2)}:${add0(c.minute, 2)}";
  } catch (e) {
    return "-";
  }
}

class VersionInfo extends StatefulWidget {
  const VersionInfo({Key? key}) : super(key: key);

  @override
  State<StatefulWidget> createState() => _VersionInfoState();
}

class _VersionInfoState extends State<VersionInfo> {
  @override
  void initState() {
    versionEvent.subscribe(_onVersion);
    super.initState();
  }

  @override
  void dispose() {
    versionEvent.unsubscribe(_onVersion);
    super.dispose();
  }

  void _onVersion(dynamic a) {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 20, right: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '软件版本 : $_version',
            style: const TextStyle(
              height: 1.3,
            ),
          ),
          Row(
            children: [
              const Text(
                "检查更新 : ",
                style: TextStyle(
                  height: 1.3,
                ),
              ),
              "dirty" == _version
                  ? _buildDirty()
                  : _buildNewVersion(_latestVersion),
              Expanded(child: Container()),
            ],
          ),
          _buildNewVersionInfo(_latestVersionInfo),
        ],
      ),
    );
  }

  Widget _buildNewVersion(String? latestVersion) {
    if (latestVersion != null) {
      return Text.rich(
        TextSpan(
          children: [
            WidgetSpan(
              child: VersionBadged(
                child: Container(
                  padding: const EdgeInsets.only(right: 12),
                  child: Text(
                    latestVersion,
                    style: const TextStyle(height: 1.3),
                  ),
                ),
              ),
            ),
            const TextSpan(text: "  "),
            TextSpan(
              text: "去下载",
              style: TextStyle(
                height: 1.3,
                color: Theme.of(context).colorScheme.primary,
              ),
              recognizer: TapGestureRecognizer()
                ..onTap = _openRelease,
            ),
          ],
        ),
      );
    }
    return Text.rich(
      TextSpan(
        children: [
          const TextSpan(text: "未检测到新版本", style: TextStyle(height: 1.3)),
        ],
      ),
    );
  }

  Widget _buildDirty() {
    return const VersionBadged(
      child: Text(
        "开发版本",
        style: TextStyle(height: 1.3),
      ),
    );
  }

  Widget _buildNewVersionInfo(String? latestVersionInfo) {
    if (latestVersionInfo != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(),
          const Text("更新内容:"),
          Container(
            padding: EdgeInsets.all(15),
            child: Text(
              latestVersionInfo,
              style: TextStyle(),
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        Container(padding: const EdgeInsets.all(15)),
      ],
    );
  }
}

var _display = true;
bool _dialogOpen = false;

void versionPop(BuildContext context) {
  final latest = latestVersion();
  if (latest == null || _dialogOpen) return;
  final force = _isForceUpgrade(currentVersion(), latest);
  if (!force && (!_display || !updateBadgeVisible())) return;
  _display = false;
  _dialogOpen = true;
  final info = latestVersionInfo();
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: !force,
    barrierLabel: t('發現新版本'),
    barrierColor: const Color.fromRGBO(0, 0, 0, 0.45),
    pageBuilder: (ctx, _, _) {
      return PopScope(
        canPop: !force,
        child: _UpdateDialog(
          title: t('發現新版本'),
          message: force
              ? t('發現新版本 {v}，請立即更新後繼續使用', {'v': latest})
              : t('發現新版本 {v}，建議更新', {'v': latest}),
          detail: info,
          force: force,
          allowMute: !force && isPro,
          onPrimary: _openRelease,
          onMute: muteUpdateReminder,
        ),
      );
    },
  ).whenComplete(() {
    _dialogOpen = false;
    if (force && latestVersion() != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) versionPop(context);
      });
    }
  });
}

class _SemVer {
  final int major;
  final int minor;
  final int patch;

  const _SemVer(this.major, this.minor, this.patch);

  static _SemVer? parse(String input) {
    if (input.startsWith('v')) {
      input = input.substring(1);
    }
    final regExp = RegExp(r'^(\d+)\.(\d+)\.(\d+)$');
    final m = regExp.firstMatch(input);
    if (m == null) return null;
    return _SemVer(
      int.parse(m.group(1)!),
      int.parse(m.group(2)!),
      int.parse(m.group(3)!),
    );
  }

  @override
  String toString() {
    return '$major.$minor.$patch';
  }
}

/// A new major or minor version must be installed. Patch releases stay optional.
/// Donors are not exempt.
bool _isForceUpgrade(String current, String latest) {
  final c = _SemVer.parse(current);
  final l = _SemVer.parse(latest);
  if (c == null || l == null) return false;
  if (l.major != c.major) return l.major > c.major;
  return l.minor > c.minor;
}

int _compareSemVer(String a, String b) {
  final va = _SemVer.parse(a);
  final vb = _SemVer.parse(b);
  if (va == null || vb == null) {
    return 0;
  }
  if (va.major != vb.major) {
    return va.major.compareTo(vb.major);
  }
  if (va.minor != vb.minor) {
    return va.minor.compareTo(vb.minor);
  }
  return va.patch.compareTo(vb.patch);
}

class _UpdateDialog extends StatelessWidget {
  final String title;
  final String message;
  final String? detail;
  final bool force;
  final bool allowMute;
  final Future<void> Function() onPrimary;
  final Future<void> Function() onMute;

  const _UpdateDialog({
    required this.title,
    required this.message,
    required this.detail,
    required this.force,
    required this.allowMute,
    required this.onPrimary,
    required this.onMute,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final width = MediaQuery.sizeOf(context).width - 48;
    final note = (detail ?? '').trim();
    return Center(
      child: Material(
        color: Colors.transparent,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 420, maxHeight: MediaQuery.sizeOf(context).height * 0.72),
          child: Container(
            width: width,
            padding: const EdgeInsets.fromLTRB(24, 26, 24, 16),
            decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(16)),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: c.text, fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: c.sub, fontSize: 15, height: 1.5),
                  ),
                  if (note.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(note, style: TextStyle(color: c.sub, fontSize: 13, height: 1.5)),
                  ],
                  const SizedBox(height: 22),
                  GestureDetector(
                    onTap: () => onPrimary(),
                    child: Container(
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: c.blue, borderRadius: BorderRadius.circular(12)),
                      child: Text(
                        t('去下載'),
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  if (!force) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(t('稍後再說'), style: TextStyle(color: c.mute, fontSize: 14)),
                    ),
                  ],
                  if (allowMute)
                    TextButton(
                      onPressed: () async {
                        await onMute();
                        if (context.mounted) Navigator.of(context).pop();
                      },
                      child: Text(t('關閉更新提醒'), style: TextStyle(color: c.sub, fontSize: 14)),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future openRelease() => _openRelease();
