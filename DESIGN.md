# Pale Blue design

How Pale Blue looks and behaves on screen. The logo, colours and type for the brand are in `BRAND.md`; what each feature does is in `README.md`; how the code fits together is in `ARCHITECTURE.md`. The website follows the same design (its own `DESIGN.md` covers touch and small screens).

## Principles

- **The photo comes first.** Text and controls stay hidden except the brief credit on each new photo (about 3 seconds), or while the mouse moves. A click on the photo fades everything away a little faster.
- **Calm, never busy.** Slow drift, gentle transitions, nothing that blinks or bounces. Zen mode slows it all further.
- **One look for every control.** Round, frosted "pill" buttons: a dark see-through fill (black at 62%, as on the website, and 75% on hover) with a thin white edge, a white SF Symbol, and a pointing-hand cursor. Text labels use the same pill shape.
- **Every photo is credited.** The photographer's name and links to Unsplash (or NASA's credit) are always part of the credit, as the Unsplash guidelines ask.
- **Plain words.** Labels say what happens ("Play it outside Zen mode too", "Show them again"), and tooltips give the keyboard shortcut.

## Where things are on screen

| Place | What sits there |
| --- | --- |
| Top left | ✕ close (where a Mac window's close button is), then the "Paused · Space to resume" pill while paused |
| Top right | The hint pill (Esc to exit, ← →, Space, double-click, ? how to) and ? How to; below ?, in one right-aligned column: ⚙︎ Settings, ⤓ save, ♥ Favorites, 👎 Not for me |
| Middle | ‹ previous, ❚❚ Pause / ▶ Play, › next, side by side like a video player's. While playing, a thin white ring around Pause fills up until the next photo |
| Bottom left | The credit: category, title (serif), "Photo by … on Unsplash", place with 📍, the small satellite map and local time, then the link pills |
| Bottom right | Weather above the clock (both optional). They stay on, or fade away a chosen number of seconds after each new photo and come back with the controls |

The ✕, ‹ ▶ › and the right-hand column show and fade together with the mouse. The Paused pill stays while paused. Clicking a link or the weather opens the browser or Weather app and closes the slideshow.

## How to use Pale Blue

The **?** button or key opens the guide. It also opens on the main display on first launch. The title, tabs and **Done** stay in place while the selected page scrolls. Done, Escape or a click outside returns to the slideshow.

| Tab | What’s in it |
| --- | --- |
| Guide | The buttons open first, with Keyboard and mouse available underneath. |
| About | Scrolls within the panel's height. The tagline, why Pale Blue exists, why "Pale Blue" (Voyager 1's pale blue dot, with Carl Sagan's words in the serif), Carl Sagan reading it (a small 16:9 poster beside the name's story, drawn like the logo, with a round glass ▶; a click puts YouTube's player in its place; ⤢ Full screen fills the screen with it, and Esc or its shrink button brings it back; Watch on YouTube under it), two pill links (Sagan's Pale Blue Dot at The Planetary Society, Voyager's photo at NASA; they open the browser and end the slideshow) |
| Credits | Scrolls within the panel's height, like About. The tagline (“Made with care, free for everyone.”), who made Pale Blue (Scott Henson with Claude Code from Anthropic and CODEX from OpenAI) and that it's freely available, then Photos (Unsplash; NASA's three sources, as NASA asks), Carl Sagan (his book, the estate's video, the Voyager photo) and Also (weather, maps, location guesses, sound, Spotify), with a link on every name it credits, in the text, as on the website. Dates follow the Mac's language and region settings |

Hover tips: resting the pointer on a round button for half a second shows its line from the guide (its name and words, no icon) in a small dark pill: left of the right-hand column, right of ✕, above ‹ ❚❚ ›. The slideshow draws it itself, because macOS tooltips sit below its screen-saver window. It goes when the pointer leaves, on a click, or when the controls fade.

## Pause and play

Pause has to be obvious both ways:
- **Paused:** the button turns into ▶, the ring disappears, a "Paused" badge pops up in the middle (when the controls are hidden), and the Paused pill stays in the top-left corner.
- **Playing:** the button shows ❚❚, a "Resuming" badge pops up, and the ring fills up again toward the next photo.

## Settings

A frosted panel over the photo, in four tabs, so each part fits on a screen and is easy to find:

| Tab | What's in it |
| --- | --- |
| Photos | Categories (folded to one line that says what's chosen, such as "♥ Favorites, Nature and 2 more"; click to open, with Edit list and Add your own), time on each photo, transition, filter |
| Zen & Sound | Zen mode, its sound and volume, Play it outside Zen mode too, music from Spotify; under a thin line, Why Zen mode calms (Photos, Sounds, a caveat in small grey type, and two pill links: Read the research, How Zen mode works) |
| Screen | Start automatically, Play for, the menu-bar button, clock, weather, fade the date, time and weather, sleep overnight, several displays |
| Favorites | Export and Import ♥ Favorites, Hidden with 👎 |

Every tab keeps the same height, so the panel doesn't jump when switching. Done (or Esc) closes it. The tab last used is remembered while the app runs.

## Motion

- Drift: a slow zoom of about 8% toward the photo's subject (5% in Zen mode) over the photo's time.
- Transitions: Cross-fade (2 s), Fade to Black, Slide, Push or Zoom; Zen mode always uses a 4-second cross-fade. Going back with ← makes Slide and Push come from the left.
- Controls fade in over 0.4 s and out over 1.6 s (0.7 s after a click on the photo).
- Badges pop in, hold about a second, and fade.
- With the Mac's **Reduce motion** on, as on the website: photos hold still and change at once, and the controls, credit and panels appear and go without fading. The Pause badge and the double-click heart fade without growing. The ring around Pause still fills. It is read each time something moves, so a change applies from the next photo.

## Type and colour

- Titles: a serif (New York), like a gallery caption. Everything else: the system font (SF Pro).
- White text with a soft dark shadow, on a dark gradient at the bottom of the screen, so it reads on any photo.
- Accent colours only where they carry meaning: ♥ fills red, the remove ⊖ in Edit list is red.

## Keeping the Mac app and the website alike

The two share this design: the same controls in the same places, the same Settings tabs, the same words. Where they differ, it's because of the platform: the Mac has ✕, the menu-bar button and Spotify; the website has touch gestures, the Home Screen app and phone-sized layouts. Change both together, and note any gap in the Parity section of `ROADMAP.md`.

## Design verification

The AppKit guide moves About and Credits under **?** to match the website. The app builds, and an isolated AppKit check rendered all three tabs at 1280 × 800 and 640 × 420, confirmed that the active page can scroll, and exercised Done. The Credits check confirmed the four collaborator links and their URL callbacks. Review the native slideshow entry point, both reading tabs, the Sagan player and its full-screen return, then confirm Escape returns to the slideshow. VoiceOver and external video playback require a live Mac session.

## Mute and unmute

The speaker button sits directly below Settings, using the same round glass button, spacing, hover treatment and shared show/hide animation. The icon changes between a speaker with waves and a crossed-out speaker; its accessible name and hover tip say Mute sound or Unmute sound. The guide explains it. Muting is remembered without changing the selected sound or volume. The setting is shared across all displays. Zen sound is silenced at the app mixer; Spotify music started by Pale Blue pauses and resumes at its current position. Music Pale Blue left alone stays untouched.

Verification (2026-12-26): the production app builds. An isolated AppKit self-check rendered the actual slideshow controls at 1280 × 800 and checked bounds at 800 × 600, toggled mute from either of two views, confirmed synchronized accessible labels and unchanged sound/volume, and verified that mute and Settings fade together. The rendered toolbar was inspected. This check used a black photo stage without starting the feed. Live Spotify playback, VoiceOver and listening on physical audio hardware remain unverified.

## Unsplash descriptions

The photographer's optional description sits directly below the serif title and above the photographer credit, in the existing system-font caption style. Empty descriptions and descriptions matching the title (ignoring case and surrounding whitespace) are omitted. It wraps to three lines, then truncates; the existing photo link opens the full description on Unsplash. NASA keeps its explanation below its byline. Text follows the credit's existing show/hide and reduced-motion behavior. Favorites preserve the optional description between Mac and web. No additional API requests are needed.

Verification (2026-12-26): The production app builds. An isolated AppKit self-check rendered the real CreditView at 1280 × 800 and 800 × 600, verified title → description → photographer order and bounds, checked missing/blank/duplicate descriptions, preserved NASA ordering and round-tripped Favorites. The 1280 × 800 render was inspected. These checks used a fixture, rather than the live feed. VoiceOver, enlarged-text testing and physical-device review of this new caption remain unverified; no new accessibility conformance claim is made.

Release verification (2026-12-26): merged in Mac PR #48 (main 83668fe). Installed /Applications/Pale Blue.app from main; its signature verified and idle helper is running with the existing 300-second idle preference. The installed slideshow displayed a live Unsplash photo with the description “Together” directly below its title and above James Wainscoat's credit. The rendered live view was inspected and Escape closed the app.

## On-demand photo tags

Unsplash photos show a Show tags pill below the photographer credit. One click replaces it with Loading tags, then up to three tag pills in API order. Each opens that subject's photo search on Unsplash. An empty answer says No tags provided; a busy allowance or failure offers a retry. NASA has no tag control. Successful answers are reused and travel with Favorites files. Tags appear and fade with the credit; no tag requests happen in the background. Web tag targets are at least 44 CSS px and wrap on narrow screens; keyboard focus moves to the resulting link or retry control, and status changes use a polite live region.

Verification (2026-12-26, locally implemented): The production app builds. Mocked URLSession checks passed for first-three ordering, simultaneous-request coalescing, persistence, empty answers, retry after a malformed response, invalid IDs, Favorites round trips and safe referral URLs. An isolated AppKit CreditView rendered and checked tag-link bounds and accessible names at 1280 × 800 and 800 × 600, and activated the first tag through its accessibility action. These automated checks used fixtures. Live API/installed-app verification is recorded after deployment. VoiceOver and physical iPhone/iPad testing remain unverified.
