import AppKit

struct WorktreeEntry: Codable, Identifiable, Equatable {
    var id = UUID()
    /// Substring of the VS Code window title (usually the worktree/folder name).
    var match: String
    var title: String
    var topic: String
    var colorHex: String

    var color: NSColor {
        get { NSColor(hex: colorHex) ?? .systemPurple }
        set { colorHex = newValue.hexString }
    }
}

/// Persists worktree entries and the card opacity in UserDefaults.
final class WorktreeStore {
    static let shared = WorktreeStore()
    static let didChange = Notification.Name("WorktreeStoreDidChange")

    private let entriesKey = "worktreeEntries"
    private let opacityKey = "cardOpacity"
    private let defaults = UserDefaults.standard

    var entries: [WorktreeEntry] {
        get {
            guard let data = defaults.data(forKey: entriesKey),
                  let decoded = try? JSONDecoder().decode([WorktreeEntry].self, from: data) else { return [] }
            return decoded
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) { defaults.set(data, forKey: entriesKey) }
            NotificationCenter.default.post(name: Self.didChange, object: nil)
        }
    }

    /// Card tint opacity, 0.2...1.0 (default 0.55).
    var cardOpacity: CGFloat {
        get { defaults.object(forKey: opacityKey) == nil ? 0.55 : CGFloat(defaults.double(forKey: opacityKey)) }
        set { defaults.set(Double(newValue), forKey: opacityKey) }
    }

    /// Longest matching entry wins; case-insensitive.
    func lookup(windowTitle: String) -> WorktreeEntry? {
        entries
            .filter { !$0.match.isEmpty && windowTitle.localizedCaseInsensitiveContains($0.match) }
            .max { $0.match.count < $1.match.count }
    }

    /// Neutral overlay for a VS Code worktree that has no entry yet.
    func fallbackEntry(forWindowTitle title: String) -> WorktreeEntry {
        let name = WindowTitleResolver.worktreeName(fromTitle: title)
        return WorktreeEntry(match: name, title: name, topic: "", colorHex: "#5F5E5A")
    }
}

extension NSColor {
    convenience init?(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, let value = UInt32(s, radix: 16) else { return nil }
        self.init(
            srgbRed: CGFloat((value >> 16) & 0xFF) / 255,
            green: CGFloat((value >> 8) & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255,
            alpha: 1
        )
    }

    var hexString: String {
        guard let c = usingColorSpace(.sRGB) else { return "#7F77DD" }
        return String(format: "#%02X%02X%02X", Int(round(c.redComponent * 255)), Int(round(c.greenComponent * 255)), Int(round(c.blueComponent * 255)))
    }
}
