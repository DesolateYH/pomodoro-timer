import Foundation

/// Drift-free pomodoro state machine.
///
/// The engine owns no timer of its own: callers drive it with `Date` values. While
/// running, it stores an absolute deadline and derives the remaining time from it,
/// so slow ticks or system sleep never make the countdown drift. Every transition is
/// expressed through the methods below and can be tested deterministically.
public final class PomodoroEngine {
    public private(set) var phase: PomodoroPhase
    public private(set) var status: PomodoroStatus
    public private(set) var settings: PomodoroSettings
    public private(set) var remaining: TimeInterval
    public private(set) var total: TimeInterval
    /// Focus sessions completed since the last finished/skipped long break.
    public private(set) var focusesInCycle: Int

    private var endDate: Date?

    public init(settings: PomodoroSettings = .default, phase: PomodoroPhase = .focus) {
        let normalized = settings.clamped()
        self.settings = normalized
        self.phase = phase
        self.status = .idle
        self.focusesInCycle = 0
        let duration = normalized.duration(for: phase)
        self.total = duration
        self.remaining = duration
        self.endDate = nil
    }

    public var isRunning: Bool {
        status == .running
    }

    /// Elapsed fraction of the current session in `0...1`.
    public var progress: Double {
        guard total > 0 else { return 0 }
        return min(1, max(0, 1 - remaining / total))
    }

    public var canReset: Bool {
        status != .idle || remaining < total - 0.0001
    }

    // MARK: - Controls

    public func start(now: Date) {
        guard status != .running else { return }
        status = .running
        endDate = now.addingTimeInterval(max(0, remaining))
    }

    public func pause(now: Date) {
        guard status == .running, let deadline = endDate else { return }
        let timeLeft = deadline.timeIntervalSince(now)
        // If the deadline has already passed, stay running and let the next tick
        // report the completion instead of freezing a finished session at 00:00.
        guard timeLeft > 0 else { return }
        remaining = timeLeft
        status = .paused
        endDate = nil
    }

    public func toggle(now: Date) {
        switch status {
        case .running:
            pause(now: now)
        case .idle, .paused:
            start(now: now)
        }
    }

    /// Advances the running session to `now`. Returns a completion on the tick that
    /// crosses the deadline, `nil` otherwise.
    @discardableResult
    public func tick(now: Date) -> SessionCompletion? {
        guard status == .running, let deadline = endDate else { return nil }
        let timeLeft = deadline.timeIntervalSince(now)
        if timeLeft > 0 {
            remaining = timeLeft
            return nil
        }

        let completedPhase = phase
        let plannedDuration = total
        let nextPhase: PomodoroPhase

        switch completedPhase {
        case .focus:
            focusesInCycle += 1
            if focusesInCycle >= settings.longBreakInterval {
                focusesInCycle = settings.longBreakInterval
                nextPhase = .longBreak
            } else {
                nextPhase = .shortBreak
            }
        case .shortBreak:
            nextPhase = .focus
        case .longBreak:
            focusesInCycle = 0
            nextPhase = .focus
        }

        let autoStarted: Bool
        switch nextPhase {
        case .shortBreak, .longBreak:
            autoStarted = settings.autoStartBreaks
        case .focus:
            autoStarted = settings.autoStartFocus
        }

        phase = nextPhase
        total = settings.duration(for: nextPhase)
        remaining = total
        if autoStarted {
            status = .running
            // Start the next session at the detection time, not the missed
            // deadline, so waking from sleep does not skip a whole break.
            endDate = now.addingTimeInterval(total)
        } else {
            status = .idle
            endDate = nil
        }

        return SessionCompletion(
            completedPhase: completedPhase,
            nextPhase: nextPhase,
            plannedDuration: plannedDuration,
            date: now,
            autoStarted: autoStarted,
            completedFocusesInCycle: focusesInCycle
        )
    }

    /// Stops the current session and restores its full duration.
    public func reset() {
        total = settings.duration(for: phase)
        remaining = total
        status = .idle
        endDate = nil
    }

    /// Moves to the next phase without crediting the current one. Skipping a long
    /// break starts a fresh cycle.
    public func skip() {
        let nextPhase: PomodoroPhase
        switch phase {
        case .focus:
            nextPhase = .shortBreak
        case .shortBreak:
            nextPhase = .focus
        case .longBreak:
            focusesInCycle = 0
            nextPhase = .focus
        }
        phase = nextPhase
        total = settings.duration(for: nextPhase)
        remaining = total
        status = .idle
        endDate = nil
    }

    /// Switches phase while not running. Selecting the current phase is a no-op.
    public func selectPhase(_ newPhase: PomodoroPhase) {
        guard status != .running, newPhase != phase else { return }
        phase = newPhase
        if newPhase == .focus, focusesInCycle >= settings.longBreakInterval {
            focusesInCycle = 0
        }
        total = settings.duration(for: newPhase)
        remaining = total
        status = .idle
        endDate = nil
    }

    /// Applies new settings. Duration changes take effect immediately only when
    /// idle; a running or paused session finishes with the duration it started with.
    public func updateSettings(_ newSettings: PomodoroSettings) {
        let normalized = newSettings.clamped()
        let previousDuration = settings.duration(for: phase)
        let wasIdle = status == .idle

        settings = normalized
        if focusesInCycle > normalized.longBreakInterval {
            focusesInCycle = normalized.longBreakInterval
        }

        let newDuration = normalized.duration(for: phase)
        if wasIdle, newDuration != previousDuration {
            total = newDuration
            remaining = newDuration
        }
    }
}
