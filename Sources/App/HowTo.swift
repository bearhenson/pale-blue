import AppKit

/// How to use Pale Blue: what each button does (with its own icon) and the
/// keys, in two parts that fold open and closed, folded each time it opens.
/// Shown once on the first launch, then from the ? button or the ? key, as
/// on the website.
final class HowToPanel: NSVisualEffectView {
    /// Set once the guide has been seen (closed), so it opens on its own only once.
    static let shownKey = "HowToShown"

    var onClose: (() -> Void)?
    private let s: CGFloat
    private let width: CGFloat

    /// Each button: its symbols (as on screen), its name in bold, then the rest.
    private static let buttons: [([String], String, String)] = [
        (["chevron.left", "chevron.right"], "Previous or next", " photo"),
        (["pause.fill"], "Pause or play", ". The ring fills up until the next photo."),
        (["gearshape"], "Settings", ": categories, time on each photo, Zen mode and sound, clock, weather and more"),
        (["arrow.down.to.line"], "Save", " the photo to Downloads, with a note that credits the photographer"),
        (["heart"], "Favorites", ": keep a photo you love (choose ♥ Favorites in Settings to see them)"),
        (["hand.thumbsdown"], "Not for me", ": never show this photo, or anyone's by this photographer, again"),
        (["xmark"], "Close", " Pale Blue (the same as Esc)"),
        (["questionmark"], "This guide", ""),
    ]
    /// A button's tooltip: its line in this guide, without the icon.
    static func tip(_ symbol: String) -> String {
        buttons.first { $0.0.contains(symbol) }.map { $0.1 + $0.2 } ?? ""
    }
    private static let keys: [(String, String)] = [
        ("← →", "Previous or next photo"),
        ("Space", "Pause or play"),
        ("L", "Add to Favorites (or double-click the photo)"),
        ("?", "This guide"),
        ("Esc", "Close Settings, or close Pale Blue"),
        ("Click", "Show or hide the buttons (moving the mouse shows them too)"),
    ]

    init(scale: CGFloat) {
        s = max(0.8, min(scale, 1.4))
        width = 600 * s
        super.init(frame: .zero)
        material = .hudWindow
        blendingMode = .withinWindow
        state = .active
        appearance = NSAppearance(named: .darkAqua)
        wantsLayer = true
        layer?.cornerRadius = 20
        layer?.cornerCurve = .continuous
        layer?.masksToBounds = true
        layer?.borderWidth = 1
        layer?.borderColor = NSColor.white.withAlphaComponent(0.12).cgColor
        build()
    }

    required init?(coder: NSCoder) { fatalError() }

    // Clicks inside the panel stay in the panel.
    override func mouseDown(with event: NSEvent) {}
    override func cancelOperation(_ sender: Any?) { onClose?() }

    private func text(_ string: String, size: CGFloat, weight: NSFont.Weight = .regular, alpha: CGFloat = 0.9) -> NSAttributedString {
        NSAttributedString(string: string, attributes: [
            .font: NSFont.systemFont(ofSize: size * s, weight: weight),
            .foregroundColor: NSColor.white.withAlphaComponent(alpha),
        ])
    }

    private func wrapping(_ string: NSAttributedString, width: CGFloat) -> NSTextField {
        let l = NSTextField(wrappingLabelWithString: "")
        l.attributedStringValue = string
        l.preferredMaxLayoutWidth = width
        l.widthAnchor.constraint(equalToConstant: width).isActive = true
        return l
    }

