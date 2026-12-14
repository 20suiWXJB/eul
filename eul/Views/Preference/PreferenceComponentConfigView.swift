//
//  PreferenceComponentConfigView.swift
//  eul
//
//  Created by Gao Sun on 2020/11/22.
//  Copyright © 2020 Gao Sun. All rights reserved.
//

import Localize_Swift
import SharedLibrary
import SwiftUI

extension Preference {
    struct ComponentTextConfigView<Component: Equatable & JSONCodabble & Hashable & LocalizedStringConvertible>: View {
        @EnvironmentObject var componentsStore: ComponentsStore<Component>

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                SettingRow(title: "component.show_text".localized()) {
                    Toggle("component.show_text".localized(), isOn: $componentsStore.showComponents)
                }
                HorizontalOrganizingView(componentsStore: componentsStore) { component in
                    HStack {
                        Text(component.localizedDescription)
                            .normal()
                    }
                }
            }
        }
    }

    struct ComponentConfigView: View {
        @EnvironmentObject var batteryStore: BatteryStore
        @EnvironmentObject var componentConfigStore: ComponentConfigStore
        @EnvironmentObject var diskStore: DiskStore
        @EnvironmentObject var networkStore: NetworkStore

        var component: EulComponent
        var config: Binding<EulComponentConfig> {
            $componentConfigStore[component]
        }

        var body: some View {
            SectionView(title: component.localizedDescription) {
                VStack(alignment: .leading, spacing: 12) {
                    SettingRow(title: "component.show_icon".localized()) {
                        Toggle("component.show_icon".localized(), isOn: config.showIcon)
                    }
                    if component.isGraphAvailable {
                        SettingRow(title: "component.show_graph".localized()) {
                            Toggle("component.show_graph".localized(), isOn: config.showGraph)
                        }
                    }
                    if component.isDiskSelectionAvailable, let disks = diskStore.list?.disks {
                        SettingRow(title: "disk.select".localized()) {
                            Picker("disk.select".localized(), selection: config.diskSelection) {
                                Text("disk.all".localized()).tag("")
                                ForEach(disks) { Text($0.name).tag($0.id) }
                            }.frame(maxWidth: 250, alignment: .trailing)
                        }
                    }
                    if component.isNetworkInterfaceSelectionAvailable {
                        SettingRow(title: "network.port.select".localized()) {
                            Picker("network.port.select".localized(), selection: config.networkPortSelection) {
                                Text(networkStore.autoPortDesscription).tag("")
                                ForEach(networkStore.ports) { Text($0.description).tag($0.id) }
                            }.frame(maxWidth: 250, alignment: .trailing)
                        }
                    }
                    if component == .CPU {
                        ComponentTextConfigView<CpuTextComponent>()
                    }
                    if component == .GPU {
                        ComponentTextConfigView<GpuTextComponent>()
                    }
                    if component == .Memory {
                        ComponentTextConfigView<MemoryTextComponent>()
                    }
                    if SmcControl.shared.isFanValid, component == .Fan {
                        ComponentTextConfigView<FanTextComponent>()
                    }
                    if component == .Network {
                        ComponentTextConfigView<NetworkTextComponent>()
                    }
                    if batteryStore.isValid, component == .Battery {
                        ComponentTextConfigView<BatteryTextComponent>()
                    }
                    if component == .Disk {
                        ComponentTextConfigView<DiskTextComponent>()
                    }
                }
                .padding(.vertical, 8)
            }
            .onAppear {
                if component == .Disk { diskStore.refresh() }
                if component == .Network { networkStore.loadPorts() }
            }
        }
    }
}
