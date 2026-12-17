import SwiftUI
import WidgetKit
import AppIntents

struct WorkoutWidgetView: View {
    var entry: WorkoutEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    @Environment(\.widgetRenderingMode) private var mode

    var body: some View {
        let theme = Theme.of(scheme)
        let accented = mode != .fullColor
        Group {
            switch family {
            case .systemSmall: SmallView(s: entry.state, style: entry.style, t: theme)
            case .systemMedium: MediumView(s: entry.state, style: entry.style, t: theme)
            default: LargeView(s: entry.state, style: entry.style, t: theme, accented: accented)
            }
        }
        .containerBackground(for: .widget) {
            if entry.style == .thermal, !isRest {
                ThermalBackground(progress: entry.state.progress, theme: theme)
            } else {
                theme.bg
            }
        }
        .widgetURL(URL(string: "workout://today"))
    }

    private var isRest: Bool { if case .rest = entry.state.phase { return true } else { return false } }
}

// MARK: - Pieces

struct Caption: View {
    var text: String
    var t: Theme
    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 10, weight: .semibold))
            .tracking(0.8)
            .foregroundStyle(t.muted)
            .lineLimit(1)
    }
}

struct RoundButton<I: AppIntent>: View {
    var intent: I
    var symbol: String
    var size: CGFloat
    var primary: Bool
    var t: Theme

    var body: some View {
        Button(intent: intent) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.4, weight: .semibold))
                .foregroundStyle(primary ? t.buttonText : t.fg)
                .frame(width: size, height: size)
                .background(Circle().fill(primary ? t.buttonFill : t.glass))
                .overlay(Circle().stroke(t.fg.opacity(primary ? 0 : 0.14), lineWidth: 1))
                .widgetAccentable(primary)
        }
        .buttonStyle(.plain)
    }
}

struct DonePill: View {
    var t: Theme
    var height: CGFloat = 36
    var body: some View {
        Button(intent: LogSetIntent()) {
            HStack(spacing: 6) {
                Image(systemName: "checkmark").font(.system(size: 13, weight: .bold))
                Text("Done").font(.system(size: 14, weight: .semibold)).fixedSize()
            }
            .foregroundStyle(t.buttonText)
            .padding(.horizontal, 14)
            .frame(height: height)
            .background(Capsule().fill(t.buttonFill))
            .widgetAccentable()
        }
        .buttonStyle(.plain)
    }
}

struct RepsBlock: View {
    var p: Pending
    var size: CGFloat
    var t: Theme

    var body: some View {
        HStack(alignment: .lastTextBaseline, spacing: 5) {
            Text("\(p.reps)").font(.number(size)).foregroundStyle(t.fg).contentTransition(.numericText())
            Text(unit).font(.system(size: max(11, size * 0.28), weight: .medium)).foregroundStyle(t.muted).lineLimit(1)
        }
    }

    private var unit: String {
        switch p.exercise.load {
        case .bodyweight: return "reps"
        default:
            guard let kg = p.kg else { return "reps" }
            let k = Fmt.kg(kg)
            switch p.exercise.load {
            case .perSide: return "× \(k) kg/side"
            case .added: return "× +\(k) kg"
            default: return "× \(k) kg"
            }
        }
    }
}

func restText(_ seconds: Int) -> String {
    let m = seconds / 60, sec = seconds % 60
    if m == 0 { return "\(sec)s" }
    return sec == 0 ? "\(m)m" : "\(m)m\u{00A0}\(sec)s"
}

func setLine(_ p: Pending) -> String {
    "Set\u{00A0}\(p.setIndex + 1)\u{00A0}of\u{00A0}\(p.exercise.sets) · \(p.exercise.repText)"
}

/// Rows of the day's list with set pips.
struct ExerciseRow: View {
    var ex: Exercise
    var done: Int
    var current: Bool
    var t: Theme
    var compact = false

    var body: some View {
        HStack(spacing: 8) {
            Text(ex.name)
                .font(.system(size: compact ? 11 : 12, weight: current ? .semibold : .regular))
                .foregroundStyle(done >= ex.sets ? t.muted : t.fg)
                .strikethrough(done >= ex.sets, color: t.muted)
                .lineLimit(1)
            Spacer(minLength: 4)
            HStack(spacing: 3) {
                ForEach(0..<ex.sets, id: \.self) { i in
                    Circle()
                        .fill(i < done ? t.accent : (current && i == done ? t.fg.opacity(0.6) : t.faint))
                        .frame(width: 5, height: 5)
                        .widgetAccentable(i < done)
                }
            }
        }
    }
}

