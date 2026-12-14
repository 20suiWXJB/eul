//
//  IOHelper.swift
//  eul
//
//  Created by Gao Sun on 2021/1/23.
//  Copyright © 2021 Gao Sun. All rights reserved.
//

import Foundation
import IOKit

enum IOHelper {
    static func getProperties(entry: io_object_t) -> NSDictionary? {
        var serviceDict: Unmanaged<CFMutableDictionary>?

        defer {
            serviceDict?.release()
        }

        if IORegistryEntryCreateCFProperties(entry, &serviceDict, kCFAllocatorDefault, 0) != kIOReturnSuccess {
            return nil
        }

        return serviceDict?.takeUnretainedValue()
    }

    static func getPropertyList(for service: String, property: String? = nil) -> [NSDictionary]? {
        var iterator = io_iterator_t()

        defer {
            IOObjectRelease(iterator)
        }

        guard IOServiceGetMatchingServices(
            kIOMasterPortDefault,
            IOServiceMatching(service),
            &iterator
        ) == kIOReturnSuccess else {
            return nil
        }

        var propertyList = [NSDictionary]()
        var entry = IOIteratorNext(iterator)

        while entry != 0 {
            let single = property.flatMap { key -> NSDictionary? in
                guard let value = IORegistryEntryCreateCFProperty(entry, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() else { return nil }
                return [key: value]
            }
            if let properties = single ?? getProperties(entry: entry) {
                let identified = properties.mutableCopy() as! NSMutableDictionary
                var registryID: UInt64 = 0
                if IORegistryEntryGetRegistryEntryID(entry, &registryID) == kIOReturnSuccess {
                    identified["eulRegistryID"] = registryID
                }
                propertyList.append(identified)
            }
            IOObjectRelease(entry)
            entry = IOIteratorNext(iterator)
        }

        return propertyList
    }

    static func currentBatteryCapacity() -> Int? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        let raw = IORegistryEntryCreateCFProperty(service, "AppleRawCurrentCapacity" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
        if let value = raw as? Int, value >= 0 { return value }
        return batteryCapacity().currentCapacity
    }

    /// Read the battery capacities used to compute the battery health.
    ///
    /// macOS 26/27 on Apple Silicon moved the real mAh values from the
    /// `AppleSmartBattery` top level into its `BatteryData` dictionary; the
    /// top-level `MaxCapacity` / `CurrentCapacity` fields are percentages
    /// there, so they must not be treated as mAh. The legacy Intel top-level
    /// keys are kept as fallbacks.
    static func batteryCapacity() -> BatteryCapacityInfo {
        var topLevel: [String: Any]?
        var topBatteryData: [String: Any]?
        var packBatteryData: [String: Any]?

        if let top = getPropertyList(for: "AppleSmartBattery")?.first {
            topLevel = top as? [String: Any]
        }
        if let topLevel = topLevel, let data = topLevel["BatteryData"] as? [String: Any] {
            topBatteryData = data
        }
        if
            let pack = getPropertyList(for: "AppleSmartBatteryPack")?.first,
            let data = pack["BatteryData"] as? [String: Any]
        {
            packBatteryData = data
        }

        return BatteryCapacityInfo(
            topLevel: topLevel,
            topBatteryData: topBatteryData,
            packBatteryData: packBatteryData
        )
    }
}

/// Battery capacities in mAh, resolved from the IORegistry.
struct BatteryCapacityInfo {
    let designCapacity: Int?
    let fullChargeCapacity: Int?
    let currentCapacity: Int?

    init(topLevel: [String: Any]?, topBatteryData: [String: Any]?, packBatteryData: [String: Any]?) {
        func positiveInt(_ value: Any?) -> Int? {
            guard let value = value as? Int, value > 0 else {
                return nil
            }
            return value
        }

        let legacyDesignCapacity = positiveInt(topLevel?["DesignCapacity"])
        let legacyMaxCapacity = positiveInt(topLevel?["AppleRawMaxCapacity"])

        designCapacity = legacyDesignCapacity
            ?? positiveInt(topBatteryData?["DesignCapacity"])
            ?? positiveInt(packBatteryData?["DesignCapacity"])

        fullChargeCapacity = legacyMaxCapacity
            ?? positiveInt(packBatteryData?["AppleRawMaxCapacity"])
            ?? positiveInt(topBatteryData?["FullChargeCapacity"])
            ?? positiveInt(topBatteryData?["NominalChargeCapacity"])
            ?? positiveInt(topLevel?["NominalChargeCapacity"])

        // Only the legacy Intel layout reports the top-level `CurrentCapacity`
        // in mAh; Apple Silicon reports a percentage there. Use it only when
        // there is no `BatteryData` and the legacy mAh keys prove the unit.
        let hasBatteryData = topBatteryData != nil || packBatteryData != nil
        let hasLegacyCapacity = legacyDesignCapacity != nil || legacyMaxCapacity != nil
        currentCapacity = positiveInt(topLevel?["AppleRawCurrentCapacity"])
            ?? positiveInt(packBatteryData?["AppleRawCurrentCapacity"])
            ?? positiveInt(topBatteryData?["RemainingCapacity"])
            ?? ((hasBatteryData || !hasLegacyCapacity) ? nil : positiveInt(topLevel?["CurrentCapacity"]))
    }

    /// Full charge capacity over design capacity, clamped to 0...1. `nil` when
    /// the machine does not expose mAh capacities.
    var health: Double? {
        guard
            let designCapacity = designCapacity,
            let fullChargeCapacity = fullChargeCapacity,
            designCapacity > 0,
            fullChargeCapacity > 0
        else {
            return nil
        }
        return min(max(Double(fullChargeCapacity) / Double(designCapacity), 0), 1)
    }
}
