// Data model shared with the iOS widget.
//
// The JSON written here must match the Swift Codable types in
// ios/WorkoutWidget/Model.swift, because the app and the widget read and
// write the same file.

import 'dart:math';

enum LoadKind {
  weight,
  perSide,
  added,
  bodyweight;

  String get label => switch (this) {
        LoadKind.weight => 'kg',
        LoadKind.perSide => 'kg / side',
        LoadKind.added => '+kg',
        LoadKind.bodyweight => 'BW',
      };

  static LoadKind parse(String? s) =>
      LoadKind.values.firstWhere((e) => e.name == s, orElse: () => LoadKind.weight);
}

class Exercise {
  Exercise({
    required this.id,
    required this.name,
    required this.section,
    required this.sets,
    required this.repLow,
    required this.repHigh,
    required this.restSeconds,
    required this.load,
    this.startKg,
  });

  String id;
  String name;
  String section;
  int sets;
  int repLow;

  /// null means "to failure".
  int? repHigh;
  int restSeconds;
  LoadKind load;

  /// Starting weight. Blank until entered in the app.
  double? startKg;

  String get repText {
    final high = repHigh;
    if (high == null) return 'failure';
    return repLow == high ? '$repLow' : '$repLow–$high';
  }

  Exercise copy() => Exercise.fromJson(toJson());

  factory Exercise.fromJson(Map<String, dynamic> j) => Exercise(
        id: j['id'] as String,
        name: j['name'] as String,
        section: j['section'] as String,
        sets: j['sets'] as int,
        repLow: j['repLow'] as int,
        repHigh: j['repHigh'] as int?,
        restSeconds: j['restSeconds'] as int,
        load: LoadKind.parse(j['load'] as String?),
        startKg: (j['startKg'] as num?)?.toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'section': section,
        'sets': sets,
        'repLow': repLow,
        if (repHigh != null) 'repHigh': repHigh,
        'restSeconds': restSeconds,
        'load': load.name,
        if (startKg != null) 'startKg': startKg,
      };
}

const _weekdayLong = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
const _weekdayShort = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

class DayPlan {
  DayPlan({required this.weekday, required this.title, required this.exercises});

  /// Same numbering as iOS: 1 = Sunday … 7 = Saturday.
  int weekday;
  String title;
  List<Exercise> exercises;

  int get totalSets => exercises.fold(0, (a, e) => a + e.sets);
  String get shortName => _weekdayShort[weekday - 1];
  String get longName => _weekdayLong[weekday - 1];

  factory DayPlan.fromJson(Map<String, dynamic> j) => DayPlan(
        weekday: j['weekday'] as int,
        title: j['title'] as String,
        exercises: (j['exercises'] as List).map((e) => Exercise.fromJson(e as Map<String, dynamic>)).toList(),
      );

  Map<String, dynamic> toJson() => {
        'weekday': weekday,
        'title': title,
        'exercises': exercises.map((e) => e.toJson()).toList(),
      };
}

class SetLog {
  SetLog({
    String? id,
    required this.exerciseID,
    required this.exerciseName,
    required this.setIndex,
    required this.reps,
    this.kg,
    required this.date,
  }) : id = id ?? newId();

  final String id;
  String exerciseID;
  String exerciseName;
  int setIndex;
  int reps;
  double? kg;
  DateTime date;

  factory SetLog.fromJson(Map<String, dynamic> j) => SetLog(
        id: j['id'] as String,
        exerciseID: j['exerciseID'] as String,
        exerciseName: j['exerciseName'] as String,
        setIndex: j['setIndex'] as int,
        reps: j['reps'] as int,
        kg: (j['kg'] as num?)?.toDouble(),
        date: DateTime.parse(j['date'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'exerciseID': exerciseID,
        'exerciseName': exerciseName,
        'setIndex': setIndex,
        'reps': reps,
        if (kg != null) 'kg': kg,
        'date': isoDate(date),
      };
}

class Session {
  Session({
    String? id,
    required this.day,
    required this.weekday,
    required this.title,
    required this.startedAt,
    List<SetLog>? logs,
    this.draftReps,
    this.draftKg,
  })  : id = id ?? newId(),
        logs = logs ?? [];

  final String id;

  /// yyyy-MM-dd in local time.
  String day;
  int weekday;
  String title;
  DateTime startedAt;
  List<SetLog> logs;
  int? draftReps;
  double? draftKg;

  int done(String exerciseID) => logs.where((l) => l.exerciseID == exerciseID).length;
  double get volume => logs.fold(0.0, (a, l) => a + l.reps * (l.kg ?? 0));

  factory Session.fromJson(Map<String, dynamic> j) => Session(
        id: j['id'] as String,
        day: j['day'] as String,
        weekday: j['weekday'] as int,
        title: j['title'] as String,
        startedAt: DateTime.parse(j['startedAt'] as String),
        logs: (j['logs'] as List? ?? []).map((e) => SetLog.fromJson(e as Map<String, dynamic>)).toList(),
        draftReps: j['draftReps'] as int?,
        draftKg: (j['draftKg'] as num?)?.toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'day': day,
        'weekday': weekday,
        'title': title,
        'startedAt': isoDate(startedAt),
        'logs': logs.map((l) => l.toJson()).toList(),
        if (draftReps != null) 'draftReps': draftReps,
        if (draftKg != null) 'draftKg': draftKg,
      };
}

// MARK: helpers

final _rand = Random.secure();

/// A UUID v4 string, uppercase like Swift's UUID.
String newId() {
  final b = List<int>.generate(16, (_) => _rand.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join().toUpperCase();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}

/// ISO 8601 without fractional seconds, which Swift's .iso8601 decoder needs.
String isoDate(DateTime d) {
  final u = d.toUtc();
  String p(int n) => n.toString().padLeft(2, '0');
  return '${u.year.toString().padLeft(4, '0')}-${p(u.month)}-${p(u.day)}T${p(u.hour)}:${p(u.minute)}:${p(u.second)}Z';
}

String dayKey(DateTime d) {
  String p(int n) => n.toString().padLeft(2, '0');
  return '${d.year.toString().padLeft(4, '0')}-${p(d.month)}-${p(d.day)}';
}

DateTime? dayFromKey(String k) => DateTime.tryParse(k);

/// iOS weekday numbering: 1 = Sunday … 7 = Saturday.
int iosWeekday(DateTime d) => d.weekday % 7 + 1;

String fmtKg(double? v) {
  if (v == null) return '—';
  if (v == v.roundToDouble()) return v.toInt().toString();
  var s = v.toStringAsFixed(2);
  if (s.endsWith('0')) s = s.substring(0, s.length - 1);
  return s;
}

double? parseKg(String s) => double.tryParse(s.trim().replaceAll(',', '.'));
