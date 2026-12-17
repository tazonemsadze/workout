import Foundation

/// How the weight of an exercise is counted.
enum LoadKind: String, Codable, CaseIterable, Hashable {
    case weight      // total load, e.g. 35 kg on the stack
    case perSide     // per side or per hand, e.g. 5.75 kg / side
    case added       // added to bodyweight, e.g. dips +20 kg
    case bodyweight  // no weight

    var label: String {
        switch self {
        case .weight: return "kg"
        case .perSide: return "kg / side"
        case .added: return "+kg"
        case .bodyweight: return "BW"
        }
    }
}

struct Exercise: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var section: String
    var sets: Int
    var repLow: Int
    /// nil means "to failure".
    var repHigh: Int?
    var restSeconds: Int
    var load: LoadKind
    /// Starting weight. Left blank until Nemo enters it in the app.
    var startKg: Double?

    var repText: String {
        guard let high = repHigh else { return "failure" }
        return repLow == high ? "\(repLow)" : "\(repLow)–\(high)"
    }
}

struct DayPlan: Codable, Identifiable, Hashable {
    /// Calendar weekday: 1 = Sunday … 7 = Saturday.
    var weekday: Int
    var title: String
    var exercises: [Exercise]

    var id: Int { weekday }
    var totalSets: Int { exercises.reduce(0) { $0 + $1.sets } }
    var shortName: String { Calendar.current.shortWeekdaySymbols[weekday - 1] }
    var longName: String { Calendar.current.weekdaySymbols[weekday - 1] }
}

struct SetLog: Codable, Identifiable, Hashable {
    var id = UUID()
    var exerciseID: String
    var exerciseName: String
    var setIndex: Int
    var reps: Int
    var kg: Double?
    var date: Date
}

struct Session: Codable, Identifiable, Hashable {
    var id = UUID()
    /// yyyy-MM-dd in the phone's time zone.
    var day: String
    var weekday: Int
    var title: String
    var startedAt: Date
    var logs: [SetLog] = []
    /// Reps chosen with − / + for the current set, before Done.
    var draftReps: Int?
    /// Weight changed in the app for the current set, before Done.
    var draftKg: Double?

    func done(_ exerciseID: String) -> Int { logs.filter { $0.exerciseID == exerciseID }.count }
    var volume: Double { logs.reduce(0) { $0 + Double($1.reps) * ($1.kg ?? 0) } }
}

struct AppData: Codable {
    var version = 1
    var program: [DayPlan]
    var sessions: [Session] = []

    static var fresh: AppData { AppData(program: DefaultProgram.days) }
}

// MARK: - Dates

enum Day {
    static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
    static func key(_ date: Date) -> String { formatter.string(from: date) }
    static func date(_ key: String) -> Date? { formatter.date(from: key) }
    static func weekday(_ date: Date) -> Int { Calendar.current.component(.weekday, from: date) }
    static func nextMidnight(after date: Date) -> Date {
        Calendar.current.nextDate(after: date, matching: DateComponents(hour: 0, minute: 0), matchingPolicy: .nextTime) ?? date.addingTimeInterval(3600)
    }
}

// MARK: - Today's state, used by the widget and the Today screen

struct Pending: Hashable {
    var exercise: Exercise
    var exerciseIndex: Int
    var setIndex: Int
    var reps: Int
    var kg: Double?
}

enum WorkoutPhase: Hashable {
    case rest(next: DayPlan?)
    case before
    case live
    case finished
}

struct TodayState: Hashable {
    var date: Date
    var phase: WorkoutPhase
    var plan: DayPlan?
    var session: Session?
    var pending: Pending?
    /// 14 days ending today, oldest first. true = trained that day.
    var streak: [Bool]

    var doneSets: Int { session?.logs.count ?? 0 }
    var totalSets: Int { plan?.totalSets ?? 0 }
    var progress: Double { totalSets == 0 ? 0 : min(1, Double(doneSets) / Double(totalSets)) }

    func done(_ exercise: Exercise) -> Int { session?.done(exercise.id) ?? 0 }

    /// The exercises after the current one, for lists.
    var upcoming: [Exercise] {
        guard let plan else { return [] }
        let start = (pending?.exerciseIndex ?? -1) + 1
        return Array(plan.exercises.dropFirst(start))
    }
}

// MARK: - Logic

extension AppData {
    func plan(for weekday: Int) -> DayPlan? { program.first { $0.weekday == weekday && !$0.exercises.isEmpty } }

    func sessionIndex(on date: Date) -> Int? {
        let key = Day.key(date)
        return sessions.firstIndex { $0.day == key }
    }

    func nextPlan(after date: Date) -> DayPlan? {
        for offset in 1...7 {
            if let d = Calendar.current.date(byAdding: .day, value: offset, to: date), let p = plan(for: Day.weekday(d)) { return p }
        }
        return nil
    }

    /// Last logged reps and kg for this exercise and set, from an earlier day.
    func previous(_ exerciseID: String, setIndex: Int, before day: String) -> SetLog? {
        for s in sessions.sorted(by: { $0.day > $1.day }) where s.day < day {
            let logs = s.logs.filter { $0.exerciseID == exerciseID }
            if logs.isEmpty { continue }
            return logs.first { $0.setIndex == setIndex } ?? logs.last
        }
        return nil
    }

