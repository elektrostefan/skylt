import AppKit

/// Finds the title of the frontmost VS Code window on a given screen.
/// Window titles are only readable with Screen Recording permission.
enum WindowTitleResolver {
    static let ownerNames: Set<String> = ["Code", "Code - Insiders", "Cursor", "VSCodium"]

    static var hasScreenRecordingPermission: Bool { CGPreflightScreenCaptureAccess() }

    @discardableResult
    static func requestPermission() -> Bool { CGRequestScreenCaptureAccess() }

    /// Returns nil if no VS Code window is on screen there; an empty string if one is
    /// present but its title is unreadable (missing permission).
    static func vsCodeWindowTitle(on screen: NSScreen) -> String? {
        guard
            let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID,
            let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
        else { return nil }

        let displayBounds = CGDisplayBounds(number)

        // The list is ordered front to back.
        for window in list {
            guard
                let owner = window[kCGWindowOwnerName as String] as? String, ownerNames.contains(owner),
                (window[kCGWindowLayer as String] as? Int) == 0,
                let boundsDict = window[kCGWindowBounds as String] as? NSDictionary,
                let bounds = CGRect(dictionaryRepresentation: boundsDict as CFDictionary),
                displayBounds.contains(CGPoint(x: bounds.midX, y: bounds.midY))
            else { continue }
            return window[kCGWindowName as String] as? String ?? ""
        }
        return nil
    }

    /// Extracts the folder/worktree name from a VS Code title such as
    /// "file.swift — my-worktree — Visual Studio Code" or "my-worktree — Visual Studio Code".
    static func worktreeName(fromTitle title: String) -> String {
        let separators = [" — ", " – ", " - "]
        var parts = [title]
        for sep in separators where title.contains(sep) {
            parts = title.components(separatedBy: sep)
            break
        }
        parts = parts.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        // Drop the trailing app name.
        if let last = parts.last, last.localizedCaseInsensitiveContains("Visual Studio Code")
            || last == "Code" || last == "Cursor" || last.contains("Insiders") {
            parts.removeLast()
        }
        return parts.last ?? title
    }
}
