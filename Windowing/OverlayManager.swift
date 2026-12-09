//
//  OverlayManager.swift
//  Created by Raaju Pahlowan on 9/12/26.
//

import AppKit
import SwiftUI
import CoreGraphics

struct NotchShape: Shape {
    func path(in r: CGRect) -> Path {
        let a = min(12, r.height / 3)
        var p = Path(); p.move(to: .zero); p.addQuadCurve(to: CGPoint(x: a, y: a), control: CGPoint(x: a, y: 0)); p.addLine(to: CGPoint(x: a, y: r.height-a)); p.addQuadCurve(to: CGPoint(x: 2*a, y: r.height), control: CGPoint(x: a, y: r.height)); p.addLine(to: CGPoint(x: r.width-2*a,y:r.height)); p.addQuadCurve(to: CGPoint(x:r.width-a,y:r.height-a), control: CGPoint(x:r.width-a,y:r.height)); p.addLine(to: CGPoint(x:r.width-a,y:a)); p.addQuadCurve(to: CGPoint(x:r.width,y:0), control: CGPoint(x:r.width-a,y:0)); p.closeSubpath(); return p
    }
}
struct OverlayEyes: View {
    let prefs: Preferences; let engine: EyePhysicsEngine; let panel: NSPanel
    var body: some View {
        let center = CGPoint(x: panel.frame.midX, y: panel.frame.midY)
        let dx = engine.cursor.x-center.x; let dy = center.y-engine.cursor.y
        let divisor = max(100 / prefs.sensitivity, hypot(dx,dy))
        Eyes(style: prefs.style, mood: engine.mood, direction: CGPoint(x: dx/divisor,y:dy/divisor), blink: engine.blink, boop: engine.booping, phase: engine.phase, response: prefs.spring)
            .padding(.vertical, 8).padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background { if prefs.mode == .automatic { NotchShape().fill(.black) } else { Capsule().fill(.black) } }
            .contentShape(Rectangle()).onTapGesture { engine.boop() }
            .gesture(DragGesture(minimumDistance: 5, coordinateSpace: .global).onChanged { _ in if prefs.mode == .floating, let event = NSApp.currentEvent { panel.performDrag(with: event) } })
    }
}
@MainActor final class OverlayManager {
    let prefs: Preferences; let engine: EyePhysicsEngine
    private var panels: [NSPanel] = []
    init(_ prefs: Preferences, _ engine: EyePhysicsEngine) { self.prefs = prefs; self.engine = engine }
    func rebuild() {
        panels.forEach { $0.orderOut(nil); $0.contentView = nil }; panels.removeAll()
        guard prefs.visible else { return }
        for screen in NSScreen.screens {
            let id = (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
            let builtIn = CGDisplayIsBuiltin(id) != 0
            if prefs.target == .external && builtIn { continue }
            if prefs.target == .primary && screen != NSScreen.screens.first { continue }
            let hardware = screen.safeAreaInsets.top > 0 || screen.auxiliaryTopLeftArea != nil
            let w = prefs.width, h = prefs.height
            let x = prefs.mode == .corner ? screen.frame.maxX-w-16 : screen.frame.midX-w/2
            let top = prefs.mode == .automatic ? screen.frame.maxY-(hardware ? max(screen.safeAreaInsets.top, 24) : 0) : screen.visibleFrame.maxY-12
            let panel = NSPanel(contentRect: CGRect(x:x,y:top-h,width:w,height:h), styleMask: [.borderless,.nonactivatingPanel], backing: .buffered, defer: false)
            panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false; panel.level = .statusBar
            panel.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.stationary]; panel.hidesOnDeactivate = false; panel.ignoresMouseEvents = prefs.clickThrough; panel.isReleasedWhenClosed = false
            panel.contentView = NSHostingView(rootView: OverlayEyes(prefs: prefs, engine: engine, panel: panel)); panel.orderFrontRegardless(); panels.append(panel)
        }
    }
}
