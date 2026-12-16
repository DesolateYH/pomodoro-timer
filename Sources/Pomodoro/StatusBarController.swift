import AppKit
import Combine
import PomodoroCore
import SwiftUI

/// Owns the menu bar item and the popover anchored below it.
final class StatusBarController: NSObject, NSPopoverDelegate, NSMenuDelegate {
    private let model: AppModel
    private let statusItem: NSStatusItem
    private let popover: NSPopover
    private let floatingController: FloatingPanelController
    private var cancellables = Set<AnyCancellable>()

    private lazy var contextMenu: NSMenu = {
        let menu = NSMenu()
        menu.autoenablesItems = false

        let openItem = NSMenuItem(title: "打开番茄钟", action: #selector(openFromContextMenu), keyEquivalent: "")
        openItem.target = self
        menu.addItem(openItem)

        let toggleItem = NSMenuItem(title: "开始 / 暂停", action: #selector(toggleFromContextMenu), keyEquivalent: "")
        toggleItem.target = self
        menu.addItem(toggleItem)

        let skipItem = NSMenuItem(title: "跳到下一阶段", action: #selector(skipFromContextMenu), keyEquivalent: "")
        skipItem.target = self
        menu.addItem(skipItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "退出番茄钟", action: #selector(quitFromContextMenu), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
        return menu
    }()

    init(model: AppModel) {
        self.model = model
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.popover = NSPopover()
        self.floatingController = FloatingPanelController(model: model)
        super.init()

        configurePopover()
        configureStatusItem()
        bindModel()
    }

    // MARK: - Setup

    private func configureStatusItem() {
        guard let button = statusItem.button else { return }
        button.target = self
        button.action = #selector(statusItemClicked(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.imagePosition = .imageLeading
        // Match the system menu bar clock's size and weight so the countdown
        // reads like a native menu bar item.
        let clockSize = NSFont.menuBarFont(ofSize: 0).pointSize
        button.font = NSFont.monospacedDigitSystemFont(ofSize: clockSize, weight: .medium)
    }

    /// Attributed countdown text. A half-point downward baseline nudge optically
    /// centers the digits: cap height has no descender, so a plain title sits a
    /// little high inside the status item.
    private lazy var countdownAttributes: [NSAttributedString.Key: Any] = {
        let clockSize = NSFont.menuBarFont(ofSize: 0).pointSize
        return [
            .font: NSFont.monospacedDigitSystemFont(ofSize: clockSize, weight: .medium),
            .foregroundColor: NSColor.labelColor,
            .baselineOffset: -0.5,
        ]
    }()

    private func configurePopover() {
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
        popover.contentSize = AppMetrics.popoverSize
        popover.contentViewController = NSHostingController(rootView: ContentView(model: model))
    }

    private func bindModel() {
        // Use the values delivered by the publishers: @Published emits new values
        // before the stored properties are updated, so reading `model` inside the
        // sink would see stale data.
        model.$phase
            .combineLatest(model.$status, model.$remaining) { phase, status, remaining in
                (phase, status, remaining)
            }
            .sink { [weak self] snapshot in
                self?.updateStatusItem(
                    phase: snapshot.0,
                    status: snapshot.1,
                    remaining: snapshot.2
                )
            }
            .store(in: &cancellables)
    }

    private func updateStatusItem(phase: PomodoroPhase, status: PomodoroStatus, remaining: TimeInterval) {
        guard let button = statusItem.button else { return }
        let time = PomodoroFormat.time(remaining)

        // Stay compact so the item survives a crowded menu bar / the notch:
        // idle shows just the tomato (34 pt), active shows just the countdown (58 pt).
        if status == .idle {
            button.image = TomatoStatusIcon.image
            button.title = ""
        } else {
            button.image = nil
            button.attributedTitle = NSAttributedString(
                string: time,
                attributes: countdownAttributes
            )
        }

        let stateText: String
        switch status {
        case .idle:
            stateText = "待开始"
        case .running:
            stateText = "进行中"
        case .paused:
            stateText = "已暂停"
        }
        button.toolTip = "番茄钟 · \(phase.title) \(time)（\(stateText)）"
        button.setAccessibilityLabel("番茄钟，\(phase.title) \(time)，\(stateText)")
    }

    // MARK: - Popover

    @objc private func statusItemClicked(_ sender: Any?) {
        if let event = NSApp.currentEvent,
           event.type == .rightMouseUp || event.modifierFlags.contains(.control) {
            showContextMenu()
            return
        }
        if popover.isShown {
            closePopover()
        } else {
            showPopover()
        }
    }

    private func showContextMenu() {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            closePopover()
        }
        floatingController.close()
        contextMenu.delegate = self
        statusItem.menu = contextMenu
        button.performClick(nil)
    }

    func menuDidClose(_ menu: NSMenu) {
        statusItem.menu = nil
        statusItem.button?.highlight(false)
    }

    @objc private func openFromContextMenu() {
        // Let the menu finish closing before anchoring the popover to the status item.
        DispatchQueue.main.async { [weak self] in
            self?.showPopover()
        }
    }

    @objc private func toggleFromContextMenu() {
        model.toggleTimer()
    }

    @objc private func skipFromContextMenu() {
        model.skipPhase()
    }

    @objc private func quitFromContextMenu() {
        NSApp.terminate(nil)
    }

    func showPopover() {
        // The system can tuck a status item into the menu bar overflow area when
        // space is tight. Its window still exists then, but is no longer visible
        // on screen; anchoring a popover to it would misplace or immediately
        // dismiss the panel, so fall back to a floating panel in the corner.
        let button = statusItem.button
        let isAnchorVisible = button?.window.map {
            $0.isVisible && $0.occlusionState.contains(.visible)
        } ?? false

        guard isAnchorVisible, let button else {
            popover.performClose(nil)
            floatingController.show()
            model.refreshNotificationPermission()
            return
        }
        NSApp.activate(ignoringOtherApps: true)
        floatingController.close()
        guard !popover.isShown else { return }

        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
        button.highlight(true)
        model.refreshNotificationPermission()
    }

    func closePopover() {
        popover.performClose(nil)
    }

    func popoverDidClose(_ notification: Notification) {
        statusItem.button?.highlight(false)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
            guard let self, !self.popover.isShown else { return }
            self.model.showingSettings = false
        }
    }
}
