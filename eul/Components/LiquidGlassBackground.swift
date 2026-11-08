//
//  LiquidGlassBackground.swift
//  eul
//
//  Pure-SwiftUI glass styling for menu blocks.
//

import SwiftUI

/// How menu blocks are drawn on top of the menu's own material.
enum LiquidGlassStyle: String, CaseIterable, Identifiable {
    /// Almost no fill: keep only a thin rim and a soft shadow so the menu's
    /// native Liquid Glass (macOS 26+) is visible through the block.
    case clear
    /// The previous card look: visible translucent fill, stronger rim and
    /// shadow. Useful when clear glass makes the blocks too hard to separate.
    case card

    var id: String {
        rawValue
    }

    static var defaultForCurrentOS: LiquidGlassStyle {
        if #available(macOS 26.0, *) {
            return .clear
        }
        return .card
    }
}

/// A translucent glass card for menu blocks.
///
/// The menu window is already a system material, and on macOS 26+ it is a
/// native Liquid Glass surface. Stacking another `NSVisualEffectView` or
/// `.glassEffect` inside an `NSMenu` cannot sample the backdrop and renders as
/// a flat, opaque card. Instead, this view paints the cues that make a surface
/// read as glass: a translucent wash, a specular rim, a top sheen, an inner
/// shadow and a soft drop shadow. The menu's own material remains visible
/// through the card.
struct LiquidGlassCardBackground: View {
    var radius: CGFloat = 12
    var intensity: Double = 0.8
    var style: LiquidGlassStyle = .card
    var tint: Color?

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private var isDark: Bool {
        colorScheme == .dark
    }

    /// Keep even the lowest slider position visibly glass-like.
    private var strength: Double {
        min(max(intensity, 0.2), 1)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
    }

    var body: some View {
        if reduceTransparency {
            shape
                .fill(isDark ? Color(white: 0.14) : Color(white: 0.96))
                .overlay(shape.strokeBorder(Color.primary.opacity(0.18), lineWidth: 1))
        } else if style == .clear {
            clearBody
        } else {
            glassBody
        }
    }

