import '../basic/methods.dart';
import 'passed.dart';

const _propertyName = 'alwaysEnterBrowser';
late bool _alwaysEnterBrowser;

Future<void> initAlwaysEnterBrowser() async {
  _alwaysEnterBrowser = (await methods.loadProperty(k: _propertyName)) == 'true';
}

bool currentAlwaysEnterBrowser() {
  return _alwaysEnterBrowser;
}

Future<void> setAlwaysEnterBrowser(bool value) async {
  await methods.saveProperty(k: _propertyName, v: '$value');
  _alwaysEnterBrowser = value;
  if (value) {
    await clearPassed();
  }
}
