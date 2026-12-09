# GooglyNotch

![GooglyNotch concept preview on an external monitor](docs/images/hero.svg)

*Illustrative concept visuals, not captured from a running macOS build.*

A native macOS menu-bar companion with cursor-following eyes, external-display fake notches and interactive desktop widgets. Swift 6; macOS 15 minimum, intended for macOS 26 SDK as well. No third-party dependencies.

## Features

| Feature | Description |
| --- | --- |
| Cursor tracking | Global cursor sampling at 30 Hz with clamped pupil movement and spring animation. |
| Fake Notch | Black top-center overlay for flat external displays. |
| Hardware notch peeker | Companion positioned below the physical MacBook notch. |
| Floating and corner modes | Alternative placement, with dragging in floating mode. |
| Multi-monitor support | All monitors, external only or primary display; rebuilds on display changes. |
| Playful reactions | Watching, Focused, Dizzy and Sleepy moods, randomized blinking, Boop squint and optional sound. |
| Four styles | Classic Googly, Expressive Cartoon, Sleepy / Chill and Terminal / Mono. |
| Interactive widgets | Small and medium widgets with mood, style, daily Boop count and interactive controls. |
| Customization | Live settings preview, dimensions, sensitivity, spring response, idle threshold and click-through. |
| System integration | Menu bar utility, optional Dock icon and launch at login. |

## Eye styles

![Four eye style presets](docs/images/eye-styles.svg)

## Interactive desktop widgets

![Small and medium widget concepts](docs/images/widgets.svg)

Widgets show mood snapshots, not continuous cursor tracking.

## Requirements

- macOS 15 or later to run the built application (including macOS 26, subject to runtime testing).
- Xcode 16 or newer with the macOS SDK to build from source; Xcode 26 recommended for macOS 26 testing.
- Apple signing identity and the same development team for both targets for app/widget synchronization. This macOS-only project uses a Team-ID-prefixed App Group and does not require registering that group.
- No external libraries, API keys, internet service or AI model required.


## Build a standalone app and DMG using Terminal

### Local development build

You only need to build it **once on your Mac**. You can do this entirely through Terminal without opening Xcode. Xcode and the macOS SDK must be installed on the build Mac, and signing must be configured as described below. These commands produce a local development build; use the release script below for sharing. The destination Mac does not need Xcode.

### Generate the distribution files

Extract the project, open Terminal in the project directory, and run:

```bash
mkdir -p dist

xcodebuild \
  -project GooglyNotch.xcodeproj \
  -scheme GooglyNotch \
  -configuration Release \
  -destination 'generic/platform=macOS' \
  -derivedDataPath build \
  build
```

After a successful build, run:

```bash
cp -R build/Build/Products/Release/GooglyNotch.app dist/

hdiutil create \
  -volname "GooglyNotch" \
  -srcfolder dist/GooglyNotch.app \
  -ov \
  -format UDZO \
  dist/GooglyNotch.dmg
```

For repeat builds, remove or move the previous `dist/GooglyNotch.app` before copying to avoid stale bundle contents.

### Run the standalone app

```bash
open dist/GooglyNotch.app
```

Expected output:

```text
dist/
├── GooglyNotch.app
└── GooglyNotch.dmg
```

### Optional: Build checks and drag-to-Applications DMG

```bash
cd /path/to/GooglyNotch
xcodebuild -version
xcodebuild -list -project GooglyNotch.xcodeproj
```

If the command line tools are pointing at the wrong developer directory, select the installed Xcode (adjust its path if necessary):

```bash
sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
```

After a successful build, copy the complete application bundle, including its widget extension, and create a compressed DMG with an Applications shortcut:

```bash
# Remove only previously generated output bundles, if present.
rm -rf dist/GooglyNotch.app dist/dmg-staging
mkdir -p dist/dmg-staging
ditto build/Build/Products/Release/GooglyNotch.app dist/GooglyNotch.app
ditto dist/GooglyNotch.app dist/dmg-staging/GooglyNotch.app
ln -s /Applications dist/dmg-staging/Applications
hdiutil create -volname GooglyNotch \
  -srcfolder dist/dmg-staging -ov -format UDZO dist/GooglyNotch.dmg
rm -rf dist/dmg-staging
```

Run and inspect the built app:

```bash
codesign --verify --deep --strict --verbose=2 dist/GooglyNotch.app
ls dist/GooglyNotch.app/Contents/PlugIns
```

### Release for other Macs

Install a **Developer ID Application** certificate with its private key in Keychain. An Apple Development certificate is for local development and is insufficient for this release workflow. Configure a notarization Keychain profile with `xcrun notarytool store-credentials` using your Apple developer account.

```bash
bash scripts/release-dmg.sh YOUR_TEAM_ID \
  'Developer ID Application: Your Name (YOUR_TEAM_ID)' \
  YOUR_NOTARY_KEYCHAIN_PROFILE
```

The script builds both architectures and both targets with the selected team, verifies signatures and App Group entitlements, creates and signs a drag-to-Applications DMG, submits it for notarization, and staples and validates the ticket. It only replaces `dist/GooglyNotch.dmg` after those checks succeed. It requires network access to Apple. Test the DMG on a separate Mac before sharing broadly.

Recipients should quit the old app, remove its desktop widget if present, copy the replacement app to Applications, eject the DMG, and launch the installed copy. The DMG contains the complete app; recipients do not need Xcode, the source, or the build folder.

