import Foundation

public final class PomodoroSettingsStore {
    private let defaults: UserDefaults
    private let key: String

    public init(defaults: UserDefaults = .standard, key: String = "pomodoro.settings.v1") {
        self.defaults = defaults
        self.key = key
    }

    public func load() -> PomodoroSettings {
        guard
            let data = defaults.data(forKey: key),
            let decoded = try? JSONDecoder().decode(PomodoroSettings.self, from: data)
        else {
            return .default
        }
        return decoded.clamped()
    }

    public func save(_ settings: PomodoroSettings) {
        guard let data = try? JSONEncoder().encode(settings.clamped()) else { return }
        defaults.set(data, forKey: key)
    }
}

public final class PomodoroStatsStore {
    private let defaults: UserDefaults
    private let key: String

    public init(defaults: UserDefaults = .standard, key: String = "pomodoro.stats.v1") {
        self.defaults = defaults
        self.key = key
    }

    public func load() -> PomodoroStats {
        guard
            let data = defaults.data(forKey: key),
            let decoded = try? JSONDecoder().decode(PomodoroStats.self, from: data)
        else {
            return PomodoroStats()
        }
        return decoded
    }

    public func save(_ stats: PomodoroStats) {
        guard let data = try? JSONEncoder().encode(stats) else { return }
        defaults.set(data, forKey: key)
    }
}