struct RestContent: View {
    var s: TodayState
    var t: Theme
    var showStreak: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: "moon.stars.fill").font(.system(size: 18)).foregroundStyle(t.accent).widgetAccentable()
            Spacer(minLength: 2)
            Text("Rest day").font(.system(size: 17, weight: .semibold)).foregroundStyle(t.fg)
            if case let .rest(next) = s.phase, let next {
                Text("Next: \(next.shortName) · \(next.title)").font(.system(size: 11)).foregroundStyle(t.muted).lineLimit(2)
            }
            if showStreak {
                StreakDots(streak: s.streak, t: t, dot: 5).padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension StreakDots {
    init(streak: [Bool], t: Theme, dot: CGFloat) { self.init(streak: streak, theme: t, dot: dot) }
}

struct FinishedContent: View {
    var s: TodayState
    var t: Theme
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Image(systemName: "checkmark.circle.fill").font(.system(size: 20)).foregroundStyle(t.accent).widgetAccentable()
            Spacer(minLength: 2)
            Text("\(s.doneSets)").font(.number(40)).foregroundStyle(t.fg)
            Text("sets done · \(s.plan?.shortName ?? "")").font(.system(size: 11)).foregroundStyle(t.muted)
            if let v = s.session?.volume, v > 0 {
                Text("\(Int(v)) kg moved").font(.system(size: 11)).foregroundStyle(t.muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Small

struct SmallView: View {
    var s: TodayState
    var style: WidgetStyle
    var t: Theme

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            switch s.phase {
            case .rest:
                RestContent(s: s, t: t, showStreak: true)
            case .finished:
                FinishedContent(s: s, t: t)
            case .before:
                if let plan = s.plan {
                    Caption(text: plan.longName, t: t)
                    Spacer(minLength: 4)
                    Text(plan.title).font(.system(size: 15, weight: .semibold)).foregroundStyle(t.fg).lineLimit(3)
                    Text("\(plan.exercises.count) exercises · \(plan.totalSets) sets").font(.system(size: 11)).foregroundStyle(t.muted)
                    Spacer(minLength: 6)
                    HStack {
                        Spacer()
                        RoundButton(intent: StartSessionIntent(), symbol: "play.fill", size: 40, primary: true, t: t)
                    }
                }
            case .live:
                if let p = s.pending, let plan = s.plan {
                    HStack(alignment: .top) {
                        Caption(text: "\(plan.shortName) · \(s.doneSets)/\(s.totalSets)", t: t)
                        Spacer(minLength: 4)
                        if style == .dots {
                            DotMatrix(plan: plan, session: s.session, current: p.exercise.id, theme: t, dot: 3, gap: 1.5)
                        }
                    }
                    Spacer(minLength: 2)
                    Text(p.exercise.name).font(.system(size: 14, weight: .semibold)).foregroundStyle(t.fg).lineLimit(2).minimumScaleFactor(0.85)
                    Text(setLine(p)).font(.system(size: 11)).foregroundStyle(t.muted).lineLimit(1)
                    Spacer(minLength: 2)
                    HStack(alignment: .bottom) {
                        RepsBlock(p: p, size: 38, t: t).minimumScaleFactor(0.7)
                        Spacer(minLength: 4)
                        RoundButton(intent: LogSetIntent(), symbol: "checkmark", size: 38, primary: true, t: t)
                    }
                    if style == .thermal {
                        GlowLine(progress: s.progress, theme: t, height: 2).padding(.top, 8)
                    }
                }
            }
        }
        .padding(14)
    }
}

// MARK: - Medium

struct MediumView: View {
    var s: TodayState
    var style: WidgetStyle
    var t: Theme

    var body: some View {
        switch s.phase {
        case .rest:
            HStack(alignment: .top, spacing: 16) {
                RestContent(s: s, t: t, showStreak: false)
                VStack(alignment: .trailing, spacing: 6) {
                    Caption(text: "Last 14 days", t: t)
                    StreakDots(streak: s.streak, theme: t, dot: 7)
                    Spacer()
                    Text("\(s.streak.filter { $0 }.count)").font(.number(34)).foregroundStyle(t.fg)
                    Text("sessions").font(.system(size: 11)).foregroundStyle(t.muted)
                }
            }
            .padding(16)
        case .finished:
            HStack(spacing: 16) {
                FinishedContent(s: s, t: t)
                if let plan = s.plan {
                    VStack(alignment: .trailing) {
                        Caption(text: plan.title, t: t)
                        Spacer()
                        DotMatrix(plan: plan, session: s.session, current: nil, theme: t, dot: 6, gap: 3)
                    }
                }
            }
            .padding(16)
        case .before, .live:
            if let plan = s.plan {
                HStack(alignment: .top, spacing: 14) {
                    left(plan)
                    right(plan)
                }
                .padding(16)
            }
        }
    }

    @ViewBuilder private func left(_ plan: DayPlan) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Caption(text: "\(plan.shortName) · \(s.doneSets)/\(s.totalSets) sets", t: t)
            Spacer(minLength: 4)
            if s.phase == .before {
                Text(plan.title).font(.system(size: 16, weight: .semibold)).foregroundStyle(t.fg).lineLimit(2)
                Text("\(plan.exercises.count) exercises · \(plan.totalSets) sets").font(.system(size: 11)).foregroundStyle(t.muted)
                Spacer(minLength: 4)
                RoundButton(intent: StartSessionIntent(), symbol: "play.fill", size: 40, primary: true, t: t)
            } else if let p = s.pending {
                Text(p.exercise.name).font(.system(size: 15, weight: .semibold)).foregroundStyle(t.fg).lineLimit(2).minimumScaleFactor(0.85)
                Text(setLine(p)).font(.system(size: 11)).foregroundStyle(t.muted).lineLimit(1)
                Spacer(minLength: 2)
                RepsBlock(p: p, size: 44, t: t).minimumScaleFactor(0.7)
                if style == .thermal {
                    GlowLine(progress: s.progress, theme: t, height: 2).padding(.top, 6)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private func right(_ plan: DayPlan) -> some View {
        VStack(alignment: .trailing, spacing: 0) {
            if style == .dots {
                DotMatrix(plan: plan, session: s.session, current: s.pending?.exercise.id, theme: t, dot: 5, gap: 3)
            } else {
                VStack(alignment: .leading, spacing: 5) {
                    Caption(text: "Up next", t: t)
                    ForEach(s.upcoming.prefix(3)) { ex in
                        Text(ex.name).font(.system(size: 11)).foregroundStyle(t.fg.opacity(0.85)).lineLimit(1)
                    }
                    if s.upcoming.isEmpty { Text("Last exercise").font(.system(size: 11)).foregroundStyle(t.muted) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Spacer(minLength: 6)
            if s.phase == .live {
                HStack(spacing: 6) {
                    RoundButton(intent: AdjustRepsIntent(delta: -1), symbol: "minus", size: 34, primary: false, t: t)
                    RoundButton(intent: AdjustRepsIntent(delta: 1), symbol: "plus", size: 34, primary: false, t: t)
                    DonePill(t: t, height: 34)
                }
            }
        }
        .frame(width: 150)
    }
}

// MARK: - Large

struct LargeView: View {
    var s: TodayState
    var style: WidgetStyle
    var t: Theme
    var accented: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            switch s.phase {
            case .rest:
                RestContent(s: s, t: t, showStreak: false)
                Spacer()
                Caption(text: "Last 14 days", t: t)
                StreakDots(streak: s.streak, theme: t, dot: 10)
            case .finished:
                FinishedContent(s: s, t: t)
                if let plan = s.plan { list(plan) }
            case .before, .live:
                if let plan = s.plan {
                    header(plan)
                    current
                    if style == .dots {
                        DotMatrix(plan: plan, session: s.session, current: s.pending?.exercise.id, theme: t, dot: 6, gap: 3)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        GlowLine(progress: s.progress, theme: t, height: 2)
                    }
                    list(plan)
                }
            }
        }
        .padding(16)
    }

    private func header(_ plan: DayPlan) -> some View {
        HStack {
            Caption(text: "\(plan.longName) · \(plan.title)", t: t)
            Spacer()
            Text("\(s.doneSets)/\(s.totalSets)").font(.number(13)).foregroundStyle(t.muted)
        }
    }

    @ViewBuilder private var current: some View {
        if s.phase == .before, let plan = s.plan {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(plan.title).font(.system(size: 18, weight: .semibold)).foregroundStyle(t.fg).lineLimit(2)
                    Text("\(plan.exercises.count) exercises · \(plan.totalSets) sets").font(.system(size: 12)).foregroundStyle(t.muted)
                }
                Spacer()
                RoundButton(intent: StartSessionIntent(), symbol: "play.fill", size: 44, primary: true, t: t)
            }
        } else if let p = s.pending {
            VStack(alignment: .leading, spacing: 4) {
                Text(p.exercise.name).font(.system(size: 18, weight: .semibold)).foregroundStyle(t.fg).lineLimit(1).minimumScaleFactor(0.8)
                Text(setLine(p) + " · rest " + restText(p.exercise.restSeconds))
                    .font(.system(size: 12)).foregroundStyle(t.muted).lineLimit(1)
                HStack(alignment: .center, spacing: 6) {
                    RepsBlock(p: p, size: 48, t: t).minimumScaleFactor(0.7)
                    Spacer(minLength: 4)
                    RoundButton(intent: UndoLastSetIntent(), symbol: "arrow.uturn.backward", size: 34, primary: false, t: t)
                        .opacity(s.doneSets > 0 ? 1 : 0.35)
                    RoundButton(intent: AdjustRepsIntent(delta: -1), symbol: "minus", size: 34, primary: false, t: t)
                    RoundButton(intent: AdjustRepsIntent(delta: 1), symbol: "plus", size: 34, primary: false, t: t)
                    RoundButton(intent: LogSetIntent(), symbol: "checkmark", size: 40, primary: true, t: t)
                }
            }
        }
    }

    private func list(_ plan: DayPlan) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(plan.exercises.enumerated()), id: \.element.id) { i, ex in
                if i == 0 || plan.exercises[i - 1].section != ex.section {
                    Caption(text: ex.section, t: t).padding(.top, i == 0 ? 0 : 4).padding(.bottom, 2)
                }
                ExerciseRow(ex: ex, done: s.done(ex), current: ex.id == s.pending?.exercise.id, t: t, compact: plan.exercises.count > 8)
                    .frame(height: plan.exercises.count > 8 ? 15 : 17)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 14).fill(style == .thermal && !accented ? t.glass : Color.clear))
    }
}

