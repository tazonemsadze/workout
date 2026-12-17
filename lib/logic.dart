// Today's state and the changes the app and the widget make.
// A port of the logic in ios/WorkoutWidget/Model.swift; keep the two in step.

import 'model.dart';
import 'program.dart';

class Pending {
  Pending(this.exercise, this.exerciseIndex, this.setIndex, this.reps, this.kg);
  final Exercise exercise;
  final int exerciseIndex;
  final int setIndex;
  final int reps;
  final double? kg;
}

enum PhaseKind { rest, before, live, finished }

class TodayState {
  TodayState({
    required this.date,
    required this.phase,
    this.plan,
    this.session,
    this.pending,
    this.nextPlan,
    required this.streak,
  });

  final DateTime date;
  final PhaseKind phase;
  final DayPlan? plan;
  final Session? session;
  final Pending? pending;
  final DayPlan? nextPlan;

  /// 14 days ending today, oldest first.
  final List<bool> streak;

  int get doneSets => session?.logs.length ?? 0;
  int get totalSets => plan?.totalSets ?? 0;
  double get progress => totalSets == 0 ? 0 : (doneSets / totalSets).clamp(0, 1).toDouble();
  int done(Exercise e) => session?.done(e.id) ?? 0;
}

class AppData {
  AppData({this.version = 1, required this.program, List<Session>? sessions}) : sessions = sessions ?? [];

  int version;
  List<DayPlan> program;
  List<Session> sessions;

  factory AppData.fresh() => AppData(program: defaultProgram());

  factory AppData.fromJson(Map<String, dynamic> j) => AppData(
        version: j['version'] as int? ?? 1,
        program: (j['program'] as List).map((e) => DayPlan.fromJson(e as Map<String, dynamic>)).toList(),
        sessions: (j['sessions'] as List? ?? []).map((e) => Session.fromJson(e as Map<String, dynamic>)).toList(),
      );

  Map<String, dynamic> toJson() => {
        'version': version,
        'program': program.map((d) => d.toJson()).toList(),
        'sessions': sessions.map((s) => s.toJson()).toList(),
      };

  DayPlan? planFor(int weekday) {
    for (final p in program) {
      if (p.weekday == weekday && p.exercises.isNotEmpty) return p;
    }
    return null;
  }

  int? sessionIndex(DateTime date) {
    final k = dayKey(date);
    final i = sessions.indexWhere((s) => s.day == k);
    return i < 0 ? null : i;
  }

  DayPlan? nextPlan(DateTime date) {
    for (var offset = 1; offset <= 7; offset++) {
      final p = planFor(iosWeekday(DateTime(date.year, date.month, date.day + offset)));
      if (p != null) return p;
    }
    return null;
  }

  SetLog? previous(String exerciseID, int setIndex, String before) {
    final sorted = [...sessions]..sort((a, b) => b.day.compareTo(a.day));
    for (final s in sorted) {
      if (s.day.compareTo(before) >= 0) continue;
      final logs = s.logs.where((l) => l.exerciseID == exerciseID).toList();
      if (logs.isEmpty) continue;
      return logs.firstWhere((l) => l.setIndex == setIndex, orElse: () => logs.last);
    }
    return null;
  }

  (int, double?) prefill(Exercise ex, int setIndex, String day, Session? session) {
    SetLog? todayLast;
    for (final l in session?.logs ?? <SetLog>[]) {
      if (l.exerciseID == ex.id) todayLast = l;
    }
    final prev = previous(ex.id, setIndex, day);
    if (prev != null) return (prev.reps, todayLast?.kg ?? prev.kg);
    final reps = todayLast?.reps ?? (ex.repHigh ?? (ex.repLow > 10 ? ex.repLow : 10));
    return (reps, todayLast?.kg ?? ex.startKg);
  }

