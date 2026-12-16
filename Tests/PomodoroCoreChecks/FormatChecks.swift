import Foundation
import PomodoroCore

func runFormatChecks(_ runner: CheckRunner) {
    runner.suite("PomodoroFormat") {
        runner.test("time formatting rounds up partial seconds") {
            runner.expectEqual(PomodoroFormat.time(1500), "25:00")
            runner.expectEqual(PomodoroFormat.time(1499.0), "24:59")
            runner.expectEqual(PomodoroFormat.time(1499.2), "25:00")
            runner.expectEqual(PomodoroFormat.time(61), "01:01")
            runner.expectEqual(PomodoroFormat.time(0.1), "00:01")
            runner.expectEqual(PomodoroFormat.time(59.999), "01:00")
        }

        runner.test("time formatting handles zero, negative and long durations") {
            runner.expectEqual(PomodoroFormat.time(0), "00:00")
            runner.expectEqual(PomodoroFormat.time(-5), "00:00")
            runner.expectEqual(PomodoroFormat.time(3599), "59:59")
            runner.expectEqual(PomodoroFormat.time(3600), "60:00")
            runner.expectEqual(PomodoroFormat.time(5400), "90:00")
        }

        runner.test("minutes summary") {
            runner.expectEqual(PomodoroFormat.minutesSummary(0), "0 分钟")
            runner.expectEqual(PomodoroFormat.minutesSummary(25), "25 分钟")
            runner.expectEqual(PomodoroFormat.minutesSummary(59), "59 分钟")
            runner.expectEqual(PomodoroFormat.minutesSummary(60), "1 小时")
            runner.expectEqual(PomodoroFormat.minutesSummary(85), "1 小时 25 分钟")
            runner.expectEqual(PomodoroFormat.minutesSummary(120), "2 小时")
            runner.expectEqual(PomodoroFormat.minutesSummary(179), "2 小时 59 分钟")
        }
    }
}