// MARK: - Lock Screen

struct LockView: View {
    var state: TodayState
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryInline:
            Text(inline)
        case .accessoryCircular:
            Gauge(value: state.progress) {
                Image(systemName: "dumbbell.fill")
            } currentValueLabel: {
                Text("\(state.doneSets)").font(.number(16))
            }
            .gaugeStyle(.accessoryCircularCapacity)
            .widgetAccentable()
        default:
            rectangular
        }
    }

    private var inline: String {
        switch state.phase {
        case .rest: return "Rest day"
        case .finished: return "Done · \(state.doneSets) sets"
        case .before: return "\(state.plan?.shortName ?? "") · \(state.totalSets) sets"
        case .live:
            guard let p = state.pending else { return "" }
            return "\(p.exercise.name) · set \(p.setIndex + 1)/\(p.exercise.sets)"
        }
    }

    @ViewBuilder private var rectangular: some View {
        VStack(alignment: .leading, spacing: 1) {
            switch state.phase {
            case .rest(let next):
                Text("Rest day").font(.headline)
                if let next { Text("Next: \(next.shortName) · \(next.title)").font(.caption).lineLimit(2) }
            case .finished:
                Text("Workout done").font(.headline)
                Text("\(state.doneSets) sets").font(.caption)
            case .before:
                Text(state.plan?.title ?? "").font(.headline).lineLimit(1)
                Text("\(state.plan?.exercises.count ?? 0) exercises · \(state.totalSets) sets").font(.caption)
            case .live:
                if let p = state.pending {
                    Text(p.exercise.name).font(.headline).lineLimit(1)
                    Text("Set \(p.setIndex + 1)/\(p.exercise.sets) · \(p.reps) reps\(p.kg.map { " · \(Fmt.kg($0)) kg" } ?? "")").font(.caption).lineLimit(1)
                }
            }
            ProgressView(value: state.progress).tint(.white).widgetAccentable()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
