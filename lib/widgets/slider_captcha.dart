import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';
import 'package:marie/src/rust/api/wax.dart' as rust;

import '../basic/api.dart';
import '../i18n/i18n.dart';
import '../theme/colors.dart';

/// Shows the server puzzle; resolves to the server-issued `slider_pass`, or null if closed.
Future<String?> showSliderCaptcha(BuildContext context) {
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: false,
    barrierColor: const Color.fromRGBO(0, 0, 0, .55),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (_, _, _) => const _SliderCaptcha(),
    transitionBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
  );
}

enum _Result { none, ok, bad }

class _SliderCaptcha extends StatefulWidget {
  const _SliderCaptcha();

  @override
  State<_SliderCaptcha> createState() => _SliderCaptchaState();
}

class _SliderCaptchaState extends State<_SliderCaptcha> with SingleTickerProviderStateMixin {
  static const _knob = 52.0;

  Map<String, dynamic>? _data;
  Uint8List? _bg;
  Uint8List? _piece;
  String _error = '';
  double _x = 0;
  bool _busy = false;
  _Result _result = _Result.none;
  int _t0 = 0;
  final List<List<num>> _track = [];
  late final AnimationController _shake =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 360));

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  Uint8List _decode(Object? v) {
    final s = '$v';
    return base64Decode(s.contains(',') ? s.split(',').last : s);
  }

  Future<void> _load() async {
    setState(() {
      _data = null;
      _error = '';
      _x = 0;
      _result = _Result.none;
      _track.clear();
    });
    try {
      final d = jsonDecode(await rust.sliderCreate()) as Map<String, dynamic>;
      setState(() {
        _data = d;
        _bg = _decode(d['bg']);
        _piece = _decode(d['piece']);
      });
    } catch (e) {
      setState(() => _error = '$e');
    }
  }

  double _k(double width) {
    final w = asInt(_data?['w'], 280).toDouble();
    return width / (w <= 0 ? 280 : w);
  }

  void _record(double x, double k, double y) {
    _track.add([
      DateTime.now().millisecondsSinceEpoch - _t0,
      (x / k * 10).round() / 10,
      y.round(),
    ]);
    if (_track.length > 500) _track.removeAt(1);
  }

  String _jsNum(num v) {
    final d = v.toDouble();
    if (d == d.roundToDouble()) return d.round().toString();
    return d.toString();
  }

  Future<void> _release(double k) async {
    final d = _data;
    if (d == null || _busy) return;
    if (_track.length < 3) {
      setState(() => _result = _Result.bad);
      _shake.forward(from: 0);
      await Future.delayed(const Duration(milliseconds: 700));
      if (mounted) await _load();
      return;
    }
    setState(() => _busy = true);
    try {
      final sent = ((_x / k) * 10).round() / 10;
      final pass = await rust.sliderVerify(
        token: asStr(d['token']),
        x: _jsNum(sent),
        track: jsonEncode(_track),
      );
      setState(() => _result = _Result.ok);
      await Future.delayed(const Duration(milliseconds: 380));
      if (mounted) Navigator.of(context).pop(pass);
    } catch (_) {
      setState(() => _result = _Result.bad);
      _shake.forward(from: 0);
      await Future.delayed(const Duration(milliseconds: 700));
      if (mounted) await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final width = math.max(240.0, math.min(320.0, MediaQuery.sizeOf(context).width - 64));
    final d = _data;
    final k = _k(width);
    final h = d == null ? 160.0 : (asInt(d['h'], 160) * k).roundToDouble();
    final s = d == null ? 0.0 : (asInt(d['s'], 50) * k).roundToDouble();
    final maxX = math.max(0.0, width - (s > 0 ? s : _knob));
    final knobColor = switch (_result) {
      _Result.ok => const Color(0xFF22C55E),
      _Result.bad => MC.danger,
      _Result.none => c.blue,
    };
    return Center(
      child: AnimatedBuilder(
        animation: _shake,
        builder: (context, child) => Transform.translate(
          offset: Offset(math.sin(_shake.value * math.pi * 6) * 8 * (1 - _shake.value), 0),
          child: child,
        ),
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: width + 28,
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(14)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(t('請完成拼圖驗證'),
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.text)),
                      ),
                      GestureDetector(
                        onTap: _busy ? null : _load,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 14),
                          child: Text(t('換一張'), style: TextStyle(fontSize: 13, color: c.mute)),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Icon(Ionicons.close, size: 20, color: c.mute),
                      ),
                    ],
                  ),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: width,
                    height: h,
                    color: c.card2,
                    child: d == null || _bg == null
                        ? Center(
                            child: _error.isNotEmpty
                                ? Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Text(_error, style: TextStyle(fontSize: 12, color: c.mute)),
                                  )
                                : SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: c.mute),
                                  ),
                          )
                        : Stack(
                            children: [
                              Image.memory(_bg!, width: width, height: h, fit: BoxFit.fill, gaplessPlayback: true),
                              Positioned(
                                left: _x,
                                top: (asInt(d['y']) * k).roundToDouble(),
                                child: Image.memory(_piece!, width: s, height: s, fit: BoxFit.fill, gaplessPlayback: true),
                              ),
                              if (_result != _Result.none)
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    color: const Color.fromRGBO(0, 0, 0, .55),
                                    child: Text(
                                      _result == _Result.ok ? t('驗證通過') : t('驗證失敗,請重試'),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(color: Colors.white, fontSize: 13),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                  ),
                ),
                Container(
                  height: 42,
                  margin: const EdgeInsets.only(top: 10),
                  decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(21)),
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      Container(
                        width: _x + _knob / 2 + 26,
                        decoration: BoxDecoration(
                          color: const Color.fromRGBO(59, 130, 246, .18),
                          borderRadius: BorderRadius.circular(21),
                        ),
                      ),
                      Center(
                        child: Text(t('按住滑塊,拖動完成拼圖'), style: TextStyle(fontSize: 13, color: c.mute)),
                      ),
                      Positioned(
                        left: _x,
                        top: 0,
                        child: GestureDetector(
                          onHorizontalDragStart: d == null || _busy
                              ? null
                              : (e) {
                                  _t0 = DateTime.now().millisecondsSinceEpoch;
                                  _track.clear();
                                  _record(_x, k, e.globalPosition.dy);
                                },
                          onHorizontalDragUpdate: d == null || _busy
                              ? null
                              : (e) {
                                  setState(() => _x = (_x + e.delta.dx).clamp(0, maxX));
                                  _record(_x, k, e.globalPosition.dy);
                                },
                          onHorizontalDragEnd: d == null || _busy ? null : (_) => _release(k),
                          child: Container(
                            width: _knob,
                            height: 42,
                            decoration: BoxDecoration(color: knobColor, borderRadius: BorderRadius.circular(21)),
                            alignment: Alignment.center,
                            child: Icon(
                              _result == _Result.ok
                                  ? Ionicons.checkmark
                                  : (_result == _Result.bad ? Ionicons.close : Ionicons.arrow_forward),
                              size: 20,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
