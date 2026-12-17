import 'package:shared_preferences/shared_preferences.dart';

/// Web preview: keeps data in the browser, or only in memory where the
/// browser refuses storage (e.g. inside a sandboxed frame).
class Storage {
  bool sharedWithWidget = false;
  static const _key = 'workout.json';
  String? _memory;

  Future<String?> read() async {
    try {
      return (await SharedPreferences.getInstance()).getString(_key) ?? _memory;
    } catch (_) {
      return _memory;
    }
  }

  Future<void> write(String json) async {
    _memory = json;
    try {
      await (await SharedPreferences.getInstance()).setString(_key, json);
    } catch (_) {}
  }
}
