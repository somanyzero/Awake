import SwiftUI
import AppKit

struct SettingsView: View {
    @ObservedObject var manager: CaffeinateManager
    @State private var more = false
    @State private var apps: [NSRunningApplication] = []
    private let accent = Color(red: 0.99, green: 0.77, blue: 0.45)

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 9) {
                Image(systemName: "cup.and.saucer.fill").foregroundStyle(accent)
                Text("Awake").font(.system(size: 19, weight: .semibold))
                Spacer()
                Button { more.toggle() } label: {
                    Image(systemName: more ? "chevron.left" : "gearshape").frame(width: 26, height: 26)
                }.buttonStyle(.plain).help(more ? "К таймеру" : "Настройки")
            }
            if more {
                Toggle("Время в строке меню", isOn: $manager.showTime)
                Toggle("Запускать при входе", isOn: Binding(get: { manager.login }, set: manager.setLogin))
                Text("Для автозапуска перенесите Awake в «Программы». При работе только от сети отсчёт на батарее продолжается.")
                    .foregroundStyle(.secondary).font(.callout).fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(alignment: .leading, spacing: 7) {
                    HStack {
                        Circle().fill(manager.paused ? accent : manager.active ? Color.mint : Color.gray).frame(width: 7, height: 7)
                        Text(manager.status).lineLimit(1).truncationMode(.middle)
                    }.foregroundStyle(.secondary)
                    Text(manager.remaining ?? (manager.paused ? "Пауза" : manager.active ? "Mac не спит" : "Готов к работе"))
                        .font(.system(size: 31, weight: .medium, design: .rounded)).monospacedDigit()
                }.frame(maxWidth: .infinity, alignment: .leading).padding(15)
                    .background(Color.white.opacity(0.065), in: RoundedRectangle(cornerRadius: 14))
                if manager.active {
                    HStack {
                        if manager.remaining != nil {
                            Button("+15 мин") { manager.extend() }.controlSize(.large)
                        }
                        Button { manager.stop() } label: {
                            Text("Остановить").frame(maxWidth: .infinity).padding(.vertical, 10)
                                .background(accent, in: RoundedRectangle(cornerRadius: 9)).foregroundStyle(.black)
                        }.buttonStyle(.plain)
                    }
                } else {
                    HStack(spacing: 6) {
                        ForEach([15, 60, 240, 480, 0], id: \.self) { minutes in
                            Button { manager.start(seconds: minutes == 0 ? nil : Double(minutes * 60)) } label: {
                                Text(minutes == 0 ? "∞" : minutes == 15 ? "15 мин" : "\(minutes/60) ч")
                                    .font(.system(size: minutes == 0 ? 20 : 13, weight: .semibold))
                                    .frame(maxWidth: .infinity).frame(height: 37)
                                    .background(minutes == 60 ? accent : Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 9))
                                    .foregroundStyle(minutes == 60 ? Color.black : Color.white)
                            }.buttonStyle(.plain).help(minutes == 0 ? "Без ограничения времени" : "Запустить на \(minutes) мин")
                        }
                    }
                    Menu {
                        ForEach(apps, id: \.processIdentifier) { app in
                            Button(app.localizedName ?? "Приложение") { manager.start(app: app) }
                        }
                        Divider()
                        Button("Обновить список") { refresh() }
                    } label: { Label("До выхода из приложения…", systemImage: "macwindow") }
                    .controlSize(.large)
                }
                Divider()
                Toggle("Не выключать экран", isOn: $manager.display)
                Toggle("Только от сети", isOn: $manager.acOnly)
            }
            if !manager.note.isEmpty {
                Text(manager.note).font(.callout).foregroundStyle(accent).fixedSize(horizontal: false, vertical: true)
            }
            Divider()
            HStack {
                Text("Awake 1.0.0").foregroundStyle(.secondary)
                Spacer()
                Button("Выйти") { NSApp.terminate(nil) }.buttonStyle(.plain).keyboardShortcut("q")
            }.font(.callout)
        }
        .padding(18).frame(width: 344)
        .background(Color(red: 0.065, green: 0.09, blue: 0.15))
        .toggleStyle(.switch).tint(accent).environment(\.colorScheme, .dark)
        .onAppear { refresh() }
        .onReceive(NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didLaunchApplicationNotification)) { _ in refresh() }
        .onReceive(NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didTerminateApplicationNotification)) { _ in refresh() }
    }

    private func refresh() {
        apps = NSWorkspace.shared.runningApplications.filter {
            $0.activationPolicy == .regular && $0.processIdentifier != getpid() && !$0.isTerminated
        }.sorted { ($0.localizedName ?? "") < ($1.localizedName ?? "") }
    }
}
