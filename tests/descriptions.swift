import AppKit

final class SlideWindow: NSWindow {}

let app = NSApplication.shared
let description = "A male indigo bunting perched on the feeder."
var json: [String: Any] = [
    "id": "VCnn8ZT8AX4", "alt_description": "blue bird on brown tree branch", "description": description,
    "urls": ["raw": "https://images.unsplash.com/test"],
    "links": ["html": "https://unsplash.com/photos/VCnn8ZT8AX4"],
    "user": ["name": "Photographer", "username": "photographer", "links": ["html": "https://unsplash.com/@photographer"]],
]
let photo = UPhoto(json)!
assert(photo.aboutText == description)
let portable = Favorites.portable(json)!
assert(portable["about"] as? String == description)
assert(UPhoto(Favorites.unsplashJSON(portable)!)!.aboutText == description)
for value in [NSNull(), "", " \n ", " BLUE BIRD ON BROWN TREE BRANCH "] as [Any] {
    json["description"] = value
    assert(UPhoto(json)!.aboutText == nil)
}
json["description"] = description
json.removeValue(forKey: "alt_description")
assert(UPhoto(json)!.aboutText == nil)
json["source"] = "nasa"
json["nasa_about"] = "NASA explanation"
assert(UPhoto(json)!.aboutText == "NASA explanation")

for size in [NSSize(width: 1280, height: 800), NSSize(width: 800, height: 600)] {
    let credit = CreditView(frame: NSRect(origin: .zero, size: size))
    let window = NSWindow(contentRect: credit.frame, styleMask: .borderless, backing: .buffered, defer: false)
    window.contentView = credit
    credit.show(photo)
    credit.layoutSubtreeIfNeeded()
    let labels = credit.stack.arrangedSubviews.compactMap { $0 as? NSTextField }
    assert(labels[1].stringValue == photo.title)
    assert(labels[2].stringValue == description)
    assert(labels[3].stringValue == photo.creditLine)
    for label in labels.prefix(4) {
        assert(credit.bounds.contains(label.convert(label.bounds, to: credit)))
    }
    let bitmap = credit.bitmapImageRepForCachingDisplay(in: credit.bounds)!
    credit.cacheDisplay(in: credit.bounds, to: bitmap)
    try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "/tmp/pale-blue-description-\(Int(size.width)).png"))
    credit.show(UPhoto(json)!)
    let nasaLabels = credit.stack.arrangedSubviews.compactMap { $0 as? NSTextField }
    assert(nasaLabels[2].stringValue == UPhoto(json)!.creditLine)
    assert(nasaLabels[3].stringValue == "NASA explanation")
}
print("Descriptions, Favorites round trip, NASA ordering and credit bounds: passed")