## Run in Xcode
1. Open `GooglyNotch.xcodeproj` in Xcode 26 (or Xcode 16 for macOS 15).
2. Select both targets in Signing & Capabilities and choose your development team. Replace `com.yourname.googlynotch` and its `.widget` child identifier with unique identifiers. Both entitlements and both Info plists expand `$(DEVELOPMENT_TEAM).com.googlynotch.shared` automatically. Keep both targets on the same team and keep the widget bundle ID prefixed by the app bundle ID. Do not replace the Team-ID prefix with `group.` without also provisioning that group for both targets.
3. Select the GooglyNotch scheme and My Mac, then Build & Run. Xcode embeds the widget extension automatically. If no scheme appears, use Product > Scheme > Manage Schemes and create one for GooglyNotch.
4. Open the menu bar eyes icon to customize. To add the widget, right-click the desktop > Edit Widgets > GooglyNotch. If it does not appear, run the signed app from Applications and reopen the widget gallery.

## Controls
- Menu bar: show/hide, target displays, styles, click-through, boop, settings and quit. Cmd+Shift+G is a menu shortcut, not a system-wide shortcut; the menu bar toggle is always available when the menu bar is accessible.
- Settings: live preview, automatic notch / floating / corner, width/height, sensitivity, spring response, idle threshold, sound, Dock visibility and launch at login.
- Floating mode supports dragging while click-through is disabled. Positions are not persisted; display changes rebuild panels.
- Widget buttons boop and toggle visibility; tapping the body opens settings. Widget eyes are snapshots, not a live cursor tracker. WidgetKit controls refresh scheduling; immediate visual feedback in the app uses distributed notifications plus a once-per-second fallback poll for boops.

## Architecture
`Models/Shared.swift` contains shared enums, App Group storage and intents. `Preferences.swift` contains observable settings. `Engine/` handles 30 Hz cursor sampling, turning-angle accumulation, idle detection, blinking and boops. `Windowing/` detects display types and owns panels. `Views/` contains shared eye rendering and settings. `Widget/` contains the timeline and widget UI. `Config/` contains explicit plists and entitlements.

## Permissions and signing
Both targets use App Sandbox and the same application-groups entitlement. No screen recording, network or microphone entitlement is needed. Global mouse movement monitoring and NSEvent.mouseLocation do not normally require Accessibility permission; the timer also samples cursor position if the event monitor is unavailable. Keyboard idle is queried as elapsed time via CoreGraphics, not captured keystrokes. Verify this under sandbox and target OS; if keyboard idle is unavailable, mouse-only idle behavior may differ. No keyboard event tap is installed. Launch at login requires a properly installed/signed app and can be controlled in System Settings > General > Login Items. Shared preferences are initialized once. The app checks that its signing team and group entitlement match the configured Team-ID-prefixed macOS group before accessing its container. Unsigned, ad-hoc, or mismatched builds use standard local defaults without probing the shared container; widget synchronization is unavailable in that mode. The animation loop polls boop state at most once per second, with distributed notifications providing immediate updates. The old `group.com.yourname.googlynotch` container is deliberately not read or migrated: probing it could trigger the original privacy prompt. Existing shared settings and Boop counts start fresh in the new group.

If an older release repeatedly asks to access other apps’ data, quit it (or Force Quit in Activity Monitor), disable its login item if enabled, and replace it with a fixed build. Deleting `build` and `dist` alone does not change the old App Group configuration. See [Apple’s App Group authorization documentation](https://developer.apple.com/documentation/xcode/accessing-app-group-containers).

## Verification / known limits
macOS builds should be checked for both arm64 and x86_64. Rendering, physical notch detection, full-screen Spaces behavior, widget intent execution, and permission behavior on a separate recipient Mac require manual runtime testing. The eye inertia is a SwiftUI spring approximation, not a separate rigid-body gravity simulation. The widget uses adaptive container background and accentable eyes, but macOS 26 clear/tinted appearance needs on-device testing. Shared UserDefaults increments are best-effort and can race if two processes boop at exactly the same time. Widget reloads are throttled and may show stale state. Full-screen overlay behavior is subject to macOS window policies. No system-wide hotkey is registered; the requested menu toggle alternative is provided.

## Manual smoke test
- Build both targets with Swift 6 and correct signing; confirm no Dock icon on launch.
- Plug/unplug an external monitor; test all display filters and the physical notch peeker.
- Move cursor between screens, circle rapidly, idle, type, and click eyes; confirm mood/blink/boop transitions.
- Enable click-through and verify interaction with underlying windows; hide via menu bar.
- Add both widget sizes, test buttons with app running and stopped, then reopen app; check count and settings URL.
- Test login item toggle and full-screen Spaces, and widget appearances on both macOS versions.

## Troubleshooting

| Problem | Suggested check |
| --- | --- |
| App opens but no Dock icon | Expected behavior; look in the menu bar. |
| No scheme found | Run `xcodebuild -list` and create the GooglyNotch scheme in Xcode if missing. |
| Signing or provisioning failure | Check both bundle IDs, development team and App Group entitlements. |
| Widget missing | Install the signed app in Applications, launch it, and reopen Edit Widgets. |
| Widget count not syncing | Ensure both targets are signed by the same team and their expanded App Group entitlements and `GooglyNotchAppGroup` Info plist values match. Unsigned/ad-hoc builds intentionally use local defaults. |
| Eyes do not respond to clicks | Disable Click through in the menu bar or Settings. |
| Overlay blocks screen content | Hide it using the menu bar or enable click-through. |
| Gatekeeper rejects a release | Check its signature and notarization; do not disable system security. |

## Technology stack

Swift 6, SwiftUI, AppKit, Observation, CoreGraphics, WidgetKit, AppIntents, Foundation and ServiceManagement.

## Privacy

Cursor coordinates and keyboard inactivity duration are used locally for animation. The app does not record typed characters or require a backend. Preferences and Boop counts are stored locally using shared UserDefaults.
