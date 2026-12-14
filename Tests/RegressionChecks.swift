// Compiled with the production sources by run-regressions.py.
import Foundation
import Metal

func bytes(_ values: [UInt8]) -> SMCBytes {
    var result = SMCParamStruct().bytes
    withUnsafeMutableBytes(of: &result) { buffer in
        for (index, value) in values.enumerated() { buffer[index] = value }
    }
    return result
}

func floatBytes(_ value: Float) -> SMCBytes {
    var bits = value.bitPattern.littleEndian
    return withUnsafeBytes(of: &bits) { bytes(Array($0)) }
}

func expectThrow(_ operation: () throws -> Void) {
    do {
        try operation()
        fatalError("Expected an error")
    } catch {}
}

func checkRegressions() throws {
    precondition(MemoryLayout<SMCParamStruct>.stride == 80)
    precondition(MemoryLayout<SMCParamStruct>.offset(of: \.keyInfo) == 28)
    precondition(MemoryLayout<SMCParamStruct>.offset(of: \.result) == 40)
    precondition(MemoryLayout<SMCParamStruct>.offset(of: \.data32) == 44)
    precondition(MemoryLayout<SMCParamStruct>.offset(of: \.bytes) == 48)

    let float = try SMCKit.decodeNumber(floatBytes(48.25), info: DataTypes.FLT)
    let positive = try SMCKit.decodeNumber(bytes([0x30, 0x80]), info: DataTypes.SP78)
    let negative = try SMCKit.decodeNumber(bytes([0xF5, 0x80]), info: DataTypes.SP78)
    let fraction = try SMCKit.decodeNumber(bytes([0x01, 0x03]), info: DataTypes.FPE2)
    let stoppedFloat = try SMCKit.decodeNumber(floatBytes(0), info: DataTypes.FLT)
    let stoppedFPE2 = try SMCKit.decodeNumber(bytes([0, 0]), info: DataTypes.FPE2)
    precondition(float == 48.25 && positive == 48.5 && negative == -10.5)
    precondition(fraction == 64.75 && stoppedFloat == 0 && stoppedFPE2 == 0)
    expectThrow { _ = try SMCKit.decodeNumber(bytes([0]), info: DataTypes.UInt8) }
    expectThrow { _ = try SMCKit.decodeNumber(bytes([0]), info: DataType(type: DataTypes.FLT.type, size: 2)) }
    expectThrow { _ = try SMCKit.decodeNumber(floatBytes(.nan), info: DataTypes.FLT) }
    expectThrow { _ = try SMCKit.decodeNumber(floatBytes(.infinity), info: DataTypes.FLT) }

    let mappings = TemperatureSensors.appleSilicon(chip: "Apple M4 Pro")
    precondition(mappings.contains { $0.code.toString() == "Tp09" && $0.group == .cpu })
    precondition(mappings.contains { $0.code.toString() == "Tg0L" && $0.group == .gpu })
    precondition(mappings.contains { $0.code.toString() == "Tg1U" && $0.group == .gpu })
    precondition(mappings.contains { $0.code.toString() == "Tm0p" && $0.group == .memory })
    let sensor = TemperatureData(sensor: mappings[0], temp: 42)
    expectThrow {
        try sensor.refresh(unit: .celius) { _, _ in throw SMCKit.SMCError.invalidDataValue }
    }
    precondition(sensor.temp == nil)
    try sensor.refresh(unit: .fahrenheit) { _, unit in
        precondition(unit == .fahrenheit)
        return TemperatureUnit.toFahrenheit(float)
    }
    precondition(abs(sensor.temp! - 118.85) < 0.000001)

    let apple = GPU(deviceId: "123", model: "Apple GPU", vendor: "Apple", registryID: 123)
    let fixture: NSDictionary = ["eulRegistryID": UInt64(123), "PerformanceStatistics": ["Device Utilization %": 27]]
    let statistic = GPU.statistic(from: fixture)!
    precondition(statistic.pciMatch == nil && statistic.matches(apple))
    precondition(statistic.usagePercentage == 27 && statistic.temperature == nil && statistic.coreClock == nil && statistic.memoryClock == nil)
    precondition(!statistic.matches(GPU(deviceId: "124", registryID: 124)))
    let intel = GPU(deviceId: "0x1234")
    let pci: NSDictionary = ["IOPCIMatch": "0x12348086", "PerformanceStatistics": ["GPU Activity(%)": 0]]
    precondition(GPU.statistic(from: pci)!.matches(intel))
    precondition(GPU.statistic(from: ["PerformanceStatistics": [:]]) == nil)
    precondition(GPU.statistic(from: ["PerformanceStatistics": ["Device Utilization %": 101]]) == nil)
    precondition(GPU.statistic(from: ["PerformanceStatistics": ["Device Utilization %": Double.nan]]) == nil)
    let badTemperature: NSDictionary = ["PerformanceStatistics": ["Device Utilization %": 2, "Temperature(C)": Double.infinity]]
    precondition(GPU.statistic(from: badTemperature)!.temperature == nil)

    checkBatteryCapacity()

    try checkWidgetSharing()
    print("PASS: SMC layout/decoding, missing readings/recovery, sensor groups, GPU registry/PCI matching")
}

