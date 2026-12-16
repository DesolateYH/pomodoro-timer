import Foundation

public enum PomodoroFormat {
    /// Formats a remaining interval as `MM:SS`, rounding partial seconds up so the
    /// display hits `00:00` exactly when the countdown actually reaches zero.
    public static func time(_ interval: TimeInterval) -> String {
        let clamped = max(0, interval)
        let seconds: Int
        if clamped == 0 {
            seconds = 0
        } else {
            // The tiny epsilon stops values like 1499.9999999999 from displaying
            // one second longer than expected.
            seconds = max(0, Int(ceil(clamped - 1e-9)))
        }
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    /// Human-friendly summary for accumulated focus time, e.g. `1 小时 25 分钟`.
    public static func minutesSummary(_ minutes: Int) -> String {
        let total = max(0, minutes)
        let hours = total / 60
        let remainder = total % 60
        if hours == 0 {
            return "\(remainder) 分钟"
        }
        if remainder == 0 {
            return "\(hours) 小时"
        }
        return "\(hours) 小时 \(remainder) 分钟"
    }
}
