// Adds each ♥ Favorite to Scott's "Pale Blue Favorites" database in Notion,
// as a row with the photo's title, credit, category, place, link and ID, and
// a page body with the image (hotlinked from Unsplash or NASA, never
// uploaded) and the same note the Save button writes.
//
// Only when NOTION_TOKEN (a Notion internal integration's secret, with the
// database shared to it) is in the .env file. Never uses Unsplash requests.
// Photos already sent are remembered (NotionSent), and each launch sends any
// favorite not sent yet, one at a time: that catches up older favorites and
// retries ones that failed (offline, Notion down). Before adding a row it
// looks the photo up by its Photo ID, so a photo is never added twice.
// Removing a ♥ leaves the row in Notion.

import Foundation

final class NotionFavorites {
    static let shared = NotionFavorites()

    /// The "Image collection" database on the Pale Blue Favorites page.
    private let dataSource = "43bf3e50-5ea3-812d-a333-000b017875ad"
    private let version = "2026-03-11"
    private var sent = Set(UserDefaults.standard.stringArray(forKey: "NotionSent") ?? [])
    private var queue: [UPhoto] = []   // main thread only
    private var busy = false

    /// Sends every favorite not sent yet (newest first). Call at launch.
    func catchUp() { enqueue(Favorites.shared.photos()) }

    /// Sends a photo that was just made a favorite.
    func add(_ photo: UPhoto) { enqueue([photo]) }

    private func enqueue(_ photos: [UPhoto]) {
        guard Unsplash.envValue("NOTION_TOKEN") != nil else { return }
        for p in photos where !sent.contains(p.id) && !queue.contains(where: { $0.id == p.id }) {
            queue.append(p)
        }
        next()
    }

    private func next() {
        guard !busy, !queue.isEmpty, let token = Unsplash.envValue("NOTION_TOKEN") else { return }
        let photo = queue.removeFirst()
        guard Favorites.shared.contains(photo.id) else { return next() }  // un-hearted meanwhile
        busy = true
        // The note and category read the app's shared state, so they're made here.
        let page = pageBody(photo)
        let find: [String: Any] = ["filter": ["property": "Photo ID", "rich_text": ["equals": photo.id]], "page_size": 1]
        request("data_sources/\(dataSource)/query", find, token) { [weak self] found in
            guard let self else { return }
            guard let results = found?["results"] as? [Any] else { return self.stop() }
            if !results.isEmpty { return self.done(photo) }
            self.request("pages", page, token) { created in
                created?["object"] as? String == "page" ? self.done(photo) : self.stop()
            }
        }
    }

    private func done(_ photo: UPhoto) {
        sent.insert(photo.id)
        UserDefaults.standard.set(Array(sent), forKey: "NotionSent")
        busy = false
        next()
    }

    /// Notion couldn't be reached or said no: try the rest on the next launch.
    private func stop() {
        busy = false
        queue.removeAll()
    }

    /// The new row: its columns, and the Save button's note as its page.
    private func pageBody(_ photo: UPhoto) -> [String: Any] {
        func text(_ s: String) -> [String: Any] { ["rich_text": [["text": ["content": String(s.prefix(1900))]]]] }
        let image = photo.imageURL(filling: CGSize(width: 2400, height: 0))?.absoluteString ?? photo.rawURL
        // The note, minus its first line (the title, which is the row's name),
        // with the image from the web instead of the file next to it.
        var lines = Saver.note(photo, imageFile: "").components(separatedBy: "\n")
        if lines.first?.hasPrefix("# ") == true { lines.removeFirst() }
        let markdown = lines.joined(separator: "\n")
            .replacingOccurrences(of: "](<>)", with: "](\(image))")
            .replacingOccurrences(of: "_Saved from Pale Blue on", with: "_Added from Pale Blue on")

        var place = photo.location.map(\.name)
        if place == nil, let (p, _) = LocationGuesser.shared.guess(for: photo) { place = p.name + " (best guess)" }
        let category = (photo.sourceTopic ?? photo.topicSlugs.first).flatMap { TopicStore.shared.title(for: $0) }
        let day = ISO8601DateFormatter.string(from: Date(), timeZone: .current, formatOptions: .withFullDate)

        var props: [String: Any] = [
            "Image": ["title": [["text": ["content": String(photo.title.prefix(1900))]]]],
            "Photographer or source": text(photo.photographer),
            "Source": ["select": ["name": photo.isNASA ? "NASA" : "Unsplash"]],
            "Photo ID": text(photo.id),
            "Added": ["date": ["start": day]],
            "Link": ["url": Unsplash.withUTM(photo.pageURL)?.absoluteString ?? photo.pageURL],
        ]
        if let place { props["Location"] = text(place) }
        if let category { props["Category"] = text(category) }
        return ["parent": ["type": "data_source_id", "data_source_id": dataSource],
                "properties": props, "markdown": markdown]
    }

    /// POSTs to Notion's API; `done` gets the answer (nil on any failure), on the main thread.
    private func request(_ path: String, _ body: [String: Any], _ token: String,
                         done: @escaping ([String: Any]?) -> Void) {
        var r = URLRequest(url: URL(string: "https://api.notion.com/v1/" + path)!)
        r.httpMethod = "POST"
        r.timeoutInterval = 30
        r.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        r.setValue(version, forHTTPHeaderField: "Notion-Version")
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = try? JSONSerialization.data(withJSONObject: body)
        URLSession.shared.dataTask(with: r) { data, response, _ in
            let ok = ((response as? HTTPURLResponse)?.statusCode ?? 0) / 100 == 2
            let json = ok ? data.flatMap { (try? JSONSerialization.jsonObject(with: $0)) as? [String: Any] } : nil
            if !ok, let data, let s = String(data: data, encoding: .utf8) { NSLog("Notion: %@", String(s.prefix(300))) }
            DispatchQueue.main.async { done(json) }
        }.resume()
    }
}
