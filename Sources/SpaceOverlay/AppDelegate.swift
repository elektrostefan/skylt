import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let store = WorktreeStore.shared
    private let watcher = SpaceWatcher()
    private let overlay = OverlayWindow()
    private lazy var settings = SettingsWindowController()
    private var statusItem: NSStatusItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "rectangle.on.rectangle", accessibilityDescription: "SpaceOverlay")
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        watcher.onChange = { [weak self] change in self?.handle(change, retries: 1) }
        watcher.start()
    }

    // MARK: Space change handling

    private func handle(_ change: SpaceWatcher.Change, retries: Int) {
        // Only full-screen Spaces matter; if the private API failed (space == nil) we still try.
        if let space = change.space, !space.isFullscreen { return }

        guard let title = WindowTitleResolver.vsCodeWindowTitle(on: change.screen) else {
            // The window list may not have settled yet.
            if retries > 0 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                    self?.handle(change, retries: retries - 1)
                }
            }
            return
        }
        // Empty title means the window title is unreadable: Screen Recording permission is missing.
        guard !title.isEmpty else {
            let hint = WorktreeEntry(match: "", title: "Screen Recording access needed",
                                     topic: "Grant it via the SpaceOverlay menu bar item, then relaunch the app.",
                                     colorHex: "#A32D2D")
            overlay.present(hint, on: change.screen, opacity: store.cardOpacity)
            return
        }

        let entry = store.lookup(windowTitle: title) ?? store.fallbackEntry(forWindowTitle: title)
        overlay.present(entry, on: change.screen, opacity: store.cardOpacity)
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        if !WindowTitleResolver.hasScreenRecordingPermission {
            let item = NSMenuItem(title: "Grant Screen Recording access…", action: #selector(requestPermission), keyEquivalent: "")
            item.target = self
            menu.addItem(item)
            menu.addItem(.separator())
        }

        menu.addItem(item("Preview overlay", #selector(preview)))
        menu.addItem(item("Edit worktrees…", #selector(openSettings), key: ","))

        let login = item("Launch at login", #selector(toggleLogin))
        login.state = LoginItem.isEnabled ? .on : .off
        menu.addItem(login)

        menu.addItem(.separator())
        menu.addItem(item("Quit SpaceOverlay", #selector(NSApplication.terminate(_:)), key: "q", target: NSApp))
    }

    private func item(_ title: String, _ action: Selector, key: String = "", target: AnyObject? = nil) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = target ?? self
        return item
    }

    @objc private func preview() {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let sample = store.entries.first
            ?? WorktreeEntry(match: "", title: "feature-auth-refactor", topic: "Move login flow to OAuth, remove legacy session tokens", colorHex: "#7F77DD")
        overlay.present(sample, on: screen, opacity: store.cardOpacity)
    }

    @objc private func openSettings() { settings.show() }

    @objc private func toggleLogin() { LoginItem.setEnabled(!LoginItem.isEnabled) }

    @objc private func requestPermission() { WindowTitleResolver.requestPermission() }
}
