import AppKit

// PRIVATE API — isolated in this file on purpose.
//
// These CGS/SkyLight symbols are undocumented. They have been stable for many macOS
// releases (10.x through 26), but Apple can change them or the shape of the returned
// dictionaries without notice. Every call here is defensive: on any failure we return
// nil/empty and callers fall back to "main screen, window-title lookup only".

@_silgen_name("CGSMainConnectionID")
private func CGSMainConnectionID() -> Int32

@_silgen_name("CGSCopyManagedDisplaySpaces")
private func CGSCopyManagedDisplaySpaces(_ connection: Int32) -> CFArray?

/// Active Space of one display.
struct DisplaySpace: Equatable {
    /// Display UUID string as reported by CGS ("Main" for the single/primary display on some setups).
    let displayIdentifier: String
    /// Managed Space ID currently active on that display.
    let spaceID: Int
    /// True if the active Space is a full-screen app Space (CGS type 4).
    let isFullscreen: Bool
}

enum SpacesAPI {
    /// Snapshot of the active Space per display, or nil if the private API is unavailable.
    static func activeSpaces() -> [DisplaySpace]? {
        let cid = CGSMainConnectionID()
        guard let raw = CGSCopyManagedDisplaySpaces(cid) as? [[String: Any]] else { return nil }

        var result: [DisplaySpace] = []
        for display in raw {
            guard
                let identifier = display["Display Identifier"] as? String,
                let current = display["Current Space"] as? [String: Any],
                let spaceID = current["ManagedSpaceID"] as? Int
            else { continue }
            let type = current["type"] as? Int ?? 0
            result.append(DisplaySpace(displayIdentifier: identifier, spaceID: spaceID, isFullscreen: type == 4))
        }
        return result.isEmpty ? nil : result
    }

    /// Maps a CGS display identifier to the matching NSScreen.
    static func screen(for identifier: String) -> NSScreen? {
        if identifier == "Main" { return NSScreen.screens.first }
        for screen in NSScreen.screens {
            guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID,
                  let uuid = CGDisplayCreateUUIDFromDisplayID(number)?.takeRetainedValue(),
                  let string = CFUUIDCreateString(nil, uuid) as String?
            else { continue }
            if string.caseInsensitiveCompare(identifier) == .orderedSame { return screen }
        }
        return nil
    }
}
