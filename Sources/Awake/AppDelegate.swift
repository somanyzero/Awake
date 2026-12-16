import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let manager = CaffeinateManager()
    private var item: NSStatusItem!
    private let menu = NSMenu()

    func applicationDidFinishLaunching(_ notification: Notification) {
        if let id = Bundle.main.bundleIdentifier,
           let previous = NSRunningApplication.runningApplications(withBundleIdentifier: id)
            .first(where: { $0.processIdentifier != getpid() && $0.isFinishedLaunching }) {
            previous.activate(options: [])
            NSApp.terminate(nil)
            return
        }
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        menu.delegate = self
        menu.autoenablesItems = false
        item.menu = menu
        manager.onUpdate = { [weak self] in self?.refresh() }
        refresh()
        if CommandLine.arguments.contains("--show") {
            // Let macOS place the status item on the active display before a scripted click.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                if self.menu.items.isEmpty { self.show() }
            }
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
    private func show() {
        item.button?.performClick(nil)
    }

    func applicationWillTerminate(_ notification: Notification) { manager.stop() }
}

extension AppDelegate: NSMenuDelegate {
    private func entry(_ title: String, _ action: Selector, in parent: NSMenu, key: String = "") -> NSMenuItem {
        let row = parent.addItem(withTitle: title, action: action, keyEquivalent: key)
        row.target = self
        return row
    }

    private func submenu(_ title: String) -> NSMenu {
        let child = NSMenu(title: title)
        let row = menu.addItem(withTitle: title, action: nil, keyEquivalent: "")
        row.submenu = child
        return child
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let header = NSMenuItem()
        let view = NSHostingView(rootView: MenuHeader(manager: manager))
        view.setFrameSize(view.fittingSize)
        header.view = view
        header.isEnabled = false
        menu.addItem(header)
        let stopItem = entry("Остановить", #selector(stopSession), in: menu)
        let extendItem = entry("Продлить на 15 минут", #selector(extendSession), in: menu)
        stopItem.isHidden = !manager.active
        extendItem.isHidden = manager.remaining == nil
        if manager.active { menu.addItem(.separator()) }

        for (minutes, title) in [(15, "15 минут"), (60, "1 час"), (240, "4 часа"), (480, "8 часов"), (0, "Без ограничения")] {
            entry(title, #selector(startTimer(_:)), in: menu).tag = minutes
        }
        let apps = submenu("До выхода из приложения")
        let running = NSWorkspace.shared.runningApplications.filter {
            $0.activationPolicy == .regular && !$0.isTerminated && $0.processIdentifier != getpid()
        }.sorted { ($0.localizedName ?? "") < ($1.localizedName ?? "") }
        for app in running {
            let row = entry(app.localizedName ?? "Приложение", #selector(watchApp(_:)), in: apps)
            row.representedObject = app
            let icon = app.icon?.copy() as? NSImage
            icon?.size = NSSize(width: 16, height: 16)
            row.image = icon
        }
        if running.isEmpty { apps.addItem(withTitle: "Нет открытых приложений", action: nil, keyEquivalent: "") }
        menu.addItem(.separator())
        let settings = submenu("Настройки")
        for (title, state, action) in [
            ("Не выключать экран", manager.display, #selector(toggleScreen)),
            ("Только от сети", manager.acOnly, #selector(togglePower)),
            ("Время в строке меню", manager.showTime, #selector(toggleTime)),
            ("Запускать при входе", manager.login, #selector(toggleLogin))
        ] {
            entry(title, action, in: settings).state = state ? .on : .off
        }
        _ = entry("Выйти из Awake", #selector(quit), in: menu, key: "q")
    }

    @objc private func startTimer(_ row: NSMenuItem) {
        manager.start(seconds: row.tag == 0 ? nil : Double(row.tag * 60))
    }
    @objc private func watchApp(_ row: NSMenuItem) {
        guard let app = row.representedObject as? NSRunningApplication, !app.isTerminated else { return }
        manager.start(app: app)
    }
    @objc private func stopSession() { manager.stop() }
    @objc private func extendSession() { manager.extend() }
    @objc private func toggleScreen() { manager.display.toggle() }
    @objc private func togglePower() { manager.acOnly.toggle() }
    @objc private func toggleTime() { manager.showTime.toggle() }
    @objc private func toggleLogin() { manager.setLogin(!manager.login) }
    @objc private func quit() { NSApp.terminate(nil) }
}
