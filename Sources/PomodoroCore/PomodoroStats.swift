import Foundation

public struct DayStats: Codable, Equatable, Sendable {
    public var completedFocusSessions: Int
    public var focusMinutes: Int

    public init(completedFocusSessions: Int = 0, focusMinutes: Int = 0) {
        self.completedFocusSessions = completedFocusSessions
        self.focusMinutes = focusMinutes
    }
}

/// Completed focus sessions grouped by local calendar day (`yyyy-MM-dd`).
public struct PomodoroStats: Codable, Equatable, Sendable {
    public private(set) var days: [String: DayStats]

    public init(days: [String: DayStats] = [:]) {
        self.days = days
    }

    public static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        return String(
            format: "%04d-%02d-%02d",
            components.year ?? 0,
            components.month ?? 0,
            components.day ?? 0
        )
    }

    public func dayStats(for date: Date, calendar: Calendar = .current) -> DayStats {
        days[Self.dayKey(for: date, calendar: calendar)] ?? DayStats()
    }

    public mutating func recordFocusCompletion(
        minutes: Int,
        at date: Date,
        calendar: Calendar = .current
    ) {
        let key = Self.dayKey(for: date, calendar: calendar)
        var entry = days[key] ?? DayStats()
        entry.completedFocusSessions += 1
        entry.focusMinutes += max(0, minutes)
        days[key] = entry
    }
}
