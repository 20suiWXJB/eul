//
//  StatusBarItem.swift
//  eul
//
//  Created by Gao Sun on 2020/8/21.
//  Copyright © 2020 Gao Sun. All rights reserved.
//

import Cocoa
import SwiftUI

extension Notification.Name {
    static let StatusBarMenuShouldClose = Notification.Name("StatusBarMenuShouldClose")
}

class StatusBarItem: NSObject {
    static let launchTime = Date()

    @ObservedObject var preferenceStore = SharedStore.preference
    @ObservedObject var componentsStore = SharedStore.components

    let config: StatusBarConfig
    private let item: NSStatusItem
    private var statusView: NSHostingView<AnyView>?
    private var menuHostingView: NSHostingView<AnyView>?
    private var panel: StatusBarMenuPanel?
    private var lastMenuSize: NSSize?
    private var menuUnload: Timer?
    private var shouldCloseObserver: NSObjectProtocol?
    private var globalMouseMonitor: Any?
    private var localEventMonitor: Any?
    private var resignActiveObserver: NSObjectProtocol?
    private var appActivationObserver: NSObjectProtocol?
    private var panelKeyObserver: NSObjectProtocol?
    private var lastCloseTime = Date.distantPast
    private var visibilityTimer: Timer?
    private var statusBarSizeChanged = 0

    var isVisible: Bool {
        get { item.isVisible }
        set {
            item.isVisible = newValue
        }
    }

    func onSizeChange(size: CGSize) {
        let width = size.width + (Info.isBigSur ? 8 : 12) + (componentsStore.showComponents ? 0 : -8)

        DispatchQueue.main.async { [self] in
            guard item.length != width || statusView?.frame.width != width else { return }
            statusBarSizeChanged += 1
            item.length = width
            statusView?.setFrameSize(NSSize(width: width, height: AppDelegate.statusBarHeight))
        }
    }

    func onMenuSizeChange(size: CGSize) {
        guard size.width > 1, size.height > 1 else {
            return
        }

        let newSize = NSSize(width: ceil(size.width), height: ceil(size.height))
        guard newSize != lastMenuSize else {
            return
        }

        lastMenuSize = newSize

        DispatchQueue.main.async { [weak self] in
            self?.applyMenuSize(newSize)
        }
    }

    func refresh() {
        let view = StatusBarItemHostingView(rootView: config.viewBuilder(onSizeChange))
        view.setFrameSize(NSSize(width: 0, height: AppDelegate.statusBarHeight))
        item.button?.subviews.forEach { $0.removeFromSuperview() }
        item.button?.addSubview(view)
        statusView = view
    }

    func setAppearance(_ appearance: NSAppearance?) {
        panel?.appearance = appearance
    }

