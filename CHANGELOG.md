# Changelog

Changes people can see, newest first. Pale Blue is built from `main` with no version numbers, so entries are grouped by the day they were merged, in the [Keep a Changelog](https://keepachangelog.com) style. When you merge a change people will notice, add a line under today's date (start the section if it isn't there).

## Unreleased

### Added

- Mac source-install instructions for Claude Code and Codex, with a setup prompt, key handling, troubleshooting and contributor guidance.
- MIT license for Pale Blue's source code, credited to Scott Henson; third-party material keeps its own terms.

## 2026-12-26

### Added
- Show tags loads an Unsplash photo's first three tags on demand as clickable Unsplash searches, caches the answer, and keeps known tags in Favorites files. Loading, no-tags and retry states are included.
- Unsplash photos show the photographer's description below the title when available, without extra API requests; descriptions carry across Mac and web Favorites files.
- A speaker button below Settings mutes or unmutes sound in one click, including Spotify music started by Pale Blue, and shows and fades with the other controls.
- The photo filter also applies to the small satellite map in the credit, so Ansel Adams shows the map in stark black and white too.

## 2026-12-22

### Added
- Pale Blue follows the Mac's Reduce motion setting (System Settings › Accessibility), as the website does: photos hold still and change at once, and the controls appear without fading.

### Changed
- The buttons, links and notes on the photo have a darker see-through fill, the same as the website's, so they're easier to read over bright photos.

## 2026-12-21

### Changed
- Credits names Claude Code from Anthropic and CODEX from OpenAI, with links to both tools and their makers.
- About and Credits are now in How to use Pale Blue, opened with **?**. Settings has four tabs.

## 2026-12-20

### Added
- Every photo you ♥ is added to your Pale Blue Favorites database in Notion by itself, with its image, credit, category, place and links (needs `NOTION_TOKEN` in `.env`). Favorites from before are sent the next time Pale Blue opens, and none is added twice.

## 2026-12-19

### Added
- A "How to use Pale Blue" guide, as on the website: each button with its icon and what it does, and the keys, in two parts that fold open and closed. It shows once on the first launch, then from the new **?** button (at the top of the column of buttons, above the gear) or the **?** key.
- Hovering over a button shows what it does, in the same words as the How to guide. Hovering over the date, time or weather says where to turn them on or off and choose how long they stay.
- Dates in About and Credits follow your Mac's language and region settings, Credits link to everything they credit, right in the text, and the video's ▶ sits in the middle of its poster.
- Credits have their own tab in Settings, to the right of About, and say Pale Blue was created by Scott Henson and Claude and is freely available.
- Settings › About plays Carl Sagan reading Pale Blue Dot (the official video) right in place, small beside the story, with a Full screen button to see it bigger.
- The Sagan video starts with captions off, and About's credits now name the sources of Carl Sagan's words, the video and the Pale Blue Dot photo, and credit NASA's picture sources (APOD, the NASA Image and Video Library and the EPIC Team).
- Settings › Zen & Sound explains why Zen mode calms: which photos and sounds it picks and what the research says, with links to the full research.
- An About tab in Settings: why Pale Blue exists, how the name comes from Carl Sagan's "pale blue dot", and links to his words and Voyager's photo, as on the website.
- The date, time and weather can fade away a few seconds after each new photo (Settings › Screen › Fade the date, time and weather), so the photo fills the screen.

### Fixed
- The ✕ (and the other round buttons and links) work on the first click, even when Pale Blue opened on its own after the Mac sat idle. Before, the first click only brought Pale Blue to the front.
- The controls now fade away a few seconds after you stop using the mouse or keyboard, even when the pointer is left resting on ‹, › or Play after a click.
- When Claude's location guess comes back cut off or unreadable, you can ask again. Before, the photo was marked "no guess" for good.
- Saving a photo writes its note from the details on screen before the download starts, which removes a rare crash while saving.

## 2026-12-18

### Added
- A ring around the Pause button fills up until the next photo while the slideshow plays.
- Zen mode's sound can play outside Zen mode (Play it outside Zen mode too).
- A ✕ button in the top-left corner closes Pale Blue, shown with the other controls.

### Changed
- ‹ and › sit beside the Pause button in the middle instead of at the screen edges.
- Settings is split into four tabs (Photos, Zen & Sound, Screen, Favorites), and the categories fold to one line saying what's chosen, as on the website.

### Fixed
- The 👎 button lines up right under the ♥ button.

## 2026-12-17

### Added
- A check on pull requests that flags code changes without a CHANGELOG line (add the `no changelog` label for changes nobody will notice).

### Changed
- Renamed from Nature Frames to Pale Blue, with a new logo, app icon and brand guidelines. Settings, Favorites and links carry over, and the old folders move to "Pale Blue" on first launch.

## 2026-12-15

### Fixed
- The mini map shows for photos with a place name but no coordinates.

## 2026-12-14

### Added
- Zen mode: calming photos, a slower pace and calming sounds (ocean, rain, birdsong, soft tones and lo-fi beats), made on the Mac.
- Music from Spotify: a playlist for the slideshow and one for Zen mode, with shuffle and a clear on/off switch.
- A NASA category with NASA's own imagery (APOD, EPIC and the Image Library), with a short description, NASA credit and a Wikipedia link; a separate NASA (Unsplash) category.
- Weather in the corner from Open-Meteo, in °F or °C; clicking it opens Apple's Weather app.
- Sleep overnight: a black screen between chosen hours.
- Not for me (👎): hide a photo or a photographer for good.
- A menu-bar button to start the slideshow any time.
- Remove categories, click to hide the controls, and ‹ › buttons.

### Changed
- The last 100 photos are remembered for going back, even after the app closes.
- Your own search categories show in Title Case.

### Fixed
- The app launches again after the menu-bar button was added.

## 2026-12-13

### Added
- First release as Nature Frames: a full-screen Unsplash slideshow that opens when the Mac is idle.
- Categories mixed together, transitions, an idle-time setting, and a "Play for" time before the Mac's screen saver takes over.
- Where each photo was taken, with a small map and the local time there.
- A cache of recent photos for when Unsplash is unavailable.
- Save the photo on screen, and ♥ Favorites with a Favorites-only slideshow, export and import.
- Location guesses for photos with none, only when the viewer asks, with a confidence.
- Your own categories: any word, searched on Unsplash.
- Smart drift toward the photo's subject, panning wide photos on portrait displays, and one photo across every display as a panorama.
- An optional clock, an on-screen Pause / Play button, double-click to favorite and Space to pause.
