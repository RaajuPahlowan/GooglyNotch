//
//  Shared.swift
//  Created by Raaju Pahlowan on 9/12/26.
//

import Foundation
import WidgetKit
import AppIntents

enum EyeStyle: String, CaseIterable, Codable, AppEnum {
    case classic, cartoon, chill, mono
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Eye Style"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [.classic: "Classic Googly", .cartoon: "Expressive Cartoon", .chill: "Sleepy / Chill", .mono: "Terminal / Mono"]
}
enum Mood: String { case watching = "Watching", dizzy = "Dizzy", sleepy = "Sleepy", focused = "Focused" }
enum TargetDisplay: String, CaseIterable { case all = "All Monitors", external = "External Only", primary = "Primary" }
enum DisplayMode: String, CaseIterable { case automatic = "Automatic Notch", floating = "Floating Pill", corner = "Corner" }
struct Shared {
    static let group = "group.com.yourname.googlynotch"
    static let changed = Notification.Name("com.yourname.googlynotch.changed")
    static var defaults: UserDefaults { UserDefaults(suiteName: group) ?? .standard }
    static var style: EyeStyle { EyeStyle(rawValue: defaults.string(forKey: "style") ?? "") ?? .classic }
    static var mood: Mood { Mood(rawValue: defaults.string(forKey: "mood") ?? "") ?? .watching }
    static var visible: Bool { defaults.object(forKey: "visible") as? Bool ?? true }
    static var count: Int { Calendar.current.isDateInToday(defaults.object(forKey: "boopDate") as? Date ?? .distantPast) ? defaults.integer(forKey: "count") : 0 }
    static func notify() { DistributedNotificationCenter.default().postNotificationName(changed, object: nil, userInfo: nil, deliverImmediately: true); WidgetCenter.shared.reloadAllTimelines() }
    static func boop() { defaults.set(count + 1, forKey: "count"); defaults.set(Date(), forKey: "boopDate"); defaults.set(UUID().uuidString, forKey: "boopID"); notify() }
}
struct BoopIntent: AppIntent {
    static let title: LocalizedStringResource = "Boop Eyes"
    func perform() async throws -> some IntentResult { Shared.boop(); return .result() }
}
struct ToggleNotchIntent: AppIntent {
    static let title: LocalizedStringResource = "Toggle Fake Notch"
    func perform() async throws -> some IntentResult { Shared.defaults.set(!Shared.visible, forKey: "visible"); Shared.notify(); return .result() }
}
