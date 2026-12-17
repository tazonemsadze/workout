import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'logic.dart';
import 'storage.dart';

/// Holds the data, saves every change and tells the widget to refresh.
class AppStore extends ChangeNotifier {
  AppStore([Storage? storage]) : _storage = storage ?? Storage();

  final Storage _storage;
  AppData data = AppData.fresh();
  bool loaded = false;

  bool get sharedWithWidget => _storage.sharedWithWidget;
  TodayState get today => data.state();

  Future<AppData> _read() async {
    final raw = await _storage.read();
    if (raw == null || raw.isEmpty) return AppData.fresh();
    try {
      return AppData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('Could not read data: $e');
      return AppData.fresh();
    }
  }

  /// Re-reads the file: the widget may have logged sets while the app was closed.
  Future<void> reload() async {
    data = await _read();
    loaded = true;
    notifyListeners();
  }

  /// Reads the latest file, applies the change, writes it back.
  Future<void> change(void Function(AppData d) f) async {
    final d = await _read();
    f(d);
    data = d;
    notifyListeners();
    await _storage.write(exportJson());
  }

  String exportJson() => const JsonEncoder.withIndent('  ').convert(data.toJson());

  String exportCsv() {
    String q(String s) => '"${s.replaceAll('"', '""')}"';
    final rows = ['date,day,exercise,set,reps,kg'];
    final sessions = [...data.sessions]..sort((a, b) => a.day.compareTo(b.day));
    for (final s in sessions) {
      for (final l in s.logs) {
        rows.add('${s.day},${q(s.title)},${q(l.exerciseName)},${l.setIndex + 1},${l.reps},${l.kg ?? ''}');
      }
    }
    return rows.join('\n');
  }

  Future<int> importJson(String raw) async {
    final d = AppData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    await change((cur) {
      cur.program = d.program;
      cur.sessions = d.sessions;
    });
    return d.sessions.length;
  }
}
