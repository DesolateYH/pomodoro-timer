import Foundation

/// The three kinds of sessions in a pomodoro cycle.
public enum PomodoroPhase: String, Codable, CaseIterable, Sendable {
    case focus
    case shortBreak
    case longBreak

    public var title: String {
        switch self {
        case .focus:
            return "专注"
        case .shortBreak:
            return "短休息"
        case .longBreak:
            return "长休息"
        }
    }
}

public enum PomodoroStatus: String, Equatable, Sendable {
    case idle
    case running
    case paused
}

/// Built-in completion chimes, backed by macOS system sounds.
public enum PomodoroSound: String, Codable, CaseIterable, Sendable {
    case glass
    case purr
    case ping
    case none

    public var title: String {
        switch self {
        case .glass:
            return "清脆"
        case .purr:
            return "柔和"
        case .ping:
            return "明亮"
        case .none:
            return "静音"
        }
    }

    /// Name of the system sound file in `/System/Library/Sounds`, or `nil` for silence.
    public var systemSoundName: String? {
        switch self {
        case .glass:
            return "Glass"
        case .purr:
            return "Purr"
        case .ping:
            return "Ping"
        case .none:
            return nil
        }
    }
}

public struct PomodoroSettings: Codable, Equatable, Sendable {
    public static let focusRange = 1...90
    public static let shortBreakRange = 1...60
    public static let longBreakRange = 1...120
    public static let longBreakIntervalRange = 2...8

    public var focusMinutes: Int
    public var shortBreakMinutes: Int
    public var longBreakMinutes: Int
    public var longBreakInterval: Int
    public var autoStartBreaks: Bool
    public var autoStartFocus: Bool
    public var sound: PomodoroSound

    public init(
        focusMinutes: Int = 25,
        shortBreakMinutes: Int = 5,
        longBreakMinutes: Int = 15,
        longBreakInterval: Int = 4,
        autoStartBreaks: Bool = true,
        autoStartFocus: Bool = false,
        sound: PomodoroSound = .glass
    ) {
        self.focusMinutes = focusMinutes
        self.shortBreakMinutes = shortBreakMinutes
        self.longBreakMinutes = longBreakMinutes
        self.longBreakInterval = longBreakInterval
        self.autoStartBreaks = autoStartBreaks
        self.autoStartFocus = autoStartFocus
        self.sound = sound
    }

    public static let `default` = PomodoroSettings()

    /// Returns a copy with every value constrained to its supported range.
    public func clamped() -> PomodoroSettings {
        var copy = self
        copy.focusMinutes = Self.clamp(focusMinutes, to: Self.focusRange)
        copy.shortBreakMinutes = Self.clamp(shortBreakMinutes, to: Self.shortBreakRange)
        copy.longBreakMinutes = Self.clamp(longBreakMinutes, to: Self.longBreakRange)
        copy.longBreakInterval = Self.clamp(longBreakInterval, to: Self.longBreakIntervalRange)
        return copy
    }

    public func minutes(for phase: PomodoroPhase) -> Int {
        switch phase {
        case .focus:
            return focusMinutes
        case .shortBreak:
            return shortBreakMinutes
        case .longBreak:
            return longBreakMinutes
        }
    }

    public func duration(for phase: PomodoroPhase) -> TimeInterval {
        TimeInterval(minutes(for: phase) * 60)
    }

    private static func clamp(_ value: Int, to range: ClosedRange<Int>) -> Int {
        min(max(value, range.lowerBound), range.upperBound)
    }

    // Custom decoding keeps settings forward/backward compatible: missing keys
    // fall back to defaults instead of discarding the whole stored blob.
    private enum CodingKeys: String, CodingKey {
        case focusMinutes
        case shortBreakMinutes
        case longBreakMinutes
        case longBreakInterval
        case autoStartBreaks
        case autoStartFocus
        case sound
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = PomodoroSettings()
        focusMinutes = try container.decodeIfPresent(Int.self, forKey: .focusMinutes) ?? defaults.focusMinutes
        shortBreakMinutes = try container.decodeIfPresent(Int.self, forKey: .shortBreakMinutes) ?? defaults.shortBreakMinutes
        longBreakMinutes = try container.decodeIfPresent(Int.self, forKey: .longBreakMinutes) ?? defaults.longBreakMinutes
        longBreakInterval = try container.decodeIfPresent(Int.self, forKey: .longBreakInterval) ?? defaults.longBreakInterval
        autoStartBreaks = try container.decodeIfPresent(Bool.self, forKey: .autoStartBreaks) ?? defaults.autoStartBreaks
        autoStartFocus = try container.decodeIfPresent(Bool.self, forKey: .autoStartFocus) ?? defaults.autoStartFocus
        sound = try container.decodeIfPresent(PomodoroSound.self, forKey: .sound) ?? defaults.sound
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(focusMinutes, forKey: .focusMinutes)
        try container.encode(shortBreakMinutes, forKey: .shortBreakMinutes)
        try container.encode(longBreakMinutes, forKey: .longBreakMinutes)
        try container.encode(longBreakInterval, forKey: .longBreakInterval)
        try container.encode(autoStartBreaks, forKey: .autoStartBreaks)
        try container.encode(autoStartFocus, forKey: .autoStartFocus)
        try container.encode(sound, forKey: .sound)
    }
}

/// Emitted once when a running session reaches zero.
public struct SessionCompletion: Equatable, Sendable {
    public let completedPhase: PomodoroPhase
    public let nextPhase: PomodoroPhase
    /// Duration the completed session was originally scheduled for.
    public let plannedDuration: TimeInterval
    /// The moment the completion was detected.
    public let date: Date
    public let autoStarted: Bool
    /// Focus sessions completed in the current cycle after this completion.
    public let completedFocusesInCycle: Int

    public init(
        completedPhase: PomodoroPhase,
        nextPhase: PomodoroPhase,
        plannedDuration: TimeInterval,
        date: Date,
        autoStarted: Bool,
        completedFocusesInCycle: Int
    ) {
        self.completedPhase = completedPhase
        self.nextPhase = nextPhase
        self.plannedDuration = plannedDuration
        self.date = date
        self.autoStarted = autoStarted
        self.completedFocusesInCycle = completedFocusesInCycle
    }
}
