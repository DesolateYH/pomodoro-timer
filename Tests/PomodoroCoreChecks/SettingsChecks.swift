import Foundation
import PomodoroCore

private func makeDefaults() -> UserDefaults {
    let suiteName = "PomodoroCoreChecks.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suiteName)!
    defaults.removePersistentDomain(forName: suiteName)
    return defaults
}

func runSettingsChecks(_ runner: CheckRunner) {
    runner.suite("PomodoroSettings & stores") {
        runner.test("default settings match the classic pomodoro") {
            let settings = PomodoroSettings.default

            runner.expectEqual(settings.focusMinutes, 25)
            runner.expectEqual(settings.shortBreakMinutes, 5)
            runner.expectEqual(settings.longBreakMinutes, 15)
            runner.expectEqual(settings.longBreakInterval, 4)
            runner.expectTrue(settings.autoStartBreaks)
            runner.expectFalse(settings.autoStartFocus)
            runner.expectEqual(settings.sound, .glass)
        }

        runner.test("clamping uses inclusive bounds") {
            let low = PomodoroSettings(
                focusMinutes: 0,
                shortBreakMinutes: -3,
                longBreakMinutes: 0,
                longBreakInterval: 0
            ).clamped()
            runner.expectEqual(low.focusMinutes, 1)
            runner.expectEqual(low.shortBreakMinutes, 1)
            runner.expectEqual(low.longBreakMinutes, 1)
            runner.expectEqual(low.longBreakInterval, 2)

            let high = PomodoroSettings(
                focusMinutes: 91,
                shortBreakMinutes: 61,
                longBreakMinutes: 121,
                longBreakInterval: 9
            ).clamped()
            runner.expectEqual(high.focusMinutes, 90)
            runner.expectEqual(high.shortBreakMinutes, 60)
            runner.expectEqual(high.longBreakMinutes, 120)
            runner.expectEqual(high.longBreakInterval, 8)

            let atBounds = PomodoroSettings(
                focusMinutes: 90,
                shortBreakMinutes: 60,
                longBreakMinutes: 120,
                longBreakInterval: 8
            )
            runner.expectEqual(atBounds.clamped(), atBounds)

            let valid = PomodoroSettings(
                focusMinutes: 45,
                shortBreakMinutes: 10,
                longBreakMinutes: 25,
                longBreakInterval: 3
            )
            runner.expectEqual(valid.clamped(), valid)
        }

        runner.test("minutes and durations per phase") {
            let settings = PomodoroSettings(
                focusMinutes: 25,
                shortBreakMinutes: 5,
                longBreakMinutes: 15
            )

            runner.expectEqual(settings.minutes(for: .focus), 25)
            runner.expectEqual(settings.minutes(for: .shortBreak), 5)
            runner.expectEqual(settings.minutes(for: .longBreak), 15)
            runner.expectClose(settings.duration(for: .focus), 1500)
            runner.expectClose(settings.duration(for: .shortBreak), 300)
            runner.expectClose(settings.duration(for: .longBreak), 900)
        }

        runner.test("sound options expose titles and system sound names") {
            runner.expectEqual(PomodoroSound.glass.title, "清脆")
            runner.expectEqual(PomodoroSound.purr.title, "柔和")
            runner.expectEqual(PomodoroSound.ping.title, "明亮")
            runner.expectEqual(PomodoroSound.none.title, "静音")

            runner.expectEqual(PomodoroSound.glass.systemSoundName, "Glass")
            runner.expectEqual(PomodoroSound.purr.systemSoundName, "Purr")
            runner.expectEqual(PomodoroSound.ping.systemSoundName, "Ping")
            runner.expectNil(PomodoroSound.none.systemSoundName)

            runner.expectEqual(Set(PomodoroSound.allCases), Set([PomodoroSound.glass, .purr, .ping, .none]))
        }

        runner.test("phase titles") {
            runner.expectEqual(PomodoroPhase.focus.title, "专注")
            runner.expectEqual(PomodoroPhase.shortBreak.title, "短休息")
            runner.expectEqual(PomodoroPhase.longBreak.title, "长休息")
        }

        runner.test("decoding partial JSON falls back to defaults") {
            let json = #"{"focusMinutes": 30, "autoStartFocus": true}"#
            let decoded = try JSONDecoder().decode(PomodoroSettings.self, from: Data(json.utf8))

            runner.expectEqual(
                decoded,
                PomodoroSettings(
                    focusMinutes: 30,
                    shortBreakMinutes: 5,
                    longBreakMinutes: 15,
                    longBreakInterval: 4,
                    autoStartBreaks: true,
                    autoStartFocus: true,
                    sound: .glass
                )
            )
        }

        runner.test("settings Codable round trip") {
            let settings = PomodoroSettings(
                focusMinutes: 50,
                shortBreakMinutes: 10,
                longBreakMinutes: 25,
                longBreakInterval: 3,
                autoStartBreaks: false,
                autoStartFocus: true,
                sound: .purr
            )

            let data = try JSONEncoder().encode(settings)
            let decoded = try JSONDecoder().decode(PomodoroSettings.self, from: data)

            runner.expectEqual(decoded, settings)
        }

        runner.test("settings store round trip") {
            let defaults = makeDefaults()
            let store = PomodoroSettingsStore(defaults: defaults, key: "test.settings")
            runner.expectEqual(store.load(), .default)

            let custom = PomodoroSettings(
                focusMinutes: 50,
                shortBreakMinutes: 10,
                longBreakMinutes: 25,
                longBreakInterval: 3,
                autoStartBreaks: false,
                autoStartFocus: true,
                sound: .ping
            )
            store.save(custom)

            let reloaded = PomodoroSettingsStore(defaults: defaults, key: "test.settings").load()
            runner.expectEqual(reloaded, custom)
        }

        runner.test("settings store clamps values loaded from disk") {
            let defaults = makeDefaults()
            let raw = #"""
            {
              "focusMinutes": 200,
              "shortBreakMinutes": 0,
              "longBreakMinutes": 500,
              "longBreakInterval": 99,
              "autoStartBreaks": false,
              "autoStartFocus": true,
              "sound": "purr"
            }
            """#
            defaults.set(Data(raw.utf8), forKey: "test.settings")

            let store = PomodoroSettingsStore(defaults: defaults, key: "test.settings")
            let loaded = store.load()

            runner.expectEqual(loaded.focusMinutes, 90)
            runner.expectEqual(loaded.shortBreakMinutes, 1)
            runner.expectEqual(loaded.longBreakMinutes, 120)
            runner.expectEqual(loaded.longBreakInterval, 8)
            runner.expectFalse(loaded.autoStartBreaks)
            runner.expectTrue(loaded.autoStartFocus)
            runner.expectEqual(loaded.sound, .purr)
        }

        runner.test("settings store clamps values on save") {
            let defaults = makeDefaults()
            let key = "test.settings"
            let store = PomodoroSettingsStore(defaults: defaults, key: key)

            store.save(PomodoroSettings(focusMinutes: 999, shortBreakMinutes: -1))

            let data = defaults.data(forKey: key) ?? Data()
            let decoded = try JSONDecoder().decode(PomodoroSettings.self, from: data)
            runner.expectEqual(decoded.focusMinutes, 90)
            runner.expectEqual(decoded.shortBreakMinutes, 1)
        }

        runner.test("settings store falls back to defaults on corrupt data") {
            let defaults = makeDefaults()
            defaults.set(Data("not json".utf8), forKey: "test.settings")

            let store = PomodoroSettingsStore(defaults: defaults, key: "test.settings")

            runner.expectEqual(store.load(), .default)
        }
    }
}
