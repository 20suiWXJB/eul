//
//  NetworkView.swift
//  eul
//
//  Created by Gao Sun on 2020/8/15.
//  Copyright © 2020 Gao Sun. All rights reserved.
//

import SwiftUI

struct NetworkView: View {
    @EnvironmentObject var networkStore: NetworkStore
    @EnvironmentObject var componentConfigStore: ComponentConfigStore
    @EnvironmentObject var textStore: ComponentsStore<NetworkTextComponent>
    @EnvironmentObject var preferenceStore: PreferenceStore

    var config: EulComponentConfig {
        componentConfigStore[.Network]
    }

    func u(_ s: String) -> String {
        preferenceStore.showStatusBarUnit ? s : s.droppingUnit
    }

    var texts: [String] {
        textStore.activeComponents.map {
            switch $0 {
            case .upload:
                return u(networkStore.outSpeed)
            case .download:
                return u(networkStore.inSpeed)
            }
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            if config.showIcon {
                Image(systemName: EulMenuComponent.Network.symbol)
                    .font(.system(size: 13, weight: .medium))
                    .accessibilityLabel(EulMenuComponent.Network.localizedDescription)
            }
            if textStore.showComponents {
                StatusBarTextView(texts: texts)
                    .stableWidth(20, minWidth: 40)
            }
        }
    }
}
