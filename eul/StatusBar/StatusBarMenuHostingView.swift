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

    private let surface = MenuSurface()
    private var hostingView: NSView?
    private var solid: Bool?

    func installMenu(_ host: NSView) {
        // A borderless window's system shadow can outline the rectangular glass backing.
        hasShadow = false
        contentView = surface
        hostingView = host
        host.autoresizingMask = [.width, .height]
        updateSurface()
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(updateSurface),
                                                          name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
    }

    func setMenuFrame(_ rect: NSRect) {
        // Do not extend the shadow's hit area over the status bar button.
        var window = rect.insetBy(dx: -MenuSurface.margin, dy: -MenuSurface.margin)
        window.size.height -= MenuSurface.margin - Self.menuGap
        setFrame(window, display: true)
    }

    static let menuGap: CGFloat = 6

    func containsMenuPoint(_ point: NSPoint) -> Bool {
        surface.menuBounds.contains(point)
    }

    @objc private func updateSurface() {
        let reduce = NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency
        guard let host = hostingView, solid != reduce else { return }
        solid = reduce
        if #available(macOS 26.0, *), let glass = surface.subviews.first as? NSGlassEffectView {
            glass.contentView = nil
        }
        host.removeFromSuperview()
        surface.subviews.first?.removeFromSuperview()
        let bounds = surface.menuBounds
        let radius = MenuSurface.radius
        host.frame = NSRect(origin: .zero, size: bounds.size)

        let background: NSView
        if reduce {
            let box = NSBox(frame: bounds)
            box.boxType = .custom
            box.borderWidth = 0
            box.cornerRadius = radius
            box.fillColor = .windowBackgroundColor
            box.contentViewMargins = .zero
            box.contentView = host
            background = box
        } else if #available(macOS 26.0, *) {
            let glass = NSGlassEffectView(frame: bounds)
            glass.style = .regular
            glass.cornerRadius = radius
            glass.contentView = host
            background = glass
        } else {
            let effect = NSVisualEffectView(frame: bounds)
            effect.material = .popover
            effect.blendingMode = .behindWindow
            effect.state = .active
            effect.addSubview(host)
            background = effect
        }
        background.autoresizingMask = [.width, .height]
        background.wantsLayer = true
        background.layer?.cornerRadius = radius
        background.layer?.cornerCurve = .continuous
        background.layer?.masksToBounds = true
        surface.addSubview(background)
    }
}

private final class MenuSurface: NSView {
    static let radius: CGFloat = 26
    static let margin: CGFloat = 24

    var menuBounds: NSRect {
        var rect = bounds.insetBy(dx: Self.margin, dy: Self.margin)
        rect.size.height += Self.margin - StatusBarMenuPanel.menuGap
        return rect
    }

    override func draw(_: NSRect) {
        // Draw only outside the glass so the shadow never darkens its backdrop.
        let outside = NSBezierPath(rect: bounds)
        outside.append(NSBezierPath(roundedRect: menuBounds, xRadius: Self.radius, yRadius: Self.radius))
        outside.windingRule = .evenOdd
        outside.addClip()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.22)
        shadow.shadowBlurRadius = 12
        shadow.shadowOffset = NSSize(width: 0, height: -5)
        shadow.set()
        NSColor.black.setFill()
        NSBezierPath(roundedRect: menuBounds.insetBy(dx: 1, dy: 1), xRadius: Self.radius, yRadius: Self.radius).fill()
    }
}