    /// Minimal overlay for the native glass menu: a thin specular rim, a very
    /// faint top sheen and a soft shadow. No meaningful fill, so the menu's own
    /// blur/refraction is what the eye sees.
    private var clearBody: some View {
        ZStack {
            shape.fill(
                LinearGradient(
                    stops: [
                        .init(color: Color.white.opacity((isDark ? 0.05 : 0.09) * strength), location: 0),
                        .init(color: Color.white.opacity(0), location: 0.45),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )

            // Keep a hairline outer contour, otherwise a clear card on a light
            // menu has no boundary at all.
            shape.inset(by: -0.25)
                .strokeBorder(Color.black.opacity(isDark ? 0.20 : 0.05), lineWidth: 0.5)

            shape.inset(by: 0.25).strokeBorder(
                AngularGradient(
                    stops: [
                        .init(color: Color.white.opacity((isDark ? 0.70 : 0.88) * strength), location: 0),
                        .init(color: Color.white.opacity((isDark ? 0.05 : 0.10) * strength), location: 0.25),
                        .init(color: Color.white.opacity((isDark ? 0.22 : 0.34) * strength), location: 0.5),
                        .init(color: Color.white.opacity((isDark ? 0.03 : 0.08) * strength), location: 0.75),
                        .init(color: Color.white.opacity((isDark ? 0.55 : 0.80) * strength), location: 1),
                    ],
                    center: .center,
                    angle: .degrees(-135)
                ),
                lineWidth: 0.8
            )
            .blendMode(.plusLighter)

            // A whisper of an inner edge so the panel reads as a surface.
            shape.stroke(
                LinearGradient(
                    colors: [
                        Color.black.opacity(0),
                        Color.black.opacity((isDark ? 0.12 : 0.035) * strength),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                lineWidth: 1
            )
            .blur(radius: 1)
            .mask(shape)
        }
        .compositingGroup()
        .shadow(color: Color.black.opacity((isDark ? 0.22 : 0.07) * strength), radius: 8, x: 0, y: 3)
    }

    private var glassBody: some View {
        ZStack {
            // Base wash. Deliberately transparent so the menu material shows
            // through; the card is defined by its edges, not by a solid fill.
            // In light mode the lower half picks up a faint gray cast so the
            // card stays visible on an already-light menu.
            shape.fill(
                LinearGradient(
                    stops: isDark
                        ? [
                            .init(color: Color.white.opacity(0.14 * strength), location: 0),
                            .init(color: Color.white.opacity(0.05 * strength), location: 1),
                        ]
                        : [
                            .init(color: Color(red: 0.92, green: 0.95, blue: 1.0).opacity(0.50 * strength), location: 0),
                            .init(color: Color(red: 0.84, green: 0.89, blue: 0.96).opacity(0.42 * strength), location: 0.55),
                            .init(color: Color(red: 0.74, green: 0.80, blue: 0.90).opacity(0.38 * strength), location: 1),
                        ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )

            if let tint {
                shape.fill(tint.opacity(0.06 * strength))
            }

            // Top sheen.
            shape.fill(
                LinearGradient(
                    stops: [
                        .init(color: Color.white.opacity((isDark ? 0.18 : 0.28) * strength), location: 0),
                        .init(color: Color.white.opacity(0), location: 0.55),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )

            // Dark contour just outside the bright rim so the card still has
            // an edge on a light menu without muting the specular line.
            shape.inset(by: -0.5)
                .strokeBorder(Color.black.opacity(isDark ? 0.45 : 0.16), lineWidth: 0.5)

            // Specular rim: bright at top-leading, dim at the sides, with a
            // secondary reflection at bottom-trailing.
            shape.inset(by: 0.5).strokeBorder(
                AngularGradient(
                    stops: [
                        .init(color: Color.white.opacity((isDark ? 0.75 : 0.95) * strength), location: 0),
                        .init(color: Color.white.opacity((isDark ? 0.08 : 0.22) * strength), location: 0.22),
                        .init(color: Color.white.opacity((isDark ? 0.30 : 0.55) * strength), location: 0.5),
                        .init(color: Color.white.opacity((isDark ? 0.05 : 0.18) * strength), location: 0.78),
                        .init(color: Color.white.opacity((isDark ? 0.60 : 0.90) * strength), location: 1),
                    ],
                    center: .center,
                    angle: .degrees(-135)
                ),
                lineWidth: 1
            )
            .blendMode(.plusLighter)

            // Bottom inner shadow, which gives the card a little thickness.
            shape.stroke(
                LinearGradient(
                    colors: [
                        Color.black.opacity(0),
                        Color.black.opacity((isDark ? 0.30 : 0.10) * strength),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                lineWidth: 2
            )
            .blur(radius: 1.5)
            .offset(y: 1)
            .mask(shape)
        }
        .compositingGroup()
        .shadow(color: Color.black.opacity((isDark ? 0.35 : 0.20) * strength), radius: 10, x: 0, y: 4)
        .shadow(color: Color.black.opacity((isDark ? 0.18 : 0.10) * strength), radius: 2, x: 0, y: 1)
    }
}

/// A very light tint behind the menu content. It gives the translucent cards
/// something to play against without covering the menu's own glass material.
struct LiquidGlassBackdrop: View {
    var style: LiquidGlassStyle = .card

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private var isDark: Bool {
        colorScheme == .dark
    }

    var body: some View {
        if reduceTransparency || style == .clear {
            Color.clear
        } else {
            ZStack {
                LinearGradient(
                    colors: [
                        Color.accentColor.opacity(isDark ? 0.10 : 0.05),
                        Color.clear,
                        Color.purple.opacity(isDark ? 0.08 : 0.04),
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                RadialGradient(
                    colors: [Color.blue.opacity(isDark ? 0.10 : 0.05), .clear],
                    center: .topLeading,
                    startRadius: 0,
                    endRadius: 260
                )
                RadialGradient(
                    colors: [Color.purple.opacity(isDark ? 0.08 : 0.04), .clear],
                    center: .bottomTrailing,
                    startRadius: 0,
                    endRadius: 240
                )
            }
            .allowsHitTesting(false)
        }
    }
}

/// Small live sample used in the preferences window.
struct LiquidGlassPreview: View {
    var intensity: Double
    var style: LiquidGlassStyle = .card

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.blue.opacity(0.45),
                            Color.purple.opacity(0.35),
                            Color.teal.opacity(0.30),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("Aa")
                        .font(.system(size: 12, weight: .bold))
                    Spacer()
                    Text(String(format: "%.0f%%", intensity * 100))
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(Color.primary.opacity(0.25))
                    .frame(height: 3)
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(Color.primary.opacity(0.15))
                    .frame(width: 90, height: 3)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(LiquidGlassCardBackground(radius: 10, intensity: intensity, style: style))
            .padding(8)
        }
    }
}

extension View {
    /// Glass-styled menu block background.
    func liquidGlassBlock(
        radius: CGFloat = 12,
        intensity: Double = 0.8,
        style: LiquidGlassStyle = .card
    ) -> some View {
        padding(.vertical, 12)
            .padding(.horizontal, 16)
            .background(LiquidGlassCardBackground(radius: radius, intensity: intensity, style: style))
    }

    /// Glass-styled menu block using the user's preference.
    func liquidGlassBlockWithPreference(radius: CGFloat = 12) -> some View {
        LiquidGlassBlockWithPreferenceView(content: self, radius: radius)
    }
}

/// Helper view that applies the glass effect with the style and intensity from preferences.
struct LiquidGlassBlockWithPreferenceView<Content: View>: View {
    let content: Content
    let radius: CGFloat
    @EnvironmentObject var preferenceStore: PreferenceStore

    var body: some View {
        content.liquidGlassBlock(
            radius: radius,
            intensity: preferenceStore.liquidGlassIntensity,
            style: preferenceStore.liquidGlassStyle
        )
    }
}

struct LiquidGlassPreviewProvider: PreviewProvider {
    static var previews: some View {
        Group {
            sample.preferredColorScheme(.light)
            sample.preferredColorScheme(.dark)
        }
    }

    private static var sample: some View {
        ZStack {
            LiquidGlassBackdrop()
            VStack(spacing: 12) {
                ForEach(0..<3) { index in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Component \(index)")
                                .font(.system(size: 12, weight: .bold))
                            Spacer()
                            Text("42%")
                                .font(.system(size: 11))
                        }
                        HStack {
                            Text("System 12.4%")
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("User 8.1%")
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                        }
                    }
                    .liquidGlassBlock()
                }
            }
            .padding(16)
        }
        .frame(width: 340, height: 280)
    }
}
