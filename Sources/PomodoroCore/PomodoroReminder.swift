import Foundation

public struct ReminderCopy: Equatable, Sendable {
    public let title: String
    public let body: String

    public init(title: String, body: String) {
        self.title = title
        self.body = body
    }
}

/// User-facing wording for completion notifications and fallback alerts.
public enum PomodoroReminder {
    public static func copy(for completion: SessionCompletion, settings: PomodoroSettings) -> ReminderCopy {
        switch completion.completedPhase {
        case .focus:
            switch completion.nextPhase {
            case .shortBreak:
                let minutes = settings.shortBreakMinutes
                let body = completion.autoStarted
                    ? "短休息（\(minutes) 分钟）已自动开始，起身活动一下吧。"
                    : "干得漂亮！点击菜单栏，开始 \(minutes) 分钟短休息。"
                return ReminderCopy(title: "专注完成 🍅", body: body)
            case .longBreak:
                let minutes = settings.longBreakMinutes
                let count = completion.completedFocusesInCycle
                let body = completion.autoStarted
                    ? "已完成 \(count) 个番茄，\(minutes) 分钟长休息已自动开始，好好放松一下。"
                    : "已完成 \(count) 个番茄，点击菜单栏开始 \(minutes) 分钟长休息。"
                return ReminderCopy(title: "本轮专注完成 🎉", body: body)
            case .focus:
                // Completing a focus session always advances to a break.
                return ReminderCopy(title: "专注完成 🍅", body: "起来休息一下吧。")
            }
        case .shortBreak:
            let body = completion.autoStarted
                ? "下一个番茄已自动开始，保持专注吧。"
                : "休息好了，点击菜单栏开始下一个番茄。"
            return ReminderCopy(title: "休息结束", body: body)
        case .longBreak:
            let body = completion.autoStarted
                ? "新一轮番茄已自动开始，加油。"
                : "元气满满，点击菜单栏开始新一轮专注吧。"
            return ReminderCopy(title: "长休息结束", body: body)
        }
    }
}
