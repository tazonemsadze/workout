import SwiftUI

struct TodayView: View {
    @EnvironmentObject var model: AppModel
    @State private var editing: SetLog?
    @State private var editingKg = false
    private let t = Theme.dark

    var body: some View {
        let s = model.today
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    switch s.phase {
                    case .rest(let next):
                        restCard(next, streak: s.streak)
                    case .before, .live, .finished:
                        if let plan = s.plan {
                            hero(s, plan)
                            exerciseList(s, plan)
                        }
                    }
                }
                .padding(16)
            }
            .background(ThermalBackground(progress: s.progress, theme: t).ignoresSafeArea())
            .navigationTitle(s.plan?.longName ?? "Today")
            .toolbar {
                if s.doneSets > 0 {
                    Button { model.change { $0.undoLast() } } label: { Label("Undo", systemImage: "arrow.uturn.backward") }
                }
            }
            .sheet(item: $editing) { log in
                EditSetSheet(log: log) { reps, kg in model.change { $0.updateLog(log.id, reps: reps, kg: kg) } }
                    .presentationDetents([.height(300)])
            }
            .sheet(isPresented: $editingKg) {
                if let p = s.pending {
                    WeightSheet(exercise: p.exercise, kg: p.kg) { kg in model.change { $0.setCurrentKg(kg) } }
                        .presentationDetents([.height(300)])
                }
            }
        }
    }

    @ViewBuilder private func hero(_ s: TodayState, _ plan: DayPlan) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(plan.title.uppercased()).font(.system(size: 11, weight: .semibold)).tracking(1).foregroundStyle(t.muted)
            switch s.phase {
            case .finished:
                Text("Workout done").font(.system(size: 26, weight: .semibold))
                Text("\(s.doneSets) sets · \(Int(s.session?.volume ?? 0)) kg moved").foregroundStyle(t.muted)
            case .before:
                Text("\(plan.exercises.count) exercises · \(plan.totalSets) sets").font(.system(size: 22, weight: .semibold))
                Button { model.change { $0.startSession() } } label: {
                    Label("Start workout", systemImage: "play.fill").font(.headline).foregroundStyle(t.buttonText)
                        .frame(maxWidth: .infinity).frame(height: 52).background(Capsule().fill(t.buttonFill))
                }
            default:
                if let p = s.pending {
                    Text(p.exercise.name).font(.system(size: 26, weight: .semibold)).lineLimit(2)
                    Text("Set \(p.setIndex + 1) of \(p.exercise.sets) · \(p.exercise.repText) reps · rest \(p.exercise.restSeconds)s")
                        .font(.subheadline).foregroundStyle(t.muted)
                    HStack(alignment: .lastTextBaseline, spacing: 8) {
                        Text("\(p.reps)").font(.number(72)).contentTransition(.numericText())
                        Text("reps").foregroundStyle(t.muted)
                        Spacer()
                        if p.exercise.load != .bodyweight {
                            Button { editingKg = true } label: {
                                VStack(alignment: .trailing, spacing: 0) {
                                    Text(p.kg.map { Fmt.kg($0) } ?? "Set").font(.number(34))
                                    Text(p.exercise.load.label).font(.caption).foregroundStyle(t.muted)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    HStack(spacing: 10) {
                        circle("minus") { model.change { $0.adjustReps(-1) } }
                        circle("plus") { model.change { $0.adjustReps(1) } }
                        Button { model.logCurrent() } label: {
                            Label("Done", systemImage: "checkmark").font(.headline).foregroundStyle(t.buttonText)
                                .frame(maxWidth: .infinity).frame(height: 52).background(Capsule().fill(t.buttonFill))
                        }
                    }
                    GlowLine(progress: s.progress, theme: t).padding(.top, 4)
                }
            }
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 24).fill(t.glass))
        .foregroundStyle(t.fg)
    }

    private func circle(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 18, weight: .semibold)).foregroundStyle(t.fg)
                .frame(width: 52, height: 52).background(Circle().fill(Color.white.opacity(0.1)))
        }
    }

    @ViewBuilder private func exerciseList(_ s: TodayState, _ plan: DayPlan) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(Array(plan.exercises.enumerated()), id: \.element.id) { i, ex in
                if i == 0 || plan.exercises[i - 1].section != ex.section {
                    Text(ex.section.uppercased()).font(.system(size: 11, weight: .semibold)).tracking(1).foregroundStyle(t.muted)
                }
                let logs = s.session?.logs.filter { $0.exerciseID == ex.id } ?? []
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(ex.name).font(.system(size: 16, weight: ex.id == s.pending?.exercise.id ? .semibold : .regular))
                        Spacer()
                        Text("\(logs.count)/\(ex.sets) · \(ex.repText)").font(.caption).foregroundStyle(t.muted)
                    }
                    if !logs.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(logs) { log in
                                    Button { editing = log } label: {
                                        Text("\(log.reps)\(log.kg.map { " × \(Fmt.kg($0))" } ?? "")")
                                            .font(.number(14)).padding(.horizontal, 10).frame(height: 28)
                                            .background(Capsule().fill(t.accent.opacity(0.18)))
                                            .foregroundStyle(t.accent)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 14).fill(t.glass))
            }
        }
        .foregroundStyle(t.fg)
    }

    private func restCard(_ next: DayPlan?, streak: [Bool]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: "moon.stars.fill").font(.largeTitle).foregroundStyle(t.accent)
            Text("Rest day").font(.system(size: 30, weight: .semibold))
            if let next { Text("Next: \(next.longName) · \(next.title)").foregroundStyle(t.muted) }
            Text("LAST 14 DAYS").font(.system(size: 11, weight: .semibold)).tracking(1).foregroundStyle(t.muted).padding(.top, 8)
            StreakDots(streak: streak, theme: t, dot: 14)
        }
        .foregroundStyle(t.fg)
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 24).fill(t.glass))
    }
}

struct EditSetSheet: View {
    var log: SetLog
    var save: (Int, Double?) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var reps = 0
    @State private var kgText = ""

    var body: some View {
        NavigationStack {
            Form {
                Stepper("Reps: \(reps)", value: $reps, in: 0...60)
                TextField("kg", text: $kgText).keyboardType(.decimalPad)
            }
            .navigationTitle("\(log.exerciseName) · set \(log.setIndex + 1)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save(reps, Double(kgText.replacingOccurrences(of: ",", with: "."))); dismiss() }
                }
            }
        }
        .onAppear { reps = log.reps; kgText = log.kg.map { Fmt.kg($0) } ?? "" }
    }
}

struct WeightSheet: View {
    var exercise: Exercise
    var kg: Double?
    var save: (Double?) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""

    var body: some View {
        NavigationStack {
            Form {
                Section(footer: Text("Used for this set and remembered for next time.")) {
                    TextField(exercise.load.label, text: $text).keyboardType(.decimalPad)
                }
            }
            .navigationTitle(exercise.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save(Double(text.replacingOccurrences(of: ",", with: "."))); dismiss() }
                }
            }
        }
        .onAppear { text = kg.map { Fmt.kg($0) } ?? "" }
    }
}
