import Foundation

final class SharedStore {
    static let shared = SharedStore()

    private let defaults: UserDefaults
    private let snapshotKey = "lavalbins.shared.snapshot.v1"
    private let debugPreviewKey = "lavalbins.debug.widget.preview.v1"
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(userDefaults: UserDefaults? = nil) {
        if let userDefaults {
            self.defaults = userDefaults
        } else if let groupDefaults = UserDefaults(suiteName: AppConstants.appGroupID) {
            self.defaults = groupDefaults
        } else {
            self.defaults = .standard
        }
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
    }

    func loadSnapshot() -> SharedSnapshot {
        guard let data = defaults.data(forKey: snapshotKey) else {
            return .default
        }
        do {
            return try decoder.decode(SharedSnapshot.self, from: data)
        } catch {
            return .default
        }
    }

    func saveSnapshot(_ snapshot: SharedSnapshot) {
        var mutable = snapshot
        mutable.updatedAt = Date()
        if let data = try? encoder.encode(mutable) {
            defaults.set(data, forKey: snapshotKey)
        }
    }

    func resetToDefaults() -> SharedSnapshot {
        let fresh = SharedSnapshot.default
        clearWidgetDebugPreview()
        saveSnapshot(fresh)
        return fresh
    }

    func saveWidgetDebugPreview(_ preview: WidgetDebugPreview) {
        if let data = try? encoder.encode(preview) {
            defaults.set(data, forKey: debugPreviewKey)
        }
    }

    func loadWidgetDebugPreview() -> WidgetDebugPreview? {
        guard let data = defaults.data(forKey: debugPreviewKey) else {
            return nil
        }
        return try? decoder.decode(WidgetDebugPreview.self, from: data)
    }

    func clearWidgetDebugPreview() {
        defaults.removeObject(forKey: debugPreviewKey)
    }
}