  Pending? _pending(DayPlan plan, Session? session, String day) {
    for (var i = 0; i < plan.exercises.length; i++) {
      final ex = plan.exercises[i];
      final done = session?.done(ex.id) ?? 0;
      if (done < ex.sets) {
        final (reps, kg) = prefill(ex, done, day, session);
        return Pending(ex, i, done, session?.draftReps ?? reps, session?.draftKg ?? kg);
      }
    }
    return null;
  }

  TodayState state([DateTime? at]) {
    final date = at ?? DateTime.now();
    final day = dayKey(date);
    final streak = [
      for (var back = 13; back >= 0; back--)
        sessions.any((s) => s.day == dayKey(DateTime(date.year, date.month, date.day - back)) && s.logs.isNotEmpty),
    ];
    final si = sessionIndex(date);
    final session = si == null ? null : sessions[si];
    DayPlan? plan = planFor(iosWeekday(date));
    if (plan == null && session != null) {
      for (final p in program) {
        if (p.weekday == session.weekday) plan = p;
      }
    }
    if (plan == null) {
      return TodayState(date: date, phase: PhaseKind.rest, nextPlan: nextPlan(date), streak: streak);
    }
    if (session == null) {
      return TodayState(date: date, phase: PhaseKind.before, plan: plan, pending: _pending(plan, null, day), streak: streak);
    }
    final pending = _pending(plan, session, day);
    return TodayState(
      date: date,
      phase: pending == null ? PhaseKind.finished : PhaseKind.live,
      plan: plan,
      session: session,
      pending: pending,
      streak: streak,
    );
  }

  // MARK: changes

  int? startSession([DateTime? at]) {
    final date = at ?? DateTime.now();
    final i = sessionIndex(date);
    if (i != null) return i;
    final wd = iosWeekday(date);
    final plan = planFor(wd);
    if (plan == null) return null;
    sessions.add(Session(day: dayKey(date), weekday: wd, title: plan.title, startedAt: date));
    return sessions.length - 1;
  }

  void logCurrent([DateTime? at]) {
    final date = at ?? DateTime.now();
    final p = state(date).pending;
    if (p == null) return;
    final i = startSession(date);
    if (i == null) return;
    sessions[i].logs.add(SetLog(
      exerciseID: p.exercise.id,
      exerciseName: p.exercise.name,
      setIndex: p.setIndex,
      reps: p.reps,
      kg: p.kg,
      date: date,
    ));
    sessions[i].draftReps = null;
    sessions[i].draftKg = null;
  }

  void adjustReps(int delta, [DateTime? at]) {
    final date = at ?? DateTime.now();
    final p = state(date).pending;
    if (p == null) return;
    final i = startSession(date);
    if (i == null) return;
    sessions[i].draftReps = (p.reps + delta).clamp(0, 60);
  }

  void undoLast([DateTime? at]) {
    final i = sessionIndex(at ?? DateTime.now());
    if (i == null || sessions[i].logs.isEmpty) return;
    sessions[i].logs.removeLast();
    sessions[i].draftReps = null;
    sessions[i].draftKg = null;
    if (sessions[i].logs.isEmpty) sessions.removeAt(i);
  }

  void updateLog(String id, int reps, double? kg) {
    for (final s in sessions) {
      for (final l in s.logs) {
        if (l.id == id) {
          l.reps = reps;
          l.kg = kg;
          return;
        }
      }
    }
  }

  void setCurrentKg(double? kg, [DateTime? at]) {
    final date = at ?? DateTime.now();
    final p = state(date).pending;
    if (p == null) return;
    for (final d in program) {
      for (final e in d.exercises) {
        if (e.id == p.exercise.id) e.startKg = kg;
      }
    }
    final i = startSession(date);
    if (i != null) {
      sessions[i].draftKg = kg;
      for (final l in sessions[i].logs) {
        if (l.exerciseID == p.exercise.id && l.kg == null) l.kg = kg;
      }
    }
  }
}
