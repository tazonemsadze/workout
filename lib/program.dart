// Nemo's weekly split. Weights ship blank; they're entered in the app.
// Same as ios/WorkoutWidget/DefaultProgram.swift.

import 'model.dart';

Exercise _ex(String id, String name, String section, int sets, int low, int? high, int rest,
        [LoadKind load = LoadKind.weight]) =>
    Exercise(id: id, name: name, section: section, sets: sets, repLow: low, repHigh: high, restSeconds: rest, load: load);

List<DayPlan> defaultProgram() => [
      DayPlan(weekday: 2, title: 'Upper Chest / Lats / Triceps', exercises: [
        _ex('incline-db-press', 'Incline DB Press', 'Chest', 5, 6, 10, 180, LoadKind.perSide),
        _ex('incline-chest-press-machine', 'Incline Chest Press Machine', 'Chest', 3, 8, 12, 150, LoadKind.perSide),
        _ex('chest-dips', 'Chest Dips', 'Chest', 3, 8, 12, 120, LoadKind.added),
        _ex('low-high-cable-fly', 'Low → High Cable Fly', 'Chest', 3, 12, 15, 75, LoadKind.perSide),
        _ex('pec-deck', 'Pec Deck', 'Chest', 3, 12, 15, 60),
        _ex('neutral-lat-pulldown', 'Neutral-Grip Lat Pulldown', 'Lats', 3, 8, 12, 150),
        _ex('single-arm-lat-pull-in', 'Single-Arm Lat Pull-In', 'Lats', 3, 10, 12, 90),
        _ex('cable-lateral-raise', 'Cable Lateral Raise', 'Accessories', 3, 12, 15, 60),
        _ex('overhead-rope-triceps', 'Overhead Rope Triceps Extension', 'Accessories', 3, 10, 12, 75),
      ]),
      DayPlan(weekday: 3, title: 'Back Thickness / Biceps', exercises: [
        _ex('chest-supported-db-row', 'Chest-Supported DB Row', 'Back', 4, 6, 10, 150, LoadKind.perSide),
        _ex('plate-loaded-row', 'Plate-Loaded Row', 'Back', 3, 8, 10, 150),
        _ex('straight-arm-pulldown', 'Straight-Arm Pulldown', 'Back', 2, 12, 15, 70),
        _ex('cable-rear-delt-fly', 'Cable Rear Delt Fly', 'Back', 3, 15, 20, 60),
        _ex('incline-db-curl', 'Incline DB Curl', 'Biceps', 3, 8, 12, 75, LoadKind.perSide),
        _ex('hammer-curl', 'Hammer Curl', 'Biceps', 2, 10, 12, 75, LoadKind.perSide),
      ]),
      DayPlan(weekday: 4, title: 'Legs', exercises: [
        _ex('squat', 'Squat / Hack Squat', 'Legs', 3, 6, 10, 210),
        _ex('romanian-deadlift', 'Romanian Deadlift', 'Legs', 3, 8, 10, 150),
        _ex('leg-press', 'Leg Press', 'Legs', 2, 10, 12, 120),
        _ex('leg-curl', 'Leg Curl', 'Legs', 3, 10, 15, 75),
        _ex('standing-calf-raise', 'Standing Calf Raise', 'Legs', 4, 10, 15, 60),
      ]),
      DayPlan(weekday: 5, title: 'Chest / Back · Pump & Stretch', exercises: [
        _ex('incline-machine-press', 'Incline Machine Press', 'Chest', 3, 8, 12, 120),
        _ex('incline-db-press-15', 'Incline DB Press 15°', 'Chest', 3, 8, 12, 120, LoadKind.perSide),
        _ex('low-high-cable-fly', 'Low → High Cable Fly', 'Chest', 3, 12, 15, 70, LoadKind.perSide),
        _ex('pec-deck', 'Pec Deck', 'Chest', 3, 12, 15, 60),
        _ex('stretch-push-ups', 'Stretch Push-Ups', 'Chest', 3, 10, null, 60, LoadKind.bodyweight),
        _ex('pull-ups', 'Pull-Ups (Lat Bias)', 'Back', 3, 6, 10, 150, LoadKind.added),
        _ex('single-arm-lat-pull-in', 'Single-Arm Lat Pull-In', 'Back', 3, 10, 12, 90),
        _ex('straight-arm-pulldown', 'Straight-Arm Pulldown', 'Back', 2, 12, 15, 70),
        _ex('cable-rear-delt-fly', 'Cable Rear Delt Fly', 'Back', 3, 15, 20, 60),
      ]),
      DayPlan(weekday: 6, title: 'Delts / Arms', exercises: [
        _ex('cable-lateral-raise', 'Cable Lateral Raise', 'Delts', 4, 12, 15, 60),
        _ex('db-lateral-raise', 'DB Lateral Raise', 'Delts', 2, 15, 20, 60, LoadKind.perSide),
        _ex('overhead-triceps-extension', 'Overhead Triceps Extension', 'Triceps', 3, 8, 12, 75),
        _ex('rope-pushdown', 'Rope Pushdown', 'Triceps', 2, 12, 15, 60),
        _ex('preacher-curl', 'Preacher Curl', 'Biceps', 3, 8, 12, 75),
        _ex('bayesian-cable-curl', 'Bayesian Cable Curl', 'Biceps', 2, 12, 15, 60),
        _ex('hammer-curl', 'Hammer Curl', 'Biceps', 3, 8, 12, 75, LoadKind.perSide),
      ]),
    ];
