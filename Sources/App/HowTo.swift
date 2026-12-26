import AppKit
import WebKit

/// The Guide, About and Credits shown on first launch and from the ? button or key.
final class HowToPanel: NSVisualEffectView {
    /// Set once the guide has been seen (closed), so it opens on its own only once.
    static let shownKey = "HowToShown"

    var onClose: (() -> Void)?
    private let s: CGFloat
    var onOpen: ((URL) -> Void)?
    private let tabs = NSSegmentedControl(labels: ["Guide", "About", "Credits"],
                                          trackingMode: .selectOne, target: nil, action: nil)
    private let pages = (0..<3).map { _ in NSScrollView() }
    /// Carl Sagan's Pale Blue Dot video: the poster, then YouTube's player in its place.
    private let videoBox = NSView()
    private let videoPoster = VideoPoster()
    private var videoView: WKWebView?
    private var videoOverlay: VideoOverlay?

    /// Each button: its symbols (as on screen), its name in bold, then the rest.
    private static let buttons: [([String], String, String)] = [
        (["chevron.left", "chevron.right"], "Previous or next", " photo"),
        (["pause.fill"], "Pause or play", ". The ring fills up until the next photo."),
        (["gearshape"], "Settings", ": categories, time on each photo, Zen mode and sound, clock, weather and more"),
        (["speaker.wave.2"], "Mute or unmute", " sound, including Spotify music started by Pale Blue. Your chosen sound and volume stay the same."),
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
        ("Esc", "Close a panel, or close Pale Blue"),
        ("Click", "Show or hide the buttons (moving the mouse shows them too)"),
    ]

