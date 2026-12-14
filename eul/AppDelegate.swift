//
//  AppDelegate.swift
//  eul
//
//  Created by Gao Sun on 2020/6/21.
//  Copyright © 2020 Gao Sun. All rights reserved.
//

import Cocoa
import Combine
import Localize_Swift
import SharedLibrary
import SwiftUI

@NSApplicationMain
class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let hardware = HardwareMonitor()
    private var refreshTasks = Set<AnyCancellable>()
    private var appearanceCancellable: AnyCancellable?

    private var window: NSWindow?
    @ObservedObject var preferenceStore = SharedStore.preference

    private func showPreferences() {
        if window == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 480, height: 300),
                styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                backing: .buffered, defer: false
            )
            window.center()
            window.setFrameAutosaveName("Eul Preferences")
            window.isReleasedWhenClosed = false
            window.titlebarAppearsTransparent = true
            window.standardWindowButton(.zoomButton)?.isHidden = true
            window.standardWindowButton(.miniaturizeButton)?.isHidden = true
            window.delegate = self
            self.window = window
        }
        if window?.contentView as? NSHostingView<AnyView> == nil {
            window?.contentView = NSHostingView(rootView: AnyView(ContentView().withGlobalEnvironmentObjects()))
        }
        window?.appearance = preferenceStore.appearanceMode.nsAppearance
        window?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_: Notification) {
        window?.contentView = nil
    }

    func applicationDidFinishLaunching(_: Notification) {
        StatusBarManager.shared.checkVisibilityIfNeeded()
        scheduleRefreshes()
        SharedStore.ui.isAwake = true

        let notificationCenter = NSWorkspace.shared.notificationCenter
        notificationCenter.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { _ in
            print("😪 going to sleep")
            SharedStore.ui.isAwake = false
        }
        notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { _ in
            print("🤩 woke up")
            SharedStore.ui.isAwake = true
        }
        // Disable in Catalina to avoid protential crash
        if #available(OSX 11, *) {
            appearanceCancellable = preferenceStore.$appearanceMode.sink { mode in
                DispatchQueue.main.async {
                    self.window?.appearance = mode.nsAppearance
                }
            }
        }
    }

    func applicationShouldTerminate(_: NSApplication) -> NSApplication.TerminateReply {
        print("🤚 should terminate")
        SharedStore.ui.isAwake = false
        SmcControl.shared.close()
        return .terminateNow
    }

    func applicationWillTerminate(_: Notification) {
        // Insert code here to tear down your application
    }
}

// MARK: Static Methods

extension AppDelegate {
    static var statusBarHeight: CGFloat {
        NSStatusBar.system.thickness
    }

    static func openPreferences() {
        (NSApp.delegate as! AppDelegate).showPreferences()
        NSApp.activate(ignoringOtherApps: true)
        NotificationCenter.default.post(name: .StatusBarMenuShouldClose, object: nil)
    }

    static func quit() {
        NSApplication.shared.terminate(self)
    }
}

// MARK: Repeating Methods

extension AppDelegate {
    private func scheduleRefreshes() {
        let awake = SharedStore.ui.$isAwake
        hardware.start()
        let updates = awake.combineLatest(preferenceStore.$upgradeMethod).map { $0 && $1 != .none ? 3600 : nil }

        RefreshScheduler.schedule(updates, onStop: preferenceStore.cancelUpdateCheck,
                                  perform: preferenceStore.checkUpdate).store(in: &refreshTasks)
    }
}
