import SwiftUI

struct GpuMenuBlockView: View {
    @EnvironmentObject private var gpuStore: GpuStore

    private func toGHzString(_ mhz: Int) -> String {
        String(format: "%.1f", Double(mhz) / 1000) + "GHz"
    }

    var body: some View {
        MenuCard(component: .GPU, temperature: gpuStore.temperatureAverage?.temperatureString) {
            UsageSummary(component: .GPU, value: gpuStore.usageAverageString ?? "—", points: gpuStore.usageHistory)
        } details: {
            if gpuStore.gpus.isEmpty { Text("N/A") }
            ForEach(gpuStore.gpus) { gpu in
                let stats = gpuStore.getStatustic(for: gpu)
                MenuDetail(title: gpu.model ?? "N/A", value: stats.map { "\($0.usagePercentage)%" } ?? "N/A")
                HStack {
                    if let core = stats?.coreClock { MenuInfoView(label: "core", text: toGHzString(core)) }
                    if let memory = stats?.memoryClock { MenuInfoView(label: "mem", text: toGHzString(memory)) }
                    if let temp = stats?.temperature { MenuInfoView(text: temp.temperatureString) }
                }
            }
        }
    }
}
