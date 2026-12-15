import AppKit

/// Borderless, click-through panel covering one screen; shows a translucent centered card, then fades out.
final class OverlayWindow: NSPanel {
    private let card = OverlayCardView()
    private var generation = 0

    init() {
        super.init(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        level = .screenSaver
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]

        let root = NSView()
        contentView = root
        card.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(card)
        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: root.centerXAnchor),
            card.centerYAnchor.constraint(equalTo: root.centerYAnchor),
            card.widthAnchor.constraint(lessThanOrEqualTo: root.widthAnchor, multiplier: 0.8),
        ])
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func present(_ entry: WorktreeEntry, on screen: NSScreen, opacity: CGFloat) {
        generation += 1
        let token = generation

        card.configure(title: entry.title, topic: entry.topic, color: entry.color, opacity: opacity)
        setFrame(screen.frame, display: true)
        alphaValue = 0
        orderFrontRegardless()

        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.15
            self.animator().alphaValue = 1
        } completionHandler: { [weak self] in
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                guard let self, self.generation == token else { return }
                NSAnimationContext.runAnimationGroup { ctx in
                    ctx.duration = 0.4
                    self.animator().alphaValue = 0
                } completionHandler: {
                    if self.generation == token { self.orderOut(nil) }
                }
            }
        }
    }
}

/// Translucent card: blurred backdrop + entry color at partial opacity, white text.
final class OverlayCardView: NSView {
    private let blur = NSVisualEffectView()
    private let tint = NSView()
    private let titleLabel = NSTextField(labelWithString: "")
    private let topicLabel = NSTextField(wrappingLabelWithString: "")

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.cornerRadius = 24
        layer?.masksToBounds = true
        layer?.borderWidth = 1
        layer?.borderColor = NSColor.white.withAlphaComponent(0.25).cgColor

        blur.material = .hudWindow
        blur.blendingMode = .behindWindow
        blur.state = .active
        tint.wantsLayer = true

        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
        shadow.shadowBlurRadius = 6
        shadow.shadowOffset = NSSize(width: 0, height: -1)

        titleLabel.font = .systemFont(ofSize: 40, weight: .semibold)
        titleLabel.textColor = .white
        titleLabel.alignment = .center
        titleLabel.lineBreakMode = .byTruncatingMiddle
        titleLabel.shadow = shadow

        topicLabel.font = .systemFont(ofSize: 20, weight: .regular)
        topicLabel.textColor = .white
        topicLabel.alignment = .center
        topicLabel.shadow = shadow

        let stack = NSStackView(views: [titleLabel, topicLabel])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 12
        stack.edgeInsets = NSEdgeInsets(top: 36, left: 56, bottom: 36, right: 56)

        for v in [blur, tint, stack] {
            v.translatesAutoresizingMaskIntoConstraints = false
            addSubview(v)
        }
        for v in [blur, tint, stack] {
            NSLayoutConstraint.activate([
                v.leadingAnchor.constraint(equalTo: leadingAnchor),
                v.trailingAnchor.constraint(equalTo: trailingAnchor),
                v.topAnchor.constraint(equalTo: topAnchor),
                v.bottomAnchor.constraint(equalTo: bottomAnchor),
            ])
        }
        widthAnchor.constraint(greaterThanOrEqualToConstant: 360).isActive = true
    }

    required init?(coder: NSCoder) { fatalError("not supported") }

    func configure(title: String, topic: String, color: NSColor, opacity: CGFloat) {
        titleLabel.stringValue = title
        topicLabel.stringValue = topic
        topicLabel.isHidden = topic.isEmpty
        tint.layer?.backgroundColor = color.withAlphaComponent(opacity).cgColor
        // Wrapping label needs a preferred width to wrap long topics.
        topicLabel.preferredMaxLayoutWidth = 640
    }
}
