//
//  GpuView.swift
//  eul
//
//  Created by Gao Sun on 2021/1/24.
//  Copyright © 2021 Gao Sun. All rights reserved.
//

import SwiftUI

struct GpuView: View {
    @EnvironmentObject var gpuStore: GpuStore
    @EnvironmentObject var componentConfigStore: ComponentConfigStore
    @EnvironmentObject var textStore: ComponentsStore<GpuTextComponent>
    @EnvironmentObject var preferenceStore: PreferenceStore

    var config: EulComponentConfig {
        componentConfigStore[.GPU]
    }

    func u(_ s: String) -> String {
        preferenceStore.showStatusBarUnit ? s : s.droppingUnit
    }

    var texts: [String] {
        textStore.activeComponents.map {
            switch $0 {
            case .usagePercentage:
                return u(gpuStore.usageAverageString ?? "N/A")
            case .temperature:
                return u(gpuStore.temperatureAverage?.temperatureString ?? "N/A")
            }
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            if config.showIcon {
                Image(systemName: EulMenuComponent.GPU.symbol)
                    .font(.system(size: 13, weight: .medium))
                    .accessibilityLabel(EulMenuComponent.GPU.localizedDescription)
            }
            if config.showGraph {
                LineChart(points: Array(gpuStore.usageHistory.suffix(LineChart.defaultMaxPointCount)))
            }
            if textStore.showComponents {
                StatusBarTextView(texts: texts)
                    .stableWidth()
            }
        }
    }
}
