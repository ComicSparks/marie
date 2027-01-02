import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../basic/methods.dart';
import '../configs/themes.dart';

/// Keys are the official Traditional Chinese strings; tables come from the official app.
const marieLanguages = <(String, String)>[
  ('zh-TW', '繁體中文'),
  ('zh-CN', '简体中文'),
  ('en', 'English'),
  ('ja', '日本語'),
];

const _propertyName = 'lang';
String _lang = 'zh-CN';
Map<String, String> _table = {};

String get currentLang => _lang;

String get currentLangLabel =>
    marieLanguages.firstWhere((e) => e.$1 == _lang, orElse: () => marieLanguages[1]).$2;

String _systemLang() {
  final name = Platform.localeName.toLowerCase().replaceAll('_', '-');
  if (name.startsWith('zh')) {
    if (name.contains('hant') || name.contains('-tw') || name.contains('-hk') || name.contains('-mo')) {
      return 'zh-TW';
    }
    return 'zh-CN';
  }
  if (name.startsWith('ja')) return 'ja';
  if (name.startsWith('en')) return 'en';
  return 'zh-CN';
}

Future<void> initI18n() async {
  final saved = await methods.loadProperty(k: _propertyName);
  _lang = marieLanguages.any((e) => e.$1 == saved) ? saved : _systemLang();
  await _loadTable();
}

Future<void> _loadTable() async {
  if (_lang == 'zh-TW') {
    _table = {};
    return;
  }
  final raw = await rootBundle.loadString('lib/assets/i18n/$_lang.json');
  _table = Map<String, String>.from(jsonDecode(raw) as Map);
}

Future<void> setLang(String lang) async {
  await methods.saveProperty(k: _propertyName, v: lang);
  _lang = lang;
  await _loadTable();
  themeEvent.broadcast();
}

/// Translate an official key, then fill `{name}` placeholders.
String t(String key, [Map<String, Object?> args = const {}]) {
  var text = _extras[key]?[_lang] ?? _table[key] ?? key;
  args.forEach((k, v) => text = text.replaceAll('{$k}', '${v ?? ''}'));
  return text;
}

