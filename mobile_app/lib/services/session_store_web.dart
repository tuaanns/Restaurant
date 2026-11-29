import 'package:web/web.dart' as web;

class SessionStore {
  static const _key = 'quan_tra_mobile_session';

  static void save(String jsonStr) {
    try {
      web.window.localStorage.setItem(_key, jsonStr);
    } catch (_) {}
  }

  static String? load() {
    try {
      return web.window.localStorage.getItem(_key);
    } catch (_) {
      return null;
    }
  }

  static void clear() {
    try {
      web.window.localStorage.removeItem(_key);
    } catch (_) {}
  }
}
