import SwiftUI
import WidgetKit
import UIKit

@main
struct WorkoutApp: App {
    @StateObject private var model = AppModel()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .preferredColorScheme(.dark)
                .onChange(of: phase) { _, new in
                    if new == .active { model.reload() }
                }
                .onOpenURL { _ in model.tab = 0 }
        }
    }
}

@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var data: AppData = Store.load()
    @Published var now = Date.now
    @Published var tab = 0

    var today: TodayState { data.state(at: now) }

    func reload() {
        now = .now
        data = Store.load()
    }

    func change(_ f: (inout AppData) -> Void) {
        var d = Store.load()
        f(&d)
        Store.save(d)
        data = d
        now = .now
    }

    func logCurrent() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        change { $0.logCurrent() }
    }
}

struct RootView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        TabView(selection: $model.tab) {
            TodayView().tabItem { Label("Today", systemImage: "bolt.fill") }.tag(0)
            ProgramView().tabItem { Label("Program", systemImage: "list.bullet.rectangle") }.tag(1)
            HistoryView().tabItem { Label("History", systemImage: "chart.xyaxis.line") }.tag(2)
            SettingsView().tabItem { Label("Settings", systemImage: "gearshape") }.tag(3)
        }
        .tint(Theme.lime)
    }
}