    init(scale: CGFloat, availableSize: NSSize) {
        s = min(max(0.8, min(scale, 1.4)), (availableSize.width - 24) / 660)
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
        build(availableHeight: availableSize.height)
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

    private func build(availableHeight: CGFloat) {
        let pad = 30 * s
        let inner = 600 * s
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 12 * s
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        let title = NSTextField(labelWithString: "How to use Pale Blue")
        title.font = Style.serif(26 * s, .regular)
        title.textColor = .white
        let done = NSButton(title: "Done", target: self, action: #selector(close))
        done.bezelStyle = .rounded
        done.controlSize = .large
        let heading = NSStackView(views: [title, NSView(), done])
        heading.alignment = .centerY
        heading.widthAnchor.constraint(equalToConstant: inner).isActive = true
        stack.addArrangedSubview(heading)

        tabs.target = self
        tabs.action = #selector(tabChanged)
        tabs.segmentDistribution = .fillEqually
        tabs.setAccessibilityLabel("How to use Pale Blue")
        tabs.widthAnchor.constraint(equalToConstant: inner).isActive = true
        stack.addArrangedSubview(tabs)

        let pageBox = NSStackView()
        pageBox.orientation = .vertical
        pageBox.alignment = .leading
        let builders: [(NSStackView) -> Void] = [buildGuide, buildAbout, buildCredits]
        for (page, builder) in zip(pages, builders) {
            pageBox.addArrangedSubview(readingPage(page, build: builder))
        }
        stack.addArrangedSubview(pageBox)
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: inner + 2 * pad),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: pad),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -pad),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 24 * s),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -24 * s),
            pageBox.heightAnchor.constraint(equalToConstant: max(90, min(405 * s, availableHeight - 148 * s))),
        ])
        tabs.selectedSegment = 0
        tabChanged()
    }

    func focusTabs() { window?.makeFirstResponder(tabs) }

    @objc private func tabChanged() {
        if tabs.selectedSegment != 1 { stopVideo() }
        for (index, page) in pages.enumerated() { page.isHidden = index != tabs.selectedSegment }
    }

    private func buildGuide(_ stack: NSStackView) {
        let inner = 600 * s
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
        fold("The buttons", note: "what each one does", body: rows, in: stack, width: inner, expanded: true)

        // The keys and the mouse.
        let grid = NSGridView(views: Self.keys.map { pair -> [NSView] in
            [NSTextField(labelWithAttributedString: text(pair.0, size: 13.5, weight: .semibold, alpha: 1)),
             NSTextField(labelWithAttributedString: text(pair.1, size: 13.5))]
        })
        grid.rowSpacing = 6 * s
        grid.columnSpacing = 14 * s
        fold("Keyboard and mouse", note: nil, body: grid, in: stack, width: inner)
    }

    /// A heading with a chevron that opens and closes `body` below it
    /// with a thin line above, as on the website.
    private func fold(_ title: String, note: String?, body: NSView, in stack: NSStackView, width: CGFloat, expanded: Bool = false) {
        let line = NSBox()
        line.boxType = .separator
        line.translatesAutoresizingMaskIntoConstraints = false
        line.widthAnchor.constraint(equalToConstant: width).isActive = true
        stack.addArrangedSubview(line)

        let words = NSMutableAttributedString(attributedString: text(title, size: 15, weight: .semibold, alpha: 1))
        if let note { words.append(text("   " + note, size: 12.5, alpha: 0.6)) }
        let head = FoldHeader(title: words, scale: s, expanded: expanded)
        body.isHidden = !expanded
        head.onToggle = { open in body.isHidden = !open }
        stack.addArrangedSubview(head)
        stack.addArrangedSubview(body)
    }

    @objc private func close() { onClose?() }

    /// A page of reading (About, Credits): its content in a scroll view that
    /// starts at the top, 600 points wide.
    private func readingPage(_ scroll: NSScrollView, build: (NSStackView) -> Void) -> NSScrollView {
        let content = NSStackView()
        content.orientation = .vertical
        content.alignment = .leading
        content.spacing = 10 * s
        content.edgeInsets = NSEdgeInsets(top: 0, left: 0, bottom: 8 * s, right: 0)
        build(content)
        let doc = FlippedView()
        doc.translatesAutoresizingMaskIntoConstraints = false
        content.translatesAutoresizingMaskIntoConstraints = false
        doc.addSubview(content)
        scroll.contentView = FlippedClipView()   // starts at the top, scrolls down
        scroll.drawsBackground = false
        scroll.borderType = .noBorder
        scroll.hasVerticalScroller = true
        scroll.scrollerStyle = .overlay
        scroll.autohidesScrollers = true
        scroll.documentView = doc
        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: doc.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: doc.trailingAnchor),
            content.topAnchor.constraint(equalTo: doc.topAnchor),
            content.bottomAnchor.constraint(equalTo: doc.bottomAnchor),
            doc.leadingAnchor.constraint(equalTo: scroll.contentView.leadingAnchor),
            doc.topAnchor.constraint(equalTo: scroll.contentView.topAnchor),
            doc.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor),
            scroll.widthAnchor.constraint(equalToConstant: 600 * s),
        ])
        return scroll
    }

    private func italicSerif(_ size: CGFloat) -> NSFont {
        NSFontManager.shared.convert(Style.serif(size * s, .regular), toHaveTrait: .italicFontMask)
    }

    // MARK: Carl Sagan's Pale Blue Dot video

    static let videoPage = "https://www.youtube.com/watch?v=GO5FwsblpT8"

    /// The official video (the Carl Sagan estate's YouTube channel), played in
    /// place by YouTube's own player in a web view. Nothing loads from YouTube
    /// until the poster is clicked. Zen sound and Spotify rest while it plays.
    /// The video and, under it, Full screen and Watch on YouTube: a column
    /// that sits beside the story of the name, so all of it fits the panel.
    private func buildVideo() -> NSView {
        let w = 288 * s, h = (288 * s * 9 / 16).rounded()
        videoBox.wantsLayer = true
        videoBox.layer?.cornerRadius = 12
        videoBox.layer?.cornerCurve = .continuous
        videoBox.layer?.masksToBounds = true
        videoBox.layer?.borderWidth = 1
        videoBox.layer?.borderColor = NSColor.white.withAlphaComponent(0.18).cgColor
        videoBox.translatesAutoresizingMaskIntoConstraints = false
        videoBox.widthAnchor.constraint(equalToConstant: w).isActive = true
        videoBox.heightAnchor.constraint(equalToConstant: h).isActive = true

        // Pinned to the box with constraints: an autoresizing frame grew with
        // the box from zero and put the ▶ in the poster's corner.
        videoPoster.translatesAutoresizingMaskIntoConstraints = false
        videoPoster.isBordered = false
        videoPoster.target = self
        videoPoster.action = #selector(playVideo)
        videoPoster.setAccessibilityElement(true)
        videoPoster.setAccessibilityRole(.button)
        videoPoster.setAccessibilityLabel("Play Carl Sagan reading Pale Blue Dot, the official video, from YouTube")
        videoBox.addSubview(videoPoster)
        NSLayoutConstraint.activate([
            videoPoster.leadingAnchor.constraint(equalTo: videoBox.leadingAnchor),
            videoPoster.trailingAnchor.constraint(equalTo: videoBox.trailingAnchor),
            videoPoster.topAnchor.constraint(equalTo: videoBox.topAnchor),
            videoPoster.bottomAnchor.constraint(equalTo: videoBox.bottomAnchor),
        ])

        let play = PillButton(symbol: "play.fill", size: 15 * s, accessibility: "Play")
        play.action = { [weak self] in self?.playVideo() }
        play.translatesAutoresizingMaskIntoConstraints = false
        videoPoster.addSubview(play)
        let title = NSTextField(labelWithString: "Hear Carl Sagan read it")
        title.font = italicSerif(14)
        title.textColor = NSColor(srgbRed: 0xEA / 255, green: 0xF3 / 255, blue: 0xFB / 255, alpha: 1)
        let sub = NSTextField(labelWithString: "The official video \u{00B7} from YouTube")
        sub.font = .systemFont(ofSize: 10.5 * s)
        sub.textColor = NSColor.white.withAlphaComponent(0.7)
        let caption = NSStackView(views: [title, sub])
        caption.orientation = .vertical
        caption.alignment = .leading
        caption.spacing = 2 * s
        caption.translatesAutoresizingMaskIntoConstraints = false
        videoPoster.addSubview(caption)
        NSLayoutConstraint.activate([
            play.centerXAnchor.constraint(equalTo: videoPoster.centerXAnchor),
            play.centerYAnchor.constraint(equalTo: videoPoster.centerYAnchor),
            caption.leadingAnchor.constraint(equalTo: videoPoster.leadingAnchor, constant: 12 * s),
            caption.bottomAnchor.constraint(equalTo: videoPoster.bottomAnchor, constant: -9 * s),
        ])

        // Full screen: the player fills the slideshow's screen (Esc or the
        // button in its corner brings it back). In case the player ever fails,
        // Watch on YouTube opens it in the browser.
        func textButton(_ title: String, _ action: Selector, tip: String) -> NSButton {
            let b = NSButton(title: title, target: self, action: action)
            b.isBordered = false
            b.font = .systemFont(ofSize: 11.5 * s)
            b.contentTintColor = NSColor(srgbRed: 0xA9 / 255, green: 0xD4 / 255, blue: 0xF5 / 255, alpha: 1)
            b.toolTip = tip
            return b
        }
        let big = textButton("\u{2922} Full screen", #selector(videoFullScreen), tip: "Watch it filling the screen; Esc comes back")
        let youtube = textButton("Watch on YouTube \u{2197}", #selector(openVideoPage), tip: Self.videoPage)
        let buttons = NSStackView(views: [big, youtube])
        buttons.spacing = 14 * s
        let column = NSStackView(views: [videoBox, buttons])
        column.orientation = .vertical
        column.alignment = .leading
        column.spacing = 5 * s
        return column
    }

    /// The player fills the window, over the slideshow and Settings.
    @objc private func videoFullScreen() {
        if videoView == nil { playVideo() }
        guard let web = videoView, videoOverlay == nil, let content = window?.contentView else { return }
        let overlay = VideoOverlay(frame: content.bounds, scale: s)
        overlay.autoresizingMask = [.width, .height]
        overlay.onClose = { [weak self] in self?.videoSmall() }
        web.removeFromSuperview()
        overlay.show(web)
        content.addSubview(overlay)
        videoOverlay = overlay
        window?.makeFirstResponder(overlay)
    }

    /// Back from full screen into its place in About, still playing.
    private func videoSmall() {
        guard let overlay = videoOverlay else { return }
        videoOverlay = nil
        if let web = videoView {
            web.removeFromSuperview()
            web.frame = videoBox.bounds
            videoBox.addSubview(web)
        }
        overlay.removeFromSuperview()
        focusTabs()
    }

    @objc private func openVideoPage() {
        guard let url = URL(string: Self.videoPage) else { return }
        stopVideo()
        onOpen?(url)
    }

    @objc private func playVideo() {
        guard videoView == nil else { return }
        let config = WKWebViewConfiguration()
        config.mediaTypesRequiringUserActionForPlayback = []   // the click on the poster starts it
        let web = WKWebView(frame: videoBox.bounds, configuration: config)
        web.autoresizingMask = [.width, .height]
        // YouTube's privacy-enhanced player. The page is given the website's
        // address, as YouTube wants to know which site the player is on.
        // No YouTube full-screen button: Pale Blue's own Full screen does it.
        // Captions start off: cc_load_policy=3 asks for that, and once the
        // player says it's playing, the script unloads its captions (once,
        // so the CC button still turns them on), as the website does.
        let html = """
            <!DOCTYPE html><html><body style="margin:0;background:#000;overflow:hidden">
            <iframe id="v" src="https://www.youtube-nocookie.com/embed/GO5FwsblpT8?autoplay=1&rel=0&playsinline=1&fs=0&cc_load_policy=3&enablejsapi=1&origin=https%3A%2F%2Fbearhenson.github.io"
              style="position:fixed;inset:0;width:100%;height:100%;border:0"
              allow="autoplay; encrypted-media; picture-in-picture"
              referrerpolicy="strict-origin-when-cross-origin" title="Carl Sagan's Pale Blue Dot"></iframe>
            <script>
            const f = document.getElementById("v"); let done = false;
            f.onload = () => f.contentWindow.postMessage(JSON.stringify({ event: "listening", id: "sagan" }), "*");
            addEventListener("message", (e) => {
              if (e.source !== f.contentWindow || typeof e.data !== "string" || done) return;
              let m; try { m = JSON.parse(e.data); } catch { return; }
              const state = m.event === "onStateChange" ? m.info : (m.info && m.info.playerState);
              if (state !== 1) return;
              done = true;
              const off = () => f.contentWindow.postMessage(JSON.stringify({ event: "command", func: "unloadModule", args: ["captions"] }), "*");
              off(); setTimeout(off, 1000);
            });
            </script>
            </body></html>
            """
        web.loadHTMLString(html, baseURL: URL(string: "https://bearhenson.github.io/pale-blue-web/"))
        videoPoster.isHidden = true
        videoBox.addSubview(web)
        videoView = web
        ZenAudio.shared.resting = true
        Spotify.shared.resting = true
    }

    /// Stops the video (guide closed, or another tab chosen) and brings the
    /// Zen sound and Spotify back.
    private func stopVideo() {
        videoSmall()
        guard let web = videoView else { return }
        web.pauseAllMediaPlayback(completionHandler: nil)
        web.removeFromSuperview()
        videoView = nil
        videoPoster.isHidden = false
        ZenAudio.shared.resting = false
        Spotify.shared.resting = false
    }

    override func viewWillMove(toSuperview newSuperview: NSView?) {
        super.viewWillMove(toSuperview: newSuperview)
        if newSuperview == nil { stopVideo() }
    }

    private func buildAbout(_ page: NSStackView) {
        let paleBlue = NSColor(srgbRed: 0xA9 / 255, green: 0xD4 / 255, blue: 0xF5 / 255, alpha: 1)

        let tagline = Style.panelParagraph(s, "The whole world, slowly.", font: italicSerif(18), color: paleBlue)
        page.addArrangedSubview(tagline)
        page.setCustomSpacing(8 * s, after: tagline)
        let purpose = Style.panelParagraph(s, "Pale Blue is here to stir wonder and awe at our planet: its oceans and mountains, "
            + "forests and deserts, wild creatures and wide skies, and the people who share it. Let it be a slow "
            + "window onto the whole world, so you fall a little more in love with it, then go out and experience it fully.")
        page.addArrangedSubview(purpose)
        page.setCustomSpacing(18 * s, after: purpose)

        // The story of the name beside the video, so the video fits in view.
        let story = Style.panelParagraph(s, "On \(Self.voyagerDay), at Carl Sagan\u{2019}s urging, Voyager 1 turned its camera back toward "
            + "home from about 6 billion kilometres (nearly 4 billion miles) away. Earth showed up as a speck less than "
            + "a pixel across, caught in a band of sunlight. Sagan called it the pale blue dot.", size: 12, width: 296)

        // Sagan's words, set off by a thin pale blue line, as on the website.
        let quote = Style.panelParagraph(s, "\u{201C}Look again at that dot. That\u{2019}s here. That\u{2019}s home. That\u{2019}s us.\u{201D}",
                              font: italicSerif(14.5), width: 282)
        let cite = Style.panelParagraph(s, "Carl Sagan, Pale Blue Dot (1994)", size: 11, color: .secondaryLabelColor, width: 282)
        let words = NSStackView(views: [quote, cite])
        words.orientation = .vertical
        words.alignment = .leading
        words.spacing = 3 * s
        let bar = NSView()
        bar.wantsLayer = true
        bar.layer?.backgroundColor = paleBlue.cgColor
        bar.widthAnchor.constraint(equalToConstant: 2).isActive = true
        let quoteRow = NSStackView(views: [bar, words])
        quoteRow.spacing = 12 * s
        quoteRow.alignment = .top
        bar.heightAnchor.constraint(equalTo: words.heightAnchor).isActive = true
        let name = NSStackView(views: [NSTextField(labelWithAttributedString: text("Why \u{201C}Pale Blue\u{201D}", size: 13, weight: .semibold)), story, quoteRow])
        name.orientation = .vertical
        name.alignment = .leading
        name.spacing = 8 * s
        let video = buildVideo()
        let row = NSStackView(views: [video, name])
        row.alignment = .top
        row.spacing = 16 * s
        page.addArrangedSubview(row)
        page.setCustomSpacing(14 * s, after: row)

        let logo = Style.panelParagraph(s, "Our logo is that photograph: one pale blue dot in a sunbeam. "
            + "Every photo here is a closer look at that dot.")
        page.addArrangedSubview(logo)

        let linkRow = Style.panelLinkPills(s, [
            ("Read Carl Sagan\u{2019}s Pale Blue Dot", "https://www.planetary.org/worlds/pale-blue-dot"),
            ("See Voyager\u{2019}s photo at NASA", "https://science.nasa.gov/mission/voyager/voyager-1s-pale-blue-dot/"),
        ]) { [weak self] url in self?.onOpen?(url) }
        page.addArrangedSubview(linkRow)
    }

    // MARK: Credits

    /// The Credits tab: who made Pale Blue, and where its photos, words, video,
    /// weather and maps come from. The same words as the website's Credits tab.
    private func buildCredits(_ page: NSStackView) {
        let paleBlue = NSColor(srgbRed: 0xA9 / 255, green: 0xD4 / 255, blue: 0xF5 / 255, alpha: 1)
        let tagline = Style.panelParagraph(s, "Made with care, free for everyone.", font: italicSerif(18), color: paleBlue)
        page.addArrangedSubview(tagline)
        page.setCustomSpacing(8 * s, after: tagline)
        // Each credited name links to it, in the text (as on the website).
        // A part is plain text, or (text, address) for a link.
        page.addArrangedSubview(linked([
            "Pale Blue was created by Scott Henson with ", ("Claude Code", "https://claude.com/product/claude-code"),
            " from ", ("Anthropic", "https://www.anthropic.com/"),
            " and ", ("CODEX", "https://openai.com/codex/"), " from ", ("OpenAI", "https://openai.com/"),
            ". It\u{2019}s made freely available, for anyone to enjoy.",
        ], size: 12.5))

        section(page, "Photos", [
            ["From ", ("Unsplash", "https://unsplash.com/?utm_source=nature_frames&utm_medium=referral"),
             " and its photographers. Each photo names who took it and links to them."],
            ["The NASA pictures are NASA\u{2019}s own: the ", ("Astronomy Picture of the Day", "https://apod.nasa.gov/"),
             ", the ", ("NASA Image and Video Library", "https://images.nasa.gov/"),
             ", and the whole Earth from the NASA EPIC Team\u{2019}s camera on NOAA\u{2019}s DSCOVR satellite (",
             ("EPIC", "https://epic.gsfc.nasa.gov/"), "). Each is credited on screen as ",
             ("NASA asks", "https://www.nasa.gov/nasa-brand-center/images-and-media/"),
             ", and APOD pictures owned by others name their owner. NASA doesn\u{2019}t endorse Pale Blue."],
        ])

        section(page, "Carl Sagan", [
            ["His words are from ",
             ("\u{201C}Pale Blue Dot: A Vision of the Human Future in Space\u{201D}",
              "https://www.penguinrandomhouse.com/books/159735/pale-blue-dot-by-carl-sagan/9780345376596/"),
             " (Random House, 1994), copyright \u{00A9} 1994 by Carl Sagan, \u{00A9} 2006 by Democritus Properties, LLC. The video, ", ("\u{201C}Carl Sagan\u{2019}s Pale Blue Dot,\u{201D}", Self.videoPage),
             " is the official one from the Carl Sagan estate\u{2019}s ",
             ("YouTube channel", "https://www.youtube.com/@carlsagandotcom"), ", played by YouTube. The ",
             ("Pale Blue Dot photo", "https://science.nasa.gov/mission/voyager/voyager-1s-pale-blue-dot/"),
             ", taken by Voyager 1 on \(Self.voyagerDay): NASA/JPL."],
        ])

        section(page, "Also", [
            ["Weather by ", ("Open-Meteo.com", "https://open-meteo.com/"),
             ". Maps by Apple. Best-guess locations by Claude, only when you ask. Zen mode\u{2019}s sounds are made on your Mac, with no recordings by anyone else (",
             ("how", "https://github.com/bearhenson/pale-blue/blob/main/docs/zen-mode-research.md"),
             "). Spotify plays in your own Spotify app, from your own account."],
        ])
    }

    /// A part of a linked paragraph: plain text, or (text, address) for a link.
    private typealias Part = Any

    /// One part of Credits: a heading, then its paragraphs.
    private func section(_ page: NSStackView, _ title: String, _ paragraphs: [[Part]]) {
        if let last = page.arrangedSubviews.last { page.setCustomSpacing(18 * s, after: last) }
        page.addArrangedSubview(NSTextField(labelWithAttributedString: text(title, size: 13, weight: .semibold)))
        for p in paragraphs { page.addArrangedSubview(linked(p)) }
    }

    /// A paragraph with links in the text, 600 points wide. A click on a link
    /// goes through `onOpen`, like About's links (the browser opens and the
    /// slideshow ends); see `textView(_:clickedOnLink:at:)`.
    private func linked(_ parts: [Part], size: CGFloat = 12) -> NSView {
        let font = NSFont.systemFont(ofSize: size * s)
        let text = NSMutableAttributedString()
        for part in parts {
            if let pair = part as? (String, String) {
                let (t, address) = pair
                var a: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor.white]
                if let url = URL(string: address) { a[.link] = url; a[.toolTip] = address }
                text.append(NSAttributedString(string: t, attributes: a))
            } else if let t = part as? String {
                text.append(NSAttributedString(string: t, attributes: [.font: font, .foregroundColor: NSColor.white]))
            }
        }
        let width = 600 * s
        let tv = NSTextView(frame: NSRect(x: 0, y: 0, width: width, height: 20))
        tv.isEditable = false
        tv.isSelectable = true
        tv.drawsBackground = false
        tv.textContainerInset = .zero
        tv.textContainer?.lineFragmentPadding = 0
        tv.textContainer?.containerSize = NSSize(width: width, height: .greatestFiniteMagnitude)
        tv.linkTextAttributes = [
            .foregroundColor: NSColor(srgbRed: 0xA9 / 255, green: 0xD4 / 255, blue: 0xF5 / 255, alpha: 1),
            .underlineStyle: NSUnderlineStyle.single.rawValue,
            .cursor: NSCursor.pointingHand,
        ]
        tv.textStorage?.setAttributedString(text)
        tv.delegate = self
        var height: CGFloat = 20
        if let lm = tv.layoutManager, let tc = tv.textContainer {
            lm.ensureLayout(for: tc)
            height = ceil(lm.usedRect(for: tc).height)
        }
        tv.translatesAutoresizingMaskIntoConstraints = false
        tv.widthAnchor.constraint(equalToConstant: width).isActive = true
        tv.heightAnchor.constraint(equalToConstant: height).isActive = true
        return tv
    }

    /// 14 February 1990, when Voyager 1 took the Pale Blue Dot photo, written
    /// the way this Mac's language and region settings ask for.
    static var voyagerDay: String {
        let day = DateComponents(calendar: Calendar(identifier: .gregorian), timeZone: TimeZone(identifier: "UTC"),
                                 year: 1990, month: 2, day: 14, hour: 12).date ?? Date()
        let f = DateFormatter()
        f.dateStyle = .long
        f.timeStyle = .none
        f.timeZone = TimeZone(identifier: "UTC")
        return f.string(from: day)
    }
}

