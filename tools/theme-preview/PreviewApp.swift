import NetworkExtension
import SwiftUI

// Simulator-only fixture for HomeView. The app and tunnel targets do not include this file.
@main
struct ThemePreviewApp: App {
    @StateObject private var state = AppState()
    @StateObject private var vpn = VPNController()

    private let theme = SlmTheme(rawValue: ProcessInfo.processInfo.environment["SLM_UI_THEME"] ?? "") ?? .dark

    var body: some Scene {
        WindowGroup {
            TabView {
                HomeView()
                    .toolbarBackground(theme.palette.card, for: .tabBar)
                    .toolbarBackground(.visible, for: .tabBar)
                    .tabItem { Label("Главная", systemImage: "power.circle") }
                ServersView(picker: false).tabItem { Label("Серверы", systemImage: "server.rack") }
                Text("Маршруты").tabItem { Label("Маршруты", systemImage: "arrow.triangle.branch") }
                Text("Настройки").tabItem { Label("Настройки", systemImage: "gearshape") }
            }
            .environmentObject(state)
            .environmentObject(vpn)
            .environment(\.slm, theme.palette)
            .preferredColorScheme(theme.colorScheme)
            .tint(theme.palette.accent)
        }
    }
}

enum Preset: Hashable { case all, exceptRu, blocked }

struct DemoSettings {
    var preset: Preset = .exceptRu
    var aiViaVpn = true
    var killSwitch = true
}

struct Server {
    var title: String
}

enum ShareLinks {
    static func describe(_: Server) -> String { "VLESS · Reality" }
}

enum Outbounds {
    static func hops(_: DemoSettings, _: Server) -> [Server] { [] }
}

final class AppState: ObservableObject {
    @Published var settings = DemoSettings()
    let activeServer: Server? = Server(title: "Франкфурт")
}

final class VPNController: ObservableObject {
    @Published var status: NEVPNStatus = .connected
    let connectedSince: Date? = Date().addingTimeInterval(-768)
    let lastError: String? = nil
    let crashReport: String? = nil
    var isOn: Bool { status == .connected }

    func connect(_: DemoSettings) async {}
    func disconnect() async {}
}

final class TrafficMonitor: ObservableObject {
    let down: UInt64 = 47_309
    let up: UInt64 = 8_909
    let totalDown: UInt64 = 3_865_471_386
    let totalUp: UInt64 = 446_693_376

    func run(_: Bool) {}
}

func L(_ key: String) -> String { key }

func human(_ bytes: UInt64) -> String {
    switch bytes {
    case 47_309: "46,2 КБ"
    case 8_909: "8,7 КБ"
    case 3_865_471_386: "3,6 ГБ"
    default: "426 МБ"
    }
}

struct ConnectionsView: View { var body: some View { Text("Соединения") } }
struct LogView: View { var body: some View { Text("Журнал") } }
struct MyServersView: View { var body: some View { Text("Мои серверы") } }
struct ServersView: View {
    let picker: Bool
    var body: some View { Text("Серверы") }
}
