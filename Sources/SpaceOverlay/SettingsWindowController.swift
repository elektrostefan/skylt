import AppKit

/// Plain AppKit editor for worktree entries: match, title, topic, color, plus card opacity.
final class SettingsWindowController: NSWindowController, NSTableViewDataSource, NSTableViewDelegate, NSTextFieldDelegate {
    private let store = WorktreeStore.shared
    private let table = NSTableView()
    private var entries: [WorktreeEntry] = []

    private static let columns: [(id: String, title: String, width: CGFloat)] = [
        ("match", "Window title contains", 170),
        ("title", "Title (worktree)", 170),
        ("topic", "Topic", 260),
        ("color", "Color", 60),
    ]

    convenience init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 760, height: 420),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "SpaceOverlay — Worktrees"
        window.isReleasedWhenClosed = false
        window.center()
        self.init(window: window)
        entries = store.entries
        buildUI()
    }

    private func buildUI() {
        guard let content = window?.contentView else { return }

        for col in Self.columns {
            let c = NSTableColumn(identifier: NSUserInterfaceItemIdentifier(col.id))
            c.title = col.title
            c.width = col.width
            table.addTableColumn(c)
        }
        table.dataSource = self
        table.delegate = self
        table.rowHeight = 28

        let scroll = NSScrollView()
        scroll.documentView = table
        scroll.hasVerticalScroller = true

        let add = NSButton(title: "Add", target: self, action: #selector(addEntry))
        let addCurrent = NSButton(title: "Add from current VS Code window", target: self, action: #selector(addFromCurrentWindow))
        let remove = NSButton(title: "Remove", target: self, action: #selector(removeEntry))

        let opacityLabel = NSTextField(labelWithString: "Card opacity")
        let slider = NSSlider(value: Double(store.cardOpacity), minValue: 0.2, maxValue: 1.0, target: self, action: #selector(opacityChanged(_:)))
        slider.widthAnchor.constraint(equalToConstant: 140).isActive = true

        let bar = NSStackView(views: [add, addCurrent, remove, NSView(), opacityLabel, slider])
        bar.orientation = .horizontal
        bar.spacing = 8

        let root = NSStackView(views: [scroll, bar])
        root.orientation = .vertical
        root.spacing = 10
        root.edgeInsets = NSEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        root.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(root)
        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            root.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            root.topAnchor.constraint(equalTo: content.topAnchor),
            root.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            scroll.widthAnchor.constraint(equalTo: root.widthAnchor, constant: -24),
        ])
    }

    func show() {
        entries = store.entries
        table.reloadData()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    // MARK: Actions

    @objc private func addEntry() {
        append(WorktreeEntry(match: "", title: "", topic: "", colorHex: "#7F77DD"))
    }

    @objc private func addFromCurrentWindow(_ sender: NSButton) {
        guard WindowTitleResolver.hasScreenRecordingPermission else {
            WindowTitleResolver.requestPermission()
            alert("Screen Recording access needed",
                  "SpaceOverlay reads VS Code window titles to know which worktree you're in. Allow it in System Settings → Privacy & Security → Screen & System Audio Recording, then quit and reopen SpaceOverlay.")
            return
        }
        let names = Array(Set(WindowTitleResolver.allWindowTitles().map(WindowTitleResolver.worktreeName(fromTitle:)))).sorted()
        switch names.count {
        case 0:
            alert("No VS Code window found", "Open VS Code and try again.")
        case 1:
            addWorktree(named: names[0])
        default:
            let menu = NSMenu()
            for name in names {
                let item = NSMenuItem(title: name, action: #selector(pickWorktree(_:)), keyEquivalent: "")
                item.target = self
                menu.addItem(item)
            }
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: sender.bounds.height), in: sender)
        }
    }

    @objc private func pickWorktree(_ sender: NSMenuItem) { addWorktree(named: sender.title) }

    private func addWorktree(named name: String) {
        append(WorktreeEntry(match: name, title: name, topic: "", colorHex: "#7F77DD"))
    }

    private func alert(_ title: String, _ text: String) {
        let a = NSAlert()
        a.messageText = title
        a.informativeText = text
        a.runModal()
    }

    @objc private func removeEntry() {
        let row = table.selectedRow
        guard entries.indices.contains(row) else { return }
        entries.remove(at: row)
        store.entries = entries
        table.reloadData()
    }

    @objc private func opacityChanged(_ sender: NSSlider) {
        store.cardOpacity = CGFloat(sender.doubleValue)
    }

    private func append(_ entry: WorktreeEntry) {
        entries.append(entry)
        store.entries = entries
        table.reloadData()
        table.selectRowIndexes(IndexSet(integer: entries.count - 1), byExtendingSelection: false)
    }

    // MARK: Table

    func numberOfRows(in tableView: NSTableView) -> Int { entries.count }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        guard let id = tableColumn?.identifier.rawValue, entries.indices.contains(row) else { return nil }
        let entry = entries[row]

        if id == "color" {
            let well = NSColorWell()
            well.color = entry.color
            well.tag = row
            well.target = self
            well.action = #selector(colorChanged(_:))
            return well
        }

        let field = NSTextField(string: id == "match" ? entry.match : id == "title" ? entry.title : entry.topic)
        field.isEditable = true
        field.isBordered = false
        field.drawsBackground = false
        field.identifier = NSUserInterfaceItemIdentifier(id)
        field.tag = row
        field.delegate = self
        return field
    }

    func controlTextDidEndEditing(_ obj: Notification) {
        guard let field = obj.object as? NSTextField, entries.indices.contains(field.tag),
              let id = field.identifier?.rawValue else { return }
        switch id {
        case "match": entries[field.tag].match = field.stringValue
        case "title": entries[field.tag].title = field.stringValue
        default: entries[field.tag].topic = field.stringValue
        }
        store.entries = entries
    }

    @objc private func colorChanged(_ sender: NSColorWell) {
        guard entries.indices.contains(sender.tag) else { return }
        entries[sender.tag].color = sender.color
        store.entries = entries
    }
}
