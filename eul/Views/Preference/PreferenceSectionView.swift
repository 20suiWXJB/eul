import SwiftUI

extension Preference {
    enum Section: String, Identifiable, CaseIterable {
        case general, appearance, components, menuView, refresh, about

        var id: String { rawValue }

        var localizedDescription: String {
            switch self {
            case .general: return "ui.general".localized()
            case .appearance: return "appearance.mode".localized()
            case .components: return "component.status_bar".localized()
            case .menuView: return "Dropdown panel".localized()
            case .refresh: return "ui.refresh_rate".localized()
            case .about: return "About".localized()
            }
        }

        var symbol: String {
            switch self {
            case .general: return "gearshape"
            case .appearance: return "circle.lefthalf.filled"
            case .components: return "menubar.rectangle"
            case .menuView: return "rectangle.topthird.inset.filled"
            case .refresh: return "arrow.clockwise"
            case .about: return "info.circle"
            }
        }
    }

    struct PreferenceSectionView: View {
        @Binding var activeSection: Section
        let section: Section

        var body: some View {
            let active = activeSection == section
            Button { activeSection = section } label: {
                HStack(spacing: 10) {
                    Image(systemName: section.symbol).frame(width: 18).foregroundStyle(active ? Color.accentColor : .secondary)
                    Text(section.localizedDescription).fontWeight(active ? .semibold : .regular)
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 9).padding(.horizontal, 12)
                .background(active ? Color.accentColor.opacity(0.15) : .clear, in: RoundedRectangle(cornerRadius: 10))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain).accessibilityAddTraits(active ? .isSelected : [])
        }
    }
}

struct SettingRow<Control: View>: View {
    let title: String
    @ViewBuilder var control: () -> Control

    var body: some View {
        HStack(spacing: 16) {
            Text(title)
            Spacer(minLength: 0)
            control().labelsHidden()
        }.frame(minHeight: 28)
    }
}

struct SettingGroup<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content() }
            .frame(maxWidth: .infinity, alignment: .leading).padding(16)
            .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 16))
    }
}
