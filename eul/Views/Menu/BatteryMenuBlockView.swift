import SharedLibrary
import SwiftUI

struct BatteryMenuBlockView: View {
    @EnvironmentObject private var battery: BatteryStore

    var body: some View {
        let io = battery.io
        let health = battery.health.isFinite ? battery.health.percentageString : "N/A"
        MenuCard(component: .Battery) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Text(battery.charge.isFinite ? battery.charge.percentageString : "—")
                        .font(.system(size: 23, weight: .semibold))
                    Spacer()
                    if battery.charge.isFinite {
                        BatteryIconView(size: 22, isCharging: io.isCharging, charge: battery.charge, acPowered: battery.acPowered)
                    }
                }.frame(height: 27)
                let status = "\(io.powerSource.description) · \("battery.health".localized()) \(health)"
                Text(status).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8).frame(height: 15).help(status)
            }.font(.system(size: 11)).padding(.top, 8)
        } details: {
            if battery.charge.isFinite {
                MenuDetail(title: "battery.power_source".localized(), value: io.powerSource.description)
                MenuDetail(title: "battery.is_charging".localized(), value: "menu.\(io.isCharging ? "yes" : "no")".localized())
                if io.isCharging && io.timeToFullCharge >= 0 {
                    MenuDetail(title: "battery.to_full_charge".localized(), value: io.timeToFullCharge.readableTimeInMin)
                } else if io.powerSource == .battery && !io.isCharging && !io.isCharged && io.timeToEmpty >= 0 {
                    MenuDetail(title: "battery.to_empty".localized(), value: io.timeToEmpty.readableTimeInMin)
                }
                if io.powerSource == .battery {
                    MenuDetail(title: "battery.time_remaining".localized(), value: battery.timeRemaining)
                }
                MenuDetail(title: "battery.health".localized(), value: health)
                if battery.maxCapacity > 0 {
                    MenuDetail(title: "battery.max_capacity".localized(), value: "\(battery.maxCapacity) mAh")
                }
                if battery.designCapacity > 0 {
                    MenuDetail(title: "battery.design_capacity".localized(), value: "\(battery.designCapacity) mAh")
                }
                MenuDetail(title: "battery.cycle_count".localized(), value: battery.cycleCount.description)
                MenuDetail(title: "battery.condition".localized(), value: io.condition.description)
            } else { Text("N/A") }
        }
    }
}
