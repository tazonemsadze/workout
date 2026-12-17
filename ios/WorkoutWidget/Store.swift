import Foundation
import WidgetKit

/// Reads and writes the one JSON file that the app and the widget share.
enum Store {
    static let baseAppGroup = "group.io.workoutwidget.shared"

    /// AltStore renames App Groups when it re-signs with a free Apple ID and
    /// writes the new names into the ALTAppGroups Info.plist key of each bundle.
    static var appGroup: String {
        if let groups = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String], !groups.isEmpty {
            return groups.filter { $0.contains(baseAppGroup) }.min { $0.count < $1.count } ?? groups[0]
        }
        return baseAppGroup
    }

    static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)
    }

    /// True when the widget and app really share storage. Shown in Settings.
    static var isShared: Bool { containerURL != nil }

    static var fileURL: URL {
        let dir = containerURL ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("workout.json")
    }

    static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }()

    static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    static func load() -> AppData {
        var result = AppData.fresh
        let coordinator = NSFileCoordinator()
        var error: NSError?
        coordinator.coordinate(readingItemAt: fileURL, options: [], error: &error) { url in
            if let data = try? Data(contentsOf: url), let decoded = try? decoder.decode(AppData.self, from: data) {
                result = decoded
            }
        }
        return result
    }

    static func save(_ data: AppData) {
        guard let bytes = try? encoder.encode(data) else { return }
        let coordinator = NSFileCoordinator()
        var error: NSError?
        coordinator.coordinate(writingItemAt: fileURL, options: .forReplacing, error: &error) { url in
            try? bytes.write(to: url, options: .atomic)
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func mutate(_ change: (inout AppData) -> Void) {
        var data = load()
        change(&data)
        save(data)
    }
}