struct RegressionProvider: StandardProvider {
    typealias WidgetEntry = MemoryEntry
}

func checkWidgetSharing() throws {
    precondition(Container.isSharedStorageAvailable)
    let defaults = Container.defaults!
    defer {
        defaults.removePersistentDomain(forName: regressionSuiteName)
        defaults.synchronize()
    }
    let provider = RegressionProvider()
    let now = Date()
    precondition(Container.get(MemoryEntry.self) == nil)
    let missing = provider.makeTimeline(at: now)
    precondition(missing.entries.count == 1 && missing.entries[0].status == .waiting)
    precondition(missing.policy == .after(now.addingTimeInterval(15)))

    defaults.set(Data("invalid plist".utf8), forKey: MemoryEntry.containerKey)
    precondition(Container.get(MemoryEntry.self) == nil)
    precondition(provider.makeTimeline(at: now).entries[0].status == .waiting)

    let entry = MemoryEntry(date: now.addingTimeInterval(-30), used: 10, total: 18, temp: 50)
    Container.set(entry)
    let decoded = Container.get(MemoryEntry.self)!
    precondition(decoded.date == entry.date && decoded.used == 10 && decoded.total == 18 && decoded.temp == 50)
    let stale = now.addingTimeInterval(30)
    let expiry = now.addingTimeInterval(270)
    let timeline = provider.makeTimeline(at: now)
    precondition(timeline.entries.map(\.date) == [now, stale, expiry])
    precondition(timeline.entries.map(\.status) == [.fresh, .stale, .expired])
    precondition(timeline.entries[1].sample?.date == entry.date && timeline.entries[1].sample?.used == 10)
    precondition(timeline.policy == .after(now.addingTimeInterval(15)))
    precondition(provider.makeTimeline(at: stale.addingTimeInterval(-1)).entries.first?.status == .fresh)
    precondition(provider.makeTimeline(at: stale).entries.map(\.status) == [.stale, .expired])
    precondition(provider.makeTimeline(at: expiry.addingTimeInterval(-1)).entries.first?.status == .stale)
    precondition(provider.makeTimeline(at: expiry).entries.map(\.status) == [.expired])

    Container.set(CpuEntry(temp: 48, usageSystem: 12, usageUser: 24))
    Container.set(BatteryEntry(acPowered: true, charge: 0.75, capacity: 4500, maxCapacity: 6000))
    Container.set(NetworkEntry(inSpeedInByte: 4096, outSpeedInByte: 512))
    defaults.synchronize()
    let reader = Process()
    reader.executableURL = URL(fileURLWithPath: CommandLine.arguments[0])
    reader.arguments = ["--read-widget"]
    try reader.run()
    reader.waitUntilExit()
    precondition(reader.terminationStatus == 0)

    Container.set(MemoryEntry(date: now, outdated: true))
    precondition(provider.makeTimeline(at: now).entries.map(\.status) == [.unavailable])
    print("PASS: isolated Widget storage, missing/corrupt readings, 60s stale and 300s expiry timelines")
}

