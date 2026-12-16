import AppKit
import Foundation
import PomodoroCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var model: AppModel!
    private var statusBarController: StatusBarController!
    private let defaults = UserDefaults.standard

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        installMainMenu()

        let model = AppModel()
        self.model = model
        let statusBarController = StatusBarController(model: model)
        self.statusBarController = statusBarController
        model.onOpenRequested = { [weak statusBarController] in
            statusBarController?.showPopover()
        }

        model.startTicker()
        model.prepareNotifications()

        // Open the popover on the very first launch so the menu bar app is easy
        // to discover (there is no Dock icon).
        let hasLaunchedKey = "pomodoro.hasLaunchedBefore"
        if !defaults.bool(forKey: hasLaunchedKey) {
            defaults.set(true, forKey: hasLaunchedKey)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak statusBarController] in
                statusBarController?.showPopover()
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        model?.stopTicker()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    /// Opening the app again while it is already running (Finder, Launchpad,
    /// `open -a`) brings the panel back, even if the menu bar icon is hidden.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        statusBarController?.showPopover()
        return false
    }

    private func installMainMenu() {
        let mainMenu = NSMenu()
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)

        let appMenu = NSMenu(title: "番茄钟")
        appMenu.addItem(
            withTitle: "关于番茄钟",
            action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)),
            keyEquivalent: ""
        )
        appMenu.addItem(.separator())
        appMenu.addItem(
            withTitle: "隐藏番茄钟",
            action: #selector(NSApplication.hide(_:)),
            keyEquivalent: "h"
        )
        appMenu.addItem(.separator())
        appMenu.addItem(
            withTitle: "退出番茄钟",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        appMenuItem.submenu = appMenu
        NSApp.mainMenu = mainMenu
    }
}
