import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';
import 'package:marie/src/rust/api/wax.dart' as rust;

import '../basic/methods.dart';
import '../i18n/i18n.dart';
import '../theme/colors.dart';
import '../widgets/controls.dart';
import '../widgets/tap.dart';

/// 線路檢測與切換: pings every API and image line; tap to switch.
class LineCheckPage extends StatefulWidget {
  const LineCheckPage({super.key});

  @override
  State<LineCheckPage> createState() => _LineCheckPageState();
}

class _LineCheckPageState extends State<LineCheckPage> {
  String _api = '';
  String _img = '';
  List<String> _apis = [];
  List<String> _imgs = [];
  final Map<String, int> _ms = {};
  final Set<String> _failed = {};
  bool _testing = false;

  @override
  void initState() {
    super.initState();
    _load().then((_) => _test());
  }

  Future<void> _load() async {
    final m = jsonDecode(await rust.linesJson()) as Map<String, dynamic>;
    if (!mounted) return;
    setState(() {
      _api = '${m['api'] ?? ''}';
      _img = '${m['img'] ?? ''}';
      _apis = ((m['apis'] as List?) ?? const []).map((e) => '$e').toList();
      _imgs = ((m['imgs'] as List?) ?? const []).map((e) => '$e').toList();
    });
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _ms.clear();
      _failed.clear();
    });
    Future<void> one(String kind, String line) async {
      try {
        final ms = await rust.pingLine(kind: kind, line: line);
        if (mounted) setState(() => _ms['$kind|$line'] = ms);
      } catch (_) {
        if (mounted) setState(() => _failed.add('$kind|$line'));
      }
    }

    await Future.wait([
      for (final l in _apis) one('api', l),
      for (final l in _imgs) one('img', l),
    ]);
    if (mounted) setState(() => _testing = false);
  }

  Widget _section(String title, String kind, List<String> lines, String current) {
    final c = context.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GroupLabel(title),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Column(
            children: [
              for (var i = 0; i < lines.length; i++) ...[
                if (i > 0) Container(height: .6, color: c.hairline),
                Tap(
                  color: c.card,
                  onTap: () async {
                    if (kind == 'api') {
                      await rust.setApiLine(line: lines[i]);
                    } else {
                      await rust.setImgLine(line: lines[i]);
                    }
                    await rust.clearApiCache();
                    await _load();
                  },
                  child: Container(
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        Icon(
                          lines[i] == current ? Ionicons.radio_button_on : Ionicons.radio_button_off,
                          size: 18,
                          color: lines[i] == current ? c.blue : c.iconMute,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${t('線路')} ${i + 1}',
                            style: TextStyle(
                              fontSize: 14.5,
                              color: c.text,
                              fontWeight: lines[i] == current ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                        ),
                        _latency('$kind|${lines[i]}'),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _latency(String key) {
    final c = context.c;
    if (_failed.contains(key)) {
      return Text(t('不可用'), style: const TextStyle(fontSize: 12.5, color: MC.danger, fontWeight: FontWeight.w600));
    }
    final ms = _ms[key];
    if (ms == null) {
      return SizedBox(
        width: 14,
        height: 14,
        child: _testing ? CircularProgressIndicator(strokeWidth: 1.6, color: c.mute) : null,
      );
    }
    final color = ms < 600 ? MC.success : (ms < 1500 ? MC.warn : MC.danger);
    return Text('$ms ms', style: TextStyle(fontSize: 12.5, color: color, fontWeight: FontWeight.w600));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SubPage(
      title: t('線路檢測與切換'),
      actions: [
        GestureDetector(
          onTap: _testing ? null : _test,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              t('重新檢測'),
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: _testing ? c.mute : c.blue),
            ),
          ),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
            child: Text(
              t('自動測試各線路的連通性、延遲與速率;點擊某條線路可手動切換,切換後長期生效'),
              style: TextStyle(fontSize: 12, height: 1.5, color: c.mute),
            ),
          ),
          _section(t('接口線路'), 'api', _apis, _api),
          _section(t('圖片線路'), 'img', _imgs, _img),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () async {
              await methods.saveProperty(k: 'api_line', v: '');
              await methods.saveProperty(k: 'img_line', v: '');
              if (_apis.isNotEmpty) await rust.setApiLine(line: _apis.first);
              if (_imgs.isNotEmpty) await rust.setImgLine(line: _imgs.first);
              await _load();
              _test();
            },
            child: Container(
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: c.hairline),
              ),
              child: Text(t('重置線路配置'), style: TextStyle(fontSize: 14, color: c.sub)),
            ),
          ),
        ],
      ),
    );
  }
}
