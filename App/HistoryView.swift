import SwiftUI
import Charts

struct HistoryView: View {
    @EnvironmentObject var model: AppModel

    private var sessions: [Session] { model.data.sessions.filter { !$0.logs.isEmpty }.sorted { $0.day > $1.day } }

    private var exerciseNames: [(id: String, name: String)] {
        var seen = Set<String>()
        var out: [(id: String, name: String)] = []
        for s in sessions { for l in s.logs where !seen.contains(l.exerciseID) { seen.insert(l.exerciseID); out.append((id: l.exerciseID, name: l.exerciseName)) } }
        return out.sorted { $0.name < $1.name }
    }

    var body: some View {
        NavigationStack {
            List {
                if sessions.isEmpty {
                    Text("Your logged workouts will show here.").foregroundStyle(.secondary)
                }
                if !exerciseNames.isEmpty {
                    Section("Progress by exercise") {
                        ForEach(exerciseNames, id: \.id) { e in
                            NavigationLink(e.name) { ExerciseChart(exerciseID: e.id, name: e.name) }
                        }
                    }
                }
                Section("Sessions") {
                    ForEach(sessions) { s in
                        NavigationLink {
                            SessionDetail(session: s)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(Day.date(s.day)?.formatted(date: .abbreviated, time: .omitted) ?? s.day).font(.headline)
                                Text("\(s.title) · \(s.logs.count) sets · \(Int(s.volume)) kg").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("History")
        }
    }
}

struct SessionDetail: View {
    var session: Session

    var body: some View {
        List {
            let ids = session.logs.reduce(into: [String]()) { if !$0.contains($1.exerciseID) { $0.append($1.exerciseID) } }
            ForEach(ids, id: \.self) { id in
                let logs = session.logs.filter { $0.exerciseID == id }
                Section(logs.first?.exerciseName ?? id) {
                    ForEach(logs) { l in
                        HStack {
                            Text("Set \(l.setIndex + 1)")
                            Spacer()
                            Text("\(l.reps) reps\(l.kg.map { " × \(Fmt.kg($0)) kg" } ?? "")").font(.number(16))
                        }
                    }
                }
            }
        }
        .navigationTitle(session.title)
    }
}

struct ExerciseChart: View {
    @EnvironmentObject var model: AppModel
    var exerciseID: String
    var name: String

    private struct Point: Identifiable { var id: String { day }; let day: String; let date: Date; let topKg: Double; let reps: Int }

    private var points: [Point] {
        model.data.sessions.compactMap { s in
            let logs = s.logs.filter { $0.exerciseID == exerciseID }
            guard let top = logs.max(by: { ($0.kg ?? 0, $0.reps) < ($1.kg ?? 0, $1.reps) }), let date = Day.date(s.day) else { return nil }
            return Point(day: s.day, date: date, topKg: top.kg ?? 0, reps: top.reps)
        }
        .sorted { $0.day < $1.day }
    }

    var body: some View {
        let usesKg = points.contains { $0.topKg > 0 }
        List {
            Section(usesKg ? "Top set weight (kg)" : "Top set reps") {
                Chart(points) { p in
                    LineMark(x: .value("Day", p.date), y: .value("Value", usesKg ? p.topKg : Double(p.reps)))
                        .foregroundStyle(Theme.lime)
                    PointMark(x: .value("Day", p.date), y: .value("Value", usesKg ? p.topKg : Double(p.reps)))
                        .foregroundStyle(Theme.lime)
                }
                .frame(height: 220)
            }
            Section("Sessions") {
                ForEach(points.reversed()) { p in
                    HStack {
                        Text(p.date.formatted(date: .abbreviated, time: .omitted))
                        Spacer()
                        Text("\(p.reps)\(usesKg ? " × \(Fmt.kg(p.topKg)) kg" : " reps")").font(.number(16))
                    }
                }
            }
        }
        .navigationTitle(name)
    }
}
