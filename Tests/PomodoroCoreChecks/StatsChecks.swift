import Foundation
import PomodoroCore

private var utcCalendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    return calendar
}

private func makeDefaults() -> UserDefaults {
    let suiteName = "PomodoroCoreChecks.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suiteName)!
    defaults.removePersistentDomain(forName: suiteName)
    return defaults
}

func runStatsChecks(_ runner: CheckRunner) {
    runner.suite("PomodoroStats & stores") {
        runner.test("empty stats return zero for any day") {
            let stats = PomodoroStats()
            let date = Date(timeIntervalSince1970: 1_800_000_000)

            runner.expectTrue(stats.days.isEmpty)
            runner.expectEqual(stats.dayStats(for: date, calendar: utcCalendar), DayStats())
        }

        runner.test("recording focus completion accumulates for the day") {
            let calendar = utcCalendar
            let date = calendar.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 10))!
            var stats = PomodoroStats()

            stats.recordFocusCompletion(minutes: 25, at: date, calendar: calendar)
            runner.expectEqual(
                stats.dayStats(for: date, calendar: calendar),
                DayStats(completedFocusSessions: 1, focusMinutes: 25)
            )

            stats.recordFocusCompletion(minutes: 30, at: date.addingTimeInterval(3600), calendar: calendar)
            runner.expectEqual(
                stats.dayStats(for: date, calendar: calendar),
                DayStats(completedFocusSessions: 2, focusMinutes: 55)
            )
        }

        runner.test("stats are separated by calendar day") {
            let calendar = utcCalendar
            let beforeMidnight = calendar.date(
                from: DateComponents(year: 2026, month: 12, day: 31, hour: 23, minute: 59)
            )!
            let afterMidnight = calendar.date(
                from: DateComponents(year: 2027, month: 1, day: 1, hour: 0, minute: 1)
            )!
            var stats = PomodoroStats()

            stats.recordFocusCompletion(minutes: 25, at: beforeMidnight, calendar: calendar)

            runner.expectEqual(stats.dayStats(for: beforeMidnight, calendar: calendar).completedFocusSessions, 1)
            runner.expectEqual(stats.dayStats(for: afterMidnight, calendar: calendar), DayStats())
            runner.expectEqual(PomodoroStats.dayKey(for: beforeMidnight, calendar: calendar), "2026-12-31")
            runner.expectEqual(PomodoroStats.dayKey(for: afterMidnight, calendar: calendar), "2027-01-01")
        }

        runner.test("day key uses the provided calendar timezone") {
            var shanghai = Calendar(identifier: .gregorian)
            shanghai.timeZone = TimeZone(identifier: "Asia/Shanghai")!
            // 2026-12-31 20:00 UTC is 2027-01-01 04:00 in Shanghai.
            let instant = utcCalendar.date(
                from: DateComponents(year: 2026, month: 12, day: 31, hour: 20)
            )!

            runner.expectEqual(PomodoroStats.dayKey(for: instant, calendar: utcCalendar), "2026-12-31")
            runner.expectEqual(PomodoroStats.dayKey(for: instant, calendar: shanghai), "2027-01-01")
        }

        runner.test("stats Codable round trip") {
            let calendar = utcCalendar
            let date = calendar.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 10))!
            var stats = PomodoroStats()
            stats.recordFocusCompletion(minutes: 25, at: date, calendar: calendar)

            let data = try JSONEncoder().encode(stats)
            let decoded = try JSONDecoder().decode(PomodoroStats.self, from: data)

            runner.expectEqual(decoded, stats)
        }

        runner.test("stats store round trip") {
            let defaults = makeDefaults()
            let store = PomodoroStatsStore(defaults: defaults, key: "test.stats")
            runner.expectEqual(store.load(), PomodoroStats())

            let calendar = utcCalendar
            let date = calendar.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 10))!
            var stats = PomodoroStats()
            stats.recordFocusCompletion(minutes: 25, at: date, calendar: calendar)
            store.save(stats)

            let reloaded = PomodoroStatsStore(defaults: defaults, key: "test.stats").load()
            runner.expectEqual(reloaded, stats)
        }

        runner.test("stats store falls back to empty on corrupt data") {
            let defaults = makeDefaults()
            defaults.set(Data("not json".utf8), forKey: "test.stats")

            let store = PomodoroStatsStore(defaults: defaults, key: "test.stats")

            runner.expectEqual(store.load(), PomodoroStats())
        }
    }
}
