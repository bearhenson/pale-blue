import AppKit

final class SlideWindow: NSWindow {}

// Run as main.swift alongside Sources/App/*.swift, excluding the app's main.swift.
let app = NSApplication.shared
Settings.shared.soundMuted = false
let originalSound = Settings.shared.zenSound
let originalVolume = Settings.shared.zenVolume

func buttons(in view: NSView) -> [PillButton] {
    (view as? PillButton).map { [$0] } ?? view.subviews.flatMap { buttons(in: $0) }
}

let view = SlideshowView(frame: NSRect(x: 0, y: 0, width: 1280, height: 800), feed: Feed())
let other = SlideshowView(frame: view.frame, feed: Feed())
let window = NSWindow(contentRect: view.frame, styleMask: .borderless, backing: .buffered, defer: false)
window.contentView = view
let mute = buttons(in: view).first { $0.accessibilityLabel() == "Mute sound" }!
let otherMute = buttons(in: other).first { $0.accessibilityLabel() == "Mute sound" }!
let gear = buttons(in: view).first { $0.accessibilityLabel() == "Settings" }!
assert(mute.superview === gear.superview)
mute.action?()
assert(Settings.shared.soundMuted)
assert(mute.accessibilityLabel() == "Unmute sound")
assert(otherMute.accessibilityLabel() == "Unmute sound")
assert(mute.tip == "Unmute sound")
RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5))
assert(mute.superview!.alphaValue == 1)
for size in [NSSize(width: 1280, height: 800), NSSize(width: 800, height: 600)] {
    window.setContentSize(size)
    view.layoutSubtreeIfNeeded()
    let rect = mute.convert(mute.bounds, to: view)
    assert(view.bounds.contains(rect))
    assert(abs(rect.midX - gear.convert(gear.bounds, to: view).midX) < 1)
}
window.setContentSize(NSSize(width: 1280, height: 800))
view.layoutSubtreeIfNeeded()
let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
view.cacheDisplay(in: view.bounds, to: bitmap)
try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "/tmp/pale-blue-mac-mute.png"))
otherMute.action?()
assert(!Settings.shared.soundMuted)
assert(mute.accessibilityLabel() == "Mute sound")
assert(Settings.shared.zenSound == originalSound && Settings.shared.zenVolume == originalVolume)
RunLoop.main.run(until: Date(timeIntervalSinceNow: 5))
assert(mute.superview!.alphaValue == gear.superview!.alphaValue)
assert(mute.superview!.alphaValue == 0)
print("Mute toggles, syncs across views, preserves settings, aligns and fades with Settings: passed")
