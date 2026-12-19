// The Settings panel, shown over the slideshow from the gear button:
// photo duration, idle start time, play time, Unsplash categories (topics), transition
// and photo filter, plus Zen mode and a Spotify playlist to play.
// The access key field is hidden for now (see `showKeyField`); the key comes
// from the project's .env file.

import AppKit
import WebKit

final class SettingsPanel: NSVisualEffectView {
    /// Set to true to show the Unsplash access key field again.
    static let showKeyField = false

    var onClose: (() -> Void)?
    /// Opens a link from the About tab (the slideshow closes, as for its own links).
    var onOpen: ((URL) -> Void)?

    private let feed: Feed
    private let s: CGFloat
    private let durationSlider = NSSlider()
    private let durationValue = NSTextField(labelWithString: "")
    private let idlePopup = NSPopUpButton()
    private var idleValues: [Double] = []
    private let playPopup = NSPopUpButton()
    private var playValues: [Double] = []
    private let topicsBox = NSStackView()
    private var topicChecks: [(slug: String, button: NSButton)] = []
    private let searchField = NSTextField()
    private let favoritesNote = NSTextField(labelWithString: "")
    private let hiddenNote = NSTextField(labelWithString: "")
    private let unhideButton = NSButton(title: "Show them again", target: nil, action: nil)
    private let filterControl: NSSegmentedControl
    private let transitionControl: NSSegmentedControl
    private let clockControl: NSSegmentedControl
    private let weatherField = NSTextField()
    private let weatherNote = NSTextField(labelWithString: "")
    private let weatherControl = NSSegmentedControl(labels: WeatherStyle.allCases.map(\.title),
                                                   trackingMode: .selectOne, target: nil, action: nil)
    private var weatherPlaceRow = NSStackView()
    private let unitControl = NSSegmentedControl(labels: ["°F", "°C"], trackingMode: .selectOne, target: nil, action: nil)
    private let cornerFadeCheck = NSButton(checkboxWithTitle: "Fade away after", target: nil, action: nil)
    private let cornerSecondsField = NSTextField()
    private let sleepCheck = NSButton(checkboxWithTitle: "Black screen from", target: nil, action: nil)
    private let sleepFromPicker = NSDatePicker()
    private let sleepUntilPicker = NSDatePicker()
    private let zenCheck = NSButton(checkboxWithTitle: "Zen mode", target: nil, action: nil)
    private let zenSoundPopup = NSPopUpButton()
    private let zenVolume = NSSlider()
    private var zenSoundRow = NSStackView()
    private let spotifyField = NSTextField()
    private let spotifyZenField = NSTextField()
    private let spotifyShuffle = NSButton(checkboxWithTitle: "Shuffle", target: nil, action: nil)
    private let spotifyNote = NSTextField(labelWithString: "")
    private let spotifyCheck = NSButton(checkboxWithTitle: "Play music from Spotify", target: nil, action: nil)
    private var spotifyRow = NSStackView()
    private let keyField = NSSecureTextField()
    private let keyStatus = NSTextField(labelWithString: "")
    private var applyTopicsWork: DispatchWorkItem?
    /// Edit list: each category shows a remove button instead of a checkbox.
    private var editingTopics = false
    private let editTopicsButton = NSButton(title: "Edit list", target: nil, action: nil)
    private let soundOutsideZenCheck = NSButton(checkboxWithTitle: "Play it outside Zen mode too", target: nil, action: nil)
    /// The six tabs and their pages: Photos, Zen & Sound, Screen, Favorites, About, Credits.
    private let tabControl = NSSegmentedControl(labels: ["Photos", "Zen & Sound", "Screen", "Favorites", "About", "Credits"],
                                                trackingMode: .selectOne, target: nil, action: nil)
    private let pages = (0..<6).map { _ in NSStackView() }
    private static let aboutTab = 4
    private let pagesBox = NSStackView()
    /// Categories fold to one line that says what's chosen.
    private let foldButton = NSButton()
    private let topicsSummary = NSTextField(labelWithString: "")
    private let topicsFold = NSStackView()
    private let hiddenNone = NSTextField(labelWithString: "Nothing hidden. Use 👎 on a photo you'd rather not see.")
    /// About and Credits scroll (they're reading), within the height of the other tabs.
    private let aboutScroll = NSScrollView()
    private let creditsScroll = NSScrollView()
    /// Carl Sagan's Pale Blue Dot video: the poster, then YouTube's player in its place.
    private let videoBox = NSView()
    private let videoPoster = VideoPoster()
    private var videoView: WKWebView?
    private var videoOverlay: VideoOverlay?

    init(scale: CGFloat, feed: Feed) {
        self.feed = feed
        s = max(0.8, min(scale, 1.4))
        filterControl = NSSegmentedControl(labels: PhotoFilter.allCases.map(\.title),
                                           trackingMode: .selectOne, target: nil, action: nil)
        transitionControl = NSSegmentedControl(labels: PhotoTransition.allCases.map(\.title),
                                               trackingMode: .selectOne, target: nil, action: nil)
        clockControl = NSSegmentedControl(labels: ClockStyle.allCases.map(\.title),
                                          trackingMode: .selectOne, target: nil, action: nil)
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

    private func header(_ text: String, _ note: String? = nil) -> NSView {
        let title = NSTextField(labelWithString: text)
        title.font = .systemFont(ofSize: 13 * s, weight: .semibold)
        title.textColor = .white
        guard let note else { return title }
        let n = NSTextField(labelWithString: note)
        n.font = .systemFont(ofSize: 11.5 * s)
        n.textColor = .secondaryLabelColor
        let row = NSStackView(views: [title, n])
        row.spacing = 8
        row.alignment = .firstBaseline
        return row
    }

    private func build() {
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 10 * s
        stack.edgeInsets = NSEdgeInsets(top: 26 * s, left: 30 * s, bottom: 24 * s, right: 30 * s)
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
            widthAnchor.constraint(equalToConstant: 660 * s),
        ])

        let title = NSTextField(labelWithString: "Settings")
        title.font = Style.serif(26 * s, .regular)
        title.textColor = .white
        stack.addArrangedSubview(title)
        stack.setCustomSpacing(14 * s, after: title)

        // Five tabs, as on the website: each part of Settings on its own page.
        tabControl.target = self
        tabControl.action = #selector(tabChanged)
        tabControl.segmentDistribution = .fillEqually
        tabControl.widthAnchor.constraint(equalToConstant: 600 * s).isActive = true
        stack.addArrangedSubview(tabControl)
        stack.setCustomSpacing(16 * s, after: tabControl)
        for page in pages {
            page.orientation = .vertical
            page.alignment = .leading
            page.spacing = 10 * s
        }
        let photosPage = pages[0], soundPage = pages[1], screenPage = pages[2], favoritesPage = pages[3], aboutPage = pages[4], creditsPage = pages[5]
        pagesBox.orientation = .vertical
        pagesBox.alignment = .leading
        pages.forEach { pagesBox.addArrangedSubview($0) }
        stack.addArrangedSubview(pagesBox)