/// A clickable heading with a chevron that turns down when open.
private final class FoldHeader: NSButton {
    var onToggle: ((Bool) -> Void)?
    private let config: NSImage.SymbolConfiguration

    init(title: NSAttributedString, scale s: CGFloat, expanded: Bool) {
        config = .init(pointSize: 12 * s, weight: .bold)
        super.init(frame: .zero)
        isBordered = false
        setButtonType(.pushOnPushOff)
        state = expanded ? .on : .off
        imagePosition = .imageLeading
        contentTintColor = .white
        attributedTitle = title
        target = self
        action = #selector(toggle)
        setAccessibilityRole(.disclosureTriangle)
        setAccessibilityLabel(title.string)
        updateChevron()
    }

    required init?(coder: NSCoder) { fatalError() }

    override func accessibilityValue() -> Any? { state == .on }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }

    @objc private func toggle() {
        updateChevron()
        onToggle?(state == .on)
        NSAccessibility.post(element: self, notification: .valueChanged)
    }

    private func updateChevron() {
        image = NSImage(systemSymbolName: state == .on ? "chevron.down" : "chevron.right",
                        accessibilityDescription: nil)?.withSymbolConfiguration(config)
    }
}

/// The guide’s scrolling content starts at the top.
private final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

private final class FlippedClipView: NSClipView {
    override var isFlipped: Bool { true }
}

