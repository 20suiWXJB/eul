//
//  MemoryStore.swift
//  eul
//
//  Created by Gao Sun on 2020/6/29.
//  Copyright © 2020 Gao Sun. All rights reserved.
//

import Combine
import Foundation
import SharedLibrary

class MemoryStore: ObservableObject {
    let objectWillChange = ObservableObjectPublisher()
    typealias Usage = (free: Double, active: Double, inactive: Double, wired: Double, compressed: Double, appMemory: Double, cachedFiles: Double)
    private var usage: Usage = (0, 0, 0, 0, 0, 0, 0)
    var wired: Double { usage.wired }
    var compressed: Double { usage.compressed }
    var appMemory: Double { usage.appMemory }
    var cachedFiles: Double { usage.cachedFiles }
    private(set) var temp: Double?
    private(set) var usageHistory: [Double] = []

    var used: Double {
        appMemory + wired + compressed
    }

    var usedPercentage: Double {
        total > 0 ? used / total * 100 : 0
    }

    var usedPercentageString: String {
        total > 0 ? (used / total).percentageString : "--"
    }

    var total: Double {
        usage.free + usage.inactive + usage.active + wired + compressed
    }

    var allFree: Double {
        total - used
    }

    var allFreePercentage: Double {
        total > 0 ? allFree / total * 100 : 0
    }

    func amountString(_ value: Double) -> String {
        total > 0 ? value.memoryString : "--"
    }

    var freeString: String {
        amountString(allFree)
    }

    var usedString: String {
        amountString(used)
    }

    func update(_ next: Usage, temp: Double?, history: Bool) {
        let total = next.free + next.inactive + next.active + next.wired + next.compressed
        let used = next.appMemory + next.wired + next.compressed
        guard total > 0, used >= 0, used <= total else { return }
        let points = history ? Array((usageHistory + [used / total * 100]).suffix(LineChart.defaultMaxPointCount)) : []
        if total != self.total || next.wired != wired || next.compressed != compressed || next.appMemory != appMemory ||
            next.cachedFiles != cachedFiles || temp != self.temp || points != usageHistory
        {
            objectWillChange.send()
            usage = next
            self.temp = temp
            usageHistory = points
        }
        writeToContainer()
    }

    private func writeToContainer() {
        WidgetUpdates.shared.publish(MemoryEntry(used: used, total: total, temp: temp))
    }
}
