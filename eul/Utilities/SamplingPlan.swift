import Foundation
import SharedLibrary

struct SamplingPlan: Equatable {
    var widgets = Set<EulComponent>()
    var active = Set<EulComponent>()
    var temperatures = Set<TemperatureSensor.Group>()
    var history = Set<EulComponent>()
    var loadAverage = false

    init() {}

    init(status: Set<EulComponent>, menu: Set<EulComponent>, opened: Bool, widgets: Set<EulComponent>,
         graphs: Set<EulComponent>, statusTemperatures: Set<EulComponent>, showLoad: Bool)
    {
        self.widgets = widgets
        let visible = opened ? menu : []
        history = graphs.intersection(status).union(menu.intersection([.CPU, .GPU]))
        active = status.union(visible).union(history).union(widgets)
        let thermals = visible.union(widgets).union(status.intersection(statusTemperatures))
        if thermals.contains(.CPU) { temperatures.insert(.cpu) }
        if thermals.contains(.GPU) { temperatures.insert(.gpu) }
        if thermals.contains(.Memory) { temperatures.insert(.memory) }
        loadAverage = visible.contains(.CPU) || (status.contains(.CPU) && showLoad)
    }

    private var hardware: Set<EulComponent> { active.intersection([.CPU, .GPU, .Memory, .Fan]) }
    var needsHardware: Bool { !hardware.isEmpty }

    func requiresMoreHardware(than previous: SamplingPlan) -> Bool {
        !hardware.isSubset(of: previous.hardware) || !temperatures.isSubset(of: previous.temperatures) ||
            (loadAverage && !previous.loadAverage)
    }
}

extension TemperatureSensor {
    var measurementGroup: Group {
        switch name {
        case "CPU_0_DIE", "CPU_0_PROXIMITY": return .cpu
        case "GPU_0_PROXIMITY": return .gpu
        case "MEM_SLOTS_PROXIMITY": return .memory
        default: return group
        }
    }
}
