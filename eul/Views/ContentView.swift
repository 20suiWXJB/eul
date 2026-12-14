import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var preference: PreferenceStore
    @EnvironmentObject private var components: ComponentsStore<EulComponent>
    @EnvironmentObject private var ui: UIStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var solid

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            sidebar
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(ui.activeSection.localizedDescription).font(.system(size: 23, weight: .bold))
                    page
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24).padding(.vertical, 20)
            }.id(ui.activeSection)
        }
        .padding(.leading, 12).padding(.bottom, 12)
        .frame(minWidth: 700, minHeight: 450)
        .toggleStyle(.switch)
        .transaction { if reduceMotion || !preference.panel.motion { $0.animation = nil } }
        .id(preference.language)
        .preferredColorScheme()
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("eul").font(.system(size: 23, weight: .bold)).tracking(-1)
                .padding(.horizontal, 12).padding(.vertical, 14)
            ForEach(Preference.Section.allCases) { section in
                if section == .about { Spacer() }
                Preference.PreferenceSectionView(activeSection: $ui.activeSection, section: section)
            }
        }
        .padding(10).frame(width: 176).frame(maxHeight: .infinity)
        .modifier(SidebarSurface(solid: solid))
    }

    @ViewBuilder private var page: some View {
        switch ui.activeSection {
        case .general: Preference.GeneralView()
        case .appearance: Preference.DisplayView()
        case .components:
            SettingGroup {
                SettingRow(title: "text_display".localized()) {
                    Picker("text_display".localized(), selection: $preference.textDisplay) {
                        ForEach(Preference.TextDisplay.allCases) { Text($0.description).tag($0) }
                    }.frame(width: 190, alignment: .trailing)
                }
                SettingRow(title: "show_status_bar_unit".localized()) {
                    Toggle("show_status_bar_unit".localized(), isOn: $preference.showStatusBarUnit)
                }
                Divider()
                Preference.ComponentsView()
            }
            if components.showComponents {
                ForEach(EulComponent.allCases) { component in
                    SettingGroup { Preference.ComponentConfigView(component: component) }
                }
            }
        case .menuView: SettingGroup { Preference.PreferenceMenuViewView() }
        case .refresh: SettingGroup { Preference.RefreshRateView() }
        case .about: Preference.AboutView()
        }
    }
}

private struct SidebarSurface: ViewModifier {
    let solid: Bool

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        if solid {
            content.background(Color(nsColor: .controlBackgroundColor), in: shape)
        } else if #available(macOS 26.0, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content.background(.regularMaterial, in: shape)
        }
    }
}
