import Foundation
import PomodoroCore

private func completion(
    _ completed: PomodoroPhase,
    _ next: PomodoroPhase,
    autoStarted: Bool,
    focusesInCycle: Int = 1
) -> SessionCompletion {
    SessionCompletion(
        completedPhase: completed,
        nextPhase: next,
        plannedDuration: 1500,
        date: Date(timeIntervalSince1970: 1_700_000_000),
        autoStarted: autoStarted,
        completedFocusesInCycle: focusesInCycle
    )
}

func runReminderChecks(_ runner: CheckRunner) {
    runner.suite("PomodoroReminder") {
        let settings = PomodoroSettings(
            focusMinutes: 25,
            shortBreakMinutes: 5,
            longBreakMinutes: 15,
            longBreakInterval: 4
        )

        runner.test("focus completion with auto-started short break") {
            let copy = PomodoroReminder.copy(
                for: completion(.focus, .shortBreak, autoStarted: true),
                settings: settings
            )
            runner.expectEqual(copy.title, "专注完成 🍅")
            runner.expectEqual(copy.body, "短休息（5 分钟）已自动开始，起身活动一下吧。")
        }

        runner.test("focus completion waiting for manual short break") {
            let copy = PomodoroReminder.copy(
                for: completion(.focus, .shortBreak, autoStarted: false),
                settings: settings
            )
            runner.expectEqual(copy.title, "专注完成 🍅")
            runner.expectEqual(copy.body, "干得漂亮！点击菜单栏，开始 5 分钟短休息。")
        }

        runner.test("focus completion with auto-started long break") {
            let copy = PomodoroReminder.copy(
                for: completion(.focus, .longBreak, autoStarted: true, focusesInCycle: 4),
                settings: settings
            )
            runner.expectEqual(copy.title, "本轮专注完成 🎉")
            runner.expectEqual(copy.body, "已完成 4 个番茄，15 分钟长休息已自动开始，好好放松一下。")
        }

        runner.test("focus completion waiting for manual long break") {
            let copy = PomodoroReminder.copy(
                for: completion(.focus, .longBreak, autoStarted: false, focusesInCycle: 4),
                settings: settings
            )
            runner.expectEqual(copy.title, "本轮专注完成 🎉")
            runner.expectEqual(copy.body, "已完成 4 个番茄，点击菜单栏开始 15 分钟长休息。")
        }

        runner.test("short break completion variants") {
            let autoCopy = PomodoroReminder.copy(
                for: completion(.shortBreak, .focus, autoStarted: true),
                settings: settings
            )
            runner.expectEqual(autoCopy.title, "休息结束")
            runner.expectEqual(autoCopy.body, "下一个番茄已自动开始，保持专注吧。")

            let manualCopy = PomodoroReminder.copy(
                for: completion(.shortBreak, .focus, autoStarted: false),
                settings: settings
            )
            runner.expectEqual(manualCopy.title, "休息结束")
            runner.expectEqual(manualCopy.body, "休息好了，点击菜单栏开始下一个番茄。")
        }

        runner.test("long break completion variants") {
            let autoCopy = PomodoroReminder.copy(
                for: completion(.longBreak, .focus, autoStarted: true),
                settings: settings
            )
            runner.expectEqual(autoCopy.title, "长休息结束")
            runner.expectEqual(autoCopy.body, "新一轮番茄已自动开始，加油。")

            let manualCopy = PomodoroReminder.copy(
                for: completion(.longBreak, .focus, autoStarted: false),
                settings: settings
            )
            runner.expectEqual(manualCopy.title, "长休息结束")
            runner.expectEqual(manualCopy.body, "元气满满，点击菜单栏开始新一轮专注吧。")
        }
    }
}
