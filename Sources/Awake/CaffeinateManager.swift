import AppKit
import IOKit.ps
import IOKit.pwr_mgt
import ServiceManagement

struct Session {
    let end: Date?
    let app: NSRunningApplication?

    func finished(at now: Date) -> Bool {
        (end.map { now >= $0 } ?? false) || app?.isTerminated == true
    }

    static func clock(_ interval: TimeInterval) -> String {
        let n = max(0, Int(ceil(interval)))
        return String(format: "%02d:%02d:%02d", n / 3600, n / 60 % 60, n % 60)
    }
}

@MainActor
final class CaffeinateManager: ObservableObject {
    @Published private(set) var session: Session?
    @Published private(set) var paused = false
    @Published private(set) var now = Date()
    @Published var note = ""
    @Published var display = UserDefaults.standard.bool(forKey: "display") {
        didSet { UserDefaults.standard.set(display, forKey: "display"); update() }
    }
    @Published var acOnly = UserDefaults.standard.bool(forKey: "acOnly") {
        didSet { UserDefaults.standard.set(acOnly, forKey: "acOnly"); update() }
    }
    @Published var showTime = !UserDefaults.standard.bool(forKey: "hideTime") {
        didSet { UserDefaults.standard.set(!showTime, forKey: "hideTime"); update() }
    }
    @Published private(set) var login = SMAppService.mainApp.status == .enabled
    var onUpdate: (() -> Void)?
    private var timer: Timer?
    private var assertion: IOPMAssertionID?
    private var screen: IOPMAssertionID?
    var active: Bool { session != nil }
    var remaining: String? { session?.end.map { Session.clock($0.timeIntervalSince(now)) } }
    var status: String {
        if paused { return "Пауза · питание от батареи" }
        if let app = session?.app { return "До выхода из " + (app.localizedName ?? "приложения") }
        if remaining != nil { return "До конца сеанса" }
        return active ? "До ручной остановки" : "Сон по настройкам macOS"
    }

    func setLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
            note = SMAppService.mainApp.status == .requiresApproval
                ? "Разрешите автозапуск в настройках macOS." : ""
        } catch { note = "Не удалось изменить автозапуск. Проверьте раздел «Объекты входа»." }
        login = SMAppService.mainApp.status == .enabled
    }

    func start(seconds: TimeInterval? = nil, app: NSRunningApplication? = nil) {
        note = ""
        session = Session(end: seconds.map { Date().addingTimeInterval($0) }, app: app)
        if timer == nil {
            let tick = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
                Task { @MainActor in self?.update() }
            }
            RunLoop.main.add(tick, forMode: .common)
            timer = tick
        }
        update()
    }

    func extend() {
        guard let end = session?.end else { return }
        session = Session(end: end.addingTimeInterval(900), app: nil)
        update()
    }

    func stop(_ message: String = "") {
        timer?.invalidate()
        timer = nil
        release(&screen)
        release(&assertion)
        session = nil
        paused = false
        note = message
        onUpdate?()
    }

    private func acquire(_ type: String) -> IOPMAssertionID? {
        var id = IOPMAssertionID(0)
        let result = IOPMAssertionCreateWithName(type as CFString, UInt32(kIOPMAssertionLevelOn),
            "Awake session" as CFString, &id)
        return result == kIOReturnSuccess ? id : nil
    }

    private func release(_ id: inout IOPMAssertionID?) {
        if let value = id { IOPMAssertionRelease(value) }
        id = nil
    }

    private func onBattery() -> Bool {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let source = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() else { return false }
        return source as String == kIOPSBatteryPowerValue
    }

    private func update() {
        now = Date()
        guard let session else { onUpdate?(); return }
        if session.finished(at: now) { stop("Сеанс завершён"); return }
        paused = acOnly && onBattery()
        if paused {
            release(&screen)
            release(&assertion)
        } else {
            if assertion == nil { assertion = acquire(kIOPMAssertionTypePreventUserIdleSystemSleep) }
            guard assertion != nil else { stop("macOS не разрешила блокировать сон."); return }
            if display {
                if screen == nil { screen = acquire(kIOPMAssertionTypePreventUserIdleDisplaySleep) }
                guard screen != nil else { stop("Не удалось оставить экран включённым."); return }
            } else { release(&screen) }
        }
        onUpdate?()
    }
}