/// The video's poster, drawn like the logo: a pale blue dot in a sunbeam on
/// deep space. A click plays the video.
private final class VideoPoster: NSButton {
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }
    override func drawFocusRingMask() { bounds.fill() }
    override var focusRingMaskBounds: NSRect { bounds }

    override func draw(_ dirtyRect: NSRect) {
        NSColor(srgbRed: 0x0E / 255, green: 0x1A / 255, blue: 0x2B / 255, alpha: 1).setFill()
        bounds.fill()
        let sun = NSColor(srgbRed: 0xE8 / 255, green: 0xC9 / 255, blue: 0xA0 / 255, alpha: 1)
        NSGradient(colorsAndLocations: (sun.withAlphaComponent(0), 0.38), (sun.withAlphaComponent(0.05), 0.44),
                   (sun.withAlphaComponent(0.28), 0.5), (sun.withAlphaComponent(0.05), 0.56),
                   (sun.withAlphaComponent(0), 0.62))?.draw(in: bounds, angle: -14)
        let dot = NSRect(x: bounds.width * 0.61, y: bounds.height * 0.5, width: 5, height: 5)
        NSColor(srgbRed: 0xA9 / 255, green: 0xD4 / 255, blue: 0xF5 / 255, alpha: 1).setFill()
        NSBezierPath(ovalIn: dot).fill()
    }
}

