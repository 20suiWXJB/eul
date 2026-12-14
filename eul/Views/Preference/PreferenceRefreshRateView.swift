import SwiftUI

extension Preference {
    struct RefreshRateView: View {
        @EnvironmentObject private var preference: PreferenceStore

        var body: some View {
            interval("ui.smc".localized(), $preference.smcRefreshRate)
            Divider()
            interval("ui.network".localized(), $preference.networkRefreshRate)
        }

        private func interval(_ title: String, _ rate: Binding<Int>) -> some View {
            SettingRow(title: title) {
                Picker(title, selection: rate) {
                    ForEach([1, 3, 5], id: \.self) { Text("\($0)s").tag($0) }
                }.pickerStyle(.segmented).frame(width: 190, alignment: .trailing)
            }
        }
    }
}
