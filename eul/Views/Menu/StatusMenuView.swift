import SwiftUI

struct StatusMenuView: SizeChangeView {
    @EnvironmentObject private var uiStore: UIStore
    @EnvironmentObject private var preference: PreferenceStore
    @EnvironmentObject private var components: ComponentsStore<EulMenuComponent>
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var reveal: String?
    var onSizeChange: SizeChange

    private var rows: [[EulMenuComponent]] {
        var rows: [[EulMenuComponent]] = []
        let pair: Set<EulMenuComponent> = [.Fan, .Battery]
        for module in components.activeComponents {
            if let last = rows.last?.first, pair == [last, module],
               preference.panel.expanded.isDisjoint(with: [last.id, module.id])
            {
                rows[rows.count - 1].append(module)
            } else {
                rows.append([module])
            }
        }
        return rows
    }

    var body: some View {
        let settings = preference.panel
        let animated = settings.motion && !reduceMotion
        VStack(spacing: 0) {
            toolbar
            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 8) {
                        ForEach(rows, id: \.self) { row in
                            HStack(spacing: 8) {
                                ForEach(row) { $0.getView() }
                            }.id(row[0].id)
                        }
                        if components.activeComponents.isEmpty {
                            Text("ui.empty".localized()).foregroundStyle(.secondary).padding()
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .background(GeometryReader { reportSize($0) })
                    .onPreferenceChange(SizePreferenceKey.self) { sizes in
                        if let size = sizes.first {
                            onSizeChange?(CGSize(width: settings.density.width, height: size.height + 54))
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .onChange(of: settings.expanded) { reveal = $0.subtracting(settings.expanded).first }
                .onChange(of: settings.rankings) { reveal = $0.subtracting(settings.rankings).first }
                .task(id: reveal) {
                    guard let target = reveal else { return }
                    // Wait for paired modules to split and AppKit to resize the panel.
                    try? await Task.sleep(nanoseconds: animated ? 230_000_000 : 20_000_000)
                    guard !Task.isCancelled else { return }
                    withAnimation(animated ? .easeOut(duration: 0.12) : nil) { proxy.scrollTo(target) }
                    reveal = nil
                }
            }
        }
        .font(.system(size: 13, design: preference.fontDesign.value)).monospacedDigit()
        .transaction { if !animated { $0.animation = nil } }
        .padding(.horizontal, 10).padding(.bottom, 10)
        .frame(width: settings.density.width)
        .preferredColorScheme()
    }

    private var toolbar: some View {
        HStack(spacing: 10) {
            Text("eul").font(.system(size: 21, weight: .bold)).tracking(-1)
            if preference.updateStatus == .available {
                Button("ui.new_version".localized(), action: about).font(.system(size: 11))
            }
            Spacer()
            Button(action: AppDelegate.openPreferences) {
                Image(systemName: "gearshape").frame(width: 22, height: 22)
            }.help("menu.preferences".localized()).accessibilityLabel("menu.preferences".localized())
            Menu {
                Button("\("About".localized()) eul · v\(preference.version ?? "?")", action: about)
                Divider()
                Button("menu.quit".localized(), action: AppDelegate.quit).keyboardShortcut("q")
            } label: {
                Image(systemName: "ellipsis.circle").frame(width: 22, height: 22)
            }
            .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
            .help("More actions".localized()).accessibilityLabel("More actions".localized())
        }
        .buttonStyle(.plain).font(.system(size: 16)).frame(height: 44).padding(.horizontal, 8)
    }

    private func about() {
        uiStore.activeSection = .about
        AppDelegate.openPreferences()
    }
}
