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
- Apple development team and matching App Group provisioning for app/widget synchronization.
- No external libraries, API keys, internet service or AI model required.

## Install without Xcode (prebuilt distribution)

If you already have a built `GooglyNotch.app` or `GooglyNotch.dmg`, no Xcode is required on the destination Mac.

1. Open the DMG (or extract the app from its ZIP).
2. Drag `GooglyNotch.app` into Applications.
3. Launch GooglyNotch from Applications. Look for its eyes icon in the menu bar rather than the Dock.
4. Right-click the desktop, choose **Edit Widgets**, and add GooglyNotch if desired.

Only install builds from a trusted source. Public releases should be Developer ID signed and notarized. This source project does not include a verified prebuilt binary.

## Build a standalone app and DMG using Terminal

You only need to build it **once on your Mac**. You can do this entirely through Terminal without opening Xcode. Xcode and the macOS SDK must be installed on the build Mac, and signing and App Groups must be configured as described below. The destination Mac does not need Xcode.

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

For distribution to other Macs, configure Developer ID signing for the app and embedded extension, enable hardened runtime, notarize the signed release using Apple's notarization service, and staple the ticket to the DMG. A locally signed development build is not automatically suitable for public distribution. Build for the desired CPU architectures and test on the destination macOS versions.

## Run in Xcode
1. Open `GooglyNotch.xcodeproj` in Xcode 26 (or Xcode 16 for macOS 15).
2. Select both targets in Signing & Capabilities and choose your development team. Replace `com.yourname.googlynotch` and its `.widget` child identifier with unique identifiers; set the same registered App Group in both entitlements and `Models/Shared.swift`. Use a group identifier accepted by your team and macOS provisioning profile. Keep the widget bundle ID prefixed by the app bundle ID.
3. Select the GooglyNotch scheme and My Mac, then Build & Run. Xcode embeds the widget extension automatically. If no scheme appears, use Product > Scheme > Manage Schemes and create one for GooglyNotch.
4. Open the menu bar eyes icon to customize. To add the widget, right-click the desktop > Edit Widgets > GooglyNotch. If it does not appear, run the signed app from Applications and reopen the widget gallery.

## Controls
- Menu bar: show/hide, target displays, styles, click-through, boop, settings and quit. Cmd+Shift+G is a menu shortcut, not a system-wide shortcut; the menu bar toggle is always available when the menu bar is accessible.
- Settings: live preview, automatic notch / floating / corner, width/height, sensitivity, spring response, idle threshold, sound, Dock visibility and launch at login.
- Floating mode supports dragging while click-through is disabled. Positions are not persisted; display changes rebuild panels.
- Widget buttons boop and toggle visibility; tapping the body opens settings. Widget eyes are snapshots, not a live cursor tracker. WidgetKit controls refresh scheduling; immediate visual feedback in the app uses distributed notifications plus polling for boops.

## Architecture
`Models/Shared.swift` contains shared enums, App Group storage and intents. `Preferences.swift` contains observable settings. `Engine/` handles 30 Hz cursor sampling, turning-angle accumulation, idle detection, blinking and boops. `Windowing/` detects display types and owns panels. `Views/` contains shared eye rendering and settings. `Widget/` contains the timeline and widget UI. `Config/` contains explicit plists and entitlements.

## Permissions and signing
Both targets use App Sandbox and the same application-groups entitlement. No screen recording, network or microphone entitlement is needed. Global mouse movement monitoring and NSEvent.mouseLocation do not normally require Accessibility permission; the timer also samples cursor position if the event monitor is unavailable. Keyboard idle is queried as elapsed time via CoreGraphics, not captured keystrokes. Verify this under sandbox and target OS; if keyboard idle is unavailable, mouse-only idle behavior may differ. No keyboard event tap is installed. Launch at login requires a properly installed/signed app and can be controlled in System Settings > General > Login Items. The App Group fallback to standard defaults allows local use but cannot sync across targets if provisioning is incorrect.

## Verification / known limits
Swift syntax parsing was performed using the Linux Swift toolchain. macOS SDK type checking, signing, rendering, App Group provisioning, physical notch detection, full-screen Spaces behavior and widget intent execution require Xcode on a Mac and are not verified here. The eye inertia is a SwiftUI spring approximation, not a separate rigid-body gravity simulation. The widget uses adaptive container background and accentable eyes, but macOS 26 clear/tinted appearance needs on-device testing. Shared UserDefaults increments are best-effort and can race if two processes boop at exactly the same time. Widget reloads are throttled and may show stale state. Full-screen overlay behavior is subject to macOS window policies. No system-wide hotkey is registered; the requested menu toggle alternative is provided.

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
| Widget count not syncing | Ensure both targets use the same provisioned group and `Shared.group` matches. |
| Eyes do not respond to clicks | Disable Click through in the menu bar or Settings. |
| Overlay blocks screen content | Hide it using the menu bar or enable click-through. |
| Gatekeeper rejects a release | Check its signature and notarization; do not disable system security. |

## Technology stack

Swift 6, SwiftUI, AppKit, Observation, CoreGraphics, WidgetKit, AppIntents, Foundation and ServiceManagement.

## Privacy

Cursor coordinates and keyboard inactivity duration are used locally for animation. The app does not record typed characters or require a backend. Preferences and Boop counts are stored locally using shared UserDefaults.
