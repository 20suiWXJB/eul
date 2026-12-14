import SharedLibrary
import SwiftUI

struct CpuMenuBlockView: View {
    @EnvironmentObject private var preference: PreferenceStore
    @EnvironmentObject private var cpu: CpuStore
    @EnvironmentObject private var top: TopStore

    var body: some View {
        let usageMode = preference.cpuMenuDisplay == .usagePercentage
        MenuCard(component: .CPU, temperature: cpu.temp.map { SmcControl.shared.formatTemp($0) }) {
            UsageSummary(component: .CPU, value: usageMode ? cpu.usageString : cpu.loadAverage1MinString, points: cpu.usageHistory)
        } details: {
            HStack {
                if usageMode, let usage = cpu.usageCPU {
                    MiniSectionView(title: "cpu.system", value: String(format: "%.1f%%", usage.system))
                    Spacer()
                    MiniSectionView(title: "cpu.user", value: String(format: "%.1f%%", usage.user))
                    Spacer()
                    MiniSectionView(title: "cpu.nice", value: String(format: "%.1f%%", usage.nice))
                } else if !usageMode {
                    MiniSectionView(title: "1 min", value: cpu.loadAverage1MinString)
                    Spacer()
                    MiniSectionView(title: "5 min", value: cpu.loadAverage5MinString)
                    Spacer()
                    MiniSectionView(title: "15 min", value: cpu.loadAverage15MinString)
                }
            }
            if preference.showCPUTopActivities {
                Divider()
                ProcessRanking(component: .CPU, count: top.cpuTopProcesses.count) {
                    ForEach(top.cpuTopProcesses) { process in
                        ProcessRowView(process: process) { Text(process.value.toFixed(1) + "%") }
                    }
                }
            }
        }
    }
}