        // Zen mode
        zenCheck.target = self
        zenCheck.action = #selector(zenChanged)
        zenCheck.state = Settings.shared.zenMode ? .on : .off
        zenCheck.font = .systemFont(ofSize: 13 * s, weight: .semibold)
        zenCheck.toolTip = "Photos of calm water, forests, meadows and wide views, chosen because research finds "
            + "them the most restful. Each stays at least 30 seconds, with a slow cross-fade. "
            + "Uses its own categories instead of the ones you chose."
        let zenNote = NSTextField(labelWithString: "calming water, greenery and wide views, slower, with soothing sound")
        zenNote.font = .systemFont(ofSize: 11.5 * s)
        zenNote.textColor = .secondaryLabelColor
        zenSoundPopup.addItems(withTitles: ZenSound.allCases.map(\.title))
        zenSoundPopup.selectItem(at: ZenSound.allCases.firstIndex(of: Settings.shared.zenSound) ?? 1)
        zenSoundPopup.font = .systemFont(ofSize: 12.5 * s)
        zenSoundPopup.controlSize = .small
        zenSoundPopup.target = self
        zenSoundPopup.action = #selector(zenSoundChanged)
        zenSoundPopup.toolTip = "Made on your Mac as it plays: no recordings or music, nothing downloaded"
        zenVolume.minValue = 0.05
        zenVolume.maxValue = 1
        zenVolume.doubleValue = Settings.shared.zenVolume
        zenVolume.controlSize = .small
        zenVolume.isContinuous = true
        zenVolume.target = self
        zenVolume.action = #selector(zenVolumeChanged)
        zenVolume.toolTip = "Volume"
        zenVolume.widthAnchor.constraint(equalToConstant: 110 * s).isActive = true
        let quiet = NSTextField(labelWithString: "🔈"), loud = NSTextField(labelWithString: "🔊")
        for l in [quiet, loud] { l.font = .systemFont(ofSize: 11 * s) }
        let soundLabel = NSTextField(labelWithString: "Sound")
        soundLabel.font = .systemFont(ofSize: 12.5 * s)
        zenSoundRow = NSStackView(views: [soundLabel, zenSoundPopup, quiet, zenVolume, loud])
        zenSoundRow.spacing = 6 * s
        zenSoundRow.alignment = .centerY
        zenSoundRow.edgeInsets = NSEdgeInsets(top: 0, left: 22 * s, bottom: 0, right: 0)
        zenCheck.setContentCompressionResistancePriority(.required, for: .horizontal)
        zenNote.lineBreakMode = .byTruncatingTail
        zenNote.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let zenRow = NSStackView(views: [zenCheck, zenNote])
        zenRow.spacing = 8 * s
        zenRow.alignment = .firstBaseline
        zenRow.widthAnchor.constraint(lessThanOrEqualToConstant: 600 * s).isActive = true
        soundOutsideZenCheck.target = self
        soundOutsideZenCheck.action = #selector(soundOutsideZenChanged)
        soundOutsideZenCheck.state = Settings.shared.soundOutsideZen ? .on : .off
        soundOutsideZenCheck.font = .systemFont(ofSize: 12.5 * s)
        soundOutsideZenCheck.toolTip = "Hear the calming sound with any categories, not only in Zen mode"
        let outsideRow = NSStackView(views: [soundOutsideZenCheck])
        outsideRow.edgeInsets = NSEdgeInsets(top: 0, left: 22 * s, bottom: 0, right: 0)
        let zenBox = NSStackView(views: [zenRow, zenSoundRow, outsideRow])
        zenBox.orientation = .vertical
        zenBox.alignment = .leading
        zenBox.spacing = 8 * s
        soundPage.addArrangedSubview(zenBox)
        soundPage.setCustomSpacing(20 * s, after: zenBox)
        updateZen()

        // Music from Spotify
        for (field, uri, hint) in [(spotifyField, Settings.shared.spotifyPlaylist, "Playlist link"),
                                   (spotifyZenField, Settings.shared.spotifyZenPlaylist, "Zen mode playlist link")] {
            field.placeholderString = hint
            field.stringValue = uri.isEmpty ? "" : SpotifyLink.web(uri)
            field.font = .systemFont(ofSize: 12 * s)
            field.lineBreakMode = .byTruncatingTail
            field.cell?.sendsActionOnEndEditing = true
            field.target = self
            field.action = #selector(spotifyChanged(_:))
            field.widthAnchor.constraint(equalToConstant: 175 * s).isActive = true
        }
        spotifyField.toolTip = "In Spotify, click ••• on a playlist › Share › Copy link to playlist, then paste it here. "
            + "Leave it empty for no music."
        spotifyZenField.toolTip = "Plays instead while Zen mode is on. Tip: set Zen mode's Sound to No sound "
            + "to hear only the playlist."
        spotifyShuffle.state = Settings.shared.spotifyShuffle ? .on : .off
        spotifyShuffle.font = .systemFont(ofSize: 12.5 * s)
        spotifyShuffle.target = self
        spotifyShuffle.action = #selector(spotifyShuffleChanged)
        spotifyShuffle.toolTip = "Play the songs in random order"
        spotifyCheck.state = Settings.shared.spotifyOn ? .on : .off
        spotifyCheck.font = .systemFont(ofSize: 13 * s, weight: .semibold)
        spotifyCheck.target = self
        spotifyCheck.action = #selector(spotifyOnChanged)
        spotifyCheck.toolTip = "Plays your playlist while the slideshow plays, in the Spotify app on this Mac. "
            + "Untick to turn the music off; your links are kept."
        let spotifyAbout = NSTextField(labelWithString: "a playlist of yours, in the Spotify app · free accounts too")
        spotifyAbout.font = .systemFont(ofSize: 11.5 * s)
        spotifyAbout.textColor = .secondaryLabelColor
        let spotifyHead = NSStackView(views: [spotifyCheck, spotifyAbout])
        spotifyHead.spacing = 8 * s
        spotifyHead.alignment = .firstBaseline
        // Labels, so the two links can be told apart once pasted.
        let usualLabel = NSTextField(labelWithString: "Playlist"), zenLabel = NSTextField(labelWithString: "Zen mode")
        for l in [usualLabel, zenLabel] { l.font = .systemFont(ofSize: 12.5 * s) }
        spotifyRow = NSStackView(views: [usualLabel, spotifyField, zenLabel, spotifyZenField, spotifyShuffle])
        spotifyRow.setCustomSpacing(14 * s, after: spotifyField)
        spotifyRow.setCustomSpacing(14 * s, after: spotifyZenField)
        spotifyRow.edgeInsets = NSEdgeInsets(top: 0, left: 22 * s, bottom: 0, right: 0)
        spotifyRow.spacing = 10 * s
        spotifyRow.alignment = .centerY
        spotifyNote.font = .systemFont(ofSize: 11.5 * s)
        spotifyNote.textColor = .secondaryLabelColor
        spotifyNote.lineBreakMode = .byTruncatingTail
        spotifyNote.widthAnchor.constraint(lessThanOrEqualToConstant: 600 * s).isActive = true
        let spotifyBox = NSStackView(views: [spotifyHead, spotifyRow, spotifyNote])
        spotifyBox.orientation = .vertical
        spotifyBox.alignment = .leading
        spotifyBox.spacing = 8 * s
        soundPage.addArrangedSubview(spotifyBox)
        soundPage.setCustomSpacing(18 * s, after: spotifyBox)
        buildZenWhy(soundPage)
        NotificationCenter.default.addObserver(forName: Spotify.status, object: nil, queue: .main) { [weak self] _ in
            self?.updateSpotifyNote()
        }
        updateSpotifyNote()

        // Idle start and play time, side by side
        var choices = Settings.idleChoices
        let current = Settings.shared.idleSeconds
        if !choices.contains(where: { $0.seconds == current }) {
            // A custom time (from ./install.sh) stays selectable.
            let title = current < 60 ? "\(Int(current)) seconds" : "\(Int(current / 60)) min \(Int(current) % 60) s"
            choices.insert((current, title), at: choices.firstIndex { $0.seconds == 0 || $0.seconds > current } ?? 0)
        }
        idleValues = choices.map(\.seconds)
        idlePopup.addItems(withTitles: choices.map(\.title))
        idlePopup.selectItem(at: idleValues.firstIndex(of: current) ?? 1)
        idlePopup.font = .systemFont(ofSize: 13 * s)
        idlePopup.target = self
        idlePopup.action = #selector(idleChanged)

        var plays = Settings.playChoices
        let playing = Settings.shared.playMinutes
        if !plays.contains(where: { $0.minutes == playing }) {
            plays.insert((playing, "\(Int(playing)) minutes"), at: plays.firstIndex { $0.minutes == 0 || $0.minutes > playing } ?? 0)
        }
        playValues = plays.map(\.minutes)
        playPopup.addItems(withTitles: plays.map(\.title))
        playPopup.selectItem(at: playValues.firstIndex(of: playing) ?? 1)
        playPopup.font = .systemFont(ofSize: 13 * s)
        playPopup.target = self
        playPopup.action = #selector(playChanged)

