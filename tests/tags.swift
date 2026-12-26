import AppKit

final class SlideWindow: NSWindow {}

final class TagProtocol: URLProtocol {
    static var calls = 0
    static var status = 200
    static var payload: [String: Any] = [:]
    override class func canInit(with request: URLRequest) -> Bool { request.url?.host == "api.unsplash.com" }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        Self.calls += 1
        let response = HTTPURLResponse(url: request.url!, statusCode: Self.status, httpVersion: nil,
                                       headerFields: ["X-Ratelimit-Remaining": "40"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: try! JSONSerialization.data(withJSONObject: Self.payload))
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

let previousCache = UserDefaults.standard.object(forKey: "UnsplashPhotoTags")
let previousEnv = UserDefaults.standard.object(forKey: "EnvFile")
UserDefaults.standard.removeObject(forKey: "UnsplashPhotoTags")
try "UNSPLASH_ACCESS_KEY=test-only".write(toFile: "/tmp/pale-blue-tags-test.env", atomically: true, encoding: .utf8)
UserDefaults.standard.set("/tmp/pale-blue-tags-test.env", forKey: "EnvFile")
defer {
    UserDefaults.standard.set(previousCache, forKey: "UnsplashPhotoTags")
    UserDefaults.standard.set(previousEnv, forKey: "EnvFile")
    try? FileManager.default.removeItem(atPath: "/tmp/pale-blue-tags-test.env")
}
let app = NSApplication.shared
var json: [String: Any] = [
    "id": "TestTagOne", "alt_description": "Blue bird on brown tree branch",
    "description": "A male indigo bunting perched on the feeder.",
    "urls": ["raw": "https://images.unsplash.com/test"],
    "links": ["html": "https://unsplash.com/photos/TestTagOne"],
    "user": ["name": "Photographer", "username": "photographer", "links": ["html": "https://unsplash.com/@photographer"]],
]
let photo = UPhoto(json)!
let configuration = URLSessionConfiguration.ephemeral
configuration.protocolClasses = [TagProtocol.self]
let client = Unsplash(session: URLSession(configuration: configuration))
let titles = ["blue", "bird", "wildlife"]
TagProtocol.payload = json
TagProtocol.payload["tags"] = [" blue ", "bird", "wildlife", "fourth"].map { ["title": $0] }
var completed = 0
for _ in 0..<2 {
    client.photoTags(photo) { result in
        assert((try? result.get()) == titles)
        completed += 1
    }
}
let deadline = Date(timeIntervalSinceNow: 5)
while completed < 2 && Date() < deadline { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01)) }
assert(completed == 2 && TagProtocol.calls == 1)
client.photoTags(photo) { assert((try? $0.get()) == titles) }
assert(TagProtocol.calls == 1)
assert(UserDefaults.standard.dictionary(forKey: "UnsplashPhotoTags")?[photo.id] as? [String] == titles)
let portable = Favorites.portable(json)!
assert(portable["tags"] as? [String] == titles)
assert(UPhoto(Favorites.unsplashJSON(portable)!)!.tags == titles)
assert(Unsplash.tagURL("bird feeder")!.path == "/s/photos/bird-feeder")
assert(Unsplash.tagURL("a/b & café")!.absoluteString.contains("a%2Fb-%26-caf%C3%A9"))
assert(Unsplash.tagURL("bird")!.query!.contains(Unsplash.utm))
json["id"] = "../bad"
client.photoTags(UPhoto(json)!) { result in
    if case .success = result { assertionFailure("Invalid ID accepted") }
}
assert(TagProtocol.calls == 1)
json["id"] = "TestTagMissing"
TagProtocol.payload = json
var failure = false
client.photoTags(UPhoto(json)!) { result in
    if case .failure = result { failure = true }
}
while !failure && Date() < deadline { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01)) }
assert(failure && TagProtocol.calls == 2)
TagProtocol.payload["tags"] = [[String: String]]()
var empty = false
client.photoTags(UPhoto(json)!) { result in empty = (try? result.get()) == [] }
while !empty && Date() < deadline { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01)) }
assert(empty && TagProtocol.calls == 3)

func buttons(_ view: NSView) -> [PillButton] {
    (view as? PillButton).map { [$0] } ?? view.subviews.flatMap(buttons)
}
for size in [NSSize(width: 1280, height: 800), NSSize(width: 800, height: 600)] {
    let credit = CreditView(frame: NSRect(origin: .zero, size: size))
    let window = NSWindow(contentRect: credit.frame, styleMask: .borderless, backing: .buffered, defer: false)
    window.contentView = credit
    credit.show(photo)
    credit.layoutSubtreeIfNeeded()
    let tags = buttons(credit).filter { $0.accessibilityLabel()?.hasPrefix("See ") == true }
    assert(tags.map { $0.accessibilityLabel()! } == titles.map { "See \($0) photos on Unsplash" })
    for button in tags { assert(credit.bounds.contains(button.convert(button.bounds, to: credit))) }
    var opened: URL?
    credit.onOpen = { opened = $0 }
    assert(tags[0].accessibilityPerformPress())
    assert(opened == Unsplash.tagURL("blue"))
    let bitmap = credit.bitmapImageRepForCachingDisplay(in: credit.bounds)!
    credit.cacheDisplay(in: credit.bounds, to: bitmap)
    try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "/tmp/pale-blue-tags-\(Int(size.width)).png"))
    json["source"] = "nasa"
    credit.show(UPhoto(json)!)
    assert(!buttons(credit).contains { $0.accessibilityLabel() == "Show tags" })
    json.removeValue(forKey: "source")
}
print("Native tags: mocked fetch, coalescing, cache, retry/empty states, Favorites, safe links and rendered bounds passed")
