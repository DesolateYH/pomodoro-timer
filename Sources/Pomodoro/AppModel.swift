import Combine
import Foundation
import PomodoroCore
import SwiftUI

/// App-facing view model. Wraps `PomodoroCore`'s engine with a ticking timer,
/// persistence, sound and reminder delivery.
final class AppModel: NSObject, ObservableObject {
    @Published private(set) var phase: PomodoroPhase
    @Published private(set) var status: PomodoroStatus
    @Published private(set) var remaining: TimeInterval
    @Published private(set) var total: TimeInterval
    @Published private(set) var focusesInCycle: Int
    @Published private(set) var settings: PomodoroSettings
    @Published private(set) var stats: PomodoroStats
    @Published private(set) var todayStats: DayStats
    @Published var showingSettings = false
    @Published var notificationPermission: NotificationPermissionState = .unknown

    /// Called when the popover should be opened from outside (notification click,
    /// fallback alert button).
    var onOpenRequested: (() -> Void)?

    private let engine: PomodoroEngine
    private let settingsStore: PomodoroSettingsStore
    private let statsStore: PomodoroStatsStore
    private let notificationManager: NotificationManager
    private let dateProvider: () -> Date
    private var ticker: Timer?
    private var currentDayKey: String

    init(
        settingsStore: PomodoroSettingsStore = PomodoroSettingsStore(),
        statsStore: PomodoroStatsStore = PomodoroStatsStore(),
        dateProvider: @escaping () -> Date = Date.init,
        notificationManager: NotificationManager = NotificationManager()
    ) {
        let engine = PomodoroEngine(settings: settingsStore.load())
        let stats = statsStore.load()
        let now = dateProvider()

        self.engine = engine
        self.settingsStore = settingsStore
        self.statsStore = statsStore
        self.dateProvider = dateProvider
        self.notificationManager = notificationManager
        self.phase = engine.phase
        self.status = engine.status
        self.remaining = engine.remaining
        self.total = engine.total
        self.focusesInCycle = engine.focusesInCycle
        self.settings = engine.settings
        self.stats = stats
        self.currentDayKey = PomodoroStats.dayKey(for: now)
        self.todayStats = stats.dayStats(for: now)

        super.init()

        notificationManager.onOpenRequested = { [weak self] in
            self?.onOpenRequested?()
        }
        notificationManager.onPermissionChanged = { [weak self] state in
            self?.notificationPermission = state
        }
    }

    deinit {
        ticker?.invalidate()
    }

    var progress: Double {
        guard total > 0 else { return 0 }
        return min(1, max(0, 1 - remaining / total))
    }

    var canReset: Bool {
        status != .idle || remaining < total - 0.0001
    }

    // MARK: - Ticker

    func startTicker() {
        guard ticker == nil else { return }
        let timer = Timer(
            timeInterval: 0.25,
            target: self,
            selector: #selector(handleTick),
            userInfo: nil,
            repeats: true
        )
        RunLoop.main.add(timer, forMode: .common)
        ticker = timer
    }

    func stopTicker() {
        ticker?.invalidate()
        ticker = nil
    }

    @objc private func handleTick() {
        let now = dateProvider()
        let dayKey = PomodoroStats.dayKey(for: now)
        if dayKey != currentDayKey {
            currentDayKey = dayKey
            todayStats = stats.dayStats(for: now)
        }

        if let completion = engine.tick(now: now) {
            handleCompletion(completion)
        }
        syncFromEngine()
    }

    private func handleCompletion(_ completion: SessionCompletion) {
        if completion.completedPhase == .focus {
            let minutes = Int((completion.plannedDuration / 60).rounded())
            stats.recordFocusCompletion(minutes: minutes, at: completion.date)
            statsStore.save(stats)
            todayStats = stats.dayStats(for: completion.date)
        }

        SoundPlayer.play(settings.sound)
        let copy = PomodoroReminder.copy(for: completion, settings: settings)
        notificationManager.deliver(copy)
    }

    private func syncFromEngine() {
        if phase != engine.phase { phase = engine.phase }
        if status != engine.status { status = engine.status }
        if remaining != engine.remaining { remaining = engine.remaining }
        if total != engine.total { total = engine.total }
        if focusesInCycle != engine.focusesInCycle { focusesInCycle = engine.focusesInCycle }
        if settings != engine.settings { settings = engine.settings }
    }

    // MARK: - Timer controls

    func toggleTimer() {
        let wasRunning = engine.status == .running
        engine.toggle(now: dateProvider())
        if !wasRunning {
            // Ask for notification permission the first time a timer starts, so
            // the system prompt has clear context and does not ambush app launch.
            notificationManager.requestAuthorization()
        }
        syncFromEngine()
    }

    func resetTimer() {
        engine.reset()
        syncFromEngine()
    }

    func skipPhase() {
        engine.skip()
        syncFromEngine()
    }

    func selectPhase(_ newPhase: PomodoroPhase) {
        engine.selectPhase(newPhase)
        syncFromEngine()
    }

    // MARK: - Settings

    func setSetting<Value>(_ keyPath: WritableKeyPath<PomodoroSettings, Value>, to value: Value) {
        var updated = settings
        updated[keyPath: keyPath] = value
        apply(updated)
    }

    func binding<Value>(_ keyPath: WritableKeyPath<PomodoroSettings, Value>) -> Binding<Value> {
        Binding(
            get: { [weak self] in
                self?.settings[keyPath: keyPath] ?? PomodoroSettings.default[keyPath: keyPath]
            },
            set: { [weak self] newValue in
                self?.setSetting(keyPath, to: newValue)
            }
        )
    }

    private func apply(_ newSettings: PomodoroSettings) {
        let normalized = newSettings.clamped()
        guard normalized != settings else { return }
        settingsStore.save(normalized)
        engine.updateSettings(normalized)
        syncFromEngine()
    }

    // MARK: - Notifications & sound

    func prepareNotifications() {
        notificationManager.configure()
    }

    func refreshNotificationPermission() {
        notificationManager.refreshPermission()
    }

    func playPreviewSound() {
        SoundPlayer.play(settings.sound)
    }

    func sendTestReminder() {
        playPreviewSound()
        let body: String
        if settings.sound == .none {
            body = "计时结束时，你会收到这样的提醒。提示音当前为静音，可在上方选择其他提示音。"
        } else {
            body = "计时结束时，你会收到这样的提醒，并播放「\(settings.sound.title)」提示音。"
        }
        notificationManager.deliver(ReminderCopy(title: "番茄钟测试提醒", body: body))
    }

    func openNotificationSettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension") else {
            return
        }
        NSWorkspace.shared.open(url)
    }
}
