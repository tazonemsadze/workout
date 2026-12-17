import Foundation

/// Nemo's weekly split. Weights ship blank; they're entered in the app.
enum DefaultProgram {
    private static func ex(_ id: String, _ name: String, _ section: String, _ sets: Int, _ low: Int, _ high: Int?, rest: Int, _ load: LoadKind = .weight) -> Exercise {
        Exercise(id: id, name: name, section: section, sets: sets, repLow: low, repHigh: high, restSeconds: rest, load: load, startKg: nil)
    }

    static let days: [DayPlan] = [
        DayPlan(weekday: 2, title: "Upper Chest / Lats / Triceps", exercises: [
            ex("incline-db-press", "Incline DB Press", "Chest", 5, 6, 10, rest: 180, .perSide),
            ex("incline-chest-press-machine", "Incline Chest Press Machine", "Chest", 3, 8, 12, rest: 150, .perSide),
            ex("chest-dips", "Chest Dips", "Chest", 3, 8, 12, rest: 120, .added),
            ex("low-high-cable-fly", "Low → High Cable Fly", "Chest", 3, 12, 15, rest: 75, .perSide),
            ex("pec-deck", "Pec Deck", "Chest", 3, 12, 15, rest: 60),
            ex("neutral-lat-pulldown", "Neutral-Grip Lat Pulldown", "Lats", 3, 8, 12, rest: 150),
            ex("single-arm-lat-pull-in", "Single-Arm Lat Pull-In", "Lats", 3, 10, 12, rest: 90),
            ex("cable-lateral-raise", "Cable Lateral Raise", "Accessories", 3, 12, 15, rest: 60),
            ex("overhead-rope-triceps", "Overhead Rope Triceps Extension", "Accessories", 3, 10, 12, rest: 75),
        ]),
        DayPlan(weekday: 3, title: "Back Thickness / Biceps", exercises: [
            ex("chest-supported-db-row", "Chest-Supported DB Row", "Back", 4, 6, 10, rest: 150, .perSide),
            ex("plate-loaded-row", "Plate-Loaded Row", "Back", 3, 8, 10, rest: 150),
            ex("straight-arm-pulldown", "Straight-Arm Pulldown", "Back", 2, 12, 15, rest: 70),
            ex("cable-rear-delt-fly", "Cable Rear Delt Fly", "Back", 3, 15, 20, rest: 60),
            ex("incline-db-curl", "Incline DB Curl", "Biceps", 3, 8, 12, rest: 75, .perSide),
            ex("hammer-curl", "Hammer Curl", "Biceps", 2, 10, 12, rest: 75, .perSide),
        ]),
        DayPlan(weekday: 4, title: "Legs", exercises: [
            ex("squat", "Squat / Hack Squat", "Legs", 3, 6, 10, rest: 210),
            ex("romanian-deadlift", "Romanian Deadlift", "Legs", 3, 8, 10, rest: 150),
            ex("leg-press", "Leg Press", "Legs", 2, 10, 12, rest: 120),
            ex("leg-curl", "Leg Curl", "Legs", 3, 10, 15, rest: 75),
            ex("standing-calf-raise", "Standing Calf Raise", "Legs", 4, 10, 15, rest: 60),
        ]),
        DayPlan(weekday: 5, title: "Chest / Back · Pump & Stretch", exercises: [
            ex("incline-machine-press", "Incline Machine Press", "Chest", 3, 8, 12, rest: 120),
            ex("incline-db-press-15", "Incline DB Press 15°", "Chest", 3, 8, 12, rest: 120, .perSide),
            ex("low-high-cable-fly", "Low → High Cable Fly", "Chest", 3, 12, 15, rest: 70, .perSide),
            ex("pec-deck", "Pec Deck", "Chest", 3, 12, 15, rest: 60),
            ex("stretch-push-ups", "Stretch Push-Ups", "Chest", 3, 10, nil, rest: 60, .bodyweight),
            ex("pull-ups", "Pull-Ups (Lat Bias)", "Back", 3, 6, 10, rest: 150, .added),
            ex("single-arm-lat-pull-in", "Single-Arm Lat Pull-In", "Back", 3, 10, 12, rest: 90),
            ex("straight-arm-pulldown", "Straight-Arm Pulldown", "Back", 2, 12, 15, rest: 70),
            ex("cable-rear-delt-fly", "Cable Rear Delt Fly", "Back", 3, 15, 20, rest: 60),
        ]),
        DayPlan(weekday: 6, title: "Delts / Arms", exercises: [
            ex("cable-lateral-raise", "Cable Lateral Raise", "Delts", 4, 12, 15, rest: 60),
            ex("db-lateral-raise", "DB Lateral Raise", "Delts", 2, 15, 20, rest: 60, .perSide),
            ex("overhead-triceps-extension", "Overhead Triceps Extension", "Triceps", 3, 8, 12, rest: 75),
            ex("rope-pushdown", "Rope Pushdown", "Triceps", 2, 12, 15, rest: 60),
            ex("preacher-curl", "Preacher Curl", "Biceps", 3, 8, 12, rest: 75),
            ex("bayesian-cable-curl", "Bayesian Cable Curl", "Biceps", 2, 12, 15, rest: 60),
            ex("hammer-curl", "Hammer Curl", "Biceps", 3, 8, 12, rest: 75, .perSide),
        ]),
    ]
}
