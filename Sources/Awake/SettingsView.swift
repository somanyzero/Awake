import SwiftUI
import AppKit

private struct Wave: View {
    let running: Bool
    @Environment(\.accessibilityReduceMotion) private var reduce
    var body: some View {
        TimelineView(.animation(minimumInterval: 1/24, paused: !running || reduce)) { tick in
            Canvas { context, size in
                let t = running && !reduce ? sin(tick.date.timeIntervalSinceReferenceDate * 1.6) : 0
                let w = size.width
                for i in 0...13 {
                    let k = CGFloat(i) / 13
                    var path = Path()
                    path.move(to: CGPoint(x: 0, y: 22 + k * 5))
                    path.addCurve(to: CGPoint(x: w, y: 19 + k * 9),
                        control1: CGPoint(x: w * 0.39, y: 19 + 55 * k + t * 9),
                        control2: CGPoint(x: w * 0.66, y: -34 + 70 * (1-k) - t * 15))
                    context.stroke(path, with: .color(.white.opacity(0.18 + k * 0.34)), lineWidth: 0.65)
                }
            }
        }.frame(height: 50).allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct SettingsView: View {
    @ObservedObject var manager: CaffeinateManager
    @State private var more = false
    @State private var apps: [NSRunningApplication] = []
    @State private var hover: Int?
    private var headline: String {
        if !manager.active { return "Awake." }
        return manager.remaining ?? (manager.paused ? "Пауза" : "Не спит")
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(more ? "Настройки" : headline)
                    .font(.system(size: more ? 23 : manager.active ? 41 : 49, weight: .heavy))
                    .tracking(more ? -1 : -2.2).monospacedDigit().lineLimit(1).minimumScaleFactor(0.75)
                Spacer()
                Button { more.toggle() } label: {
                    Image(systemName: more ? "xmark" : "slider.horizontal.3")
                        .font(.system(size: 15, weight: .medium)).frame(width: 30, height: 32).contentShape(Rectangle())
                }.help(more ? "К таймеру" : "Настройки")
            }.padding(.horizontal, 18).frame(height: more ? 50 : 63)
            if more {
                VStack(spacing: 14) {
                    setting("Не выключать экран", $manager.display)
                    setting("Только от сети", $manager.acOnly)
                    setting("Время в строке меню", $manager.showTime)
                    setting("Запускать при входе", Binding(get: { manager.login }, set: manager.setLogin))
                    Divider()
                    HStack {
                        Text("Awake " + (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")).foregroundStyle(.secondary)
                        Spacer()
                        Button("Выйти") { NSApp.terminate(nil) }.keyboardShortcut("q")
                    }
                }.padding(.horizontal, 20).padding(.top, 8)
            } else {
                Wave(running: manager.active && !manager.paused).padding(.top, -24)
                if manager.active {
                    Text(manager.status).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
                        .padding(.horizontal, 18).padding(.bottom, 12)
                    HStack(spacing: 8) {
                        if manager.remaining != nil {
                            Button("+15 мин") { manager.extend() }.padding(.horizontal, 12)
                        }
                        Button { manager.stop() } label: {
                            Text("Остановить").foregroundStyle(.black).frame(maxWidth: .infinity).frame(height: 34)
                                .background(.white, in: Capsule())
                        }
                    }.padding(.horizontal, 18)
                } else {
                    HStack(spacing: 1) {
                        ForEach([15, 60, 240, 480, 0], id: \.self) { minutes in
                            Button {
                                hover = nil
                                manager.start(seconds: minutes == 0 ? nil : Double(minutes * 60))
                            } label: {
                                Text(minutes == 0 ? "∞" : minutes == 15 ? "15 мин" : "\(minutes/60) ч")
                                    .font(.system(size: minutes == 0 ? 20 : 13, weight: .semibold))
                                    .frame(maxWidth: .infinity).frame(height: 32)
                                    .foregroundStyle(hover == minutes ? Color.black : Color.white)
                                    .background(hover == minutes ? Color.white : Color.clear, in: Capsule())
                                    .contentShape(Rectangle())
                            }.onHover { inside in hover = inside ? minutes : nil }
                            .help(minutes == 0 ? "Без ограничения времени" : "Запустить на \(minutes) мин")
                        }
                    }.padding(.horizontal, 7).padding(.vertical, 3).overlay(Capsule().stroke(.white.opacity(0.24))).padding(.horizontal, 16)
                    Menu {
                        ForEach(apps, id: \.processIdentifier) { app in
                            Button(app.localizedName ?? "Приложение") { manager.start(app: app) }
                        }
                        Divider()
                        Button("Обновить список") { refresh() }
                    } label: {
                        HStack {
                            Text("До выхода из приложения")
                            Spacer()
                            Image(systemName: "chevron.down").font(.caption)
                        }.foregroundStyle(Color(white: 0.73)).contentShape(Rectangle())
                    }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 21).padding(.top, 15)
                }
            }
            if !manager.note.isEmpty {
                Text(manager.note).font(.callout).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 18).padding(.top, 10)
            }
        }
        .font(.system(size: 13, weight: .medium)).buttonStyle(.plain)
        .padding(.top, 9).padding(.bottom, 18).frame(width: 306)
        .background(Color(white: 0.04)).foregroundStyle(.white)
        .toggleStyle(.switch).tint(.gray).environment(\.colorScheme, .dark)
        .onAppear { refresh() }
        .onReceive(NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didLaunchApplicationNotification)) { _ in refresh() }
        .onReceive(NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didTerminateApplicationNotification)) { _ in refresh() }
    }

    private func setting(_ title: String, _ value: Binding<Bool>) -> some View {
        HStack {
            Text(title)
            Spacer()
            Toggle(title, isOn: value).labelsHidden().controlSize(.small)
        }
    }

    private func refresh() {
        apps = NSWorkspace.shared.runningApplications.filter {
            $0.activationPolicy == .regular && $0.processIdentifier != getpid() && !$0.isTerminated
        }.sorted { ($0.localizedName ?? "") < ($1.localizedName ?? "") }
    }
}
