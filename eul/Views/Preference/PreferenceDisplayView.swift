//
//  PreferenceDisplayView.swift
//  eul
//
//  Created by Gao Sun on 2020/8/15.
//  Copyright © 2020 Gao Sun. All rights reserved.
//

import Localize_Swift
import SharedLibrary
import SwiftUI

extension Preference {
    struct DisplayView: View {
        let temperatureUnits: [TemperatureUnit] = [.celius, .fahrenheit]
        let textDisplays = TextDisplay.allCases
        let fontDesigns = FontDesign.allCases
        let appearanceMode = appearance.allCases
        @EnvironmentObject var preference: PreferenceStore

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                Picker("language".localized(), selection: $preference.language) {
                    ForEach(PreferenceStore.availableLanguages, id: \.self) {
                        Text("language.\($0)".localized())
                            .tag($0)
                    }
                }
                .frame(width: 200)
                Picker("temp.temperature".localized(), selection: $preference.temperatureUnit) {
                    ForEach(temperatureUnits, id: \.self) {
                        Text($0.description)
                            .tag($0)
                    }
                }
                .frame(width: 200)
                Picker("text_display".localized(), selection: $preference.textDisplay) {
                    ForEach(textDisplays) {
                        Text($0.description)
                            .tag($0)
                    }
                }
                .frame(width: 200)
                .frame(width: 200)
                Picker("font_design".localized(), selection: $preference.fontDesign) {
                    ForEach(fontDesigns) {
                        Text($0.description)
                            .tag($0)
                    }
                }
                .frame(width: 200)
                // Disable in Catalina to avoid protential crash
                if #available(OSX 11, *) {
                    Picker("appearance.mode".localized(), selection: $preference.appearanceMode) {
                        ForEach(appearanceMode) {
                            Text($0.description)
                                .tag($0)
                        }
                    }
                    .frame(width: 200)
                }
                Toggle(isOn: $preference.showStatusBarUnit) {
                    Text("show_status_bar_unit".localized())
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("ui.liquid_glass_style".localized())
                    Picker("ui.liquid_glass_style".localized(), selection: $preference.liquidGlassStyle) {
                        ForEach(LiquidGlassStyle.allCases) { style in
                            Text("ui.liquid_glass_style.\(style.rawValue)".localized())
                                .tag(style)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                    .frame(width: 200)
                }

                // Liquid Glass intensity. 0.2 is still a visible glass card;
                // 1.0 gives the strongest rim, sheen and shadow.
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("ui.liquid_glass_intensity".localized())
                        Spacer()
                        Text(String(format: "%.0f%%", preference.liquidGlassIntensity * 100))
                            .foregroundColor(.secondary)
                    }
                    .frame(width: 200)
                    Slider(
                        value: $preference.liquidGlassIntensity,
                        in: PreferenceStore.liquidGlassIntensityRange,
                        step: 0.05
                    )
                    .frame(width: 200)
                    LiquidGlassPreview(
                        intensity: preference.liquidGlassIntensity,
                        style: preference.liquidGlassStyle
                    )
                    .frame(width: 200, height: 56)
                }
            }
            .padding(.vertical, 8)
        }
    }
}