/// Carl Sagan's video filling the window: Esc or the button in the corner
/// brings it back to its place in About (Esc here never ends the slideshow).
private final class VideoOverlay: NSView {
    var onClose: (() -> Void)?
    private let close: PillButton

    init(frame: NSRect, scale s: CGFloat) {
        close = PillButton(symbol: "arrow.down.right.and.arrow.up.left", size: 15 * s, accessibility: "Exit full screen")
        super.init(frame: frame)
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.cgColor
        close.toolTip = "Exit full screen (Esc)"
        close.action = { [weak self] in self?.onClose?() }
        close.translatesAutoresizingMaskIntoConstraints = false
        addSubview(close)
        NSLayoutConstraint.activate([
            close.topAnchor.constraint(equalTo: topAnchor, constant: 24 * s),
            close.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -24 * s),
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    /// Puts the player under the close button, filling the view.
    func show(_ web: NSView) {
        web.frame = bounds
        web.autoresizingMask = [.width, .height]
        addSubview(web, positioned: .below, relativeTo: close)
    }

    override var acceptsFirstResponder: Bool { true }
    override func mouseDown(with event: NSEvent) {}
    override func cancelOperation(_ sender: Any?) { onClose?() }
    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { onClose?() }   // Esc, also when the player has the keys
    }
}

/// Credits' links open through `onOpen`, like the other links in About.
extension HowToPanel: NSTextViewDelegate {
    func textView(_ textView: NSTextView, clickedOnLink link: Any, at charIndex: Int) -> Bool {
        guard let url = (link as? URL) ?? (link as? String).flatMap({ URL(string: $0) }) else { return false }
        onOpen?(url)
        return true
    }
}
