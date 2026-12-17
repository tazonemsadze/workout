import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:workout/logic.dart';
import 'package:workout/model.dart';

void main() {
  // Thursday 17 Dec 2026, Saturday 19 Dec 2026.
  final thu = DateTime(2026, 12, 17, 18);
  final sat = DateTime(2026, 12, 19, 10);

  test('Thursday starts before the session, with 26 sets', () {
    final s = AppData.fresh().state(thu);
    expect(s.phase, PhaseKind.before);
    expect(s.plan!.title, contains('Pump'));
    expect(s.totalSets, 26);
    expect(s.pending!.exercise.name, 'Incline Machine Press');
    expect(s.pending!.kg, isNull, reason: 'weights ship blank');
  });

  test('Done logs sets in order and finishes the day', () {
    final d = AppData.fresh();
    for (var i = 0; i < 3; i++) {
      d.logCurrent(thu);
    }
    var s = d.state(thu);
    expect(s.phase, PhaseKind.live);
    expect(s.doneSets, 3);
    expect(s.pending!.exercise.name, 'Incline DB Press 15°');
    for (var i = 0; i < 30; i++) {
      d.logCurrent(thu);
    }
    s = d.state(thu);
    expect(s.phase, PhaseKind.finished);
    expect(s.doneSets, 26);
  });

  test('− / + change the pending reps, clamped 0–60', () {
    final d = AppData.fresh();
    d.adjustReps(-2, thu);
    expect(d.state(thu).pending!.reps, 10);
    d.adjustReps(100, thu);
    expect(d.state(thu).pending!.reps, 60);
    d.logCurrent(thu);
    expect(d.sessions.single.logs.single.reps, 60);
    expect(d.state(thu).pending!.reps, 60, reason: 'next set carries today\'s reps');
  });

  test('Next week pre-fills last session\'s reps and kg', () {
    final d = AppData.fresh();
    d.setCurrentKg(30, thu);
    d.adjustReps(-3, thu); // 9 reps
    d.logCurrent(thu);
    final next = thu.add(const Duration(days: 7));
    final p = d.state(next).pending!;
    expect(p.reps, 9);
    expect(p.kg, 30);
  });

  test('Undo removes the last set', () {
    final d = AppData.fresh();
    d.logCurrent(thu);
    d.logCurrent(thu);
    d.undoLast(thu);
    expect(d.state(thu).doneSets, 1);
    d.undoLast(thu);
    expect(d.state(thu).phase, PhaseKind.before);
  });

  test('Weekend is a rest day pointing at Monday', () {
    final s = AppData.fresh().state(sat);
    expect(s.phase, PhaseKind.rest);
    expect(s.nextPlan!.longName, 'Monday');
  });

  test('JSON round-trips in the format the Swift widget reads', () {
    final d = AppData.fresh();
    d.setCurrentKg(5.75, thu);
    d.logCurrent(thu);
    final json = jsonEncode(d.toJson());
    final back = AppData.fromJson(jsonDecode(json) as Map<String, dynamic>);
    final log = back.sessions.single.logs.single;
    expect(log.kg, 5.75);
    expect(json, contains('"date":"2026-12-17T'));
    expect(RegExp(r'"date":"\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ"').hasMatch(json), isTrue,
        reason: 'no fractional seconds for Swift .iso8601');
    expect(RegExp(r'"id":"[0-9A-F]{8}-[0-9A-F]{4}-4[0-9A-F]{3}-').hasMatch(json), isTrue);
    expect(json, isNot(contains('null')));
  });

  test('Reads a file written by the Swift app', () {
    const swift = '''
{"program":[{"exercises":[{"id":"a","load":"perSide","name":"A","repLow":8,"repHigh":12,"restSeconds":90,"section":"S","sets":2}],"title":"T","weekday":5}],
 "sessions":[{"day":"2026-12-17","id":"8F0C2B4E-1A2B-4C3D-8E9F-001122334455","logs":[{"date":"2026-12-17T14:00:00Z","exerciseID":"a","exerciseName":"A","id":"9F0C2B4E-1A2B-4C3D-8E9F-001122334455","reps":10,"setIndex":0}],"startedAt":"2026-12-17T13:58:00Z","title":"T","weekday":5,"draftReps":11}],"version":1}''';
    final d = AppData.fromJson(jsonDecode(swift) as Map<String, dynamic>);
    final s = d.state(thu);
    expect(s.doneSets, 1);
    expect(s.pending!.reps, 11);
    expect(s.pending!.exercise.load, LoadKind.perSide);
  });
}
