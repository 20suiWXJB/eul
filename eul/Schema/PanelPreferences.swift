import Foundation

struct PanelPreferences {
    static let tracePointCount = 44

    enum Density: String, CaseIterable {
        case compact, standard, spacious

        var width: CGFloat {
            switch self {
            case .compact: return 340
            case .standard: return 380
            case .spacious: return 420
            }
        }
    }

    var density = Density.standard
    var contrast = 0.45
    var motion = true
    var expanded = Set<String>()
    var rankings = Set<String>()

    init(_ values: [String: Any] = [:]) {
        if let raw = values["panelDensity"] as? String {
            density = Density(rawValue: raw) ?? .standard
        } else if values["textDisplay"] as? String == "compact" {
            density = .compact
        }
        if let value = values["moduleContrast"] as? Double {
            contrast = min(1, max(0, value))
        } else if let intensity = values["liquidGlassIntensity"] as? Double {
            contrast = min(1, max(0.2, intensity))
        } else if let opacity = values["liquidGlassOpacity"] as? Double {
            // Older versions inverted opacity and enforced a 60% baseline.
            contrast = min(1, max(0.6, 1 - opacity))
        } else if let style = values["liquidGlassStyle"] as? String {
            if style == "clear" { contrast = 0.2 }
            if style == "card" { contrast = 0.8 }
        }
        motion = values["panelMotion"] as? Bool ?? true
        if let saved = values["expandedModules"] as? [String] {
            expanded = Set(saved)
            rankings = Set(values["expandedRankings"] as? [String] ?? [])
        } else {
            // An existing enabled ranking was always visible in the old menu.
            for (name, key) in [("CPU", "showCPUTopActivities"), ("Memory", "showRAMTopActivities"), ("Network", "showNetworkTopActivities")] {
                if values[key] as? Bool == true { expanded.insert(name) }
            }
            rankings = expanded
        }
    }

    var dictionary: [String: Any] {
        ["panelDensity": density.rawValue, "moduleContrast": contrast, "panelMotion": motion,
         "expandedModules": expanded.sorted(), "expandedRankings": rankings.sorted()]
    }
}
