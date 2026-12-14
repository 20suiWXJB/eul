import SharedLibrary
import SwiftUI

struct NetworkMenuBlockMenuView: View {
    @EnvironmentObject private var preference: PreferenceStore
    @EnvironmentObject private var network: NetworkStore
    @EnvironmentObject private var config: ComponentConfigStore
    @EnvironmentObject private var top: NetworkTopStore
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        MenuCard(component: .Network) {
            HStack(spacing: 14) {
                speed(download: true)
                Divider()
                speed(download: false)
            }.frame(height: 36).padding(.top, 9)
        } details: {
            let port = config[.Network].networkPortSelection
            MenuDetail(title: "network.port.select".localized(), value: port.isEmpty ? network.autoPortDesscription : port)
            if preference.showNetworkTopActivities {
                Divider()
                ProcessRanking(component: .Network, count: top.processes.count) {
                    ForEach(top.processes) { process in
                        ProcessRowView(process: process) {
                            Text("↓ \(ByteUnit(process.value.download).readable)").frame(width: 74, alignment: .trailing)
                            Text("↑ \(ByteUnit(process.value.upload).readable)").frame(width: 74, alignment: .trailing)
                        }
                    }
                }
            }
        }
    }

    private func speed(download: Bool) -> some View {
        let color = download ? EulMenuComponent.Network.accent(scheme) : Color(panelRGB: scheme == .dark ? 0xFFB262 : 0xBB5000)
        let speed = download ? network.inSpeed : network.outSpeed
        let parts = speed.components(separatedBy: " ")
        let values = network.history.map { download ? $0.download : $0.upload }
        return HStack(spacing: 6) {
            Image(systemName: download ? "arrow.down" : "arrow.up").foregroundStyle(color)
            VStack(alignment: .leading, spacing: 1) {
                Text(parts[0]).font(.system(size: 18, weight: .semibold))
                if parts.count > 1 { Text(parts[1]).font(.system(size: 10)).foregroundStyle(.secondary) }
            }.fixedSize()
            MenuTrace(values: values, color: color, maximum: max(1, values.max() ?? 0))
        }
        .frame(maxWidth: .infinity).accessibilityElement(children: .ignore)
        .accessibilityLabel("\((download ? "network.in" : "network.out").localized()) \(speed)")
    }
}
