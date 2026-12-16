import 'package:event/event.dart';
import 'package:flutter/material.dart';
import 'package:marie/basic/api.dart';
import 'package:marie/basic/methods.dart';
import 'package:marie/src/rust/api/wax.dart' as rust;

import '../pages/login_page.dart';

enum LoginState { logging, success, fail, noLogin }

LoginState _loginState = LoginState.logging;

LoginState get loginState => _loginState;

bool get isLogin => _loginState == LoginState.success;

final Event loginEvent = Event();

/// Official `me` payload: uid, username, nickname, avatar, ...
Map<String, dynamic> loginMe = {};
String loginName = '';

String get loginDisplayName {
  final n = asStr(loginMe['nickname'] ?? loginMe['nicename'] ?? loginMe['username']);
  return n.isNotEmpty ? n : loginName;
}

String get loginAccount => asStr(loginMe['username'] ?? loginMe['account']).isNotEmpty
    ? asStr(loginMe['username'] ?? loginMe['account'])
    : loginName;

String get loginAvatar => asStr(loginMe['avatar'] ?? loginMe['photo']);

Future<void> _check() async {
  try {
    final user = await methods.loginUser();
    loginName = user.nicename;
    _loginState = LoginState.success;
    try {
      final me = await apiGet('me');
      loginMe = Map<String, dynamic>.from((me['user'] ?? me) as Map);
    } catch (_) {}
  } catch (e) {
    loginMe = {};
    loginName = '';
    _loginState = "$e".contains("NO_LOGIN") ? LoginState.noLogin : LoginState.fail;
  }
}

Future initLogin() => _check();

Future reloadLogin() async {
  _loginState = LoginState.logging;
  loginEvent.broadcast();
  try {
    await _check();
  } finally {
    loginEvent.broadcast();
  }
}

Future<void> logoutAccount() async {
  try {
    await rust.logout();
  } catch (_) {}
  loginMe = {};
  loginName = '';
  _loginState = LoginState.noLogin;
  loginEvent.broadcast();
}

Future<bool> openLogin(BuildContext context, {bool register = false}) async {
  final ok = await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => LoginPage(register: register)),
  );
  if (ok == true) {
    await reloadLogin();
    return true;
  }
  return false;
}

/// Runs [action] when logged in, otherwise opens the login page first.
Future<void> requireLogin(BuildContext context, VoidCallback action) async {
  if (isLogin) {
    action();
    return;
  }
  if (await openLogin(context) && context.mounted) action();
}
