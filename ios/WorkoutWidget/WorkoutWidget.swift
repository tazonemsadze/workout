import SwiftUI
import WidgetKit
import AppIntents

struct WorkoutEntry: TimelineEntry {
    let date: Date
    let state: TodayState
    let style: WidgetStyle
}

struct WorkoutProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> WorkoutEntry {
        WorkoutEntry(date: .now, state: Sample.live, style: .thermal)
    }

    func snapshot(for configuration: StyleConfigIntent, in context: Context) async -> WorkoutEntry {
        let state = context.isPreview ? Sample.live : Store.load().state()
        return WorkoutEntry(date: .now, state: state, style: configuration.style)
    }

    func timeline(for configuration: StyleConfigIntent, in context: Context) async -> Timeline<WorkoutEntry> {
        let now = Date.now
        let entry = WorkoutEntry(date: now, state: Store.load().state(at: now), style: configuration.style)
        return Timeline(entries: [entry], policy: .after(Day.nextMidnight(after: now)))
    }
}

struct WorkoutWidget: Widget {
    let kind = "WorkoutWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: StyleConfigIntent.self, provider: WorkoutProvider()) { entry in
            WorkoutWidgetView(entry: entry)
        }
        .configurationDisplayName("Today's workout")
        .description("Log sets from your Home Screen. Pick Thermal or Dot Matrix in Edit Widget.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}

// MARK: - Lock Screen

struct LockProvider: TimelineProvider {
    func placeholder(in context: Context) -> WorkoutEntry { WorkoutEntry(date: .now, state: Sample.live, style: .thermal) }
    func getSnapshot(in context: Context, completion: @escaping (WorkoutEntry) -> Void) {
        completion(WorkoutEntry(date: .now, state: context.isPreview ? Sample.live : Store.load().state(), style: .thermal))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<WorkoutEntry>) -> Void) {
        let now = Date.now
        let entry = WorkoutEntry(date: now, state: Store.load().state(at: now), style: .thermal)
        completion(Timeline(entries: [entry], policy: .after(Day.nextMidnight(after: now))))
    }
}

struct WorkoutLockWidget: Widget {
    let kind = "WorkoutLockWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LockProvider()) { entry in
            LockView(state: entry.state)
                .containerBackground(for: .widget) { Color.clear }
                .widgetURL(URL(string: "workout://today"))
        }
        .configurationDisplayName("Workout")
        .description("Today's progress and next set.")
        .supportedFamilies([.accessoryInline, .accessoryRectangular, .accessoryCircular])
    }
}

@main
struct WorkoutWidgetBundle: WidgetBundle {
    var body: some Widget {
        WorkoutWidget()
        WorkoutLockWidget()
    }
}

// MARK: - Sample data for the widget gallery

enum Sample {
    static var live: TodayState {
        var data = AppData.fresh
        let thursday = Calendar.current.nextDate(after: .now, matching: DateComponents(weekday: 5), matchingPolicy: .nextTime) ?? .now
        data.startSession(at: thursday)
        for _ in 0..<7 { data.logCurrent(at: thursday) }
        return data.state(at: thursday)
    }
}
