//
//  GpuStore.swift
//  eul
//
//  Created by Gao Sun on 2021/1/23.
//  Copyright © 2021 Gao Sun. All rights reserved.
//

import Combine
import Foundation

class GpuStore: ObservableObject {
    let objectWillChange = ObservableObjectPublisher()
    private(set) var gpus = [GPU]()
    private(set) var gpuStatistics = [GPU.Statistic]()
    private(set) var usageHistory: [Double] = []

    var usageAverage: Double? {
        let stats = gpus.compactMap { getStatustic(for: $0) }
        guard stats.count > 0 else {
            return nil
        }
        return Double(stats.reduce(0) { $0 + $1.usagePercentage }) / Double(stats.count)
    }

    var usageAverageString: String? {
        guard let average = usageAverage else {
            return nil
        }
        return "\(String(format: "%.0f", average))%"
    }

    var temperatureAverage: Double? {
        let temps = gpus.compactMap { getStatustic(for: $0)?.temperature }
        guard temps.count > 0 else {
            return nil
        }
        return temps.reduce(0) { $0 + $1 } / Double(temps.count)
    }

    func getStatustic(for gpu: GPU) -> GPU.Statistic? {
        gpuStatistics.first {
            $0.matches(gpu)
        }
    }

    func update(_ devices: [GPU], stats: [GPU.Statistic], history: Bool) {
        var points = history ? usageHistory : []
        if history {
            let usages = devices.compactMap { gpu in stats.first { $0.matches(gpu) }?.usagePercentage }
            if !usages.isEmpty {
                let average = Double(usages.reduce(0, +)) / Double(usages.count)
                points = Array((points + [average]).suffix(PanelPreferences.tracePointCount))
            }
        }
        guard devices != gpus || stats != gpuStatistics || points != usageHistory else { return }
        objectWillChange.send()
        gpus = devices
        gpuStatistics = stats
        usageHistory = points
    }
}
