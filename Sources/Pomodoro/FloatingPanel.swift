import AppKit
import SwiftUI

final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

/// Borderless floating fallback used when the status item itself is unavailable
/// (for example when the menu bar is full and macOS tucked the icon into its
/// overflow area). Keeps notification clicks and "open again" working.
final class FloatingPanelController {
    private let model: AppModel
    private var panel: FloatingPanel?
    private var globalMonitor: Any?
    private var localMonitor: Any?

    init(model: AppModel) {
        self.model = model
    }

    var isVisible: Bool {
        panel?.isVisible == true
    }

    func show() {
        let panel = ensurePanel()
        position(panel)
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        installMonitors()
    }

    func close() {
        guard let panel, panel.isVisible else { return }
        panel.orderOut(nil)
        removeMonitors()
    }

    private func ensurePanel() -> FloatingPanel {
        if let panel { return panel }

        let panel = FloatingPanel(
            contentRect: NSRect(
                x: 0,
                y: 0,
                width: AppMetrics.popoverWidth,
                height: AppMetrics.popoverHeight
            ),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .floating
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let hosting = NSHostingView(rootView: ContentView(model: model))
        hosting.frame = NSRect(
            x: 0,
            y: 0,
            width: AppMetrics.popoverWidth,
            height: AppMetrics.popoverHeight
        )
        hosting.autoresizingMask = [.width, .height]
        hosting.wantsLayer = true
        hosting.layer?.cornerRadius = 16
        hosting.layer?.masksToBounds = true
        hosting.layer?.borderWidth = 1
        hosting.layer?.borderColor = NSColor.separatorColor.withAlphaComponent(0.3).cgColor
        panel.contentView = hosting

        self.panel = panel
        return panel
    }

    private func position(_ panel: FloatingPanel) {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) }
            ?? NSScreen.main
            ?? NSScreen.screens.first
        guard let visible = screen?.visibleFrame else { return }
        let size = panel.frame.size
        // Centered under the menu bar, like the popover, and clear of the
        // top-right area where system notification banners appear.
        let x = visible.midX - size.width / 2
        let y = visible.maxY - size.height - 12
        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }

    private func installMonitors() {
        removeMonitors()
        let mouseMask: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown]

        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: mouseMask) { [weak self] _ in
            DispatchQueue.main.async {
                self?.close()
            }
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: mouseMask.union(.keyDown)) { [weak self] event in
            guard let self, let panel = self.panel, panel.isVisible else { return event }
            if event.type == .keyDown {
                if event.keyCode == 53 { // Escape
                    self.close()
                    return nil
                }
                return event
            }
            if event.window !== panel {
                self.close()
            }
            return event
        }
    }

    private func removeMonitors() {
        if let globalMonitor {
            NSEvent.removeMonitor(globalMonitor)
            self.globalMonitor = nil
        }
        if let localMonitor {
            NSEvent.removeMonitor(localMonitor)
            self.localMonitor = nil
        }
    }
}
