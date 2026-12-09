//
//  GooglyNotchApp.swift
//  Created by Raaju Pahlowan on 9/12/26.
//

import SwiftUI
import AppKit

@MainActor final class AppController: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let prefs = Preferences()
    lazy var engine = EyePhysicsEngine(prefs)
    lazy var overlays = OverlayManager(prefs, engine)
    private var settings: NSWindow?
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        prefs.onChange = { [weak self] in self?.overlays.rebuild(); self?.updateDock() }
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(sharedChanged), name: Shared.changed, object: nil)
        engine.start(); overlays.rebuild()
    }
    @objc private func screensChanged() { overlays.rebuild() }
    @objc private func sharedChanged() { prefs.sync(); engine.syncBoop() }
    func application(_ application: NSApplication, open urls: [URL]) { if urls.contains(where: { $0.scheme == "googlynotch" }) { openSettings() } }
    func openSettings() {
        if settings == nil {
            let window = NSWindow(contentRect: CGRect(x:0,y:0,width:480,height:650), styleMask: [.titled,.closable,.miniaturizable], backing: .buffered, defer: false)
            window.title = "GooglyNotch Settings"; window.isReleasedWhenClosed = false; window.delegate = self; window.contentView = NSHostingView(rootView: SettingsView(prefs: prefs, engine: engine)); window.center(); settings = window
        }
        settings?.makeKeyAndOrderFront(nil); updateDock(); NSApp.activate(ignoringOtherApps: true)
    }
    private func updateDock() { NSApp.setActivationPolicy(prefs.dock && settings?.isVisible == true ? .regular : .accessory) }
    func windowWillClose(_ notification: Notification) { NSApp.setActivationPolicy(.accessory) }
    func applicationWillTerminate(_ notification: Notification) { engine.stop(); NotificationCenter.default.removeObserver(self); DistributedNotificationCenter.default().removeObserver(self) }
}
@main struct GooglyNotchApp: App {
    @NSApplicationDelegateAdaptor(AppController.self) private var controller
    var body: some Scene {
        MenuBarExtra("GooglyNotch", systemImage: "eyes") { MenuContent(controller: controller) }
    }
}
struct MenuContent: View {
    let controller: AppController
    var body: some View {
        @Bindable var prefs = controller.prefs
        Toggle("Show GooglyNotch", isOn: $prefs.visible).keyboardShortcut("g", modifiers: [.command,.shift])
        Picker("Monitor", selection: $prefs.target) { ForEach(TargetDisplay.allCases,id: \.self) { Text($0.rawValue).tag($0) } }
        Picker("Eye style", selection: $prefs.style) { ForEach(EyeStyle.allCases,id: \.self) { Text($0.rawValue.capitalized).tag($0) } }
        Toggle("Click through", isOn: $prefs.clickThrough)
        Divider()
        Button("Boop Eyes") { controller.engine.boop() }
        Button("Open Settings...") { controller.openSettings() }.keyboardShortcut(",")
        Button("Quit GooglyNotch") { NSApp.terminate(nil) }.keyboardShortcut("q")
    }
}
