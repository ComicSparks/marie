import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ionicons/ionicons.dart';
import 'package:marie/src/rust/api/wax.dart' as rust;

import '../basic/api.dart';
import '../basic/methods.dart';
import '../i18n/i18n.dart';
import '../theme/colors.dart';
import '../widgets/controls.dart';
import '../widgets/slider_captcha.dart';

class LoginPage extends StatefulWidget {
  final bool register;

  const LoginPage({super.key, this.register = false});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late bool _register = widget.register;
  final _account = TextEditingController();
  final _nickname = TextEditingController();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  Map<String, dynamic> _cfg = {'regmail': 1, 'slider_login_app': 0};
  bool _busy = false;
  bool _sending = false;
  int _cooldown = 0;
  Timer? _timer;
  String _sliderPass = '';

  @override
  void initState() {
    super.initState();
    _loadConfig();
    methods.loadProperty(k: 'last_username').then((v) {
      if (mounted && _account.text.isEmpty) setState(() => _account.text = v);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in [_account, _nickname, _email, _code, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadConfig() async {
    try {
      final d = jsonDecode(await rust.regConfig());
      if (d is Map && mounted) setState(() => _cfg = {..._cfg, ...Map<String, dynamic>.from(d)});
    } catch (_) {}
  }

  bool get _regmail => asInt(_cfg['regmail'], 1) == 1;

  bool get _valid {
    if (_account.text.trim().isEmpty || _password.text.isEmpty || _sliderPass.isEmpty) return false;
    if (_register) {
      if (_nickname.text.trim().isEmpty) return false;
      if (_regmail && (_email.text.trim().isEmpty || _code.text.trim().isEmpty)) return false;
    }
    return true;
  }

  Future<void> _alert(String title, String msg) => showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(msg),
          actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(t('確定')))],
        ),
      );

  Future<void> _sendCode() async {
    final email = _email.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      _alert(t('提示'), t('請先填寫正確的郵箱'));
      return;
    }
    final pass = await showSliderCaptcha(context);
    if (pass == null || !mounted) return;
    setState(() => _sending = true);
    try {
      await apiPost('send_regcode', {'email': email, 'slider_pass': pass});
      if (!mounted) return;
      _alert(t('提示'), t('驗證碼已寄出,10 分鐘內有效;沒收到請看垃圾郵件匣'));
      setState(() => _cooldown = 60);
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (tm) {
        if (!mounted || _cooldown <= 1) {
          tm.cancel();
          if (mounted) setState(() => _cooldown = 0);
        } else {
          setState(() => _cooldown--);
        }
      });
    } catch (e) {
      if (mounted) _alert(t('發送失敗,請重試'), '$e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _submit() async {
    if (!_valid || _busy) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      final account = _account.text.trim();
      if (_register) {
        await apiPost('register', {
          'username': account,
          'nicename': _nickname.text.trim(),
          'email': _email.text.trim(),
          'password': _password.text,
          'slider_pass': _sliderPass,
          if (_regmail) 'email_code': _code.text.trim(),
        });
      }
      await rust.loginAccount(host: '', username: account, password: _password.text, sliderPass: _sliderPass);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      final msg = '$e';
      if (msg.contains('令牌') || msg.toLowerCase().contains('slider')) {
        setState(() => _sliderPass = '');
      }
      _alert(t('操作失敗'), msg.replaceFirst('AnyhowException(', '').replaceAll(RegExp(r'\)$'), ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      backgroundColor: c.card,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => Navigator.of(context).maybePop(),
              child: SizedBox(width: 44, height: 44, child: Icon(Ionicons.chevron_back, size: 26, color: c.icon)),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 18),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.asset('lib/assets/icon.png', width: 64, height: 64, fit: BoxFit.cover),
                      ),
                    ),
                  ),
                  Text(_register ? t('建立帳號') : t('歡迎回來'),
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: c.text)),
                  Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 22),
                    child: Text(
                      _register ? t('註冊一個新帳號') : t('登入後可收藏、評論、私信').replaceAll(RegExp(r'[、,，]\s*私信'), ''),
                      style: TextStyle(fontSize: 13, color: c.mute),
                    ),
                  ),
                  _Field(icon: Ionicons.person_outline, hint: t('帳號'), controller: _account, onChanged: _changed),
                  if (_register) ...[
                    _Field(icon: Ionicons.happy_outline, hint: t('暱稱'), controller: _nickname, onChanged: _changed),
                    _Field(
                      icon: Ionicons.mail_outline,
                      hint: _regmail ? t('郵箱(用於驗證與找回密碼)') : t('郵箱（選填）'),
                      controller: _email,
                      keyboard: TextInputType.emailAddress,
                      onChanged: _changed,
                    ),
                    if (_regmail)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _Field(
                              icon: Ionicons.shield_checkmark_outline,
                              hint: t('郵箱驗證碼'),
                              controller: _code,
                              keyboard: TextInputType.number,
                              maxLength: 6,
                              onChanged: _changed,
                            ),
                          ),
                          const SizedBox(width: 10),
                          GestureDetector(
                            onTap: _sending || _cooldown > 0 ? null : _sendCode,
                            child: Container(
                              height: 50,
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _sending || _cooldown > 0 ? const Color(0xFF93C5FD) : const Color(0xFF2F7DF6),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                _sending
                                    ? t('發送中…')
                                    : _cooldown > 0
                                        ? t('{n} 秒後重寄', {'n': _cooldown})
                                        : t('發送驗證碼'),
                                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                  _Field(
                    icon: Ionicons.lock_closed_outline,
                    hint: t('密碼'),
                    controller: _password,
                    obscure: true,
                    onChanged: _changed,
                    onSubmitted: (_) => _submit(),
                  ),
                  _SliderPassRow(
                    done: _sliderPass.isNotEmpty,
                    onTap: () async {
                      final pass = await showSliderCaptcha(context);
                      if (pass != null && mounted) setState(() => _sliderPass = pass);
                    },
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: _valid && !_busy ? _submit : null,
                    child: Container(
                      height: 50,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _valid && !_busy ? const Color(0xFF2F7DF6) : const Color(0xFF93C5FD),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _busy ? t('處理中…') : (_register ? t('註冊並登入') : t('登入')),
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: GestureDetector(
                      onTap: () => setState(() => _register = !_register),
                      child: Text(
                        _register ? t('已有帳號？返回登入') : t('還沒有帳號？前往註冊'),
                        style: const TextStyle(fontSize: 13.5, color: Color(0xFF2F7DF6)),
                      ),
                    ),
                  ),
                  if (!_register) ...[
                    const SizedBox(height: 12),
                    Center(
                      child: GestureDetector(
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ForgotPage())),
                        child: Text(t('忘記密碼？'), style: TextStyle(fontSize: 13, color: c.mute)),
                      ),
                    ),
                  ],
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _changed(String _) => setState(() {});
}

