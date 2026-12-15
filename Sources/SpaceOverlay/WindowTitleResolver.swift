import AppKit

/// Finds titles of VS Code windows. Window titles are only readable with Screen Recording permission.
/// VS Code (Electron) creates many helper windows (thin title-bar strips etc.), so we only
/// consider large windows and pick the biggest one with a non-empty title.
enum WindowTitleResolver {
    static let ownerNames: Set<String> = ["Code", "Code - Insiders", "Cursor", "VSCodium"]
    private static let minSize = CGSize(width: 400, height: 300)

    static var hasScreenRecordingPermission: Bool { CGPreflightScreenCaptureAccess() }

    @discardableResult
    static func requestPermission() -> Bool { CGRequestScreenCaptureAccess() }

    private struct Candidate {
        let title: String
        let bounds: CGRect
    }

    private static func candidates(options: CGWindowListOption) -> [Candidate] {
        guard let list = CGWindowListCopyWindowInfo(options.union(.excludeDesktopElements), kCGNullWindowID) as? [[String: Any]] else { return [] }
        return list.compactMap { window in
            guard
                let owner = window[kCGWindowOwnerName as String] as? String, ownerNames.contains(owner),
                (window[kCGWindowLayer as String] as? Int) == 0,
                let boundsDict = window[kCGWindowBounds as String] as? NSDictionary,
                let bounds = CGRect(dictionaryRepresentation: boundsDict as CFDictionary),
                bounds.width >= minSize.width, bounds.height >= minSize.height
            else { return nil }
            return Candidate(title: window[kCGWindowName as String] as? String ?? "", bounds: bounds)
        }
    }

    /// Title of the biggest VS Code window currently on screen on that display.
    /// nil: no VS Code window there. "": a window exists but its title is unreadable (no permission).
    static func vsCodeWindowTitle(on screen: NSScreen) -> String? {
        guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID else { return nil }
        let displayBounds = CGDisplayBounds(number)

        let onDisplay = candidates(options: .optionOnScreenOnly).filter {
            displayBounds.contains(CGPoint(x: $0.bounds.midX, y: $0.bounds.midY))
        }
        if onDisplay.isEmpty { return nil }
        let best = onDisplay
            .filter { !$0.title.isEmpty }
            .max { $0.bounds.width * $0.bounds.height < $1.bounds.width * $1.bounds.height }
        return best?.title ?? ""
    }

    /// Titles of all VS Code windows on any Space (for "Add from VS Code window").
    static func allWindowTitles() -> [String] {
        var seen = Set<String>()
        return candidates(options: .optionAll)
            .map(\.title)
            .filter { !$0.isEmpty && seen.insert($0).inserted }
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
