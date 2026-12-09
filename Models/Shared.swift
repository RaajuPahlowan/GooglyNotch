//
//  Shared.swift
//  Created by Raaju Pahlowan on 9/12/26.
//

import Foundation
import Security
import OSLog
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
    // macOS authorizes Team-ID-prefixed groups using the signing identity.
    // Read the expanded build setting rather than hard-coding the author's team.
    static let group = Bundle.main.object(forInfoDictionaryKey: "GooglyNotchAppGroup") as? String

    // UserDefaults is thread-safe. Keep one instance across animation and intent calls.
    private struct DefaultsStorage: @unchecked Sendable {
        let value: UserDefaults
    }
    private static let storage = DefaultsStorage(value: makeDefaults())

    private static func makeDefaults() -> UserDefaults {
        let logger = Logger(subsystem: "com.googlynotch", category: "SharedPreferences")
        // An unsigned/ad-hoc build has no team identity and must not probe a
        // protected group container. Also reject mismatched entitlements.
        var code: SecCode?
        var staticCode: SecStaticCode?
        var information: CFDictionary?
        guard let group,
              SecCodeCopySelf(SecCSFlags(), &code) == errSecSuccess,
              let code,
              SecCodeCopyStaticCode(code, SecCSFlags(), &staticCode) == errSecSuccess,
              let staticCode,
              SecCodeCopySigningInformation(staticCode, SecCSFlags(rawValue: kSecCSSigningInformation), &information) == errSecSuccess,
              let info = information as? [String: Any],
              let team = info[kSecCodeInfoTeamIdentifier as String] as? String,
              !team.isEmpty,
              group == "\(team).com.googlynotch.shared",
              let entitlements = info[kSecCodeInfoEntitlementsDict as String] as? [String: Any],
              let groups = entitlements["com.apple.security.application-groups"] as? [String],
              groups.contains(group) else {
            logger.notice("Shared widget preferences unavailable: signing identity or App Group does not match; using local preferences.")
            return .standard
        }
        guard FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) != nil,
              let defaults = UserDefaults(suiteName: group) else {
            logger.error("App Group container unavailable; using local preferences without retrying.")
            return .standard
        }
        return defaults
    }
    static let changed = Notification.Name("com.yourname.googlynotch.changed")
    static var defaults: UserDefaults { storage.value }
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