func checkBatteryCapacity() {
    // macOS 26/27 on Apple Silicon: the mAh values live in the BatteryData
    // dictionaries, while the top-level capacities are percentages.
    let modern = BatteryCapacityInfo(
        topLevel: ["MaxCapacity": 100, "CurrentCapacity": 80, "CycleCount": 47],
        topBatteryData: [
            "DesignCapacity": 6249,
            "FullChargeCapacity": 6217,
            "NominalChargeCapacity": 6369,
            "RemainingCapacity": 4913,
            "MaxCapacity": 100,
            "CurrentCapacity": 80,
        ],
        packBatteryData: [
            "DesignCapacity": 6249,
            "AppleRawMaxCapacity": 6217,
            "AppleRawCurrentCapacity": 4913,
        ]
    )
    precondition(modern.designCapacity == 6249)
    precondition(modern.fullChargeCapacity == 6217)
    precondition(modern.currentCapacity == 4913)
    let modernHealth = modern.health!
    precondition(abs(modernHealth - 0.99488) < 0.00001)
    precondition(Int((modernHealth * 100).rounded()) == 99)

    // Intel layout: legacy top-level keys are in mAh and there is no BatteryData.
    let intel = BatteryCapacityInfo(
        topLevel: ["DesignCapacity": 6075, "AppleRawMaxCapacity": 4957, "CurrentCapacity": 3000, "MaxCapacity": 5000],
        topBatteryData: nil,
        packBatteryData: nil
    )
    precondition(intel.designCapacity == 6075)
    precondition(intel.fullChargeCapacity == 4957)
    precondition(intel.currentCapacity == 3000)
    precondition(abs(intel.health! - 0.81596) < 0.0001)

    // Apple Silicon before macOS 26: the raw capacity was still at the top level.
    let legacyAppleSilicon = BatteryCapacityInfo(
        topLevel: ["DesignCapacity": 5200, "AppleRawMaxCapacity": 5100, "CurrentCapacity": 2600],
        topBatteryData: nil,
        packBatteryData: nil
    )
    precondition(legacyAppleSilicon.designCapacity == 5200)
    precondition(legacyAppleSilicon.fullChargeCapacity == 5100)
    precondition(legacyAppleSilicon.currentCapacity == 2600)

    // Percentage-only machines must not report percentages as mAh.
    let unsupported = BatteryCapacityInfo(
        topLevel: ["MaxCapacity": 100, "CurrentCapacity": 80],
        topBatteryData: nil,
        packBatteryData: nil
    )
    precondition(unsupported.designCapacity == nil)
    precondition(unsupported.fullChargeCapacity == nil)
    precondition(unsupported.currentCapacity == nil)
    precondition(unsupported.health == nil)

    // Zero/negative values are treated as missing; over-capacity is clamped.
    let invalid = BatteryCapacityInfo(
        topLevel: ["DesignCapacity": 0, "AppleRawMaxCapacity": -5],
        topBatteryData: ["DesignCapacity": 0],
        packBatteryData: ["AppleRawMaxCapacity": 0]
    )
    precondition(invalid.health == nil)
    let oversized = BatteryCapacityInfo(
        topLevel: ["DesignCapacity": 100, "AppleRawMaxCapacity": 105],
        topBatteryData: nil,
        packBatteryData: nil
    )
    precondition(oversized.health == 1.0)

    // The shared widget entry uses the same clamping and stays N/A when missing.
    let entry = BatteryEntry(capacity: 4913, maxCapacity: 6217, designCapacity: 6249)
    precondition(abs(entry.health - 0.99488) < 0.00001)
    precondition(BatteryEntry(maxCapacity: 100, designCapacity: 0).health.isNaN)
    precondition(BatteryEntry(maxCapacity: 105, designCapacity: 100).health == 1.0)

    print("PASS: battery capacity resolution (Apple Silicon BatteryData, Intel fallback) and health clamping")
}

