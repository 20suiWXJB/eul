import SwiftUI

extension EulMenuComponent {
    var symbol: String {
        switch self {
        case .CPU: return "cpu"
        case .GPU: return "square.3.layers.3d"
        case .Memory: return "memorychip"
        case .Network: return "wifi"
        case .Fan: return "fanblades"
        case .Battery: return "battery.75"
        case .Disk: return "internaldrive"
        case .Bluetooth: return "antenna.radiowaves.left.and.right"
        }
    }

    func accent(_ scheme: ColorScheme) -> Color {
        let dark = scheme == .dark
        switch self {
        case .CPU, .Network: return Color(panelRGB: dark ? 0x65C5FF : 0x006BCE)
        case .GPU: return Color(panelRGB: dark ? 0xC39CFF : 0x7C3BD0)
        case .Memory: return Color(panelRGB: dark ? 0x5DE0CA : 0x00816E)
        case .Fan: return Color(panelRGB: dark ? 0x84E2FC : 0x007C9F)
        case .Battery: return Color(panelRGB: dark ? 0x68E990 : 0x18873A)
        case .Disk, .Bluetooth: return .accentColor
        }
    }
}

extension Color {
    init(panelRGB rgb: Int) {
        self.init(.sRGB, red: Double(rgb >> 16) / 255, green: Double((rgb >> 8) & 255) / 255,
                  blue: Double(rgb & 255) / 255)
    }
}

// The panel owns the only glass material. Sections add just a neutral wash.
struct GlassSection: ViewModifier {
    @EnvironmentObject private var preference: PreferenceStore
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hovered = false

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        let fill = (scheme == .dark ? 0.038 : 0.045) * preference.panel.contrast / 0.45
        content
            .frame(maxWidth: .infinity)
            .background((scheme == .dark ? Color.white : .black).opacity(fill + (hovered ? 0.05 : 0)), in: shape)
            .overlay {
                if contrast == .increased { shape.strokeBorder(.primary.opacity(0.4)).allowsHitTesting(false) }
            }
            .onHover { inside in
                withAnimation(reduceMotion || !preference.panel.motion ? nil : .easeOut(duration: 0.12)) {
                    hovered = inside
                }
            }
    }
}

struct MenuCard<Summary: View, Details: View>: View {
    @EnvironmentObject private var preference: PreferenceStore
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let component: EulMenuComponent
    var temperature: String? = nil
    @ViewBuilder var summary: () -> Summary
    @ViewBuilder var details: () -> Details

    var body: some View {
        let open = preference.panel.expanded.contains(component.id)
        VStack(spacing: 0) {
            Button {
                withAnimation(reduceMotion || !preference.panel.motion ? nil : .easeInOut(duration: 0.22)) {
                    preference.panel.expanded.formSymmetricDifference([component.id])
                }
            } label: {
                VStack(spacing: 0) {
                    HStack(spacing: 7) {
                        Image(systemName: component.symbol).foregroundStyle(component.accent(scheme))
                            .font(.system(size: 15, weight: .medium))
                        Text(component.localizedDescription).fontWeight(.semibold).lineLimit(1)
                        Spacer()
                        if let temperature {
                            Label(temperature, systemImage: "thermometer")
                                .font(.system(size: 12)).foregroundStyle(.secondary)
                        }
                        Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.secondary).rotationEffect(.degrees(open ? 90 : 0))
                    }.frame(height: 19)
                    summary()
                }
                .padding(.horizontal, 14).padding(.vertical, 12).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint((open ? "Collapse details" : "Expand details").localized())
            if open {
                VStack(spacing: 8) {
                    Divider()
                    details()
                }
                .font(.system(size: 12)).padding(.horizontal, 14).padding(.bottom, 12)
            }
        }.modifier(GlassSection())
    }
}

struct MenuDetail: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value).fontWeight(.medium).multilineTextAlignment(.trailing).textSelection(.enabled)
        }
    }
}

struct UsageSummary: View {
    @EnvironmentObject private var preference: PreferenceStore
    @Environment(\.colorScheme) private var scheme
    let component: EulMenuComponent
    let value: String
    let points: [Double]

    var body: some View {
        HStack(spacing: 18) {
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                Text(value.hasSuffix("%") ? String(value.dropLast()) : value)
                    .font(.system(size: 28, weight: .semibold, design: preference.fontDesign.value)).lineLimit(1).minimumScaleFactor(0.65)
                if value.hasSuffix("%") { Text("%").font(.system(size: 18, weight: .medium)) }
            }.frame(width: 76, alignment: .leading)
            MenuTrace(values: points, color: component.accent(scheme))
        }.frame(height: 42).padding(.top, 6)
    }
}

struct MenuTrace: View {
    let values: [Double]
    let color: Color
    var maximum: Double = 100

    var body: some View {
        Canvas { context, size in
            guard !values.isEmpty, size.width > 6, maximum > 0 else { return }
            let step = (size.width - 6) / CGFloat(max(1, values.count - 1))
            var line = Path()
            var last = CGPoint.zero
            for (index, value) in values.enumerated() {
                let ratio = min(1, max(0, value / maximum))
                let point = CGPoint(x: size.width - 5 - step * CGFloat(values.count - index - 1),
                                    y: size.height - 4 - (size.height - 8) * ratio)
                if index == 0 {
                    line.move(to: point)
                } else {
                    line.addCurve(to: point, control1: CGPoint(x: last.x + step * 0.45, y: last.y),
                                  control2: CGPoint(x: point.x - step * 0.45, y: point.y))
                }
                last = point
            }
            if values.count > 1 {
                var area = line
                area.addLine(to: CGPoint(x: last.x, y: size.height))
                area.addLine(to: CGPoint(x: 1, y: size.height))
                area.closeSubpath()
                context.fill(area, with: .linearGradient(Gradient(colors: [color.opacity(0.46), .clear]),
                                                         startPoint: CGPoint(x: 0, y: line.boundingRect.minY), endPoint: CGPoint(x: 0, y: size.height)))
            }
            context.addFilter(.shadow(color: color.opacity(0.48), radius: 3, y: 1))
            context.stroke(line, with: .color(color), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            context.fill(Path(ellipseIn: CGRect(x: last.x - 2.5, y: last.y - 2.5, width: 5, height: 5)), with: .color(color))
        }.accessibilityHidden(true)
    }
}
