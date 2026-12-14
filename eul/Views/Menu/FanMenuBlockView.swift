import SwiftUI

struct FanMenuBlockView: View {
    @EnvironmentObject private var fanStore: FanStore

    var body: some View {
        let fans = fanStore.fans
        let speeds = fans.map { $0.currentSpeed.map(String.init) ?? "—" }
        MenuCard(component: .Fan) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Text(speeds.isEmpty ? "—" : speeds.joined(separator: " / "))
                        .font(.system(size: 23, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.55)
                    Text("rpm").foregroundStyle(.secondary)
                    Spacer(minLength: 0)
                }.frame(height: 27)
                Text(fans.map { "\("fan".localized()) \($0.id + 1)" }.joined(separator: " · "))
                    .foregroundStyle(.secondary).lineLimit(1).frame(height: 15)
            }.font(.system(size: 11)).padding(.top, 8)
        } details: {
            if fans.isEmpty { Text("N/A") }
            ForEach(fans) { fan in
                MenuDetail(title: "\("fan".localized()) \(fan.id + 1)", value: fan.currentSpeedString)
            }
        }
    }
}
