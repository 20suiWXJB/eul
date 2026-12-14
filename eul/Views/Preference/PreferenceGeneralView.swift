import LaunchAtLogin
import SharedLibrary
import SwiftUI

extension Preference {
    struct GeneralView: View {
        @ObservedObject private var launchAtLogin = LaunchAtLogin.observable
        @EnvironmentObject private var preference: PreferenceStore

        var body: some View {
            SettingGroup {
                SettingRow(title: "ui.launch_at_login".localized()) {
                    Toggle("ui.launch_at_login".localized(), isOn: $launchAtLogin.isEnabled)
                }
                SettingRow(title: "ui.check_status_item_visibility".localized()) {
                    Toggle("ui.check_status_item_visibility".localized(), isOn: $preference.checkStatusItemVisibility)
                }
                Divider()
                SettingRow(title: "language".localized()) {
                    Picker("language".localized(), selection: $preference.language) {
                        ForEach(PreferenceStore.availableLanguages, id: \.self) { Text("language.\($0)".localized()).tag($0) }
                    }.frame(width: 190, alignment: .trailing)
                }
                SettingRow(title: "temp.temperature".localized()) {
                    Picker("temp.temperature".localized(), selection: $preference.temperatureUnit) {
                        ForEach([TemperatureUnit.celius, .fahrenheit], id: \.self) { Text($0.description).tag($0) }
                    }.pickerStyle(.segmented).frame(width: 190, alignment: .trailing)
                }
            }
            SettingGroup {
                SettingRow(title: "ui.upgrade_method".localized()) {
                    Picker("ui.upgrade_method".localized(), selection: $preference.upgradeMethod) {
                        ForEach(PreferenceStore.UpgradeMethod.allCases, id: \.self) {
                            Text("ui.upgrade_method.\($0)".localized()).tag($0)
                        }
                    }.frame(width: 190, alignment: .trailing)
                }
                Text("ui.upgrade_method.\(preference.upgradeMethod.rawValue).description".localized())
                    .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            if !Container.isSharedStorageAvailable {
                Text("ui.widget.local_debug_unavailable".localized()).foregroundStyle(.secondary)
            }
        }
    }

    struct AboutView: View {
        @EnvironmentObject private var preference: PreferenceStore

        var body: some View {
            SettingGroup {
                HStack {
                    Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 64, height: 64)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("eul").font(.title.bold())
                        Text("\("ui.version".localized()) \(preference.version ?? "?")").foregroundStyle(.secondary)
                    }
                    Spacer()
                    if let url = preference.repoURL { Link("GitHub", destination: url) }
                }
                Divider()
                HStack {
                    switch preference.updateStatus {
                    case .idle: EmptyView()
                    case .checking:
                        ProgressView().controlSize(.small)
                        Text("ui.checking_update".localized())
                    case .failed: Text("ui.update_failed".localized())
                    case .available:
                        Text("ui.new_version".localized())
                        if let url = preference.latestReleaseURL { Link("ui.download".localized(), destination: url) }
                    case .current: Text("ui.up_to_date".localized())
                    }
                    Spacer()
                    Button("Check for updates".localized(), action: preference.checkUpdate)
                        .disabled(preference.updateStatus == .checking)
                }
            }
        }
    }
}
