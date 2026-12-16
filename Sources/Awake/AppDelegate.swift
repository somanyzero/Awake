import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let manager = CaffeinateManager()
    private var item: NSStatusItem!
    private let popup = NSPopover()

    func applicationDidFinishLaunching(_ notification: Notification) {
        if let id = Bundle.main.bundleIdentifier,
           let previous = NSRunningApplication.runningApplications(withBundleIdentifier: id)
            .first(where: { $0.processIdentifier != getpid() && $0.isFinishedLaunching }) {
            previous.activate(options: [])
            NSApp.terminate(nil)
            return
        }
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.action = #selector(toggle)
        item.button?.target = self
        popup.behavior = .transient
        popup.contentViewController = NSHostingController(rootView: SettingsView(manager: manager))
        manager.onUpdate = { [weak self] in self?.refresh() }
        refresh()
        if (CommandLine.arguments.contains("--show") || !UserDefaults.standard.bool(forKey:"seen")) {
            UserDefaults.standard.set(true, forKey: "seen")
            DispatchQueue.main.async { self.show() }
        }
    }

    private func refresh() {
        let symbol = manager.paused ? "pause.circle" : manager.active ? "cup.and.saucer.fill" : "cup.and.saucer"
        let icon = NSImage(systemSymbolName: symbol, accessibilityDescription: "Awake")
        icon?.isTemplate = true
        item.button?.image = icon
        item.button?.imagePosition = .imageLeading
        item.button?.title = manager.showTime && !manager.paused ? (manager.remaining.map { " " + $0 } ?? "") : ""
        item.button?.toolTip = "Awake · " + manager.status
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        show()
        return true
    }
    @objc private func toggle() {
        if popup.isShown { popup.performClose(nil) } else { show() }
    }
    private func show() {
        guard let button = item?.button else { return }
        NSApp.activate(ignoringOtherApps: true)
        popup.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }
    func applicationWillTerminate(_ notification: Notification) { manager.stop() }
}
