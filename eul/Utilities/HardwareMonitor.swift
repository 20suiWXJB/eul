import AppKit
import Combine
import SharedLibrary

final class HardwareMonitor {
    private var subscriptions = Set<AnyCancellable>()
    private let demand = CurrentValueSubject<SamplingPlan, Never>(SamplingPlan())
    private var plan: SamplingPlan { demand.value }
    private var awake = false
    private var opened = false

    func start() {
        let preference = SharedStore.preference
        SharedStore.ui.$isAwake.removeDuplicates().sink { [weak self] value in
            guard let self else { return }
            if !value { WidgetUpdates.shared.reset() }
            awake = value
            updatePlan()
        }.store(in: &subscriptions)
        SharedStore.ui.$menuOpened.removeDuplicates().sink { [weak self] value in
            guard let self else { return }
            opened = value
            let wasActive = plan.active
            updatePlan()
            if value, awake {
                if wasActive.contains(.Disk) && plan.active.contains(.Disk) { SharedStore.disk.refresh() }
                if wasActive.contains(.Battery) && plan.active.contains(.Battery) { SharedStore.battery.refresh() }
            }
        }.store(in: &subscriptions)
        let changes = [SharedStore.components.objectWillChange, SharedStore.menuComponents.objectWillChange,
                       SharedStore.componentConfig.objectWillChange, SharedStore.cpuTextComponents.objectWillChange,
                       SharedStore.memoryTextComponents.objectWillChange, SharedStore.gpuTextComponents.objectWillChange,
                       WidgetUpdates.shared.objectWillChange]
        Publishers.MergeMany(changes).receive(on: DispatchQueue.main).sink { [weak self] in self?.updatePlan() }.store(in: &subscriptions)

        let smc = demand.combineLatest(preference.$smcRefreshRate).map { $0.needsHardware ? $1 : nil }
        RefreshScheduler.schedule(smc, onStop: SmcControl.shared.stop) { [weak self] in
            if let plan = self?.plan { SmcControl.shared.refresh(plan) }
        }.store(in: &subscriptions)
        let network = demand.combineLatest(preference.$networkRefreshRate).map { $0.active.contains(.Network) ? $1 : nil }
        RefreshScheduler.schedule(network, onStop: SharedStore.network.stop, perform: SharedStore.network.refresh).store(in: &subscriptions)
        RefreshScheduler.schedule(demand.map { $0.active.contains(.Disk) ? 20 : nil }, onStop: SharedStore.disk.stop,
                                  perform: SharedStore.disk.refresh).store(in: &subscriptions)
        RefreshScheduler.schedule(demand.map { $0.active.contains(.Battery) ? 30 : nil }, onStop: SharedStore.battery.stop,
                                  perform: SharedStore.battery.refresh).store(in: &subscriptions)
        RefreshScheduler.schedule(SharedStore.ui.$isAwake.map { $0 ? 30 : nil }, perform: WidgetUpdates.shared.checkConfigurations).store(in: &subscriptions)
        preference.$temperatureUnit.removeDuplicates().dropFirst().receive(on: DispatchQueue.main).sink { [weak self] _ in
            if let plan = self?.plan, plan.needsHardware { SmcControl.shared.refresh(plan) }
        }.store(in: &subscriptions)
        let center = NSWorkspace.shared.notificationCenter
        center.publisher(for: NSWorkspace.didMountNotification).merge(with: center.publisher(for: NSWorkspace.didUnmountNotification))
            .receive(on: DispatchQueue.main).sink { [weak self] _ in
                if self?.plan.active.contains(.Disk) == true { SharedStore.disk.refresh() }
            }.store(in: &subscriptions)
    }

    private func updatePlan() {
        guard awake else { demand.send(SamplingPlan()); return }
        let bar = SharedStore.components
        let cpu = SharedStore.cpuTextComponents
        let gpu = SharedStore.gpuTextComponents
        let memory = SharedStore.memoryTextComponents
        var temperatures = Set<EulComponent>()
        if cpu.showComponents, cpu.activeComponents.contains(.temperature) { temperatures.insert(.CPU) }
        if gpu.showComponents, gpu.activeComponents.contains(.temperature) { temperatures.insert(.GPU) }
        if memory.showComponents, memory.activeComponents.contains(.temperature) { temperatures.insert(.Memory) }
        let status = Set(bar.showComponents ? bar.activeComponents : [])
        let menu = Set(SharedStore.menuComponents.activeComponents.compactMap { EulComponent(rawValue: $0.rawValue) })
        let next = SamplingPlan(status: status, menu: menu, opened: opened, widgets: WidgetUpdates.shared.installed,
                                graphs: status.filter { $0.isGraphAvailable && SharedStore.componentConfig[$0].showGraph },
                                statusTemperatures: temperatures, showLoad: cpu.showComponents && cpu.activeComponents.contains { $0 != .temperature && $0 != .usagePercentage })
        guard next != plan else { return }
        // Starting a timer already samples immediately. Keep any in-flight sample when demand only shrinks.
        let refresh = plan.needsHardware && next.requiresMoreHardware(than: plan)
        let addedBattery = next.widgets.contains(.Battery) && !plan.widgets.contains(.Battery) && plan.active.contains(.Battery)
        if refresh { SmcControl.shared.stop() }
        demand.send(next)
        if refresh { SmcControl.shared.refresh(next) }
        if addedBattery { SharedStore.battery.refresh() }
    }
}
