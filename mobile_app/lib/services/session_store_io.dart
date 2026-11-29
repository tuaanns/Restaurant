import 'dart:io';

class SessionStore {
  static File get _file =>
      File('${Directory.systemTemp.path}${Platform.pathSeparator}quan_tra_mobile_session.json');

  static void save(String jsonStr) {
    try {
      _file.writeAsStringSync(jsonStr);
    } catch (_) {}
  }

  static String? load() {
    try {
      if (_file.existsSync()) {
        return _file.readAsStringSync();
      }
    } catch (_) {}
    return null;
  }

  static void clear() {
    try {
      if (_file.existsSync()) {
        _file.deleteSync();
      }
    } catch (_) {}
  }
}
