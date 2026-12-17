import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject var model: AppModel
    @State private var importing = false
    @State private var message: String?
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LabeledContent("Widget storage", value: Store.isShared ? "Shared ✓" : "Not shared")
                } footer: {
                    Text(Store.isShared
                         ? "The widget and the app read the same log."
                         : "The App Group is missing, so the widget can't see your sets. Reinstall with AltStore.")
                }
                Section {
                    ShareLink(item: exportFile(json: true), preview: SharePreview("workout-log.json")) {
                        Label("Export everything (JSON)", systemImage: "square.and.arrow.up")
                    }
                    ShareLink(item: exportFile(json: false), preview: SharePreview("workout-log.csv")) {
                        Label("Export sets (CSV)", systemImage: "tablecells")
                    }
                    Button { importing = true } label: { Label("Import JSON backup", systemImage: "square.and.arrow.down") }
                } header: { Text("Backup") } footer: {
                    Text("There's no iCloud sync on a free Apple ID, so export now and then and keep the file somewhere safe.")
                }
                Section {
                    Text("Long-press the widget, tap Edit Widget, and pick Thermal or Dot Matrix.")
                        .font(.callout).foregroundStyle(.secondary)
                } header: { Text("Widget style") }
                Section {
                    Button("Reset program to default", role: .destructive) { confirmReset = true }
                }
            }
            .navigationTitle("Settings")
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
                do {
                    let url = try result.get()
                    let ok = url.startAccessingSecurityScopedResource()
                    defer { if ok { url.stopAccessingSecurityScopedResource() } }
                    let data = try Store.decoder.decode(AppData.self, from: Data(contentsOf: url))
                    model.change { $0 = data }
                    message = "Imported \(data.sessions.count) sessions."
                } catch {
                    message = "That file couldn't be read."
                }
            }
            .alert(message ?? "", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {}
            .confirmationDialog("Reset the program? Your logged sets are kept.", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Reset program", role: .destructive) { model.change { $0.program = DefaultProgram.days } }
            }
        }
    }

    private func exportFile(json: Bool) -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(json ? "workout-log.json" : "workout-log.csv")
        let data: Data
        if json {
            data = (try? Store.encoder.encode(model.data)) ?? Data()
        } else {
            var rows = ["date,day,exercise,set,reps,kg"]
            for s in model.data.sessions.sorted(by: { $0.day < $1.day }) {
                for l in s.logs {
                    let name = "\"\(l.exerciseName.replacingOccurrences(of: "\"", with: "\"\""))\""
                    rows.append("\(s.day),\"\(s.title)\",\(name),\(l.setIndex + 1),\(l.reps),\(l.kg.map { Fmt.kg($0) } ?? "")")
                }
            }
            data = Data(rows.joined(separator: "\n").utf8)
        }
        try? data.write(to: url, options: .atomic)
        return url
    }
}
