import SwiftUI

extension Preference {
    struct DisplayView: View {
        @EnvironmentObject private var preference: PreferenceStore
        @EnvironmentObject private var cpu: CpuStore
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            SettingGroup {
                SettingRow(title: "appearance.mode".localized()) {
                    Picker("appearance.mode".localized(), selection: $preference.appearanceMode) {
                        ForEach(Preference.appearance.allCases) { Text($0.description).tag($0) }
                    }.pickerStyle(.segmented).frame(width: 228, alignment: .trailing)
                }
                SettingRow(title: "font_design".localized()) {
                    Picker("font_design".localized(), selection: $preference.fontDesign) {
                        ForEach(FontDesign.allCases) { Text($0.description).tag($0) }
                    }.frame(width: 228, alignment: .trailing)
                }
                Divider()
                SettingRow(title: "Module contrast".localized()) {
                    HStack {
                        Slider(value: $preference.panel.contrast, in: 0...1, step: 0.05)
                            .accessibilityLabel("Module contrast".localized())
                        Text(String(format: "%.0f%%", preference.panel.contrast * 100))
                            .monospacedDigit().frame(width: 44, alignment: .trailing)
                    }.frame(width: 228, alignment: .trailing)
                }
                SettingRow(title: "Density".localized()) {
                    Picker("Density".localized(), selection: $preference.panel.density) {
                        ForEach(PanelPreferences.Density.allCases, id: \.self) {
                            Text($0.rawValue.capitalized.localized()).tag($0)
                        }
                    }.pickerStyle(.segmented).frame(width: 228, alignment: .trailing)
                }
                SettingRow(title: "Animations".localized()) {
                    Toggle("Animations".localized(), isOn: $preference.panel.motion).disabled(reduceMotion)
                }
            }
            Text("Preview".localized()).font(.headline)
            VStack(alignment: .leading, spacing: 0) {
                Label("component.cpu".localized(), systemImage: EulMenuComponent.CPU.symbol).font(.headline)
                UsageSummary(component: .CPU, value: cpu.usageString, points: cpu.usageHistory)
            }
            .font(.system(size: 13, design: preference.fontDesign.value)).monospacedDigit()
            .padding(.horizontal, 14).padding(.vertical, 12)
            .modifier(GlassSection()).frame(width: preference.panel.density.width - 20)
            .frame(maxWidth: .infinity)
        }
    }
}