    func lastKg(_ exercise: Exercise, before day: String) -> Double? {
        previous(exercise.id, setIndex: 0, before: day)?.kg ?? exercise.startKg
    }

    func prefill(_ exercise: Exercise, setIndex: Int, day: String, session: Session?) -> (reps: Int, kg: Double?) {
        // Within today, carry the weight from the set just done.
        let todayLast = session?.logs.last { $0.exerciseID == exercise.id }
        if let prev = previous(exercise.id, setIndex: setIndex, before: day) {
            return (prev.reps, todayLast?.kg ?? prev.kg)
        }
        let reps = todayLast?.reps ?? (exercise.repHigh ?? max(exercise.repLow, 10))
        return (reps, todayLast?.kg ?? exercise.startKg)
    }

    func state(at date: Date = .now) -> TodayState {
        let day = Day.key(date)
        let streak: [Bool] = (0..<14).reversed().map { back in
            guard let d = Calendar.current.date(byAdding: .day, value: -back, to: date) else { return false }
            let k = Day.key(d)
            return sessions.contains { $0.day == k && !$0.logs.isEmpty }
        }
        let session = sessionIndex(on: date).map { sessions[$0] }
        guard let dayPlan = plan(for: Day.weekday(date)) ?? session.flatMap({ s in program.first { $0.weekday == s.weekday } }) else {
            return TodayState(date: date, phase: .rest(next: nextPlan(after: date)), plan: nil, session: nil, pending: nil, streak: streak)
        }
        guard let session else {
            return TodayState(date: date, phase: .before, plan: dayPlan, session: nil, pending: pendingFor(dayPlan, session: nil, day: day), streak: streak)
        }
        let pending = pendingFor(dayPlan, session: session, day: day)
        return TodayState(date: date, phase: pending == nil ? .finished : .live, plan: dayPlan, session: session, pending: pending, streak: streak)
    }

    private func pendingFor(_ plan: DayPlan, session: Session?, day: String) -> Pending? {
        for (i, ex) in plan.exercises.enumerated() {
            let done = session?.done(ex.id) ?? 0
            if done < ex.sets {
                let fill = prefill(ex, setIndex: done, day: day, session: session)
                let reps = session?.draftReps ?? fill.reps
                let kg = session?.draftKg ?? fill.kg
                return Pending(exercise: ex, exerciseIndex: i, setIndex: done, reps: reps, kg: kg)
            }
        }
        return nil
    }

    // MARK: Mutations

    @discardableResult
    mutating func startSession(at date: Date = .now) -> Int? {
        if let i = sessionIndex(on: date) { return i }
        let wd = Day.weekday(date)
        guard let dayPlan = plan(for: wd) else { return nil }
        sessions.append(Session(day: Day.key(date), weekday: wd, title: dayPlan.title, startedAt: date))
        return sessions.count - 1
    }

    mutating func logCurrent(at date: Date = .now) {
        let st = state(at: date)
        guard let p = st.pending, let i = startSession(at: date) else { return }
        sessions[i].logs.append(SetLog(exerciseID: p.exercise.id, exerciseName: p.exercise.name, setIndex: p.setIndex, reps: p.reps, kg: p.kg, date: date))
        sessions[i].draftReps = nil
        sessions[i].draftKg = nil
    }

    mutating func adjustReps(_ delta: Int, at date: Date = .now) {
        let st = state(at: date)
        guard let p = st.pending, let i = startSession(at: date) else { return }
        sessions[i].draftReps = min(60, max(0, p.reps + delta))
    }

    mutating func undoLast(at date: Date = .now) {
        guard let i = sessionIndex(on: date), !sessions[i].logs.isEmpty else { return }
        sessions[i].logs.removeLast()
        sessions[i].draftReps = nil
        sessions[i].draftKg = nil
        if sessions[i].logs.isEmpty { sessions.remove(at: i) }
    }

    mutating func updateLog(_ id: UUID, reps: Int, kg: Double?) {
        for s in sessions.indices {
            if let l = sessions[s].logs.firstIndex(where: { $0.id == id }) {
                sessions[s].logs[l].reps = reps
                sessions[s].logs[l].kg = kg
                return
            }
        }
    }

    /// Sets the weight for the current set and remembers it for the exercise.
    mutating func setCurrentKg(_ kg: Double?, at date: Date = .now) {
        let st = state(at: date)
        guard let p = st.pending else { return }
        for d in program.indices {
            if let e = program[d].exercises.firstIndex(where: { $0.id == p.exercise.id }) {
                program[d].exercises[e].startKg = kg
            }
        }
        // Use it for the current set, and for sets already done today with no weight.
        if let i = startSession(at: date) {
            sessions[i].draftKg = kg
            for l in sessions[i].logs.indices where sessions[i].logs[l].exerciseID == p.exercise.id && sessions[i].logs[l].kg == nil {
                sessions[i].logs[l].kg = kg
            }
        }
    }
}

// MARK: - Formatting

enum Fmt {
    static func kg(_ v: Double?) -> String {
        guard let v else { return "—" }
        return v.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(v)) : String(format: "%.2f", v).replacingOccurrences(of: #"0$"#, with: "", options: .regularExpression)
    }
}
