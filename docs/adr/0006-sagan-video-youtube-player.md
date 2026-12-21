# 0006. Play Carl Sagan's Pale Blue Dot video with YouTube's own player

Date: 2026-12-19 · Status: Accepted

## Context
Scott wanted the About tab to let people hear Carl Sagan read the Pale Blue Dot passage without leaving Pale Blue. The official video ("Carl Sagan's Pale Blue Dot OFFICIAL") is on the Carl Sagan estate's YouTube channel, `carlsagandotcom`, and its owner allows it to play on other sites. The estate owns the copyright and YouTube's terms don't allow downloading videos, so we can't host the file or keep it in the cache. Opening YouTube in the browser would end the slideshow.

## Decision
The About tab shows a poster drawn like the logo (a pale blue dot in a sunbeam). A click replaces it with YouTube's privacy-enhanced player (`youtube-nocookie.com/embed/GO5FwsblpT8`, with `rel=0` and no full-screen button) inside a `WKWebView`. WebKit is part of macOS, so this adds no dependency. The player's page is given the website's address, since YouTube's player wants to know which site it's on. Zen sound and Spotify rest while it plays (`ZenAudio.resting`, `Spotify.resting`), and the player stops when How to use Pale Blue closes or another tab is chosen. A "Watch on YouTube" link stays underneath; like the credit's links, it opens the browser and ends the slideshow. The About tab scrolls within the height of the other tabs, so the panel doesn't grow. The website does the same (its own decision record).

## Consequences
- Sagan's voice plays over the slideshow without leaving Pale Blue, free and with no key, and with no Unsplash requests.
- A new outside service: once someone clicks, YouTube sees the visit. It may show an ad, and suggestions at the end (kept to the same channel by `rel=0`).
- YouTube's player inside apps sometimes breaks after YouTube changes something; the link covers that until it's fixed.
- If the estate removes the video or turns off embedding, the player shows YouTube's error; the video id is in one place in `SettingsPanel.swift`.
