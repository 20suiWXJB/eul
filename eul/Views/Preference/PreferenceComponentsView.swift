//
//  PreferenceComponentsView.swift
//  eul
//
//  Created by Gao Sun on 2020/8/15.
//  Copyright © 2020 Gao Sun. All rights reserved.
//

import SwiftUI

extension Preference {
    struct ComponentsView: View {
        @EnvironmentObject var componentsStore: ComponentsStore<EulComponent>

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                SettingRow(title: "ui.show_components_in_status_bar".localized()) {
                    Toggle("ui.show_components_in_status_bar".localized(), isOn: $componentsStore.showComponents)
                }
                if componentsStore.showComponents {
                    HorizontalOrganizingView(
                        componentsStore: componentsStore,
                        title: "component.status_bar"
                    ) { component in
                        HStack {
                            if let module = EulMenuComponent(rawValue: component.rawValue) {
                                Image(systemName: module.symbol).frame(width: 14, height: 14)
                            }
                            Text(component.localizedDescription)
                                .normal()
                        }
                    }
                }
            }
        }
    }
}
