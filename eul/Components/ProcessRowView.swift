import SwiftUI

struct ProcessRanking<Rows: View>: View {
    @EnvironmentObject private var preference: PreferenceStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let component: EulMenuComponent
    let count: Int
    @ViewBuilder var rows: () -> Rows

    var body: some View {
        DisclosureGroup(isExpanded: Binding(
            get: { preference.panel.rankings.contains(component.id) },
            set: { show in
                withAnimation(reduceMotion || !preference.panel.motion ? nil : .easeInOut(duration: 0.22)) {
                    if show { preference.panel.rankings.insert(component.id) }
                    else { preference.panel.rankings.remove(component.id) }
                }
            }
        )) {
            VStack(spacing: 3) {
                if count == 0 {
                    Text((component == .Network ? "network.no_activity" : "cpu.waiting_status_report").localized())
                        .foregroundStyle(.secondary)
                } else {
                    rows()
                }
            }.frame(maxWidth: .infinity, minHeight: component == .Network ? 72 : 122, alignment: count == 0 ? .center : .top)
        } label: {
            Text("\("Active processes".localized()) · \(count)")
        }
    }
}

struct ProcessRowView<Usage: ProcessUsage, Value: View>: View {
    let process: Usage
    @ViewBuilder var value: () -> Value
    @State private var icon: NSImage?
    @State private var hovered = false
    @FocusState private var focused: Bool

    var body: some View {
        let name = process.displayName
        HStack(spacing: 6) {
            Group {
                if let icon { Image(nsImage: icon).resizable() }
                else { Image(systemName: "app.dashed").resizable().foregroundStyle(.secondary) }
            }.frame(width: 16, height: 16).onAppear { icon = process.runningApp?.icon }
            Text(name.hasSuffix(".app") ? String(name.dropLast(4)) : name)
                .lineLimit(1).truncationMode(.tail).help(name)
            Spacer(minLength: 0)
            value().fixedSize()
            Menu {
                if let app = process.runningApp, app.canBeActivated {
                    Button("process.bring_to_front".localized()) {
                        if app.isActive {
                            NotificationCenter.default.post(name: .StatusBarMenuShouldClose, object: nil)
                        } else {
                            _ = app.activate(options: .activateIgnoringOtherApps)
                        }
                    }
                }
                Button("process.reveal_in_finder".localized()) {
                    NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: process.command)])
                }
                Divider()
                Button("process.terminate".localized(), action: confirmTermination)
            } label: {
                Image(systemName: "ellipsis.circle").frame(width: 18, height: 18)
            }
            .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
            .accessibilityLabel("\(name) · \("More actions".localized())")
            .focused($focused).opacity(hovered || focused ? 1 : 0.45)
        }
        .font(.system(size: 11)).frame(height: 22).contentShape(Rectangle())
        .onHover { hovered = $0 }
    }

    private func confirmTermination() {
        let alert = NSAlert()
        alert.messageText = "process.terminate_alert.text.%@".localizedFormat(process.displayName)
        alert.informativeText = "process.terminate_alert.command.%@".localizedFormat(process.command)
        alert.alertStyle = .warning
        alert.addButton(withTitle: "process.terminate_alert.cancel".localized())
        alert.addButton(withTitle: "process.terminate".localized())
        alert.addButton(withTitle: "process.force_terminate".localized())
        NSApp.activate(ignoringOtherApps: true)
        switch alert.runModal() {
        case .alertSecondButtonReturn:
            if let app = process.runningApp { app.terminate() }
            else { shell("kill \(process.pid)") }
        case .alertThirdButtonReturn:
            if let app = process.runningApp { app.forceTerminate() }
            else { shell("kill -9 \(process.pid)") }
        default: break
        }
    }
}