    private func build() {
        let pad = 32 * s
        let inner = width - 2 * pad
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 12 * s
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        let title = NSTextField(labelWithString: "How to use Pale Blue")
        title.font = Style.serif(26 * s, .regular)
        title.textColor = .white
        stack.addArrangedSubview(title)
        stack.addArrangedSubview(wrapping(text(
            "Photos change on their own. The buttons stay hidden so the photo fills the screen: move the mouse to show them.",
            size: 14), width: inner))

        // The buttons, each with its own icon in a small round chip.
        let chipColumn = 70 * s
        let rows = NSStackView()
        rows.orientation = .vertical
        rows.alignment = .leading
        rows.spacing = 8 * s
        for (symbols, name, rest) in Self.buttons {
            // Center gravity, so a narrow icon such as ? sits in the middle
            // of its chip instead of at the left.
            let chip = NSStackView()
            chip.setViews(symbols.map { symbol in
                let iv = NSImageView()
                iv.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?
                    .withSymbolConfiguration(.init(pointSize: 14 * s, weight: .medium))
                iv.contentTintColor = .white
                return iv
            }, in: .center)
            chip.spacing = 8 * s
            chip.edgeInsets = NSEdgeInsets(top: 0, left: 10 * s, bottom: 0, right: 10 * s)
            chip.wantsLayer = true
            chip.layer?.backgroundColor = NSColor.white.withAlphaComponent(0.1).cgColor
            chip.layer?.borderColor = NSColor.white.withAlphaComponent(0.2).cgColor
            chip.layer?.borderWidth = 1
            chip.layer?.cornerRadius = 17 * s
            chip.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                chip.heightAnchor.constraint(equalToConstant: 34 * s),
                chip.widthAnchor.constraint(greaterThanOrEqualToConstant: 34 * s),
            ])
            let cell = NSView()
            cell.addSubview(chip)
            cell.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                cell.widthAnchor.constraint(equalToConstant: chipColumn),
                chip.centerXAnchor.constraint(equalTo: cell.centerXAnchor),
                chip.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
                cell.heightAnchor.constraint(greaterThanOrEqualTo: chip.heightAnchor),
            ])
            let words = NSMutableAttributedString(attributedString: text(name, size: 13.5, weight: .semibold, alpha: 1))
            words.append(text(rest, size: 13.5))
            let row = NSStackView(views: [cell, wrapping(words, width: inner - chipColumn - 12 * s)])
            row.spacing = 12 * s
            row.alignment = .centerY
            rows.addArrangedSubview(row)
        }
        let note = NSMutableAttributedString(attributedString: text("The ", size: 13.5))
        note.append(text("credit", size: 13.5, weight: .semibold, alpha: 1))
        note.append(text(" at the bottom names the photographer and the place, and links to them on Unsplash and the map.", size: 13.5))
        rows.addArrangedSubview(wrapping(note, width: inner))
        rows.setCustomSpacing(14 * s, after: rows.arrangedSubviews[rows.arrangedSubviews.count - 2])
        fold("The buttons", note: "what each one does", body: rows, in: stack, width: inner)

        // The keys and the mouse.
        let grid = NSGridView(views: Self.keys.map { pair -> [NSView] in
            [NSTextField(labelWithAttributedString: text(pair.0, size: 13.5, weight: .semibold, alpha: 1)),
             NSTextField(labelWithAttributedString: text(pair.1, size: 13.5))]
        })
        grid.rowSpacing = 6 * s
        grid.columnSpacing = 14 * s
        fold("Keyboard and mouse", note: nil, body: grid, in: stack, width: inner)

        let ok = NSButton(title: "Got it", target: self, action: #selector(close))
        ok.keyEquivalent = "\r"
        ok.bezelStyle = .rounded
        ok.controlSize = .large
        let buttons = NSStackView(views: [NSView(), ok])
        buttons.translatesAutoresizingMaskIntoConstraints = false
        buttons.widthAnchor.constraint(equalToConstant: inner).isActive = true
        stack.setCustomSpacing(18 * s, after: stack.arrangedSubviews.last!)
        stack.addArrangedSubview(buttons)

        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: width),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: pad),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -pad),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 28 * s),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -24 * s),
        ])
    }

    /// A heading with a chevron that opens and closes `body` below it
    /// (closed at first), with a thin line above, as on the website.
    private func fold(_ title: String, note: String?, body: NSView, in stack: NSStackView, width: CGFloat) {
        let line = NSBox()
        line.boxType = .separator
        line.translatesAutoresizingMaskIntoConstraints = false
        line.widthAnchor.constraint(equalToConstant: width).isActive = true
        stack.addArrangedSubview(line)

        let words = NSMutableAttributedString(attributedString: text(title, size: 15, weight: .semibold, alpha: 1))
        if let note { words.append(text("   " + note, size: 12.5, alpha: 0.6)) }
        let head = FoldHeader(title: words, scale: s)
        body.isHidden = true
        head.onToggle = { open in body.isHidden = !open }
        stack.addArrangedSubview(head)
        stack.addArrangedSubview(body)
    }

    @objc private func close() { onClose?() }
}

/// A clickable heading with a chevron that turns down when open.
private final class FoldHeader: NSView {
    var onToggle: ((Bool) -> Void)?
    private let chevron = NSImageView()
    private var open = false
    private let config: NSImage.SymbolConfiguration

    init(title: NSAttributedString, scale s: CGFloat) {
        config = .init(pointSize: 12 * s, weight: .bold)
        super.init(frame: .zero)
        chevron.image = NSImage(systemSymbolName: "chevron.right", accessibilityDescription: nil)?
            .withSymbolConfiguration(config)
        chevron.contentTintColor = .white
        let label = NSTextField(labelWithAttributedString: title)
        let row = NSStackView(views: [chevron, label])
        row.spacing = 8 * s
        row.alignment = .centerY
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: leadingAnchor),
            row.trailingAnchor.constraint(equalTo: trailingAnchor),
            row.topAnchor.constraint(equalTo: topAnchor, constant: 2 * s),
            row.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -2 * s),
        ])
        setAccessibilityElement(true)
        setAccessibilityRole(.disclosureTriangle)
        setAccessibilityLabel(title.string)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) {
        open.toggle()
        chevron.image = NSImage(systemSymbolName: open ? "chevron.down" : "chevron.right", accessibilityDescription: nil)?
            .withSymbolConfiguration(config)
        onToggle?(open)
    }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }
}
