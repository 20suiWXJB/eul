import SharedLibrary
import SwiftUI

struct MemoryMenuBlockView: View {
    @EnvironmentObject private var preference: PreferenceStore
    @EnvironmentObject private var memory: MemoryStore
    @EnvironmentObject private var top: TopStore
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        MenuCard(component: .Memory, temperature: memory.temp.map { SmcControl.shared.formatTemp($0) }) {
            summary
        } details: {
            MenuDetail(title: "memory.cached_files".localized(), value: memory.amountString(memory.cachedFiles))
            if preference.showRAMTopActivities {
                Divider()
                ProcessRanking(component: .Memory, count: top.ramTopProcesses.count) {
                    ForEach(top.ramTopProcesses) { process in
                        ProcessRowView(process: process) {
                            Text(process.value.toFixed(1) + "%")
                            Text(ByteUnit(megaBytes: process.usageAmount).readable).frame(width: 64, alignment: .trailing)
                        }
                    }
                }
            }
        }
    }

    private var summary: some View {
        let segments = [("memory.app", memory.appMemory, EulMenuComponent.Memory.accent(scheme)),
                        ("memory.wired", memory.wired, EulMenuComponent.CPU.accent(scheme)),
                        ("memory.compressed", memory.compressed, EulMenuComponent.GPU.accent(scheme))]
        let used = memory.usedString.components(separatedBy: " ")
        return VStack(spacing: 9) {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(used[0]).font(.system(size: 24, weight: .semibold))
                if used.count > 1 { Text(used[1]).font(.system(size: 14, weight: .medium)) }
                Spacer()
                Text("\("memory.free".localized()) \(memory.freeString)").font(.system(size: 12)).foregroundStyle(.secondary)
            }.frame(height: 28).lineLimit(1).minimumScaleFactor(0.8)
            GeometryReader { geo in
                HStack(spacing: 2) {
                    ForEach(segments, id: \.0) { part in
                        part.2.frame(width: memory.total > 0 ? max(0, geo.size.width - 4) * min(1, max(0, part.1 / memory.total)) : 0)
                    }
                }
            }.frame(height: 7).background(.primary.opacity(0.13)).clipShape(Capsule())
            HStack(spacing: 3) {
                ForEach(segments, id: \.0) { part in
                    let label = "\(part.0.localized()) \(memory.amountString(part.1))"
                    HStack(spacing: 4) {
                        Circle().fill(part.2).frame(width: 6, height: 6)
                        Text(label).font(.system(size: 11)).lineLimit(1).minimumScaleFactor(0.8).help(label)
                    }
                    if part.0 != segments.last?.0 { Spacer(minLength: 0) }
                }
            }
        }.padding(.top, 6)
    }
}
