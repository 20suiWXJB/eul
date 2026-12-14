import Combine
import Foundation
import SharedLibrary
import WidgetKit

final class WidgetUpdates: ObservableObject {
    static let shared = WidgetUpdates()
    private static let components: [String: EulComponent] = [CpuEntry.kind: .CPU, MemoryEntry.kind: .Memory,
                                                             BatteryEntry.kind: .Battery, NetworkEntry.kind: .Network]
    // If WidgetKit cannot report configurations (e.g. ad-hoc signing), keep the shared data alive.
    @Published private(set) var installed = Set(components.values) {
        didSet {
            for (kind, component) in Self.components where !installed.contains(component) { throttle.reset(kind) }
        }
    }

    private var querying = false
    private var throttle = WidgetThrottle()

    func reset() {
        throttle = WidgetThrottle()
    }

    func temperatureUnitChanged() {
        throttle.reset(CpuEntry.kind)
        throttle.reset(MemoryEntry.kind)
    }

    func publish<Entry: SharedWidgetEntry>(_ entry: Entry, urgent: Bool = false) {
        guard let component = Self.components[Entry.kind], installed.contains(component), Container.isSharedStorageAvailable,
              throttle.accept(Entry.kind, at: ProcessInfo.processInfo.systemUptime, outdated: entry.outdated, urgent: urgent) else { return }
        Container.set(entry)
        WidgetCenter.shared.reloadTimelines(ofKind: Entry.kind)
    }

    func checkConfigurations() {
        guard !querying else { return }
        querying = true
        WidgetCenter.shared.getCurrentConfigurations { result in
            DispatchQueue.main.async { [self] in
                querying = false
                let next: Set<EulComponent>
                switch result {
                case let .success(configurations): next = Set(configurations.compactMap { Self.components[$0.kind] })
                case .failure: next = Set(Self.components.values)
                }
                if next != installed { installed = next }
            }
        }
    }
}

struct WidgetThrottle {
    private var last: [String: (time: TimeInterval, outdated: Bool)] = [:]

    mutating func reset(_ kind: String) { last[kind] = nil }

    mutating func accept(_ kind: String, at time: TimeInterval, outdated: Bool, urgent: Bool = false) -> Bool {
        if let previous = last[kind], !urgent, previous.outdated == outdated, time - previous.time < 15 { return false }
        last[kind] = (time, outdated)
        return true
    }
}