func probeHardware() throws {
    try SMCKit.open()
    defer { SMCKit.close() }
    for sensor in try SMCKit.allKnownTemperatureSensors() {
        do {
            let info = try SMCKit.keyInformation(sensor.code)
            let value = try SMCKit.temperature(sensor.code, unit: .celius)
            let cached = try SMCKit.temperature(sensor.code, unit: .celius)
            precondition(value.isFinite && cached.isFinite)
            print("SENSOR", sensor.group, sensor.code.toString(), info.type.toString(), value)
        } catch { print("SENSOR unavailable", sensor.code.toString(), error) }
    }
    for id in 0..<(try SMCKit.fanCount()) {
        print("FAN", id, "current", try SMCKit.fanCurrentSpeed(id), "min", try SMCKit.fanMinSpeed(id), "max", try SMCKit.fanMaxSpeed(id))
    }
    let battery = IOHelper.batteryCapacity()
    print(
        "BATTERY",
        "design", battery.designCapacity as Any,
        "full", battery.fullChargeCapacity as Any,
        "current", battery.currentCapacity as Any,
        "health", battery.health.map { String(format: "%.2f%%", $0 * 100) } as Any
    )
    for gpu in GPU.getGPUs() ?? [] {
        print("GPU", gpu.model ?? "N/A", "registryID", gpu.registryID ?? 0)
        for _ in 0..<5 {
            let value = GPU.getInfo()?.first { $0.matches(gpu) }
            print("GPU sample", value?.usagePercentage as Any, "temperature", value?.temperature as Any, "clock", value?.coreClock as Any)
            Thread.sleep(forTimeInterval: 1)
        }
    }
    if CommandLine.arguments.contains("--gpu-load") { try probeGPULoad() }
}

func probeGPULoad() throws {
    guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else {
        fatalError("Metal unavailable")
    }
    let library = try device.makeLibrary(source: """
    #include <metal_stdlib>
    using namespace metal;
    kernel void work(device float *output [[buffer(0)]], uint id [[thread_position_in_grid]]) {
        float value = float(id) * 0.001;
        for (uint i = 0; i < 256; ++i) { value = sin(value) + 0.01; }
        output[id] = value;
    }
    """, options: nil)
    let pipeline = try device.makeComputePipelineState(function: library.makeFunction(name: "work")!)
    let buffer = device.makeBuffer(length: 65536 * MemoryLayout<Float>.size)!
    let end = Date().addingTimeInterval(4)
    var nextSample = Date()
    while Date() < end {
        let command = queue.makeCommandBuffer()!
        let encoder = command.makeComputeCommandEncoder()!
        encoder.setComputePipelineState(pipeline)
        encoder.setBuffer(buffer, offset: 0, index: 0)
        encoder.dispatchThreads(MTLSize(width: 65536, height: 1, depth: 1),
                                threadsPerThreadgroup: MTLSize(width: pipeline.threadExecutionWidth, height: 1, depth: 1))
        encoder.endEncoding()
        command.commit()
        command.waitUntilCompleted()
        if Date() >= nextSample {
            print("GPU under Metal load", GPU.getInfo()?.map { $0.usagePercentage } as Any)
            nextSample = Date().addingTimeInterval(0.5)
        }
    }
}

if CommandLine.arguments.contains("--read-widget") {
    let entry = Container.get(MemoryEntry.self)!
    precondition(entry.used == 10 && entry.total == 18 && entry.temp == 50 && entry.status(at: Date()) == .fresh)
    let cpu = Container.get(CpuEntry.self)!
    let battery = Container.get(BatteryEntry.self)!
    let network = Container.get(NetworkEntry.self)!
    precondition(cpu.status(at: Date()) == .fresh && cpu.temp == 48 && cpu.usageUser == 24 && cpu.usageSystem == 12)
    precondition(battery.status(at: Date()) == .fresh && battery.acPowered && battery.charge == 0.75 && battery.capacity == 4500)
    precondition(network.status(at: Date()) == .fresh && network.inSpeedInByte == 4096 && network.outSpeedInByte == 512)
    print("PASS: separate process read all four Widget kinds")
    exit(0)
}