        func column(_ head: NSView, _ popup: NSView) -> NSStackView {
            let c = NSStackView(views: [head, popup])
            c.orientation = .vertical
            c.alignment = .leading
            c.spacing = 10 * s
            c.widthAnchor.constraint(equalToConstant: 290 * s).isActive = true
            return c
        }
        let timing = NSStackView(views: [
            column(header("Start automatically", "when idle for"), idlePopup),
            column(header("Play for", "then the Mac's screen saver or sleep"), playPopup),
        ])
        timing.alignment = .top
        timing.spacing = 20 * s
        screenPage.addArrangedSubview(timing)
        let menuBarCheck = NSButton(checkboxWithTitle: "Pale Blue button in the menu bar, to start the slideshow any time",
                                    target: self, action: #selector(menuBarChanged(_:)))
        menuBarCheck.state = Settings.shared.menuBarIcon ? .on : .off
        menuBarCheck.font = .systemFont(ofSize: 12.5 * s)
        screenPage.addArrangedSubview(menuBarCheck)
        screenPage.setCustomSpacing(20 * s, after: menuBarCheck)

        // Categories
        editTopicsButton.target = self
        editTopicsButton.action = #selector(toggleEditTopics)
        editTopicsButton.bezelStyle = .rounded
        editTopicsButton.controlSize = .small
        editTopicsButton.toolTip = "Remove categories you never use, so there are fewer to choose from"
        // Folded to one line that says what's chosen, until opened.
        foldButton.bezelStyle = .disclosure
        foldButton.setButtonType(.pushOnPushOff)
        foldButton.title = ""
        foldButton.state = Self.categoriesOpen ? .on : .off
        foldButton.target = self
        foldButton.action = #selector(foldChanged)
        foldButton.toolTip = "Show or hide the list of categories"
        // The word itself opens and closes the list too.
        let categoriesTitle = NSButton(title: "Categories", target: self, action: #selector(toggleCategories))
        categoriesTitle.isBordered = false
        categoriesTitle.font = .systemFont(ofSize: 13 * s, weight: .semibold)
        categoriesTitle.contentTintColor = .white
        topicsSummary.font = .systemFont(ofSize: 11.5 * s)
        topicsSummary.textColor = .secondaryLabelColor
        topicsSummary.lineBreakMode = .byTruncatingTail
        topicsSummary.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let categoriesHead = NSStackView(views: [foldButton, categoriesTitle, topicsSummary, NSView(), editTopicsButton])
        categoriesHead.spacing = 6 * s
        categoriesHead.alignment = .centerY
        categoriesHead.widthAnchor.constraint(equalToConstant: 600 * s).isActive = true
        photosPage.addArrangedSubview(categoriesHead)
        let topicsHelp = NSTextField(labelWithString: "Unsplash topics · ♥ Favorites: photos you loved · none checked shows any photo")
        topicsHelp.font = .systemFont(ofSize: 11.5 * s)
        topicsHelp.textColor = .secondaryLabelColor
        topicsFold.orientation = .vertical
        topicsFold.alignment = .leading
        topicsFold.spacing = 10 * s
        topicsFold.addArrangedSubview(topicsHelp)
        topicsBox.orientation = .vertical
        topicsBox.alignment = .leading
        topicsFold.addArrangedSubview(topicsBox)
        photosPage.addArrangedSubview(topicsFold)
        photosPage.setCustomSpacing(20 * s, after: topicsFold)
        let loading = NSTextField(labelWithString: "Loading categories from Unsplash…")
        loading.textColor = .secondaryLabelColor
        topicsBox.addArrangedSubview(loading)
        TopicStore.shared.refresh { [weak self] topics in self?.showTopics(topics) }

        // Favorites to and from the website (or another Mac).
        let exportButton = NSButton(title: "Export ♥ Favorites", target: self, action: #selector(exportFavorites))
        let importButton = NSButton(title: "Import ♥ Favorites…", target: self, action: #selector(importFavorites))
        for b in [exportButton, importButton] { b.bezelStyle = .rounded; b.controlSize = .small }
        exportButton.toolTip = "Saves your Favorites to Downloads › Pale Blue, to import on the website or another Mac"
        importButton.toolTip = "Adds the Favorites from a file exported by the website or another Mac"
        favoritesNote.font = .systemFont(ofSize: 11.5 * s)
        favoritesNote.textColor = .secondaryLabelColor
        favoritesNote.lineBreakMode = .byTruncatingMiddle
        favoritesNote.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        // "Not for me": what's hidden, and a way to bring it back.
        unhideButton.target = self
        unhideButton.action = #selector(unhide)
        unhideButton.bezelStyle = .rounded
        unhideButton.controlSize = .small
        unhideButton.toolTip = "Photos and photographers you hid with 👎 can show again"
        hiddenNote.font = .systemFont(ofSize: 11.5 * s)
        hiddenNote.textColor = .secondaryLabelColor
        updateHidden()
        favoritesPage.addArrangedSubview(header("♥ Favorites", "move them to the website or another Mac"))
        let favRow = NSStackView(views: [exportButton, importButton, favoritesNote])
        favRow.spacing = 8 * s
        favRow.alignment = .centerY
        favRow.widthAnchor.constraint(lessThanOrEqualToConstant: 600 * s).isActive = true
        favoritesPage.addArrangedSubview(favRow)
        favoritesPage.setCustomSpacing(20 * s, after: favRow)
        favoritesPage.addArrangedSubview(header("Hidden with 👎", "photos and photographers you chose not to see"))
        hiddenNone.font = .systemFont(ofSize: 12.5 * s)
        hiddenNone.textColor = .secondaryLabelColor
        let hiddenRow = NSStackView(views: [hiddenNone, hiddenNote, unhideButton])
        hiddenRow.spacing = 10 * s
        hiddenRow.alignment = .centerY
        favoritesPage.addArrangedSubview(hiddenRow)

        // About and Credits scroll inside the panel: their own content, in a scroll view.
        aboutPage.addArrangedSubview(readingPage(aboutScroll, build: buildAbout))
        creditsPage.addArrangedSubview(readingPage(creditsScroll, build: buildCredits))

        // Your own category: any word, searched on Unsplash like the others.
        searchField.placeholderString = "Add your own: any word, such as lighthouses or foxes"
        searchField.font = .systemFont(ofSize: 12.5 * s)
        searchField.target = self
        searchField.action = #selector(addSearch)
        searchField.widthAnchor.constraint(equalToConstant: 380 * s).isActive = true
        let addButton = NSButton(title: "Add", target: self, action: #selector(addSearch))
        addButton.bezelStyle = .rounded
        let searchRow = NSStackView(views: [searchField, addButton])
        searchRow.spacing = 8 * s
        topicsFold.addArrangedSubview(searchRow)

        // Duration
        photosPage.addArrangedSubview(header("Time on each photo"))
        // The slider moves through the steps in Settings.durationSteps (its
        // value is the step's position), so it snaps to each time.
        let steps = Settings.durationSteps
        durationSlider.minValue = 0
        durationSlider.maxValue = Double(steps.count - 1)
        durationSlider.numberOfTickMarks = steps.count
        durationSlider.allowsTickMarkValuesOnly = true
        durationSlider.doubleValue = Double(Settings.nearestDurationStep(Settings.shared.duration))
        durationSlider.isContinuous = true
        durationSlider.target = self
        durationSlider.action = #selector(durationChanged)
        durationSlider.controlSize = .regular
        durationSlider.widthAnchor.constraint(equalToConstant: 460 * s).isActive = true
        durationValue.font = .monospacedDigitSystemFont(ofSize: 13 * s, weight: .regular)
        durationValue.textColor = .white
        updateDurationLabel()
        let durRow = NSStackView(views: [durationSlider, durationValue])
        durRow.spacing = 14 * s
        photosPage.addArrangedSubview(durRow)
        photosPage.setCustomSpacing(20 * s, after: durRow)

        // Transition
        photosPage.addArrangedSubview(header("Transition", "how one photo gives way to the next"))
        transitionControl.selectedSegment = PhotoTransition.allCases.firstIndex(of: Settings.shared.transition) ?? 0
        transitionControl.target = self
        transitionControl.action = #selector(transitionChanged)
        transitionControl.segmentDistribution = .fillEqually
        transitionControl.widthAnchor.constraint(equalToConstant: 600 * s).isActive = true
        photosPage.addArrangedSubview(transitionControl)
        photosPage.setCustomSpacing(20 * s, after: transitionControl)

        // Filter
        photosPage.addArrangedSubview(header("Filter"))
        filterControl.selectedSegment = PhotoFilter.allCases.firstIndex(of: Settings.shared.filter) ?? 0
        filterControl.target = self
        filterControl.action = #selector(filterChanged)
        filterControl.segmentDistribution = .fillEqually
        filterControl.widthAnchor.constraint(equalToConstant: 600 * s).isActive = true
        photosPage.addArrangedSubview(filterControl)

        // Clock
        screenPage.addArrangedSubview(header("Clock", "in the bottom-right corner"))
        clockControl.selectedSegment = ClockStyle.allCases.firstIndex(of: Settings.shared.clock) ?? 0
        clockControl.target = self
        clockControl.action = #selector(clockChanged)
        clockControl.segmentDistribution = .fillEqually
        clockControl.widthAnchor.constraint(equalToConstant: 360 * s).isActive = true
        screenPage.addArrangedSubview(clockControl)
        screenPage.setCustomSpacing(20 * s, after: clockControl)

        // Weather
        screenPage.addArrangedSubview(header("Weather", "above the clock · free from Open-Meteo.com, no key or account"))
        weatherControl.selectedSegment = WeatherStyle.allCases.firstIndex(of: Settings.shared.weather) ?? 0
        weatherControl.target = self
        weatherControl.action = #selector(weatherChanged)
        weatherControl.segmentDistribution = .fillEqually
        weatherControl.widthAnchor.constraint(equalToConstant: 420 * s).isActive = true
        unitControl.selectedSegment = Settings.shared.fahrenheit ? 0 : 1
        unitControl.target = self
        unitControl.action = #selector(unitChanged)
        unitControl.segmentDistribution = .fillEqually
        unitControl.widthAnchor.constraint(equalToConstant: 100 * s).isActive = true
        let styleRow = NSStackView(views: [weatherControl, unitControl])
        styleRow.spacing = 16 * s
        screenPage.addArrangedSubview(styleRow)
        screenPage.setCustomSpacing(10 * s, after: styleRow)
        NotificationCenter.default.addObserver(forName: Weather.changed, object: nil, queue: .main) { [weak self] _ in
            self?.unitControl.selectedSegment = Settings.shared.fahrenheit ? 0 : 1
        }
        weatherField.placeholderString = "Your town or city, such as Portland, Oregon"
        weatherField.font = .systemFont(ofSize: 12.5 * s)
        weatherField.target = self
        weatherField.action = #selector(setWeatherPlace)
        weatherField.widthAnchor.constraint(equalToConstant: 280 * s).isActive = true
        let showWeather = NSButton(title: "Show", target: self, action: #selector(setWeatherPlace))
        showWeather.bezelStyle = .rounded
        weatherNote.font = .systemFont(ofSize: 11.5 * s)
        weatherNote.textColor = .secondaryLabelColor
        weatherNote.lineBreakMode = .byTruncatingTail
        weatherNote.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let weatherRow = NSStackView(views: [weatherField, showWeather, weatherNote])
        weatherRow.spacing = 8 * s
        weatherRow.alignment = .centerY
        weatherRow.widthAnchor.constraint(lessThanOrEqualToConstant: 600 * s).isActive = true
        weatherPlaceRow = weatherRow
        screenPage.addArrangedSubview(weatherRow)
        screenPage.setCustomSpacing(20 * s, after: weatherRow)
        updateWeatherNote()

        // Fade the date, time and weather
        screenPage.addArrangedSubview(header("Fade the date, time and weather", "they show with each new photo, then fade away"))
        cornerFadeCheck.target = self
        cornerFadeCheck.action = #selector(cornerFadeChanged)
        cornerFadeCheck.state = Settings.shared.cornerFade ? .on : .off
        cornerFadeCheck.font = .systemFont(ofSize: 12.5 * s)
        cornerSecondsField.stringValue = String(Settings.shared.cornerSeconds)
        cornerSecondsField.font = .monospacedDigitSystemFont(ofSize: 12.5 * s, weight: .regular)
        cornerSecondsField.alignment = .right
        cornerSecondsField.target = self
        cornerSecondsField.action = #selector(cornerSecondsChanged)
        cornerSecondsField.cell?.sendsActionOnEndEditing = true
        cornerSecondsField.setAccessibilityLabel("Seconds before the date, time and weather fade")
        cornerSecondsField.widthAnchor.constraint(equalToConstant: 52 * s).isActive = true
        let secondsLabel = NSTextField(labelWithString: "seconds")
        secondsLabel.font = .systemFont(ofSize: 12.5 * s)
        let fadeRow = NSStackView(views: [cornerFadeCheck, cornerSecondsField, secondsLabel])
        fadeRow.spacing = 8 * s
        fadeRow.alignment = .centerY
        fadeRow.toolTip = "The clock, date and weather show with each new photo, and when you move the mouse, "
            + "then fade so the photo fills the screen. Untick to keep them on."
        screenPage.addArrangedSubview(fadeRow)
        screenPage.setCustomSpacing(20 * s, after: fadeRow)

        // Sleep overnight
        screenPage.addArrangedSubview(header("Sleep overnight", "no photos load; they come back by themselves"))
        sleepCheck.target = self
        sleepCheck.action = #selector(sleepChanged)
        sleepCheck.state = Settings.shared.sleepOn ? .on : .off
        sleepCheck.font = .systemFont(ofSize: 12.5 * s)
        for (picker, minutes) in [(sleepFromPicker, Settings.shared.sleepFrom), (sleepUntilPicker, Settings.shared.sleepUntil)] {
            picker.datePickerStyle = .textFieldAndStepper
            picker.datePickerElements = .hourMinute
            picker.font = .systemFont(ofSize: 12.5 * s)
            picker.dateValue = Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60,
                                                     second: 0, of: Date()) ?? Date()
            picker.target = self
            picker.action = #selector(sleepChanged)
        }
        let toLabel = NSTextField(labelWithString: "to")
        toLabel.font = .systemFont(ofSize: 12.5 * s)
        let sleepRow = NSStackView(views: [sleepCheck, sleepFromPicker, toLabel, sleepUntilPicker])
        sleepRow.spacing = 8 * s
        sleepRow.alignment = .centerY
        sleepRow.toolTip = "During these hours the slideshow shows only black and loads nothing, and doesn't start "
            + "when the Mac is idle. Press Space to see photos anyway."
        screenPage.addArrangedSubview(sleepRow)
        updateSleepPickers()
        screenPage.setCustomSpacing(22 * s, after: sleepRow)
        // Several displays
        if NSScreen.screens.count > 1 {
            screenPage.addArrangedSubview(header("Several displays", "from the next time the slideshow starts"))
            let span = NSButton(checkboxWithTitle: "One photo spread across all the displays, as a panorama",
                                target: self, action: #selector(spanChanged(_:)))
            span.state = Settings.shared.spanDisplays ? .on : .off
            span.font = .systemFont(ofSize: 12.5 * s)
            screenPage.addArrangedSubview(span)
            screenPage.setCustomSpacing(22 * s, after: span)
        }

        // Access key (hidden for now)
        if Self.showKeyField {
        screenPage.addArrangedSubview(header("Unsplash access key"))
        keyField.placeholderString = Unsplash.shared.key == nil
            ? "Paste your Unsplash Access Key"
            : "Using your saved key · paste a new one to replace it"
        keyField.widthAnchor.constraint(equalToConstant: 600 * s).isActive = true
        keyField.target = self
        keyField.action = #selector(done)
        screenPage.addArrangedSubview(keyField)
        keyStatus.font = .systemFont(ofSize: 11.5 * s)
        keyStatus.textColor = .secondaryLabelColor
        updateKeyStatus()
        screenPage.addArrangedSubview(keyStatus)
        screenPage.setCustomSpacing(22 * s, after: keyStatus)
        }

        // Done
        let doneButton = NSButton(title: "Done", target: self, action: #selector(done))
        doneButton.keyEquivalent = "\r"
        doneButton.bezelStyle = .rounded
        doneButton.controlSize = .large
        let spacer = NSView()
        let buttons = NSStackView(views: [spacer, doneButton])
        buttons.translatesAutoresizingMaskIntoConstraints = false
        stack.setCustomSpacing(18 * s, after: pagesBox)
        stack.addArrangedSubview(buttons)
        buttons.widthAnchor.constraint(equalToConstant: 600 * s).isActive = true

        // One height for every tab (the tallest), so the panel doesn't jump
        // when switching; opening the categories may make it taller.
        let tallest = pages.prefix(Self.aboutTab).map(\.fittingSize.height).max() ?? 0   // About and Credits scroll
        for scroll in [aboutScroll, creditsScroll] {
            scroll.heightAnchor.constraint(equalToConstant: tallest).isActive = true
        }
        pagesBox.heightAnchor.constraint(greaterThanOrEqualToConstant: tallest).isActive = true
        setCategoriesOpen(Self.categoriesOpen)
        showTab(Self.lastTab)
        updateTopicsSummary()
    }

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

    // MARK: About

    /// The About tab: why Pale Blue exists, where the name comes from (Voyager 1's
    /// pale blue dot and Carl Sagan's words), links to read more, and credits.
    /// The same words as the website's About tab.
    /// A wrapping paragraph for the About tab and Zen mode's "why". `lead`
    /// starts it in semibold, such as "Photos:".
    private func paragraph(_ text: String, lead: String? = nil, size: CGFloat = 12.5, font: NSFont? = nil,
                           color: NSColor = .white, width: CGFloat = 600) -> NSTextField {
        let f = NSTextField(wrappingLabelWithString: text)
        let base = font ?? .systemFont(ofSize: size * s)
        f.font = base
        f.textColor = color
        if let lead {
            let text = NSMutableAttributedString(string: lead + " ", attributes: [
                .font: NSFont.systemFont(ofSize: base.pointSize, weight: .semibold), .foregroundColor: color])
            text.append(NSAttributedString(string: f.stringValue, attributes: [.font: base, .foregroundColor: color]))
            f.attributedStringValue = text
        }
        f.isSelectable = false
        f.preferredMaxLayoutWidth = width * s
        f.widthAnchor.constraint(equalToConstant: width * s).isActive = true
        return f
    }

    private func italicSerif(_ size: CGFloat) -> NSFont {
        NSFontManager.shared.convert(Style.serif(size * s, .regular), toHaveTrait: .italicFontMask)
    }

    /// A row of link pills. They open the browser, which ends the slideshow,
    /// as the credit's links do.
    private func linkPills(_ links: [(String, String)]) -> NSStackView {
        let row = NSStackView()
        row.spacing = 8 * s
        for (text, address) in links {
            guard let url = URL(string: address) else { continue }
            let b = PillButton(title: text, size: 12 * s, accessibility: text)
            b.toolTip = address
            b.action = { [weak self] in
                self?.commit()
                self?.onOpen?(url)
            }
            row.addArrangedSubview(b)
        }
        return row
    }

    // MARK: Zen mode's "why"

    /// Under the Zen & Sound settings: what the research says, in short, with
    /// links to the full research and the README. The same words as the website.
    private func buildZenWhy(_ page: NSStackView) {
        let line = NSBox()
        line.boxType = .separator
        line.widthAnchor.constraint(equalToConstant: 600 * s).isActive = true
        page.addArrangedSubview(line)
        page.setCustomSpacing(12 * s, after: line)
        page.addArrangedSubview(header("Why Zen mode calms", "what the research says"))
        let photos = paragraph("calm lake, misty forest, ocean shore, waterfall, green meadow, mountain valley. Water is "
            + "the strongest single ingredient in restful scenes (four of the six have it), and greenery and wide views "
            + "hold attention without effort. Very dark or loud red photos are skipped; each stays 30 seconds or more, "
            + "with a slow fade.", lead: "Photos:", size: 12)
        let sounds = paragraph("nature sounds shift the body toward rest: water most for good feelings, birdsong most "
            + "for stress. Waves roll in six times a minute, the calming breathing pace, and soft tones swell at that "
            + "pace. Lo-fi beats stay slow and wordless, since slow tempos slow breathing and heart rate. All are made "
            + "as they play.", lead: "Sounds:", size: 12)
        let caveat = paragraph("Most studies are small: Zen mode can help you wind down, but it isn\u{2019}t a treatment.",
                               size: 11, color: .secondaryLabelColor)
        for p in [photos, sounds, caveat] { page.addArrangedSubview(p) }
        page.setCustomSpacing(6 * s, after: sounds)
        page.addArrangedSubview(linkPills([
            ("Read the research", "https://github.com/bearhenson/pale-blue/blob/main/docs/zen-mode-research.md"),
            ("How Zen mode works", "https://github.com/bearhenson/pale-blue-web#zen-mode"),
        ]))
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
        videoPoster.action = { [weak self] in self?.playVideo() }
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
        window?.makeFirstResponder(self)
    }

    @objc private func openVideoPage() {
        guard let url = URL(string: Self.videoPage) else { return }
        stopVideo()
        commit()
        onOpen?(url)
    }

    private func playVideo() {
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

    /// Stops the video (Settings closed, or another tab chosen) and brings the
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

        let tagline = paragraph("The whole world, slowly.", font: italicSerif(18), color: paleBlue)
        page.addArrangedSubview(tagline)
        page.setCustomSpacing(8 * s, after: tagline)
        let purpose = paragraph("Pale Blue is here to stir wonder and awe at our planet: its oceans and mountains, "
            + "forests and deserts, wild creatures and wide skies, and the people who share it. Let it be a slow "
            + "window onto the whole world, so you fall a little more in love with it, then go out and experience it fully.")
        page.addArrangedSubview(purpose)
        page.setCustomSpacing(18 * s, after: purpose)

        // The story of the name beside the video, so the video fits in view.
        let story = paragraph("On \(Self.voyagerDay), at Carl Sagan\u{2019}s urging, Voyager 1 turned its camera back toward "
            + "home from about 6 billion kilometres (nearly 4 billion miles) away. Earth showed up as a speck less than "
            + "a pixel across, caught in a band of sunlight. Sagan called it the pale blue dot.", size: 12, width: 296)

        // Sagan's words, set off by a thin pale blue line, as on the website.
        let quote = paragraph("\u{201C}Look again at that dot. That\u{2019}s here. That\u{2019}s home. That\u{2019}s us.\u{201D}",
                              font: italicSerif(14.5), width: 282)
        let cite = paragraph("Carl Sagan, Pale Blue Dot (1994)", size: 11, color: .secondaryLabelColor, width: 282)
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
        let name = NSStackView(views: [header("Why \u{201C}Pale Blue\u{201D}"), story, quoteRow])
        name.orientation = .vertical
        name.alignment = .leading
        name.spacing = 8 * s
        let video = buildVideo()
        let row = NSStackView(views: [video, name])
        row.alignment = .top
        row.spacing = 16 * s
        page.addArrangedSubview(row)
        page.setCustomSpacing(14 * s, after: row)

        let logo = paragraph("Our logo is that photograph: one pale blue dot in a sunbeam. "
            + "Every photo here is a closer look at that dot.")
        page.addArrangedSubview(logo)

        let linkRow = linkPills([
            ("Read Carl Sagan\u{2019}s Pale Blue Dot", "https://www.planetary.org/worlds/pale-blue-dot"),
            ("See Voyager\u{2019}s photo at NASA", "https://science.nasa.gov/mission/voyager/voyager-1s-pale-blue-dot/"),
        ])
        page.addArrangedSubview(linkRow)
    }

    // MARK: Credits

    /// The Credits tab: who made Pale Blue, and where its photos, words, video,
    /// weather and maps come from. The same words as the website's Credits tab.
    private func buildCredits(_ page: NSStackView) {
        let paleBlue = NSColor(srgbRed: 0xA9 / 255, green: 0xD4 / 255, blue: 0xF5 / 255, alpha: 1)
        let tagline = paragraph("Made with care, free for everyone.", font: italicSerif(18), color: paleBlue)
        page.addArrangedSubview(tagline)
        page.setCustomSpacing(8 * s, after: tagline)
        // Each credited name links to it, in the text (as on the website).
        // A part is plain text, or (text, address) for a link.
        page.addArrangedSubview(linked([
            "Pale Blue was created by Scott Henson and ", ("Claude", "https://www.anthropic.com/claude"),
            ", an AI by ", ("Anthropic", "https://www.anthropic.com/"),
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
        page.addArrangedSubview(header(title))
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

    // MARK: Tabs and the folded categories

    /// The tab and fold last used, kept while the app runs.
    private static var lastTab = 0
    private static var categoriesOpen = false

    @objc private func tabChanged() { showTab(tabControl.selectedSegment) }

    private func showTab(_ i: Int) {
        let i = pages.indices.contains(i) ? i : 0
        Self.lastTab = i
        tabControl.selectedSegment = i
        if i != Self.aboutTab { stopVideo() }   // the video plays only on About
        for (n, page) in pages.enumerated() { page.isHidden = n != i }
    }

    @objc private func foldChanged() { setCategoriesOpen(foldButton.state == .on) }
    @objc private func toggleCategories() { setCategoriesOpen(!Self.categoriesOpen) }

    private func setCategoriesOpen(_ open: Bool) {
        Self.categoriesOpen = open
        foldButton.state = open ? .on : .off
        topicsFold.isHidden = !open
        topicsSummary.isHidden = open
        if !open && editingTopics { toggleEditTopics() }
    }

    /// "♥ Favorites, Nature and 2 more", beside the folded Categories.
    private func updateTopicsSummary() {
        let text: String
        if Settings.shared.zenMode {
            text = "Zen mode's calming photos"
        } else {
            let titles = topicChecks.isEmpty
                ? Settings.shared.topicSlugs.map { TopicStore.searchWords($0).map(TopicStore.titleCase) ?? $0.capitalized }
                : topicChecks.filter { $0.button.state == .on }.map { $0.button.title.replacingOccurrences(of: "🔍 ", with: "") }
            switch titles.count {
            case 0: text = "All categories"
            case 1, 2: text = titles.joined(separator: ", ")
            default: text = titles.prefix(2).joined(separator: ", ") + " and \(titles.count - 2) more"
            }
        }
        topicsSummary.stringValue = "· " + text
    }

    private func showTopics(_ topics: [Topic]) {
        topicsBox.arrangedSubviews.forEach { $0.removeFromSuperview() }
        topicChecks.removeAll()
        guard !topics.isEmpty else {
            let l = NSTextField(labelWithString: Unsplash.shared.key == nil
                                ? "No Unsplash access key found, so categories can't load."
                                : "Couldn't load categories from Unsplash. Try again later.")
            l.textColor = .secondaryLabelColor
            topicsBox.addArrangedSubview(l)
            return
        }
        let selected = Set(Settings.shared.topicSlugs)
        let columns = 4
        let grid = NSGridView()
        grid.rowSpacing = 7 * s
        grid.columnSpacing = 14 * s
        var row: [NSView] = []
        // Favorites first, then the Unsplash topics A to Z.
        let n = Favorites.shared.count
        let favorites = Topic(id: Favorites.slug, slug: Favorites.slug,
                              title: n == 0 ? "♥ Favorites (none yet)" : "♥ Favorites (\(n))")
        // Then the viewer's own searches, most recent first.
        let searches = Settings.shared.searches.map {
            Topic(id: Settings.searchPrefix + $0, slug: Settings.searchPrefix + $0, title: "🔍 " + TopicStore.titleCase($0))
        }
        let hidden = Set(Settings.shared.hiddenTopics).subtracting([NASA.slug])  // always offered
        let shownTopics = topics.filter { !hidden.contains($0.slug) }.sorted(by: { $0.title < $1.title })
        for t in [favorites] + searches + shownTopics {
            if editingTopics {
                row.append(removableCell(t))
                if row.count == columns { grid.addRow(with: row); row = [] }
                continue
            }
            let b = NSButton(checkboxWithTitle: t.title, target: self, action: #selector(topicsChanged))
            if t.slug.hasPrefix(Settings.searchPrefix) {
                b.toolTip = "Photos found on Unsplash for “\(t.title.dropFirst(2))”"
            }
            if t.slug == Favorites.slug {
                b.toolTip = n == 0 ? "Click ♥ on a photo (or press L) to add it to Favorites"
                                   : "Show the photos you added with ♥"
            }
            b.state = selected.contains(t.slug) ? .on : .off
            b.font = .systemFont(ofSize: 12.5 * s)
            b.widthAnchor.constraint(equalToConstant: 138 * s).isActive = true
            b.lineBreakMode = .byTruncatingTail
            topicChecks.append((t.slug, b))
            row.append(b)
            if row.count == columns { grid.addRow(with: row); row = [] }
        }
        if !row.isEmpty {
            while row.count < columns { row.append(NSView()) }
            grid.addRow(with: row)
        }
        topicsBox.addArrangedSubview(grid)
        updateTopicsSummary()
        if editingTopics {
            let removedCount = topics.filter { hidden.contains($0.slug) }.count
            let note = NSTextField(labelWithString: "Click ⊖ to remove a category (Favorites and NASA's own pictures stay). Your own searches can be added again below.")
            note.font = .systemFont(ofSize: 11.5 * s)
            note.textColor = .secondaryLabelColor
            let restore = NSButton(title: "Bring back \(removedCount) removed", target: self, action: #selector(restoreTopics))
            restore.bezelStyle = .rounded
            restore.controlSize = .small
            restore.isEnabled = removedCount > 0
            let editRow = NSStackView(views: [restore, note])
            editRow.spacing = 10 * s
            editRow.alignment = .centerY
            topicsBox.addArrangedSubview(editRow)
        }
    }

    /// A category in Edit list mode: a red remove button and its name.
    /// ♥ Favorites always stays.
    private func removableCell(_ t: Topic) -> NSView {
        let label = NSTextField(labelWithString: t.title)
        label.font = .systemFont(ofSize: 12.5 * s)
        label.lineBreakMode = .byTruncatingTail
        let cell: NSStackView
        if t.slug == Favorites.slug || t.slug == NASA.slug {   // these two stay
            label.textColor = .tertiaryLabelColor
            let spacer = NSView()
            spacer.widthAnchor.constraint(equalToConstant: 16 * s).isActive = true
            cell = NSStackView(views: [spacer, label])
        } else {
            let remove = NSButton(image: NSImage(systemSymbolName: "minus.circle.fill",
                                                 accessibilityDescription: "Remove \(t.title)")!,
                                  target: self, action: #selector(removeTopic(_:)))
            remove.isBordered = false
            remove.contentTintColor = .systemRed
            remove.identifier = NSUserInterfaceItemIdentifier(t.slug)
            remove.toolTip = "Remove \(t.title) from the list"
            remove.widthAnchor.constraint(equalToConstant: 16 * s).isActive = true
            cell = NSStackView(views: [remove, label])
        }
        cell.spacing = 4 * s
        cell.alignment = .centerY
        cell.widthAnchor.constraint(equalToConstant: 138 * s).isActive = true
        return cell
    }

    @objc private func toggleEditTopics() {
        applyTopics()  // keep any boxes just ticked
        if !editingTopics && !Self.categoriesOpen { setCategoriesOpen(true) }
        editingTopics.toggle()
        editTopicsButton.title = editingTopics ? "Done editing" : "Edit list"
        showTopics(TopicStore.shared.topics)
    }

    /// Removes a category from the list (and from the chosen ones). Saved,
    /// so it stays removed next time.
    @objc private func removeTopic(_ sender: NSButton) {
        guard let slug = sender.identifier?.rawValue, slug != NASA.slug else { return }
        if let words = TopicStore.searchWords(slug) {
            Settings.shared.searches.removeAll { $0 == words }
        } else if !Settings.shared.hiddenTopics.contains(slug) {
            Settings.shared.hiddenTopics.append(slug)
        }
        if Settings.shared.topicSlugs.contains(slug) {
            Settings.shared.topicSlugs.removeAll { $0 == slug }  // the slideshow switches over
        }
        showTopics(TopicStore.shared.topics)
    }

    /// Puts every removed Unsplash category back in the list (unticked).
    @objc private func restoreTopics() {
        Settings.shared.hiddenTopics = []
        showTopics(TopicStore.shared.topics)
    }

    private var durationStepValue: Double {
        let steps = Settings.durationSteps
        return steps[max(0, min(steps.count - 1, Int(durationSlider.doubleValue.rounded())))]
    }

    private func updateDurationLabel() {
        let v = durationStepValue
        durationValue.stringValue = Settings.shared.zenMode && v < Zen.minimumSeconds
            ? "30 seconds · Zen" : Settings.durationTitle(v)
    }

    private func updateKeyStatus() {
        var text = Unsplash.shared.keySource
        if let n = Unsplash.shared.remaining { text += " · \(n) API requests left this hour" }
        keyStatus.stringValue = text
    }

    @objc private func zenChanged() {
        Settings.shared.zenMode = zenCheck.state == .on
        updateZen()
        updateTopicsSummary()
    }

    @objc private func soundOutsideZenChanged() {
        Settings.shared.soundOutsideZen = soundOutsideZenCheck.state == .on
        updateZen()
    }

    @objc private func zenSoundChanged() {
        let i = zenSoundPopup.indexOfSelectedItem
        if ZenSound.allCases.indices.contains(i) { Settings.shared.zenSound = ZenSound.allCases[i] }
        updateZen()
    }

    @objc private func zenVolumeChanged() {
        Settings.shared.zenVolume = zenVolume.doubleValue
    }

    /// The sound and volume always show (they play in Zen mode, or outside
    /// it when ticked); the volume only with a sound.
    private func updateZen() {
        zenSoundRow.alphaValue = Settings.shared.zenMode || Settings.shared.soundOutsideZen ? 1 : 0.55
        zenVolume.isEnabled = Settings.shared.zenSound != .off
        updateDurationLabel()
    }

    @objc private func spotifyChanged(_ field: NSTextField) {
        let text = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let uri = SpotifyLink.uri(from: text)
        if !text.isEmpty && uri == nil {
            spotifyNote.stringValue = "That isn't a Spotify playlist link. In Spotify: ••• › Share › Copy link to playlist."
            spotifyNote.isHidden = false
            return
        }
        field.stringValue = uri.map(SpotifyLink.web) ?? ""
        if field === spotifyZenField {
            if Settings.shared.spotifyZenPlaylist != (uri ?? "") { Settings.shared.spotifyZenPlaylist = uri ?? "" }
        } else if Settings.shared.spotifyPlaylist != (uri ?? "") {
            Settings.shared.spotifyPlaylist = uri ?? ""
        }
        updateSpotifyNote()
    }

    @objc private func spotifyOnChanged() {
        Settings.shared.spotifyOn = spotifyCheck.state == .on
        updateSpotifyNote()
        if Settings.shared.spotifyOn && Settings.shared.spotifyPlaylist.isEmpty && Settings.shared.spotifyZenPlaylist.isEmpty {
            window?.makeFirstResponder(spotifyField)
        }
    }

    @objc private func spotifyShuffleChanged() {
        Settings.shared.spotifyShuffle = spotifyShuffle.state == .on
        Spotify.shared.applyShuffle()
    }

    /// The links and shuffle only while the music is on; a line under them
    /// only when something needs saying.
    private func updateSpotifyNote() {
        let on = Settings.shared.spotifyOn
        spotifyRow.isHidden = !on
        let chosen = !Settings.shared.spotifyPlaylist.isEmpty || !Settings.shared.spotifyZenPlaylist.isEmpty
        let text = !on ? nil
            : !Spotify.installed ? "Spotify isn't installed on this Mac. Get it free from spotify.com/download."
            : !chosen ? "Paste a playlist link: in Spotify, ••• on a playlist › Share › Copy link to playlist."
            : Spotify.shared.problem
        spotifyNote.stringValue = text ?? ""
        spotifyNote.isHidden = text == nil
    }

    @objc private func durationChanged() {
        updateDurationLabel()
        let v = durationStepValue
        if v != Settings.shared.duration { Settings.shared.duration = v }
    }

    @objc private func playChanged() {
        let i = playPopup.indexOfSelectedItem
        if playValues.indices.contains(i) { Settings.shared.playMinutes = playValues[i] }
    }

    @objc private func idleChanged() {
        let i = idlePopup.indexOfSelectedItem
        if idleValues.indices.contains(i) { Settings.shared.idleSeconds = idleValues[i] }
    }

    @objc private func transitionChanged() {
        let i = transitionControl.selectedSegment
        if PhotoTransition.allCases.indices.contains(i) { Settings.shared.transition = PhotoTransition.allCases[i] }
    }

    @objc private func filterChanged() {
        let i = filterControl.selectedSegment
        if PhotoFilter.allCases.indices.contains(i) { Settings.shared.filter = PhotoFilter.allCases[i] }
    }

    @objc private func cornerFadeChanged() {
        cornerSecondsChanged()
        Settings.shared.cornerFade = cornerFadeCheck.state == .on
    }

    /// The seconds typed: a whole number from 1 to 600 (anything else puts
    /// back the last one). Typing a new number turns fading on.
    @objc private func cornerSecondsChanged() {
        let typed = Int(cornerSecondsField.stringValue.trimmingCharacters(in: .whitespaces))
        if let typed, typed != Settings.shared.cornerSeconds {
            Settings.shared.cornerSeconds = typed
            if !Settings.shared.cornerFade {
                cornerFadeCheck.state = .on
                Settings.shared.cornerFade = true
            }
        }
        cornerSecondsField.stringValue = String(Settings.shared.cornerSeconds)
    }

    @objc private func clockChanged() {
        let i = clockControl.selectedSegment
        if ClockStyle.allCases.indices.contains(i) { Settings.shared.clock = ClockStyle.allCases[i] }
    }

    private func updateWeatherNote() {
        let place = Weather.shared.place
        weatherNote.stringValue = place.map { "Weather for \($0.name)" } ?? "Type your town or city, then press Show"
        weatherNote.textColor = place == nil ? .systemOrange : .secondaryLabelColor
        weatherNote.toolTip = place?.name
        weatherPlaceRow.isHidden = Settings.shared.weather == .off
        // Picked Temperature with no place yet: ask for one.
        if Settings.shared.weather != .off && place == nil { window?.makeFirstResponder(weatherField) }
    }

    /// Looks up the place typed and shows its weather in the corner.
    @objc private func setWeatherPlace() {
        let text = weatherField.stringValue.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        weatherNote.stringValue = "Looking for \(text)…"
        // Saved even if Settings closes before the answer comes.
        Weather.find(text) { [weak self] place in
            if let place {
                Weather.shared.place = place
                if Settings.shared.weather == .off { Settings.shared.weather = .temperatureAndSky }
            }
            guard let self else { return }
            guard place != nil else {
                self.weatherNote.stringValue = "Couldn't find \(text). Try a nearby city."
                self.weatherNote.textColor = .systemOrange
                return
            }
            self.weatherField.stringValue = ""
            self.weatherControl.selectedSegment = WeatherStyle.allCases.firstIndex(of: Settings.shared.weather) ?? 2
            self.updateWeatherNote()
        }
    }

    @objc private func unitChanged() {
        let f = unitControl.selectedSegment == 0
        if f != Settings.shared.fahrenheit { Settings.shared.fahrenheit = f }
    }

    @objc private func weatherChanged() {
        let i = weatherControl.selectedSegment
        guard WeatherStyle.allCases.indices.contains(i) else { return }
        Settings.shared.weather = WeatherStyle.allCases[i]
        Weather.shared.refresh()
        updateWeatherNote()
    }

    @objc private func sleepChanged() {
        func minutes(_ p: NSDatePicker) -> Int {
            let c = Calendar.current.dateComponents([.hour, .minute], from: p.dateValue)
            return (c.hour ?? 0) * 60 + (c.minute ?? 0)
        }
        let s = Settings.shared
        if minutes(sleepFromPicker) != s.sleepFrom { s.sleepFrom = minutes(sleepFromPicker) }
        if minutes(sleepUntilPicker) != s.sleepUntil { s.sleepUntil = minutes(sleepUntilPicker) }
        if (sleepCheck.state == .on) != s.sleepOn { s.sleepOn = sleepCheck.state == .on }
        updateSleepPickers()
    }

    private func updateSleepPickers() {
        sleepFromPicker.isEnabled = sleepCheck.state == .on
        sleepUntilPicker.isEnabled = sleepCheck.state == .on
    }

    @objc private func menuBarChanged(_ sender: NSButton) {
        Settings.shared.menuBarIcon = sender.state == .on
    }

    @objc private func spanChanged(_ sender: NSButton) {
        Settings.shared.spanDisplays = sender.state == .on
    }

    @objc private func done() {
        cornerSecondsChanged()   // a number typed but not yet confirmed
        onClose?()
    }

    private func updateHidden() {
        let empty = Hidden.shared.isEmpty
        hiddenNote.stringValue = empty ? "" : "👎 " + Hidden.shared.summary
        if !empty {
            let names = Hidden.shared.photographers.values.sorted()
            hiddenNote.toolTip = names.isEmpty ? nil : "Photographers hidden: " + names.joined(separator: ", ")
        }
        hiddenNote.isHidden = empty
        unhideButton.isHidden = empty
        hiddenNone.isHidden = !empty
    }

    @objc private func unhide() {
        Hidden.shared.clear()
        updateHidden()
    }

    /// Adds the words in the search field as a category, ticked, and shows
    /// photos for it right away. The last 8 searches stay in the list.
    @objc private func addSearch() {
        let words = searchField.stringValue.lowercased()
            .split { $0.isWhitespace }.joined(separator: " ")
        guard !words.isEmpty else { return }
        let term = String(words.prefix(40))
        searchField.stringValue = ""
        applyTopics()  // keep any boxes just ticked
        Settings.shared.searches = [term] + Settings.shared.searches.filter { $0 != term }
        let slug = Settings.searchPrefix + term
        var chosen = Settings.shared.topicSlugs.filter { slug != $0 }
        // A search dropped from the list is no longer chosen either.
        chosen.removeAll { $0.hasPrefix(Settings.searchPrefix) && !Settings.shared.searches.contains(String($0.dropFirst(Settings.searchPrefix.count))) }
        Settings.shared.topicSlugs = chosen + [slug]
        showTopics(TopicStore.shared.topics)
    }

    /// Writes "Pale Blue Favorites.json" to Downloads › Pale Blue.
    @objc private func exportFavorites() {
        guard !Favorites.shared.isEmpty else { return favoritesNote.stringValue = "No Favorites to export yet." }
        guard let data = Favorites.shared.exportData() else { return }
        let count = Favorites.shared.count
        favoritesNote.stringValue = "Exporting…"
        // Writing to Downloads can wait on macOS asking for permission, which
        // the slideshow would hide; step it back while that happens.
        stepBack { restore in
            DispatchQueue.global(qos: .userInitiated).async {
                let dir = Saver.folder
                let ok = (try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)) != nil
                    && (try? data.write(to: dir.appendingPathComponent(Favorites.fileName), options: .atomic)) != nil
                DispatchQueue.main.async {
                    restore()
                    self.favoritesNote.stringValue = ok
                        ? "Saved \(count) to Downloads › Pale Blue › \(Favorites.fileName)"
                        : "Couldn't save to Downloads."
                }
            }
        }
    }

    /// Picks a Favorites file and adds its photos.
    @objc private func importFavorites() {
        stepBack { restore in
            let open = NSOpenPanel()
            open.allowedContentTypes = [.json]
            open.directoryURL = Saver.folder
            open.message = "Choose a Pale Blue Favorites file, exported from the website or another Mac"
            open.prompt = "Import"
            open.level = .modalPanel
            NSApp.activate(ignoringOtherApps: true)
            open.begin { response in
                restore()
                guard response == .OK, let url = open.url else { return }
                do {
                    let added = try Favorites.shared.importData(try Data(contentsOf: url))
                    self.favoritesNote.stringValue = added == 0 ? "Nothing new: those are already Favorites."
                        : "Added \(added) \(added == 1 ? "photo" : "photos") to Favorites."
                    TopicStore.shared.refresh { topics in self.showTopics(topics) }
                } catch {
                    self.favoritesNote.stringValue = "That isn't a Pale Blue Favorites file."
                }
            }
        }
    }

    /// Lowers the slideshow so a system panel or question can show, and
    /// hands over a function that puts it back.
    private func stepBack(_ body: (@escaping () -> Void) -> Void) {
        NSApp.windows.forEach { if $0.level == .screenSaver { $0.level = .normal } }
        NSApp.presentationOptions = []
        body { [weak self] in
            NSApp.windows.forEach { if $0 is SlideWindow { $0.level = .screenSaver; $0.orderFrontRegardless() } }
            NSApp.presentationOptions = [.hideDock, .hideMenuBar]
            NSApp.activate(ignoringOtherApps: true)
            self?.window?.makeKeyAndOrderFront(nil)
        }
    }

    /// A category was checked or unchecked: switch the slideshow to the new
    /// categories right away. Clicks within a moment of each other are
    /// applied together, so ticking several boxes costs one API request.
    @objc private func topicsChanged() {
        updateTopicsSummary()
        applyTopicsWork?.cancel()
        let w = DispatchWorkItem { [weak self] in self?.applyTopics() }
        applyTopicsWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6, execute: w)
    }

    /// Returns true if the categories changed.
    @discardableResult
    private func applyTopics() -> Bool {
        applyTopicsWork?.cancel()
        applyTopicsWork = nil
        guard !topicChecks.isEmpty else { return false }
        // Keep chosen categories that aren't in the list (not loaded yet).
        let listed = Set(topicChecks.map(\.slug))
        let chosen = Settings.shared.topicSlugs.filter { !listed.contains($0) }
            + topicChecks.filter { $0.button.state == .on }.map(\.slug)
        guard Set(chosen) != Set(Settings.shared.topicSlugs) else { return false }
        Settings.shared.topicSlugs = chosen  // the feed and slideshow switch over
        return true
    }

    /// Runs when the panel closes: applies anything still waiting.
    func commit() {
        // A town typed but not yet looked up (Done pressed before Show).
        if !weatherField.stringValue.trimmingCharacters(in: .whitespaces).isEmpty { setWeatherPlace() }
        let newKey = keyField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if !newKey.isEmpty { Unsplash.saveKey(newKey) }
        if applyTopics() { return }
        if !newKey.isEmpty {
            feed.reset()
            TopicStore.shared.refresh { _ in }
        }
    }
}

/// The About tab's scrolling content starts at the top.
private final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

private final class FlippedClipView: NSClipView {
    override var isFlipped: Bool { true }
}

/// The video's poster, drawn like the logo: a pale blue dot in a sunbeam on
/// deep space. A click plays the video.
final class VideoPoster: NSView {
    var action: (() -> Void)?

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {}
    override func mouseUp(with event: NSEvent) {
        if bounds.contains(convert(event.locationInWindow, from: nil)) { action?() }
    }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }
    override func accessibilityPerformPress() -> Bool { action?(); return true }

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
final class VideoOverlay: NSView {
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

/// Credits' links open through `onOpen`, like the other links in Settings.
extension SettingsPanel: NSTextViewDelegate {
    func textView(_ textView: NSTextView, clickedOnLink link: Any, at charIndex: Int) -> Bool {
        guard let url = (link as? URL) ?? (link as? String).flatMap({ URL(string: $0) }) else { return false }
        commit()
        onOpen?(url)
        return true
    }
}
