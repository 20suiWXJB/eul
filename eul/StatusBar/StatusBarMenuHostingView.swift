//
//  StatusBarMenuHostingView.swift
//  eul
//
//  Created by Gao Sun on 2020/10/17.
//  Copyright © 2020 Gao Sun. All rights reserved.
//

import SwiftUI

class StatusBarMenuHostingView<Content: View>: NSHostingView<Content> {
    // https://stackoverflow.com/a/2437435/12514940
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.becomeKey()
    }
}

/// Hosting view for the status bar label. Clicks should reach the
/// `NSStatusBarButton` underneath so its action can toggle the panel.
final class StatusBarItemHostingView<Content: View>: NSHostingView<Content> {
    override func hitTest(_: NSPoint) -> NSView? {
        nil
    }
}

/// Borderless panel used as the status bar menu surface.
final class StatusBarMenuPanel: NSPanel {
    var onCancel: (() -> Void)?

    override var canBecomeKey: Bool {
        true
    }

    override var canBecomeMain: Bool {
        false
    }

    override func cancelOperation(_: Any?) {
        onCancel?()
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 {
            onCancel?()
            return
        }
        super.keyDown(with: event)
    }
}

/// Rounded glass surface that owns the SwiftUI menu content.
///
/// On macOS 26+ the panel content view is an `NSGlassEffectView`; older
/// systems use `NSVisualEffectView`. The panel is the only glass surface, so
/// the SwiftUI content can stay transparent and the system samples the desktop
/// behind the panel.
final class LiquidGlassPanelView: NSView {
    private let backgroundView: NSView
    private let hostingView: NSView
    private let cornerRadius: CGFloat = 16
    private let usesSolidBackground: Bool

    init(hostingView: NSView) {
        self.hostingView = hostingView
        hostingView.wantsLayer = true
        hostingView.layer?.backgroundColor = NSColor.clear.cgColor

        if NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency {
            usesSolidBackground = true
            let solid = NSView(frame: .zero)
            solid.wantsLayer = true
            solid.layer?.cornerRadius = cornerRadius
            solid.layer?.cornerCurve = .continuous
            solid.layer?.masksToBounds = true
            solid.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
            solid.addSubview(hostingView)
            backgroundView = solid
        } else if #available(macOS 26.0, *) {
            usesSolidBackground = false
            let glass = NSGlassEffectView(frame: .zero)
            glass.style = .regular
            glass.cornerRadius = cornerRadius
            glass.contentView = hostingView
            backgroundView = glass
        } else {
            usesSolidBackground = false
            let effect = NSVisualEffectView(frame: .zero)
            effect.material = .popover
            effect.blendingMode = .behindWindow
            effect.state = .active
            effect.wantsLayer = true
            effect.layer?.cornerRadius = cornerRadius
            effect.layer?.cornerCurve = .continuous
            effect.layer?.masksToBounds = true
            effect.addSubview(hostingView)
            backgroundView = effect
        }

        super.init(frame: .zero)
        wantsLayer = true
        addSubview(backgroundView)
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        if usesSolidBackground {
            backgroundView.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
        }
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func layout() {
        super.layout()
        backgroundView.frame = bounds
        if #available(macOS 26.0, *), let glass = backgroundView as? NSGlassEffectView {
            glass.contentView?.frame = glass.bounds
        } else {
            hostingView.frame = backgroundView.bounds
        }
    }
}
