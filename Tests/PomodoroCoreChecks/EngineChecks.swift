import Foundation
import PomodoroCore

private let origin = Date(timeIntervalSince1970: 1_700_000_000)

private func at(_ seconds: TimeInterval) -> Date {
    origin.addingTimeInterval(seconds)
}

private func makeSettings(
    focus: Int = 25,
    short: Int = 5,
    long: Int = 15,
    interval: Int = 4,
    autoBreaks: Bool = false,
    autoFocus: Bool = false,
    sound: PomodoroSound = .glass
) -> PomodoroSettings {
    PomodoroSettings(
        focusMinutes: focus,
        shortBreakMinutes: short,
        longBreakMinutes: long,
        longBreakInterval: interval,
        autoStartBreaks: autoBreaks,
        autoStartFocus: autoFocus,
        sound: sound
    )
}

func runEngineChecks(_ runner: CheckRunner) {
    runner.suite("PomodoroEngine") {
        runner.test("initial state is idle focus at full duration") {
            let engine = PomodoroEngine(settings: makeSettings())

            runner.expectEqual(engine.phase, .focus)
            runner.expectEqual(engine.status, .idle)
            runner.expectClose(engine.remaining, 1500)
            runner.expectClose(engine.total, 1500)
            runner.expectEqual(engine.focusesInCycle, 0)
            runner.expectClose(engine.progress, 0)
            runner.expectFalse(engine.isRunning)
            runner.expectFalse(engine.canReset)
        }

        runner.test("ticking while idle does nothing") {
            let engine = PomodoroEngine(settings: makeSettings())

            runner.expectNil(engine.tick(now: at(500)))
            runner.expectClose(engine.remaining, 1500)
            runner.expectEqual(engine.status, .idle)
        }

        runner.test("start runs and tick updates remaining without drift") {
            let engine = PomodoroEngine(settings: makeSettings())

            engine.start(now: at(0))
            runner.expectEqual(engine.status, .running)
            runner.expectTrue(engine.isRunning)

            runner.expectNil(engine.tick(now: at(10)))
            runner.expectClose(engine.remaining, 1490)
            runner.expectClose(engine.progress, 10.0 / 1500.0)

            runner.expectNil(engine.tick(now: at(10.5)))
            runner.expectClose(engine.remaining, 1489.5)
            runner.expectTrue(engine.canReset)
        }

        runner.test("start is ignored while already running") {
            let engine = PomodoroEngine(settings: makeSettings())

            engine.start(now: at(0))
            runner.expectNil(engine.tick(now: at(100)))
            engine.start(now: at(100))
            runner.expectNil(engine.tick(now: at(110)))
            runner.expectClose(engine.remaining, 1390)
        }

        runner.test("pause freezes remaining and resume continues") {
            let engine = PomodoroEngine(settings: makeSettings())

            engine.start(now: at(0))
            runner.expectNil(engine.tick(now: at(60)))
            engine.pause(now: at(60.5))
            runner.expectEqual(engine.status, .paused)
            runner.expectClose(engine.remaining, 1439.5)

            runner.expectNil(engine.tick(now: at(600)))
            runner.expectClose(engine.remaining, 1439.5)

            engine.toggle(now: at(600))
            runner.expectEqual(engine.status, .running)
            runner.expectNil(engine.tick(now: at(610)))
            runner.expectClose(engine.remaining, 1429.5)
        }

        runner.test("toggle cycles idle → running → paused → running") {
            let engine = PomodoroEngine(settings: makeSettings())

            engine.toggle(now: at(5))
            runner.expectEqual(engine.status, .running)

            engine.toggle(now: at(6))
            runner.expectEqual(engine.status, .paused)

            engine.toggle(now: at(7))
            runner.expectEqual(engine.status, .running)
        }

        runner.test("resuming paused session with fractional remaining completes on time") {
            let engine = PomodoroEngine(settings: makeSettings(focus: 1, short: 1))

            engine.start(now: at(0))
            engine.pause(now: at(59.5))
            runner.expectClose(engine.remaining, 0.5)
            runner.expectNil(engine.tick(now: at(500)))

            engine.toggle(now: at(500))
            runner.expectNil(engine.tick(now: at(500.25)))
            runner.expectClose(engine.remaining, 0.25)

            let completion = engine.tick(now: at(500.5))
            runner.expectEqual(completion?.completedPhase, .focus)
        }

        runner.test("pause at or after deadline leaves timer running so completion still fires") {
            let engine = PomodoroEngine(settings: makeSettings())

            engine.start(now: at(0))
            engine.pause(now: at(1500))
            runner.expectEqual(engine.status, .running)

            let completion = engine.tick(now: at(1500))
            runner.expectEqual(completion?.completedPhase, .focus)
            runner.expectEqual(completion?.nextPhase, .shortBreak)
        }

        runner.test("focus completion moves to short break and auto-starts break by default") {
            let engine = PomodoroEngine(
                settings: makeSettings(focus: 1, short: 3, long: 5, autoBreaks: true, autoFocus: false)
            )

            engine.start(now: at(0))
            runner.expectNil(engine.tick(now: at(59)))

            let focusDone = engine.tick(now: at(60))
            runner.expectEqual(
                focusDone,
                SessionCompletion(
                    completedPhase: .focus,
                    nextPhase: .shortBreak,
                    plannedDuration: 60,
                    date: at(60),
                    autoStarted: true,
                    completedFocusesInCycle: 1
                )
            )
            runner.expectEqual(engine.phase, .shortBreak)
            runner.expectEqual(engine.status, .running)
            runner.expectClose(engine.total, 180)
            runner.expectClose(engine.remaining, 180)
            runner.expectEqual(engine.focusesInCycle, 1)

            runner.expectNil(engine.tick(now: at(61)))
            runner.expectClose(engine.remaining, 179)

            let breakDone = engine.tick(now: at(241))
            runner.expectEqual(
                breakDone,
                SessionCompletion(
                    completedPhase: .shortBreak,
                    nextPhase: .focus,
                    plannedDuration: 180,
                    date: at(241),
                    autoStarted: false,
                    completedFocusesInCycle: 1
                )
            )
            runner.expectEqual(engine.phase, .focus)
            runner.expectEqual(engine.status, .idle)
            runner.expectClose(engine.total, 60)
            runner.expectClose(engine.remaining, 60)
            runner.expectEqual(engine.focusesInCycle, 1)
        }

        runner.test("disabling auto-start breaks leaves break idle") {
            let engine = PomodoroEngine(settings: makeSettings(focus: 1, short: 2, autoBreaks: false))

            engine.start(now: at(0))
            let done = engine.tick(now: at(60))

            runner.expectEqual(done?.nextPhase, .shortBreak)
            runner.expectEqual(done?.autoStarted, false)
            runner.expectEqual(engine.phase, .shortBreak)
            runner.expectEqual(engine.status, .idle)
            runner.expectClose(engine.remaining, 120)
            runner.expectNil(engine.tick(now: at(500)))
        }

        runner.test("auto-start focus runs next focus after break") {
            let engine = PomodoroEngine(
                settings: makeSettings(focus: 1, short: 1, autoBreaks: true, autoFocus: true)
            )

            engine.start(now: at(0))
            let focusDone = engine.tick(now: at(60))
            runner.expectEqual(focusDone?.autoStarted, true)
            runner.expectEqual(engine.phase, .shortBreak)
            runner.expectEqual(engine.status, .running)

            let breakDone = engine.tick(now: at(120))
            runner.expectEqual(breakDone?.completedPhase, .shortBreak)
            runner.expectEqual(breakDone?.nextPhase, .focus)
            runner.expectEqual(breakDone?.autoStarted, true)
            runner.expectEqual(engine.phase, .focus)
            runner.expectEqual(engine.status, .running)

            runner.expectNil(engine.tick(now: at(121)))
            runner.expectClose(engine.remaining, 59)
        }

        runner.test("fourth focus leads to long break and resets cycle after it completes") {
            let engine = PomodoroEngine(settings: makeSettings(focus: 1, short: 1, long: 3, interval: 4))
            var t: TimeInterval = 0

            for index in 1...3 {
                engine.start(now: at(t))
                let result = engine.tick(now: at(t + 60))
                runner.expectEqual(result?.completedPhase, .focus)
                runner.expectEqual(result?.nextPhase, .shortBreak)
                runner.expectEqual(result?.completedFocusesInCycle, index)
                runner.expectEqual(result?.autoStarted, false)
                runner.expectEqual(engine.phase, .shortBreak)
                runner.expectEqual(engine.status, .idle)

                engine.skip()
                runner.expectEqual(engine.phase, .focus)
                t += 100
            }

            engine.start(now: at(t))
            let fourth = engine.tick(now: at(t + 60))
            runner.expectEqual(fourth?.completedPhase, .focus)
            runner.expectEqual(fourth?.nextPhase, .longBreak)
            runner.expectEqual(fourth?.completedFocusesInCycle, 4)
            runner.expectEqual(engine.phase, .longBreak)
            runner.expectEqual(engine.status, .idle)
            runner.expectClose(engine.total, 180)
            runner.expectEqual(engine.focusesInCycle, 4)

            engine.start(now: at(t + 100))
            let longBreakDone = engine.tick(now: at(t + 100 + 180))
            runner.expectEqual(longBreakDone?.completedPhase, .longBreak)
            runner.expectEqual(longBreakDone?.nextPhase, .focus)
            runner.expectEqual(longBreakDone?.autoStarted, false)
            runner.expectEqual(longBreakDone?.completedFocusesInCycle, 0)
            runner.expectEqual(engine.phase, .focus)
            runner.expectEqual(engine.focusesInCycle, 0)
            runner.expectEqual(engine.status, .idle)
        }

        runner.test("late tick completes once and starts next phase from detection time") {
            let engine = PomodoroEngine(settings: makeSettings(focus: 25, short: 5, autoBreaks: true))

            engine.start(now: at(0))
            let late = engine.tick(now: at(3000))
            runner.expectEqual(late?.completedPhase, .focus)
            runner.expectEqual(late?.date, at(3000))
            runner.expectEqual(late?.autoStarted, true)
            runner.expectEqual(engine.phase, .shortBreak)
            runner.expectEqual(engine.status, .running)
            runner.expectClose(engine.remaining, 300)

            runner.expectNil(engine.tick(now: at(3000)))
            runner.expectClose(engine.remaining, 300)

            runner.expectNil(engine.tick(now: at(3299)))
            runner.expectClose(engine.remaining, 1)

            let breakDone = engine.tick(now: at(3300))
            runner.expectEqual(breakDone?.completedPhase, .shortBreak)
            runner.expectEqual(breakDone?.nextPhase, .focus)
        }

        runner.test("skip focus moves to short break idle without counting") {
            let engine = PomodoroEngine(settings: makeSettings())

            engine.start(now: at(86400))
            runner.expectNil(engine.tick(now: at(86430)))
            engine.skip()

            runner.expectEqual(engine.phase, .shortBreak)
            runner.expectEqual(engine.status, .idle)
            runner.expectClose(engine.remaining, 300)
            runner.expectEqual(engine.focusesInCycle, 0)

            engine.skip()
            runner.expectEqual(engine.phase, .focus)
            runner.expectEqual(engine.status, .idle)
            runner.expectClose(engine.remaining, 1500)
        }

        runner.test("skip long break resets cycle progress") {
            let engine = PomodoroEngine(settings: makeSettings(focus: 1, short: 1, long: 2, interval: 2))

            engine.start(now: at(0))
            runner.expectNotNil(engine.tick(now: at(60)))
            engine.skip()

            engine.start(now: at(100))
            let second = engine.tick(now: at(160))
            runner.expectEqual(second?.nextPhase, .longBreak)
            runner.expectEqual(engine.phase, .longBreak)
            runner.expectEqual(engine.focusesInCycle, 2)

            engine.skip()
            runner.expectEqual(engine.phase, .focus)
            runner.expectEqual(engine.focusesInCycle, 0)
            runner.expectEqual(engine.status, .idle)
            runner.expectClose(engine.remaining, 60)
        }

        runner.test("selectPhase is ignored while running and works after pause") {
            let engine = PomodoroEngine(settings: makeSettings())

            engine.start(now: at(0))
            engine.selectPhase(.longBreak)
            runner.expectEqual(engine.phase, .focus)
            runner.expectEqual(engine.status, .running)

            engine.pause(now: at(10))
            engine.selectPhase(.shortBreak)
            runner.expectEqual(engine.phase, .shortBreak)
            runner.expectEqual(engine.status, .idle)
            runner.expectClose(engine.remaining, 300)
        }

        runner.test("selecting current phase while paused is a no-op") {
            let engine = PomodoroEngine(settings: makeSettings())

            engine.start(now: at(0))
            engine.pause(now: at(10))
            engine.selectPhase(.focus)

            runner.expectEqual(engine.status, .paused)
            runner.expectClose(engine.remaining, 1490)
        }

        runner.test("selecting focus after full cycle resets progress") {
            let engine = PomodoroEngine(settings: makeSettings(focus: 1, short: 1, interval: 2))

            engine.start(now: at(0))
            runner.expectNotNil(engine.tick(now: at(60)))
            engine.skip()

            engine.start(now: at(100))
            let second = engine.tick(now: at(160))
            runner.expectEqual(second?.nextPhase, .longBreak)
            runner.expectEqual(engine.phase, .longBreak)
            runner.expectEqual(engine.focusesInCycle, 2)

            engine.selectPhase(.focus)
            runner.expectEqual(engine.phase, .focus)
            runner.expectEqual(engine.focusesInCycle, 0)
            runner.expectEqual(engine.status, .idle)
            runner.expectClose(engine.remaining, 60)
        }

        runner.test("reset restores full duration idle and keeps phase and cycle") {
            let engine = PomodoroEngine(settings: makeSettings(focus: 2, short: 1, interval: 4))

            engine.start(now: at(0))
            runner.expectNotNil(engine.tick(now: at(120)))
            engine.skip()
            engine.start(now: at(200))
            runner.expectNil(engine.tick(now: at(210)))

            engine.reset()
            runner.expectEqual(engine.phase, .focus)
            runner.expectEqual(engine.status, .idle)
            runner.expectClose(engine.remaining, 120)
            runner.expectClose(engine.total, 120)
            runner.expectEqual(engine.focusesInCycle, 1)
            runner.expectFalse(engine.canReset)
            runner.expectNil(engine.tick(now: at(500)))
        }

        runner.test("updateSettings applies immediately when idle") {
            let engine = PomodoroEngine(settings: makeSettings())

            engine.updateSettings(makeSettings(focus: 30, short: 7, long: 20, interval: 5))

            runner.expectEqual(engine.settings.focusMinutes, 30)
            runner.expectClose(engine.total, 1800)
            runner.expectClose(engine.remaining, 1800)
            runner.expectEqual(engine.status, .idle)
        }

        runner.test("updateSettings does not disturb running session but applies to next phase") {
            let engine = PomodoroEngine(settings: makeSettings())

            engine.start(now: at(0))
            runner.expectNil(engine.tick(now: at(10)))
            engine.updateSettings(makeSettings(focus: 30, short: 7, long: 20, interval: 5))

            runner.expectClose(engine.total, 1500)
            runner.expectClose(engine.remaining, 1490)
            runner.expectEqual(engine.status, .running)

            let done = engine.tick(now: at(1500))
            runner.expectEqual(done?.completedPhase, .focus)
            runner.expectClose(done?.plannedDuration ?? -1, 1500)
            runner.expectEqual(engine.phase, .shortBreak)
            runner.expectClose(engine.total, 420)
            runner.expectClose(engine.remaining, 420)
        }

        runner.test("updateSettings while paused keeps session until reset") {
            let engine = PomodoroEngine(settings: makeSettings())

            engine.start(now: at(0))
            engine.pause(now: at(600))
            engine.updateSettings(makeSettings(focus: 30))

            runner.expectEqual(engine.status, .paused)
            runner.expectClose(engine.remaining, 900)
            runner.expectClose(engine.total, 1500)

            engine.reset()
            runner.expectEqual(engine.status, .idle)
            runner.expectClose(engine.total, 1800)
            runner.expectClose(engine.remaining, 1800)
        }

        runner.test("engine clamps out-of-range settings on init and update") {
            let engine = PomodoroEngine(settings: makeSettings(focus: 999, short: 0, long: 500, interval: 1))

            runner.expectEqual(engine.settings.focusMinutes, 90)
            runner.expectEqual(engine.settings.shortBreakMinutes, 1)
            runner.expectEqual(engine.settings.longBreakMinutes, 120)
            runner.expectEqual(engine.settings.longBreakInterval, 2)
            runner.expectClose(engine.total, 5400)
            runner.expectClose(engine.remaining, 5400)

            engine.updateSettings(makeSettings(focus: 0, short: -5, long: 0, interval: 99))
            runner.expectEqual(engine.settings.focusMinutes, 1)
            runner.expectEqual(engine.settings.shortBreakMinutes, 1)
            runner.expectEqual(engine.settings.longBreakMinutes, 1)
            runner.expectEqual(engine.settings.longBreakInterval, 8)
            runner.expectClose(engine.total, 60)
            runner.expectClose(engine.remaining, 60)
        }

        runner.test("shrinking long-break interval clamps cycle progress") {
            let engine = PomodoroEngine(settings: makeSettings(focus: 1, short: 1, interval: 4))
            var t: TimeInterval = 0

            for _ in 0..<3 {
                engine.start(now: at(t))
                runner.expectNotNil(engine.tick(now: at(t + 60)))
                engine.skip()
                t += 100
            }
            runner.expectEqual(engine.phase, .focus)
            runner.expectEqual(engine.focusesInCycle, 3)

            engine.updateSettings(makeSettings(focus: 1, short: 1, interval: 2))
            runner.expectEqual(engine.focusesInCycle, 2)
            runner.expectEqual(engine.phase, .focus)
            runner.expectClose(engine.total, 60)
        }
    }
}
