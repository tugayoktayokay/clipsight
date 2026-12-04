import AppKit
import SwiftUI
import Carbon

@main
struct ClipSightMain {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover?
    private var state: AppState!
    private var eventMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        state = AppState()
        state.onClosePopover = { [weak self] in
            self?.closePopover()
        }
        state.onActivityChanged = { [weak self] active in
            self?.updateStatusIcon(active: active)
        }

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        updateStatusIcon(active: false)
        if let button = statusItem.button {
            button.action = #selector(togglePopover(_:))
            button.target = self
        }

        // Global shortcut: Option + Shift + O (keyCode 31 = 'O') -> Screen OCR
        GlobalHotKeyManager.shared.register(
            keyCode: 31,
            modifiers: UInt32(optionKey | shiftKey)
        ) { [weak self] in
            self?.state.runScreenCaptureOCR()
        }

        // Global shortcut: Option + Shift + V (keyCode 9 = 'V') -> Toggle History Popover
        GlobalHotKeyManager.shared.register(
            keyCode: 9,
            modifiers: UInt32(optionKey | shiftKey)
        ) { [weak self] in
            self?.togglePopover(nil)
        }
    }

    private func updateStatusIcon(active: Bool) {
        guard let button = statusItem.button else { return }
        let symbol = active ? "text.viewfinder" : "doc.viewfinder"
        button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: "ClipSight")
        button.image?.isTemplate = true
        button.title = active ? " OCR" : ""
    }

    @objc private func togglePopover(_ sender: Any?) {
        if let pop = popover, pop.isShown {
            closePopover()
            return
        }

        state.refreshSystemStatus()
        let pop = ensurePopover()
        guard let button = statusItem.button else { return }
        pop.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        NSApplication.shared.activate(ignoringOtherApps: true)

        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            self?.closePopover()
        }
    }

    private func ensurePopover() -> NSPopover {
        if let existing = popover { return existing }
        let pop = NSPopover()
        pop.behavior = .transient
        pop.animates = false
        pop.delegate = self
        pop.contentSize = NSSize(width: 370, height: 510)
        let host = NSHostingController(rootView: PopoverView(state: state))
        host.sizingOptions = .preferredContentSize
        pop.contentViewController = host
        popover = pop
        return pop
    }

    private func closePopover() {
        popover?.performClose(nil)
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }

    func popoverDidClose(_ notification: Notification) {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }
}