class _Field extends StatelessWidget {
  final IconData icon;
  final String hint;
  final TextEditingController controller;
  final bool obscure;
  final TextInputType? keyboard;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  const _Field({
    required this.icon,
    required this.hint,
    required this.controller,
    this.obscure = false,
    this.keyboard,
    this.maxLength,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      height: 50,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(icon, size: 18, color: c.mute),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              obscureText: obscure,
              keyboardType: keyboard,
              autocorrect: false,
              enableSuggestions: !obscure,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              inputFormatters: maxLength == null ? null : [LengthLimitingTextInputFormatter(maxLength)],
              style: TextStyle(fontSize: 15, color: c.text),
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: hint,
                hintStyle: TextStyle(fontSize: 15, color: c.mute),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SliderPassRow extends StatelessWidget {
  final bool done;
  final VoidCallback onTap;

  const _SliderPassRow({required this.done, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 50,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            Icon(Ionicons.shield_checkmark_outline, size: 18, color: done ? const Color(0xFF16A34A) : c.mute),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                done ? t('已通過安全驗證') : t('安全令牌'),
                style: TextStyle(fontSize: 15, color: done ? c.text : c.mute),
              ),
            ),
            Text(
              done ? t('重新驗證') : t('點此完成拼圖'),
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.blue),
            ),
          ],
        ),
      ),
    );
  }
}

/// 找回密碼: new password is mailed to the registered address.
class ForgotPage extends StatefulWidget {
  const ForgotPage({super.key});

  @override
  State<ForgotPage> createState() => _ForgotPageState();
}

class _ForgotPageState extends State<ForgotPage> {
  final _user = TextEditingController();
  final _email = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _user.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_user.text.trim().isEmpty || _email.text.trim().isEmpty) {
      showToast(context, t('請填寫用戶名和註冊郵箱'));
      return;
    }
    setState(() => _busy = true);
    try {
      await apiPost('getpass', {'username': _user.text.trim(), 'email': _email.text.trim()});
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(t('已發送')),
          content: Text(t('新密碼已發送到郵箱,請查收後登入並立即修改')),
          actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(t('去登入')))],
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showToast(context, '${t('找回失敗')}: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      backgroundColor: c.card,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => Navigator.of(context).maybePop(),
              child: SizedBox(width: 44, height: 44, child: Icon(Ionicons.chevron_back, size: 26, color: c.icon)),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 18),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.asset('lib/assets/icon.png', width: 64, height: 64),
                      ),
                    ),
                  ),
                  Text(t('找回密碼'), style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: c.text)),
                  Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 22),
                    child: Text(t('輸入用戶名和註冊郵箱,新密碼將發送到郵箱'), style: TextStyle(fontSize: 13, color: c.mute)),
                  ),
                  _Field(icon: Ionicons.person_outline, hint: t('用戶名'), controller: _user),
                  _Field(
                    icon: Ionicons.mail_outline,
                    hint: t('註冊郵箱'),
                    controller: _email,
                    keyboard: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: _busy ? null : _submit,
                    child: Container(
                      height: 50,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _busy ? const Color(0xFF93C5FD) : const Color(0xFF2F7DF6),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _busy ? t('處理中…') : t('發送新密碼到郵箱'),
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
