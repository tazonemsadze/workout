import SwiftUI

struct ProgramView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        NavigationStack {
            List {
                ForEach(model.data.program) { day in
                    NavigationLink(value: day.weekday) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(day.longName).font(.headline)
                            Text("\(day.title) · \(day.exercises.count) exercises · \(day.totalSets) sets")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Program")
            .navigationDestination(for: Int.self) { DayEditor(weekday: $0) }
        }
    }
}

struct DayEditor: View {
    @EnvironmentObject var model: AppModel
    var weekday: Int
    @State private var editing: Exercise?

    private var dayIndex: Int? { model.data.program.firstIndex { $0.weekday == weekday } }

    var body: some View {
        if let d = dayIndex {
            let day = model.data.program[d]
            List {
                ForEach(day.exercises) { ex in
                    Button { editing = ex } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(ex.name).foregroundStyle(.primary)
                            Text("\(ex.section) · \(ex.sets) × \(ex.repText) · \(ex.startKg.map { "\(Fmt.kg($0)) \(ex.load.label)" } ?? "no weight yet")")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                .onMove { from, to in model.change { $0.program[d].exercises.move(fromOffsets: from, toOffset: to) } }
                .onDelete { idx in model.change { $0.program[d].exercises.remove(atOffsets: idx) } }
                Button {
                    let ex = Exercise(id: UUID().uuidString, name: "New exercise", section: day.exercises.last?.section ?? "Main",
                                      sets: 3, repLow: 8, repHigh: 12, restSeconds: 90, load: .weight, startKg: nil)
                    model.change { $0.program[d].exercises.append(ex) }
                    editing = ex
                } label: { Label("Add exercise", systemImage: "plus") }
            }
            .navigationTitle(day.longName)
            .toolbar { EditButton() }
            .sheet(item: $editing) { ex in
                ExerciseEditor(exercise: ex) { updated in
                    model.change { data in
                        if let e = data.program[d].exercises.firstIndex(where: { $0.id == updated.id }) {
                            data.program[d].exercises[e] = updated
                        }
                    }
                }
            }
        }
    }
}

struct ExerciseEditor: View {
    @State var exercise: Exercise
    var save: (Exercise) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var kgText = ""
    @State private var failure = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $exercise.name)
                    TextField("Section", text: $exercise.section)
                }
                Section("Sets and reps") {
                    Stepper("Sets: \(exercise.sets)", value: $exercise.sets, in: 1...10)
                    Toggle("To failure", isOn: $failure)
                    Stepper("Reps from: \(exercise.repLow)", value: $exercise.repLow, in: 1...50)
                    if !failure {
                        Stepper("Reps to: \(exercise.repHigh ?? exercise.repLow)", value: Binding(
                            get: { exercise.repHigh ?? exercise.repLow },
                            set: { exercise.repHigh = max($0, exercise.repLow) }), in: 1...50)
                    }
                    Stepper("Rest: \(exercise.restSeconds)s", value: $exercise.restSeconds, in: 0...600, step: 15)
                }
                Section("Weight") {
                    Picker("Counted as", selection: $exercise.load) {
                        ForEach(LoadKind.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                    if exercise.load != .bodyweight {
                        TextField("Starting weight", text: $kgText).keyboardType(.decimalPad)
                    }
                }
            }
            .navigationTitle(exercise.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        var e = exercise
                        if failure { e.repHigh = nil } else if e.repHigh == nil { e.repHigh = e.repLow }
                        e.startKg = Double(kgText.replacingOccurrences(of: ",", with: "."))
                        save(e)
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            kgText = exercise.startKg.map { Fmt.kg($0) } ?? ""
            failure = exercise.repHigh == nil
        }
    }
}
