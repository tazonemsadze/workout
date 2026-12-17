import AppIntents
import WidgetKit

/// Done: logs the current set with the pre-filled (or adjusted) reps and kg.
struct LogSetIntent: AppIntent {
    static var title: LocalizedStringResource = "Log set"
    static var description = IntentDescription("Logs the current set of today's workout.")

    func perform() async throws -> some IntentResult {
        Store.mutate { $0.logCurrent() }
        return .result()
    }
}

/// − / +: changes the reps of the current set before it is logged.
struct AdjustRepsIntent: AppIntent {
    static var title: LocalizedStringResource = "Adjust reps"
    static var isDiscoverable = false

    @Parameter(title: "Change")
    var delta: Int

    init() { delta = 1 }
    init(delta: Int) { self.delta = delta }

    func perform() async throws -> some IntentResult {
        Store.mutate { $0.adjustReps(delta) }
        return .result()
    }
}

struct UndoLastSetIntent: AppIntent {
    static var title: LocalizedStringResource = "Undo last set"

    func perform() async throws -> some IntentResult {
        Store.mutate { $0.undoLast() }
        return .result()
    }
}

struct StartSessionIntent: AppIntent {
    static var title: LocalizedStringResource = "Start workout"

    func perform() async throws -> some IntentResult {
        Store.mutate { $0.startSession() }
        return .result()
    }
}

// MARK: - Widget style, picked in Edit Widget

enum WidgetStyle: String, AppEnum {
    case thermal
    case dots

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Style"
    static var caseDisplayRepresentations: [WidgetStyle: DisplayRepresentation] = [
        .thermal: "Thermal",
        .dots: "Dot Matrix",
    ]
}

struct StyleConfigIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Workout widget"
    static var description = IntentDescription("Choose how today's progress is drawn.")

    @Parameter(title: "Style", default: .thermal)
    var style: WidgetStyle

    init() {}
    init(style: WidgetStyle) { self.style = style }
}
