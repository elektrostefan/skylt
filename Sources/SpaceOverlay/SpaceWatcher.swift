import AppKit

/// Fires when the active Space changes, reporting which display changed.
final class SpaceWatcher {
    struct Change {
        let screen: NSScreen
        /// nil when the private Spaces API is unavailable.
        let space: DisplaySpace?
    }

    var onChange: ((Change) -> Void)?

    private var lastSnapshot: [String: Int] = [:]
    private var pending: DispatchWorkItem?

    func start() {
        lastSnapshot = Self.snapshot(SpacesAPI.activeSpaces())
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(spaceDidChange),
            name: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil
        )
    }

    @objc private func spaceDidChange() {
        // Short debounce so the window list has settled after the Space animation starts.
        pending?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.evaluate() }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: work)
    }

    private func evaluate() {
        guard let spaces = SpacesAPI.activeSpaces() else {
            // Fallback: private API failed, assume the main screen changed.
            if let screen = NSScreen.main ?? NSScreen.screens.first {
                onChange?(Change(screen: screen, space: nil))
            }
            return
        }
        let current = Self.snapshot(spaces)
        for space in spaces where lastSnapshot[space.displayIdentifier] != space.spaceID {
            if let screen = SpacesAPI.screen(for: space.displayIdentifier) ?? NSScreen.main {
                onChange?(Change(screen: screen, space: space))
            }
        }
        lastSnapshot = current
    }

    private static func snapshot(_ spaces: [DisplaySpace]?) -> [String: Int] {
        Dictionary(uniqueKeysWithValues: (spaces ?? []).map { ($0.displayIdentifier, $0.spaceID) })
    }
}
