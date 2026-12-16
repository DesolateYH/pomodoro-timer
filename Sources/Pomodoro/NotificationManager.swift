import AppKit
import Foundation
import PomodoroCore
import UserNotifications

enum NotificationPermissionState: Equatable {
    case unknown
    case notDetermined
    case authorized
    case denied
}

/// Delivers completion reminders as system notifications, falling back to a
/// regular alert when notifications are unavailable or denied.
final class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    var onOpenRequested: (() -> Void)?
    var onPermissionChanged: ((NotificationPermissionState) -> Void)?

    /// `UNUserNotificationCenter` requires a real `.app` bundle. When the raw
    /// executable is launched (for example via `swift run`), skip it entirely.
    private let isBundledApp: Bool

    override init() {
        let bundle = Bundle.main
        isBundledApp = bundle.bundleIdentifier != nil && bundle.bundleURL.pathExtension == "app"
        super.init()
    }

    // MARK: - Permission

    /// Installs the delegate and reads the current permission without prompting.
    /// Authorization is requested later, in context when the user first starts a timer.
    func configure() {
        guard isBundledApp else {
            report(.denied)
            return
        }

        UNUserNotificationCenter.current().delegate = self
        refreshPermission()
    }

    /// Asks for notification permission if it has not been decided yet. Safe to
    /// call repeatedly: the system only prompts while the status is undetermined.
    func requestAuthorization() {
        guard isBundledApp else {
            report(.denied)
            return
        }

        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { [weak self] _, _ in
            self?.refreshPermission()
        }
    }

    func refreshPermission() {
        guard isBundledApp else {
            report(.denied)
            return
        }

        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            let state: NotificationPermissionState
            switch settings.authorizationStatus {
            case .authorized, .provisional, .ephemeral:
                state = .authorized
            case .denied:
                state = .denied
            case .notDetermined:
                state = .notDetermined
            @unknown default:
                state = .notDetermined
            }
            self?.report(state)
        }
    }

    private func report(_ state: NotificationPermissionState) {
        DispatchQueue.main.async { [weak self] in
            self?.onPermissionChanged?(state)
        }
    }

    // MARK: - Delivery

    func deliver(_ copy: ReminderCopy) {
        guard isBundledApp else {
            showFallbackAlert(copy)
            return
        }

        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            switch settings.authorizationStatus {
            case .authorized, .provisional, .ephemeral:
                self?.post(copy)
            case .notDetermined:
                UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
                    if granted {
                        self?.post(copy)
                    } else {
                        self?.showFallbackAlert(copy)
                    }
                    self?.refreshPermission()
                }
            case .denied:
                self?.showFallbackAlert(copy)
            @unknown default:
                self?.showFallbackAlert(copy)
            }
        }
    }

    private func post(_ copy: ReminderCopy) {
        let content = UNMutableNotificationContent()
        content.title = copy.title
        content.body = copy.body
        // The app plays the user's chosen chime itself, so the banner stays silent.
        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request) { [weak self] error in
            if error != nil {
                self?.showFallbackAlert(copy)
            }
        }
    }

    private func showFallbackAlert(_ copy: ReminderCopy) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            NSApp.activate(ignoringOtherApps: true)
            let alert = NSAlert()
            alert.messageText = copy.title
            alert.informativeText = copy.body
            alert.alertStyle = .informational
            alert.addButton(withTitle: "知道了")
            alert.addButton(withTitle: "打开番茄钟")
            let response = alert.runModal()
            if response == .alertSecondButtonReturn {
                self.onOpenRequested?()
            }
        }
    }

    // MARK: - UNUserNotificationCenterDelegate

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        if response.actionIdentifier == UNNotificationDefaultActionIdentifier {
            DispatchQueue.main.async { [weak self] in
                self?.onOpenRequested?()
            }
        }
        completionHandler()
    }
}
