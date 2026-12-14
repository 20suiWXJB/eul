//
//  BatteryStore.swift
//  eul
//
//  Created by Gao Sun on 2020/8/7.
//  Copyright © 2020 Gao Sun. All rights reserved.
//

import Combine
import Foundation
import IOKit.ps
import SharedLibrary
import SystemKit

class BatteryStore: ObservableObject {
    private struct Reading {
        let io: Info.Battery
        let current: Int?
        let health: BatteryCapacityInfo?
        let cycles: Int?
        let remaining: String
    }

    private let queue = SamplingQueue("eul.battery")
    private var source: CFRunLoopSource?
    private var healthReadAt: TimeInterval?
    private var failed = false
    private(set) var io = Info.Battery()
    private(set) var capacity: Int?
    private(set) var maxCapacity = 0
    private(set) var designCapacity = 0
    private(set) var cycleCount = 0
    private(set) var timeRemaining = "--"
    let objectWillChange = ObservableObjectPublisher()
    let isValid: Bool
    var acPowered: Bool { io.powerSource == .acPower }
    var charge: Double { io.currentCharge }

    init() {
        var battery = Battery()
        isValid = battery.open() == kIOReturnSuccess
        if isValid { _ = battery.close() }
    }

    var health: Double {
        guard designCapacity > 0, maxCapacity > 0 else {
            return .nan
        }
        return min(max(Double(maxCapacity) / Double(designCapacity), 0), 1)
    }

    func stop() {
        queue.stop()
        if let source = source { CFRunLoopSourceInvalidate(source) }
        source = nil
    }

    func refresh() {
        guard isValid else { return }
        if source == nil {
            source = IOPSNotificationCreateRunLoopSource({ _ in SharedStore.battery.refresh() }, nil)?.takeRetainedValue()
            if let source = source { CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes) }
        }
        let now = ProcessInfo.processInfo.systemUptime
        let checkHealth = healthReadAt.map { now - $0 >= 1800 } ?? true
        queue.run({ [acPowered] () -> Reading? in
            let info = Info.Battery()
            var battery = Battery()
            guard info.currentCharge.isFinite, battery.open() == kIOReturnSuccess else { return nil }
            defer { _ = battery.close() }
            let health = checkHealth || acPowered != (info.powerSource == .acPower)
            let capacity = health ? IOHelper.batteryCapacity() : nil
            let remaining = info.powerSource == .battery ? battery.timeRemainingFormatted() : "∞"
            return Reading(io: info, current: capacity?.currentCapacity ?? IOHelper.currentBatteryCapacity(),
                           health: capacity, cycles: health ? battery.cycleCount() : nil, remaining: remaining)
        }) { [self] value in
            guard let value = value else {
                if failed, io.maxCapacity != 0 {
                    objectWillChange.send()
                    io.maxCapacity = 0
                    capacity = nil
                    timeRemaining = "--"
                    WidgetUpdates.shared.publish(BatteryEntry(outdated: true))
                }
                failed = true
                return
            }
            failed = false
            let powerChanged = value.io.isCharging != io.isCharging || value.io.powerSource != io.powerSource
            let max = value.health?.fullChargeCapacity ?? maxCapacity
            let design = value.health?.designCapacity ?? designCapacity
            if value.health?.health != nil { healthReadAt = now }
            let cycles = value.cycles ?? cycleCount
            if value.io != io || value.current != capacity || value.remaining != timeRemaining || max != maxCapacity || design != designCapacity || cycles != cycleCount {
                objectWillChange.send()
                io = value.io
                capacity = value.current
                timeRemaining = value.remaining
                maxCapacity = max
                designCapacity = design
                cycleCount = cycles
            }
            writeToContainer(urgent: powerChanged)
        }
    }

    private func writeToContainer(urgent: Bool) {
        WidgetUpdates.shared.publish(BatteryEntry(
            isCharging: io.isCharging, acPowered: acPowered, charge: charge, capacity: capacity ?? 0, maxCapacity: maxCapacity, designCapacity: designCapacity, cycleCount: cycleCount, condition: io.condition
        ), urgent: urgent)
    }
}