    func checkVisibilityIfNeeded() {
        guard preferenceStore.checkStatusItemVisibility else {
            return
        }

        // add delay on launch due to potential false alarm
        let interval = max(15 + StatusBarItem.launchTime.timeIntervalSinceNow, 1.5)
        visibilityTimer?.invalidate()
        visibilityTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: false, block: { _ in
            self.checkStatusItemVisibility()
        })
    }

    private func checkStatusItemVisibility() {
        if item.button?.window?.occlusionState.contains(.visible) == false {
            print("⚠️ status item hidden by system")
            let alert = NSAlert()
            alert.messageText = "ui.hidden_by_system.title".localized()
            alert.informativeText = "ui.hidden_by_system.message".localized()
            alert.alertStyle = .warning
            alert.addButton(withTitle: "ui.hidden_by_system.open".localized())
            alert.addButton(withTitle: "ui.hidden_by_system.dismiss".localized())
            NSApp.activate(ignoringOtherApps: true)

            let result = alert.runModal()
            if result == .alertFirstButtonReturn {
                SharedStore.ui.activeSection = .components
                AppDelegate.openPreferences()
            }
        } else {
            Print("✅ status item is visible")
        }
    }

    init(named: String = "eul") {
        config = getStatusBarConfig()
        item = NSStatusBar.system.statusItem(withLength: 0)
        super.init()

        item.autosaveName = named
        item.isVisible = false
        item.button?.target = self
        item.button?.action = #selector(togglePanel)
        item.button?.sendAction(on: [.leftMouseUp])

        if config.menuBuilder != nil {
            let hosting = StatusBarMenuHostingView(rootView: AnyView(EmptyView()))
            hosting.translatesAutoresizingMaskIntoConstraints = true
            if #available(macOS 13.0, *) { hosting.sizingOptions = [] }
            menuHostingView = hosting

            let panel = StatusBarMenuPanel(
                contentRect: NSRect(x: 0, y: 0, width: preferenceStore.panel.density.width, height: 520),
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.level = .popUpMenu
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
            panel.isReleasedWhenClosed = false
            panel.hidesOnDeactivate = false
            panel.installMenu(hosting)
            panel.onCancel = { [weak self] in
                self?.closePanel()
            }
            self.panel = panel
        }

        shouldCloseObserver = NotificationCenter.default.addObserver(forName: .StatusBarMenuShouldClose, object: nil, queue: nil) { [weak self] _ in
            DispatchQueue.main.async {
                self?.closePanel()
            }
        }

        refresh()

        // Small trick to forcely trigger re-render
        // Prevent wrong icon position when not showing status bar components
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [self] in
            guard statusBarSizeChanged <= 1 else {
                return
            }
            refresh()
        }
    }

    deinit {
        removeEventMonitors()

        if let observer = shouldCloseObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    @objc private func togglePanel() {
        // Clicking the status item can resign the panel's key window first and
        // fire the button action immediately afterwards. Ignore that action so
        // the panel does not close and instantly reopen.
        if Date().timeIntervalSince(lastCloseTime) < 0.3 {
            return
        }

        if panel?.isVisible == true {
            closePanel()
        } else {
            showPanel()
        }
    }

    private var animated: Bool {
        preferenceStore.panel.motion && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }

    private func showPanel() {
        guard let panel, let menuBuilder = config.menuBuilder else { return }
        if let menuUnload {
            menuUnload.invalidate()
            self.menuUnload = nil
        } else {
            menuHostingView?.rootView = menuBuilder(onMenuSizeChange)
        }
        let size = NSSize(width: preferenceStore.panel.density.width, height: lastMenuSize?.height ?? 520)
        applyMenuSize(size)

        panel.alphaValue = animated ? 0 : 1
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)

        if animated {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.18
                panel.animator().alphaValue = 1
            }
        }

        SharedStore.ui.menuOpened = true
        installEventMonitors()
    }

    private func closePanel() {
        guard let panel, panel.isVisible, SharedStore.ui.menuOpened else {
            return
        }

        removeEventMonitors()
        if animated {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.12
                panel.animator().alphaValue = 0
            } completionHandler: {
                if !SharedStore.ui.menuOpened { panel.orderOut(nil) }
            }
        } else {
            panel.orderOut(nil)
        }
        lastCloseTime = Date()
        SharedStore.ui.menuOpened = false
        // Stop menu sampling immediately, but reuse the view on a quick reopen.
        menuUnload = Timer.scheduledTimer(withTimeInterval: 2, repeats: false) { [weak self] _ in
            self?.menuHostingView?.rootView = AnyView(EmptyView())
            self?.menuUnload = nil
        }
    }

    private func applyMenuSize(_ size: NSSize) {
        guard size.width > 1, size.height > 1 else {
            return
        }

        guard let panel, let button = item.button, let buttonWindow = button.window else {
            return
        }

        let screen = buttonWindow.screen ?? NSScreen.main
        let visibleFrame = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let buttonFrame = buttonWindow.convertToScreen(button.convert(button.bounds, to: nil))

        let gap = StatusBarMenuPanel.menuGap
        let width = min(size.width, visibleFrame.width - 16)
        let height = min(size.height, floor(visibleFrame.height * 0.85))

        var x = buttonFrame.midX - width / 2
        x = min(max(x, visibleFrame.minX + 8), visibleFrame.maxX - width - 8)

        let top = min(buttonFrame.minY, visibleFrame.maxY) - gap
        var y = top - height
        y = max(y, visibleFrame.minY + 8)

        panel.setMenuFrame(NSRect(x: x, y: y, width: width, height: height))
    }

    private func installEventMonitors() {
        removeEventMonitors()

        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]) { [weak self] _ in
            DispatchQueue.main.async {
                self?.closePanel()
            }
        }

        panelKeyObserver = NotificationCenter.default.addObserver(forName: NSWindow.didResignKeyNotification, object: panel, queue: .main) { [weak self] _ in
            DispatchQueue.main.async {
                self?.closePanel()
            }
        }

        resignActiveObserver = NotificationCenter.default.addObserver(forName: NSApplication.didResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.closePanel()
        }

        appActivationObserver = NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] notification in
            guard
                let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                app.processIdentifier != ProcessInfo.processInfo.processIdentifier
            else {
                return
            }
            self?.closePanel()
        }

        localEventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .keyDown]) { [weak self] event in
            guard
                let self,
                let panel = self.panel,
                panel.isVisible
            else {
                return event
            }

            if event.type == .keyDown {
                if event.keyCode == 53 {
                    closePanel()
                    return nil
                }
                return event
            }

            if event.window === panel {
                if !panel.containsMenuPoint(event.locationInWindow) {
                    closePanel()
                    return nil
                }
                return event
            }

            if let button = item.button, let statusWindow = button.window {
                if event.window === statusWindow {
                    return event
                }

                let buttonFrame = statusWindow.convertToScreen(button.convert(button.bounds, to: nil))
                if buttonFrame.insetBy(dx: -2, dy: -2).contains(NSEvent.mouseLocation) {
                    return event
                }
            }

            closePanel()
            return event
        }
    }

    private func removeEventMonitors() {
        if let monitor = globalMouseMonitor {
            NSEvent.removeMonitor(monitor)
            globalMouseMonitor = nil
        }

        if let monitor = localEventMonitor {
            NSEvent.removeMonitor(monitor)
            localEventMonitor = nil
        }

        if let observer = panelKeyObserver {
            NotificationCenter.default.removeObserver(observer)
            panelKeyObserver = nil
        }

        if let observer = resignActiveObserver {
            NotificationCenter.default.removeObserver(observer)
            resignActiveObserver = nil
        }

        if let observer = appActivationObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
            appActivationObserver = nil
        }
    }
}
