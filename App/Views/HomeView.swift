import NetworkExtension
import SwiftUI

struct HomeView: View {
    @Environment(\.slm) private var slm
    @Environment(\.dynamicTypeSize) private var typeSize
    @EnvironmentObject var state: AppState
    @EnvironmentObject var vpn: VPNController
    @StateObject private var traffic = TrafficMonitor()
    @State private var showServers = false
    @State private var changingConnection = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    connectionCard
                    if let error = vpn.lastError { errorCard(error) }
                    if connected { speedCard }
                    presetCard
                    NavigationLink { MyServersView() } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "externaldrive.connected.to.line.below").foregroundStyle(slm.accent2)
                            Text("Мои серверы").font(.subheadline.weight(.semibold))
                            Spacer(minLength: 4)
                            Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(slm.text3)
                        }
                        .padding(14)
                        .foregroundStyle(slm.text)
                        .slmPanel()
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: 520)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
            }
            .background(slm.ink)
            .navigationTitle("SLMtune")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(slm.ink, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    (Text("SLM").foregroundColor(slm.accent2) + Text("tune").foregroundColor(slm.text))
                        .font(.title3.weight(.heavy))
                        .accessibilityLabel("SLMtune")
                }
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    NavigationLink { ConnectionsView() } label: {
                        Image(systemName: "point.3.connected.trianglepath.dotted").accessibilityLabel("Соединения")
                    }
                    .disabled(!connected)
                    NavigationLink { LogView() } label: {
                        Image(systemName: "doc.text.magnifyingglass").accessibilityLabel("Журнал")
                    }
                }
            }
            .sheet(isPresented: $showServers) { NavigationStack { ServersView(picker: true) } }
        }
        .onChange(of: connected) { _, isConnected in traffic.run(isConnected) }
        .onAppear { traffic.run(connected) }
    }

    private var connected: Bool { vpn.status == .connected }
    private var busy: Bool { changingConnection || [.connecting, .disconnecting, .reasserting].contains(vpn.status) }

    private var statusText: LocalizedStringKey {
        switch vpn.status {
        case .connected: "Подключено"
        case .connecting: "Подключение…"
        case .disconnecting: "Отключение…"
        case .reasserting: "Переподключение…"
        default: "Не подключено"
        }
    }

    private var statusBadge: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(connected ? slm.ok : (busy ? slm.warn : slm.text3))
                .frame(width: 6, height: 6)
                .accessibilityHidden(true)
            Text(statusText).font(.caption.weight(.semibold))
        }
        .foregroundStyle(connected ? slm.ok : slm.text2)
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(connected ? slm.okBg : slm.tint, in: Capsule())
    }

    private var connectionCard: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                statusBadge
                Spacer(minLength: 0)
                if let since = vpn.connectedSince {
                    Text(since, style: .timer)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(slm.text2)
                }
                if state.settings.killSwitch {
                    Image(systemName: "lock.shield")
                        .foregroundStyle(slm.ok)
                        .accessibilityLabel("Kill switch")
                }
            }
            ZStack {
                NeonLights().frame(height: 75)
                PowerButton(on: connected, busy: busy, action: toggle)
            }
            serverPicker
        }
        .padding(14)
        .slmPanel(radius: 22)
    }

    private func toggle() {
        guard !busy else { return }
        changingConnection = true
        Task {
            defer { changingConnection = false }
            if vpn.isOn { await vpn.disconnect() } else { await vpn.connect(state.settings) }
        }
    }

    private var serverPicker: some View {
        Button { showServers = true } label: {
            HStack(spacing: 10) {
                Image(systemName: "globe")
                    .font(.title3)
                    .foregroundStyle(slm.accent2)
                    .frame(width: 36, height: 36)
                    .background(slm.tint, in: RoundedRectangle(cornerRadius: 9))
                VStack(alignment: .leading, spacing: 3) {
                    Text(state.activeServer?.title ?? L("Сервер не выбран"))
                        .font(.headline)
                        .foregroundStyle(slm.text)
                    if let server = state.activeServer {
                        Text(serverSubtitle(server))
                            .font(.caption)
                            .foregroundStyle(slm.text2)
                            .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                    } else {
                        Text("Добавьте сервер на вкладке «Серверы»")
                            .font(.caption)
                            .foregroundStyle(slm.text2)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(slm.text3)
            }
            .padding(10)
            .background(slm.card2, in: RoundedRectangle(cornerRadius: 13))
        }
        .buttonStyle(.plain)
        .accessibilityHint("Выбрать сервер")
    }

    private func serverSubtitle(_ server: Server) -> String {
        let hops = Outbounds.hops(state.settings, server)
        return hops.isEmpty ? ShareLinks.describe(server) : (hops.map(\.title) + [server.title]).joined(separator: " → ")
    }

    private var speedCard: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 10))
        return VStack(alignment: .leading, spacing: 10) {
            Text("Трафик").font(.subheadline.weight(.semibold)).foregroundStyle(slm.text)
            layout {
                stat("arrow.down", "Входящий", speed: traffic.down, total: traffic.totalDown, tint: slm.ok)
                stat("arrow.up", "Исходящий", speed: traffic.up, total: traffic.totalUp, tint: slm.accent2)
            }
        }
        .padding(14)
        .slmPanel()
    }

    private func stat(_ icon: String, _ title: LocalizedStringKey, speed: UInt64, total: UInt64, tint: Color) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon).foregroundStyle(tint).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.caption2).foregroundStyle(slm.text2)
                Text(human(speed) + L("/с")).font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(slm.text)
                Text(human(total)).font(.caption).foregroundStyle(slm.text3)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var presetCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Через VPN").font(.subheadline.weight(.semibold)).foregroundStyle(slm.text)
            if typeSize.isAccessibilitySize {
                presetPicker(compact: false).pickerStyle(.menu)
            } else {
                presetPicker(compact: true).pickerStyle(.segmented)
            }
            Toggle("ИИ всегда через VPN", isOn: $state.settings.aiViaVpn).tint(slm.button)
        }
        .padding(14)
        .slmPanel()
    }

    private func presetPicker(compact: Bool) -> some View {
        Picker("Через VPN", selection: $state.settings.preset) {
            Text("Все сайты").tag(Preset.all)
            Text("Кроме РФ").tag(Preset.exceptRu)
            Text(LocalizedStringKey(compact ? "Блокировки" : "Заблокированное"))
                .accessibilityLabel("Заблокированное")
                .tag(Preset.blocked)
        }
    }

    private func errorCard(_ error: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: error).font(vpn.crashReport == nil ? .footnote : .caption2.monospaced())
                .foregroundStyle(slm.err)
                .textSelection(.enabled)
            if let report = vpn.crashReport {
                ShareLink(item: report) { Label("Поделиться отчётом", systemImage: "square.and.arrow.up") }
                    .font(.footnote)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .slmPanel()
    }
}