/// Strings that only exist in Marie.
const Map<String, Map<String, String>> _extras = {
  '發現新版本': {'zh-CN': '发现新版本', 'en': 'New version available', 'ja': '新しいバージョンがあります'},
  '發現新版本 {v}，請立即更新後繼續使用': {
    'zh-CN': '发现新版本 {v}，请立即更新后继续使用',
    'en': 'Version {v} is required. Please update to continue.',
    'ja': 'バージョン {v} への更新が必要です',
  },
  '發現新版本 {v}，建議更新': {
    'zh-CN': '发现新版本 {v}，建议更新',
    'en': 'Version {v} is available. Updating is recommended.',
    'ja': 'バージョン {v} が利用可能です',
  },
  '去下載': {'zh-CN': '去下载', 'en': 'Download', 'ja': 'ダウンロード'},
  '稍後再說': {'zh-CN': '稍后再说', 'en': 'Later', 'ja': 'あとで'},
  '關閉更新提醒': {'zh-CN': '关闭更新提醒', 'en': 'Turn off update alerts', 'ja': '更新通知をオフ'},
  '安全令牌': {'zh-CN': '安全令牌', 'en': 'Security check', 'ja': 'セキュリティ認証'},
  '已通過安全驗證': {'zh-CN': '已通过安全验证', 'en': 'Verified', 'ja': '認証済み'},
  '點此完成拼圖': {'zh-CN': '点此完成拼图', 'en': 'Tap to solve the puzzle', 'ja': 'タップしてパズルを完成'},
  '重新驗證': {'zh-CN': '重新验证', 'en': 'Verify again', 'ja': '再認証'},
  '下拉': {'zh-CN': '下拉', 'en': 'Scroll', 'ja': '縦スクロール'},
  '全屏': {'zh-CN': '全屏', 'en': 'Full', 'ja': '全画面'},
  '結束': {'zh-CN': '结束', 'en': 'Exit', 'ja': '終了'},
  '我的': {'zh-CN': '我的', 'en': 'Me', 'ja': 'マイ'},
  '賬號和網絡': {'zh-CN': '账号和网络', 'en': 'Account and network', 'ja': 'アカウントと回線'},
  '瀏覽器': {'zh-CN': '浏览器', 'en': 'Browser', 'ja': 'ブラウザ'},
  '其他': {'zh-CN': '其他', 'en': 'Other', 'ja': 'その他'},
  '屏幕刷新率': {'zh-CN': '屏幕刷新率', 'en': 'Refresh rate', 'ja': 'リフレッシュレート'},
  '跟隨系統': {'zh-CN': '跟随系统', 'en': 'Follow system', 'ja': 'システムに合わせる'},
  '{n} Hz': {'zh-CN': '{n} Hz', 'en': '{n} Hz', 'ja': '{n} Hz'},
  '發電': {'zh-CN': '发电', 'en': 'Support', 'ja': '支援'},
  '關於': {'zh-CN': '关于', 'en': 'About', 'ja': 'について'},
  '去發電': {'zh-CN': '去发电', 'en': 'Support Marie', 'ja': '支援する'},
  '未發電只能瀏覽前 5 頁': {
    'zh-CN': '未发电只能浏览前 5 页',
    'en': 'Only the first 5 pages are available',
    'ja': '支援前は最初の 5 ページまで',
  },
  '發電後可繼續瀏覽後續頁面': {
    'zh-CN': '发电后可继续浏览后续页面',
    'en': 'Support Marie to keep browsing',
    'ja': '支援すると続きを閲覧できます',
  },
  '推薦': {'zh-CN': '推荐', 'en': 'Recommended', 'ja': 'おすすめ'},
  '圖片處理': {'zh-CN': '图片处理', 'en': 'Image processing', 'ja': '画像処理'},
  '更多閱讀設定': {'zh-CN': '更多阅读设置', 'en': 'More reader settings', 'ja': 'その他の閲覧設定'},
  '有新版本': {'zh-CN': '有新版本', 'en': 'Update available', 'ja': '新しいバージョン'},
  '已是最新版本': {'zh-CN': '已是最新版本', 'en': 'Up to date', 'ja': '最新です'},
  '前往下載': {'zh-CN': '前往下载', 'en': 'Download', 'ja': 'ダウンロード'},
  '導出': {'zh-CN': '导出', 'en': 'Export', 'ja': 'エクスポート'},
  '加入下載': {'zh-CN': '加入下载', 'en': 'Download', 'ja': 'ダウンロード'},
  '已加入下載隊列': {'zh-CN': '已加入下载队列', 'en': 'Added to downloads', 'ja': 'ダウンロードに追加しました'},
  '請先登入': {'zh-CN': '请先登录', 'en': 'Please sign in first', 'ja': 'ログインしてください'},
  '下載線程': {'zh-CN': '下载线程', 'en': 'Download threads', 'ja': 'ダウンロードスレッド'},
  '本地': {'zh-CN': '本地', 'en': 'Local', 'ja': 'ローカル'},
  '登錄': {'zh-CN': '登录', 'en': 'Sign in', 'ja': 'ログイン'},
  '輸入網址': {'zh-CN': '输入网址', 'en': 'Enter a URL', 'ja': 'URLを入力'},
  '重新整理': {'zh-CN': '刷新', 'en': 'Reload', 'ja': '再読み込み'},
  '每次進入都是瀏覽器': {
    'zh-CN': '每次进入都是浏览器',
    'en': 'Open as a browser every time',
    'ja': '毎回ブラウザで開く',
  },
  '已開啟': {'zh-CN': '已开启', 'en': 'On', 'ja': 'オン'},
  '已關閉': {'zh-CN': '已关闭', 'en': 'Off', 'ja': 'オフ'},
  '重置瀏覽器': {'zh-CN': '重置浏览器', 'en': 'Reset browser', 'ja': 'ブラウザをリセット'},
  '下次啟動會回到瀏覽器': {
    'zh-CN': '下次启动会回到浏览器',
    'en': 'The next launch opens the browser',
    'ja': '次回起動時はブラウザに戻ります',
  },
  '網格顯示標題': {'zh-CN': '网格显示标题', 'en': 'Show titles in grid', 'ja': 'グリッドにタイトルを表示'},
  '網格每行列數': {'zh-CN': '网格每行列数', 'en': 'Grid columns', 'ja': 'グリッドの列数'},
  '在線記錄': {'zh-CN': '在线记录', 'en': 'Online history', 'ja': 'オンライン履歴'},
  '確定清除全部在線記錄?': {
    'zh-CN': '确定清除全部在线记录?',
    'en': 'Clear all online history?',
    'ja': 'オンライン履歴をすべて削除しますか?',
  },
};
