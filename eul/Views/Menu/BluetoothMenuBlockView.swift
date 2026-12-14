//
//  BluetoothMenuBlockView.swift
//  eul
//
//  Created by Gao Sun on 2021/1/18.
//  Copyright © 2021 Gao Sun. All rights reserved.
//

import CoreBluetooth
import SwiftUI

struct BluetoothRowView: View {
    let device: BluetoothDevice

    var body: some View {
        HStack {
            Text(device.displayName)
                .secondaryDisplayText()
                .help(device.displayName)
                .lineLimit(1)
            Spacer()
            if let plistDevice = device.plistDevice, device.hasPlistBattery {
                if let batteryPercent = plistDevice.BatteryPercent {
                    MenuInfoView(text: "\(Int(batteryPercent * 100))%")
                }
                if let batteryPercent = plistDevice.BatteryPercentLeft {
                    MenuInfoView(label: "L", text: "\(batteryPercent)%")
                }
                if let batteryPercent = plistDevice.BatteryPercentRight {
                    MenuInfoView(label: "R", text: "\(batteryPercent)%")
                }
                if let batteryPercent = plistDevice.BatteryPercentCase {
                    MenuInfoView(label: "C", text: "\(batteryPercent)%")
                }
            } else if let batteryLevel = device.batteryLevel {
                MenuInfoView(text: "\(batteryLevel)%")
            }
        }
    }
}

struct BluetoothMenuBlockView: View {
    @EnvironmentObject var bluetoothStore: BluetoothStore
    @EnvironmentObject var ui: UIStore

    var body: some View {
        MenuCard(component: .Bluetooth) {
            Text(String(bluetoothStore.devices.count))
                .font(.system(size: 23, weight: .semibold))
                .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 6)
        } details: {
            if bluetoothStore.devices.count == 0 {
                Text("ui.empty".localized())
                    .placeholder()
                    .padding(.bottom, 4)
            }
            ForEach(bluetoothStore.devices) {
                BluetoothRowView(device: $0)
            }
        }
        .onAppear { if ui.menuOpened { bluetoothStore.fetch() } }
        .onChange(of: ui.menuOpened) { if $0 { bluetoothStore.fetch() } }
    }
}
