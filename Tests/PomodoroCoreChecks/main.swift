import Foundation

let runner = CheckRunner()
print("PomodoroCore checks")
runFormatChecks(runner)
runSettingsChecks(runner)
runReminderChecks(runner)
runStatsChecks(runner)
runEngineChecks(runner)
runner.finish()
