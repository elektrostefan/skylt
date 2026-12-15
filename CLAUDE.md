Project: SpaceOverlay — a native macOS menu bar utility that shows a cus

Stack
- Swift + AppKit (no SwiftUI for the overlay window), Xcode project, macOS 14+ target
- LSUIElement app (no Dock icon), small menu bar item for settings/quit
- Not sandboxed / not App Store: uses private SkyLight/CGS APIs (CGSMainConnectionID, CGSGetActiveSpace, CGSCopyManagedDisplaySpaces) to resolve the active Space ID and index per display

Behavior
- Listen to NSWorkspace.activeSpaceDidChangeNotification
- Show a borderless, click-through NSPanel (canJoinAllSpaces, stationary, fullScreenAuxiliary) on the display whose Space changed, then fade out
- Per-desktop custom name and color, configurable and persisted (UserDefaults)
- Multi-monitor aware; ignore or handle full-screen app Spaces explicitly
- Optional: launch at login (SMAppService)

Conventions
- Keep private API declarations isolated in one file (SpacesAPI.swift) with graceful fallback if they fail
- Small focused files, no third-party dependencies
- Explain any private-API usage and its macOS-version risk when touching it

Build (no Xcode required)
- `./scripts/build_app.sh` builds `build/SpaceOverlay.app` via SwiftPM + ad-hoc codesign; then `open build/SpaceOverlay.app`
- Window-title lookup needs Screen Recording permission (menu bar item offers to request it); ad-hoc signing may require re-granting after rebuilds
- Xcode: open `SpaceOverlay.xcodeproj` (generated from `project.yml` via `xcodegen generate`; re-run after adding/removing files). `Resources/Info.plist` is hand-maintained — do not add an `info:` block to project.yml or XcodeGen will overwrite it and drop LSUIElement.