func checkSchedulingAndUpdates() {
    let interval = CurrentValueSubject<Int?, Never>(1)
    var ticks = 0
    var stops = 0
    let task = RefreshScheduler.schedule(interval, onStop: { stops += 1 }) { ticks += 1 }
    interval.send(1)
    precondition(ticks == 1)
    for _ in 0..<10 {
        interval.send(nil)
        interval.send(nil)
        interval.send(2)
        interval.send(1)
    }
    precondition(ticks == 21 && stops == 10)
    RunLoop.main.run(until: Date().addingTimeInterval(1.3))
    precondition(ticks == 22)
    interval.send(nil)
    RunLoop.main.run(until: Date().addingTimeInterval(1.1))
    precondition(ticks == 22 && stops == 11)
    task.cancel()

    func status(_ tag: String, code: Int = 200) -> UpdateStatus {
        let response = HTTPURLResponse(url: URL(string: "https://example.invalid")!, statusCode: code, httpVersion: nil, headerFields: nil)!
        return UpdateStatus.result(data: Data(#"{"tag_name":"\#(tag)"}"#.utf8), response: response, version: "1.6.5")
    }
    precondition(status("v1.6.10") == .available && status("1.6.5") == .current && status("v1.6.4") == .current)
    precondition(status("v2.0", code: 403) == .failed && status("invalid") == .failed && status("\"") == .failed)
    print("PASS: single refresh timer, 10 sleep/wake and rate changes, stopped timers, version and failure states")
}

func checkNetwork() {
    var values: [String: [String: Any]] = [
        NetworkInterfaces.orderKey: ["ServiceOrder": ["hidden", "usb", "wifi", "duplicate"]],
        "Setup:/Network/Service/hidden/Interface": ["DeviceName": "en5", "HiddenConfiguration": true],
        "Setup:/Network/Service/usb/Interface": ["DeviceName": "en6"],
        "Setup:/Network/Service/wifi/Interface": ["DeviceName": "en0"],
        "Setup:/Network/Service/duplicate/Interface": ["DeviceName": "en0"],
        "State:/Network/Interface/en6/Link": ["Active": true],
        "State:/Network/Interface/en0/IPv4": [:],
    ]
    let interfaces = NetworkInterfaces(values)
    precondition(interfaces.ports.map(\.device) == ["en6", "en0"])
    precondition(interfaces.selectedDevice(nil) == "en6" && interfaces.selectedDevice("en0") == "en0")
    values["State:/Network/Interface/en6/Link"] = ["Active": false]
    let disconnected = NetworkInterfaces(values)
    precondition(disconnected.selectedDevice(nil) == "en0" && disconnected.selectedDevice("en6") == nil)
    precondition(NetworkInterfaces([:]).selectedDevice(nil) == nil)

    let base = NetworkSample(source: "en6", inBytes: UInt64(UInt32.max), outBytes: 0, time: 10)
    let next = NetworkSample(source: "en6", inBytes: base.inBytes + 3000, outBytes: 600, time: 13)
    precondition(next.rate(since: base) == NetworkRate(download: 1000, upload: 200))
    precondition(next.rate(since: nil) == nil && next.rate(since: next) == nil)
    precondition(NetworkSample(source: "en0", inBytes: 9_999_999_999, outBytes: 600, time: 16).rate(since: next) == nil)
    precondition(NetworkSample(source: "en6", inBytes: 0, outBytes: 0, time: 16).rate(since: next) == nil)
    precondition(NetworkSample(source: "en6", inBytes: next.inBytes, outBytes: 600, time: 16).rate(since: next) == NetworkRate(download: 0, upload: 0))
    print("PASS: interface order, manual disconnect, switch/reset, monotonic time, 64-bit counters and zero traffic")
}

func checkNetworkActivity() {
    let header = ",bytes_out,bytes_in,\n"
    let first = NetworkActivity.parse(header + "app.one.1,0,0,\napp.2,0,0,\napp.3,0,0,\napp.4,0,0,\nold.5,0,0,", at: 10)
    let next = NetworkActivity.parse(header + "app.one.1,200,300,\napp.2,1000,0,\napp.3,200,0,\napp.4,0,400,\nnew.5,5000,0,\nbad.6,,0,", at: 12)
    let top = NetworkActivity.top(next, since: first)
    precondition(top.map(\.pid) == [2, 1, 4] && top[1].name == "app.one")
    precondition(top[1].rate == NetworkRate(download: 150, upload: 100))
    precondition(NetworkActivity.top(first, since: [:]).isEmpty && next[6] == nil)
    precondition(NetworkActivity.parse("", at: 10).isEmpty && NetworkActivity.parse("bad header", at: 10).isEmpty)
    precondition(NetworkActivity.top(first, since: next).isEmpty)
    precondition(RankingCommand.path(pid: -1) == nil)
    print("PASS: nettop missing/invalid rows, reordered columns, PID reuse, first sample and top three")
}

func checkRankingCommands() {
    let completed = DispatchSemaphore(value: 0)
    let command = RankingCommand("/bin/echo", ["sample"]) { output in
        precondition(!Thread.isMainThread && output == "sample\n")
        completed.signal()
    }
    withExtendedLifetime(command) {
        precondition(completed.wait(timeout: .now() + 3) == .success)
    }
    let cancelled = DispatchSemaphore(value: 0)
    var pending: RankingCommand? = RankingCommand("/bin/sleep", ["10"]) { _ in cancelled.signal() }
    precondition(pending != nil)
    pending = nil
    precondition(cancelled.wait(timeout: .now() + 3) == .success)
    print("PASS: ranking command background delivery and cancellation during launch")
}

func checkSamplingPlan() {
    let closed = SamplingPlan(status: [.Memory], menu: [.CPU, .GPU, .Battery, .Fan, .Disk, .Network], opened: false,
                              widgets: [], graphs: [], statusTemperatures: [.CPU], showLoad: true)
    precondition(closed.active == [.CPU, .GPU, .Memory] && closed.history == [.CPU, .GPU])
    precondition(closed.temperatures.isEmpty && !closed.loadAverage)
    let open = SamplingPlan(status: [.Memory], menu: [.CPU, .GPU, .Fan, .Battery, .Disk], opened: true,
                            widgets: [.Network], graphs: [.Memory], statusTemperatures: [.Memory], showLoad: false)
    precondition(open.active == [.CPU, .GPU, .Memory, .Fan, .Battery, .Disk, .Network])
    precondition(open.history == [.CPU, .GPU, .Memory] && open.temperatures == [.cpu, .gpu, .memory] && open.loadAverage)
    let widgets = SamplingPlan(status: [], menu: [], opened: false, widgets: [.CPU, .Memory, .Network, .Battery],
                               graphs: [], statusTemperatures: [], showLoad: false)
    precondition(widgets.temperatures == [.cpu, .memory] && widgets.history.isEmpty)
    precondition(open.requiresMoreHardware(than: closed))
    precondition(!closed.requiresMoreHardware(than: open))
    var diskOnlyChange = closed
    diskOnlyChange.active.insert(.Disk)
    precondition(!diskOnlyChange.requiresMoreHardware(than: closed))
    precondition(!SamplingPlan().needsHardware)
    precondition(TemperatureSensors.CPU_0_DIE.measurementGroup == .cpu)
    precondition(TemperatureSensors.GPU_0_PROXIMITY.measurementGroup == .gpu)
    precondition(TemperatureSensors.MEM_SLOTS_PROXIMITY.measurementGroup == .memory)
    print("PASS: hidden, visible and widget-only demand, chart history, Apple Silicon and Intel temperature selection")
}

func checkSamplingQueue() {
    let queue = SamplingQueue("eul.regression")
    let gate = DispatchSemaphore(value: 0)
    var received = [Int]()
    queue.run({
        precondition(!Thread.isMainThread)
        precondition(gate.wait(timeout: .now() + 2) == .success)
        return 0
    }) { received.append($0) }
    queue.stop()
    for i in 1...20 {
        queue.run({ i }) { value in
            precondition(Thread.isMainThread)
            received.append(value)
        }
    }
    gate.signal()
    let deadline = Date().addingTimeInterval(2)
    while received.isEmpty && Date() < deadline { RunLoop.main.run(until: Date().addingTimeInterval(0.01)) }
    precondition(received == [20])
    SamplingQueue.deliver {
        received.append(21)
        DispatchQueue.main.async { received.append(23) }
    }
    SamplingQueue.deliver { received.append(22) }
    let end = Date().addingTimeInterval(2)
    while received.count < 4 && Date() < end { RunLoop.main.run(until: Date().addingTimeInterval(0.01)) }
    precondition(received == [20, 21, 22, 23])
    print("PASS: serial hardware sampling, coalesced events, suppressed stale results and batched main-thread delivery")
}

func checkWidgetDemand() {
    var demand = WidgetDemand()
    precondition(demand.resolve([]).isEmpty)
    precondition(demand.resolve([.CPU, .Memory]) == [.CPU, .Memory])
    precondition(demand.resolve([.CPU]) == [.CPU, .Memory])
    precondition(demand.resolve([.CPU]) == [.CPU])
    precondition(demand.resolve([]) == [.CPU])
    precondition(demand.resolve([.CPU]) == [.CPU])
    precondition(demand.resolve(nil) == [.CPU, .Memory, .Network, .Battery])
    precondition(demand.resolve([.CPU]) == [.CPU])
    precondition(demand.resolve([]) == [.CPU])
    precondition(demand.resolve([]).isEmpty)
    print("PASS: Widget demand tolerates a missing poll and recovers after error or removal")
}

func checkWidgetThrottle() {
    var throttle = WidgetThrottle()
    let kinds = [CpuEntry.kind, MemoryEntry.kind, BatteryEntry.kind, NetworkEntry.kind]
    var requests = 0
    for time in stride(from: 0, to: 3600, by: 3) {
        for kind in kinds where throttle.accept(kind, at: Double(time), outdated: false) { requests += 1 }
    }
    precondition(requests == 960)
    precondition(throttle.accept(BatteryEntry.kind, at: 3598, outdated: false, urgent: true))
    precondition(!throttle.accept(BatteryEntry.kind, at: 3599, outdated: false))
    precondition(throttle.accept(NetworkEntry.kind, at: 3598, outdated: true))
    precondition(throttle.accept(NetworkEntry.kind, at: 3599, outdated: false))
    throttle.reset(CpuEntry.kind)
    precondition(throttle.accept(CpuEntry.kind, at: 3599, outdated: false))
    precondition(!throttle.accept(MemoryEntry.kind, at: 3599, outdated: false))
    print("PASS: four Widget kinds 4800 -> 960 hourly requests, power changes, invalidation, recovery and wake override")
}

func checkPanelPreferences() throws {
    let fresh = PanelPreferences()
    precondition(fresh.density.width == 380 && fresh.contrast == 0.45 && fresh.motion)
    precondition(fresh.expanded.isEmpty && fresh.rankings.isEmpty)
    let old: [String: Any] = ["liquidGlassStyle": "card", "liquidGlassIntensity": 0.2,
                              "liquidGlassOpacity": 0.1, "textDisplay": "compact",
                              "showCPUTopActivities": true, "showRAMTopActivities": false, "showNetworkTopActivities": true]
    var settings = PanelPreferences(old)
    precondition(settings.contrast == 0.2 && settings.density.width == 340)
    precondition(settings.expanded == ["CPU", "Network"] && settings.rankings == settings.expanded)
    precondition(PanelPreferences(["liquidGlassOpacity": 0.9]).contrast == 0.6)
    precondition(PanelPreferences(["liquidGlassOpacity": 0.1]).contrast == 0.9)
    precondition(PanelPreferences(["liquidGlassStyle": "clear"]).contrast < PanelPreferences(["liquidGlassStyle": "card"]).contrast)
    settings.density = .spacious
    settings.motion = false
    settings.contrast = 0
    settings.expanded = []
    settings.rankings = ["CPU"]
    let data = try JSONSerialization.data(withJSONObject: old.merging(settings.dictionary) { _, new in new })
    let restored = PanelPreferences(try JSONSerialization.jsonObject(with: data) as! [String: Any])
    precondition(restored.density.width == 420 && restored.contrast == 0 && !restored.motion)
    precondition(restored.expanded.isEmpty && restored.rankings == ["CPU"])
    print("PASS: panel defaults, glass migration, density and independent disclosure persistence")
}

try checkPanelPreferences()
try checkRegressions()
checkSamplingPlan()
checkSamplingQueue()
checkWidgetDemand()
checkWidgetThrottle()
checkRankingCommands()
checkNetworkActivity()
checkNetwork()
checkSchedulingAndUpdates()
if CommandLine.arguments.contains("--hardware") { try probeHardware() }
