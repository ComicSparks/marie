import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import '../configs/passed.dart';
import '../i18n/i18n.dart';
import '../shell/shell_screen.dart';
import '../theme/colors.dart';

class UnlockBrowserScreen extends StatefulWidget {
  const UnlockBrowserScreen({super.key});

  @override
  State<UnlockBrowserScreen> createState() => _UnlockBrowserScreenState();
}

class _UnlockBrowserScreenState extends State<UnlockBrowserScreen> {
  static const _activationScheme = 'me://start';
  static const _defaultUrl = 'https://www.bing.com/';

  final TextEditingController _addressController = TextEditingController(text: _defaultUrl);
  final FocusNode _addressFocusNode = FocusNode();

  InAppWebViewController? _webViewController;
  String _currentUrl = _defaultUrl;
  double _progress = 0;

  bool get _supportsWebView =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.windows);

  @override
  void dispose() {
    _addressController.dispose();
    _addressFocusNode.dispose();
    super.dispose();
  }

  bool _isActivationUrl(String url) {
    final normalized = url.trim();
    if (normalized == _activationScheme) return true;
    if (normalized == '$_activationScheme/') return true;
    return normalized.startsWith(_activationScheme);
  }

  Uri _toUri(String input) {
    final raw = input.trim();
    if (raw.isEmpty) return Uri.parse('about:blank');
    final uri = Uri.tryParse(raw);
    if (uri == null) return Uri.parse('about:blank');
    if (uri.hasScheme) return uri;
    return Uri.parse('https://$raw');
  }

  Future<void> _activate() async {
    await firstPassed();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (BuildContext context) {
        return const ShellScreen();
      }),
    );
  }

  Future<void> _loadFromAddressBar(String value) async {
    if (_isActivationUrl(value)) {
      await _activate();
      return;
    }
    final uri = _toUri(value);
    if (_webViewController != null) {
      await _webViewController!.loadUrl(urlRequest: URLRequest(url: WebUri(uri.toString())));
      return;
    }
    setState(() {
      _currentUrl = uri.toString();
      _addressController.text = _currentUrl;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        titleSpacing: 8,
        title: TextField(
          controller: _addressController,
          focusNode: _addressFocusNode,
          textInputAction: TextInputAction.go,
          autocorrect: false,
          enableSuggestions: false,
          style: TextStyle(fontSize: 14, color: c.text),
          decoration: InputDecoration(
            hintText: t('輸入網址'),
            hintStyle: TextStyle(color: c.mute),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: BorderSide.none,
            ),
            filled: true,
            fillColor: c.card2,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          ),
          onSubmitted: (value) async {
            await _loadFromAddressBar(value);
          },
        ),
        actions: [
          IconButton(
            tooltip: t('重新整理'),
            onPressed: () => _webViewController?.reload(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_progress > 0 && _progress < 1) LinearProgressIndicator(value: _progress, color: c.blue),
          Expanded(
            child: _supportsWebView
                ? InAppWebView(
                    initialUrlRequest: URLRequest(url: WebUri(_currentUrl)),
                    initialSettings: InAppWebViewSettings(
                      javaScriptEnabled: true,
                      useShouldOverrideUrlLoading: true,
                      mediaPlaybackRequiresUserGesture: true,
                      allowsInlineMediaPlayback: true,
                    ),
                    onWebViewCreated: (controller) {
                      _webViewController = controller;
                    },
                    shouldOverrideUrlLoading: (controller, action) async {
                      final url = action.request.url?.toString() ?? '';
                      if (_isActivationUrl(url)) {
                        unawaited(_activate());
                        return NavigationActionPolicy.CANCEL;
                      }
                      return NavigationActionPolicy.ALLOW;
                    },
                    onLoadStart: (controller, url) {
                      final u = url?.toString() ?? '';
                      setState(() {
                        _currentUrl = u.isEmpty ? _currentUrl : u;
                        _addressController.text = _currentUrl;
                      });
                    },
                    onLoadStop: (controller, url) async {
                      final u = url?.toString() ?? '';
                      setState(() {
                        _currentUrl = u.isEmpty ? _currentUrl : u;
                        _addressController.text = _currentUrl;
                        _progress = 0;
                      });
                    },
                    onProgressChanged: (controller, progress) {
                      setState(() {
                        _progress = progress / 100.0;
                      });
                    },
                  )
                : const ColoredBox(color: Colors.white),
          ),
        ],
      ),
    );
  }
}
