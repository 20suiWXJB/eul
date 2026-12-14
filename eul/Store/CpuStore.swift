//
//  CpuStore.swift
//  eul
//
//  Created by Gao Sun on 2020/6/27.
//  Copyright © 2020 Gao Sun. All rights reserved.
//

import Combine
import Foundation
import SharedLibrary
import SystemKit

class CpuStore: ObservableObject {
    let objectWillChange = ObservableObjectPublisher()
    private(set) var temp: Double?
    private(set) var usageCPU: (system: Double, user: Double, idle: Double, nice: Double)?
    private(set) var loadAverage: [Double]?
    let physicalCores = System.physicalCores()
    let logicalCores = System.logicalCores()
    private(set) var usageHistory: [Double] = []

    var loadAverage1MinString: String {
        formatDouble(loadAverage?[safe: 0])
    }

    var loadAverage5MinString: String {
        formatDouble(loadAverage?[safe: 1])
    }

    var loadAverage15MinString: String {
        formatDouble(loadAverage?[safe: 2])
    }

    var usageString: String {
        guard let usage = usageCPU else {
            return "N/A"
        }
        return String(format: "%.0f%%", usage.system + usage.user)
    }

    var usage: Double? {
        guard let usageCPU = usageCPU else {
            return nil
        }
        return usageCPU.system + usageCPU.user
    }

    private func formatDouble(_ value: Double?) -> String {
        guard let value = value else {
            return "N/A"
        }
        return String(format: "%.2f", value)
    }

    func update(_ usage: (system: Double, user: Double, idle: Double, nice: Double), load: [Double]?, temp: Double?, history: Bool) {
        let points = history ? Array((usageHistory + [usage.system + usage.user]).suffix(PanelPreferences.tracePointCount)) : []
        if (usageCPU.map { $0 != usage } ?? true) || load != loadAverage || temp != self.temp || points != usageHistory {
            objectWillChange.send()
            usageCPU = usage
            loadAverage = load
            self.temp = temp
            usageHistory = points
        }
        writeToContainer()
    }

    private func writeToContainer() {
        WidgetUpdates.shared.publish(CpuEntry(
            temp: temp,
            usageSystem: usageCPU?.system,
            usageUser: usageCPU?.user,
            usageNice: usageCPU?.nice
        ))
    }
}
