# Changelog

This project follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [1.25.1] - 2026-12-31

### Changed

- Player: when a video the server was converting stalls or fails for good, the message now says that the server or the connection may be too slow, and what to try.
- Playback Info: a new Connection row says Local network, Remote or Unknown, judged only by the server's address.
- Diagnostics: the log lines for finding servers and loading Home no longer hold the server's name or address.

### Fixed

- Settings → Playback: the note at the top now says that Prefer Native Stereo Track is per profile.
- Title pages: ⋯ More → Playback Info shows the file's path to administrators only, as About does.
- Docs: the privacy policy and the README name the right Settings tabs (Connect, General → Appearance).

## [1.25.0] - 2026-12-30

### Added

- Settings → Playback → Audio: **Stereo Processing** (Auto, Prefer Device, Prefer Server) says who mixes surround down to stereo.
- Settings → Playback → Audio: **Prefer Native Stereo Track** (off, per profile) starts the file's own stereo track in the same language when stereo is played.
- Settings → Playback → Audio: **Audio Compatibility Fallback** (on): when the Roku can't decode a track, the server converts only the audio, then to plain stereo, before the video is converted too.
- Playback Info: the audio's source, what was requested, what the server delivers (Unknown when it doesn't say), why, and the output the Roku reports.
- Docs: how Cove handles audio, with examples and limits (docs/audio-management.md).

### Changed

- Settings: Maximum Channels is now called **Audio Output** (Auto, Stereo 2.0, Surround 5.1, Surround 7.1). Your saved choice stays.

### Fixed

- Audio: with stereo chosen, a surround track in an MKV file or another language is no longer allowed to reach the Roku unmixed.
- Audio: switching tracks during Direct Play no longer plays a track with more channels than the setting allows; the server mixes it down.
- Player: the check after an audio switch can no longer restart the next title.

## [1.24.3] - 2026-12-30

### Fixed

- Player: the Playback Info panel no longer rebuilds all its rows every 1.5 seconds, and rests while a menu or message hides it.
- Player: starting a title or closing a menu no longer reads the settings again when none changed, and the display check is remembered between titles.
- Tests: the player's retries after an error, its error panel and failed or broken server answers are now checked by running them (no change in the app).
- Subtitles menus: a picture subtitle (PGS, VobSub, DVB) now says that it converts the video, and that picture quality drops when the file is HDR or above 1080p.
- Diagnostics: the last log lines of a failed playback start are no longer lost.

## [1.24.2] - 2026-12-30

### Fixed

- Player: leaving a title for another one, or restarting it, before its first picture now also tells the server that it stopped.
- Player: positions sent to the server are exact to 0.1 s instead of cut to whole seconds.
- Player: a playback error in the middle of a film no longer reports the whole session as failed, so Jellyfin saves the position.
- Player: a position the Roku reads as 0 no longer clears the resume point, and Start Over followed by Back now does.
- Player: a stop or progress report that couldn't reach the server, or that it was too busy to take, is sent again up to two times.
- Player: after 5 minutes of normal playing, a new network hiccup retries the same stream first again, instead of going straight to a converted stream or the error panel.
- Player: a video stuck loading for about 90 seconds in the middle of playback now retries, then shows the error panel, instead of an endless spinner.
- Emby: seek thumbnails keep at most 32 pictures in the Roku's temporary storage, instead of one for every place looked at.
- Player: leaving a video no longer keeps the closed player in memory until a slow download ends, and all its timers stop.
- Player: the list of earlier streams kept for the timeline's buffer no longer grows with every title.
- Player: the title's details are no longer asked for twice in the first seconds of playback when the player has just read them.
- Diagnostics: more forms of tokens, passwords and sign-in headers are hidden in the log.
- Diagnostics: the log says why a playback report was not sent, and subtitle sync lines come at most every 10 seconds.
- Audio and subtitles: language tags with a region (`ro-RO`, `ro_RO`, `en-US`, `en-GB`) now count as their language, so the right audio and the forced subtitles start, and changing the audio needs no restart. If a file has two regions of a language, the one you chose comes first.
- Audio: Romanian commentary ("Comentariu") and audio description tracks ("Audio Description", "Descriere audio", "Descriptive", "AD") no longer start on their own, unless the file has nothing else. You can still pick them in the Audio menu.
- Subtitles: when a file has several tracks in your language, Cove starts the full one, then the one for the hearing impaired (SDH), and a forced one (foreign parts only) last. A text SDH track still comes before a full picture track, which would make the server convert the video. A forced or SDH track you pick is kept for the next episodes you play in a row.
- Bazarr: search results whose language is a 3-letter code (`ron`, `rum`, `eng`) are no longer left out.

## [1.24.1] - 2026-12-30

### Changed

- Diagnostics: the film start line also names the source video's level (H.264 `level 50` is 5.0) and the audio profile when the server knows it (`aac profile LC`).

### Fixed

- Films with AAC Main audio, which the Roku stops on with "Unsupported AAC stream": the server now converts their audio, and the converted retry after such an error no longer copies it.
- Jellyfin: H.264 films above level 4.2 (5.0, 5.1) no longer ask for a server stream the Roku refuses ("invalid or corrupt playlist"), with Start MKV Files as a Stream on or when the audio has to be converted. The server now re-encodes their video in that stream. Films up to level 4.2 are still copied, and Direct Play of the file itself is unchanged. Needs Jellyfin 10.10 or later. Emby is unchanged.
- Player: a new episode started by voice, the remote app or Up Next while the error panel shows now closes the panel and plays normally, instead of playing behind it.
- Player: voice and transport commands no longer play, jump or show the controls underneath an open menu. "Next" closes the menu first, "stop" still leaves the player.
- Player: a video you paused stays paused after a retry, also when the episode was picked from the Episodes list.
- Player: a key pressed just as the player closes no longer starts another title.
- Player: between two episodes, no progress report or watched mark goes out for the wrong one.
- Picking a chapter that starts in the last 5 seconds no longer ends the video: it plays from 5 seconds before the end, like the other jumps.
- Jumps in a video shorter than 5 seconds no longer aim before its start.
- A voice "skip forward" or "skip back" said right after Left or Right counts from the place chosen on the timeline, not from the old position.
- Play/Pause, OK and the voice command "pause" also pause while the video is buffering in the middle of playback.
- Subtitles: a text subtitle that fails to download because of the sign-in, a missing file or a busy server no longer makes the server convert the whole video. The film plays on, and the Subtitles menu can try again.
- When the server refuses to start a film, the message says why: not allowed for this profile, not found, too many requests, server busy or out of reach. "Not allowed" no longer starts a sign-in check.
- Subtitles: text in braces or between < and > is no longer lost ("{MUSIC PLAYING}", "3 < 5 and 7 > 4"). Only real tags are removed.
- Subtitles: HTML codes such as `&amp;`, `&quot;` and `&#39;` are shown as the characters they stand for.
- Subtitles: a very large file (over 20,000 lines of dialogue or 5 million characters) is read only up to that size.
- Subtitles: a word wider than the screen is broken onto the next line instead of running off the edges.

## [1.24.0] - 2026-12-26

### Changed

- Text that still used Roku's system font (the focused title on Home, the options menus, the library's Filters, Items without Poster, New Episodes, What's New, Chapters, player buttons, toasts, hints and error panels) is now Inter at the same size. Subtitles and their preview keep the Roku caption font.
- Screens and panels take their colors from one set of tokens, so page titles, menu rows and second lines share the same white and grey. Navy and the Background choices keep their own colors.
- The channel icon, the splash and the logo in page headers are flat and neutral: a dark grey tile with a white play mark and the name once, in Inter, on black instead of dark blue. The splash logo keeps its size and place.
- Home rows have more room: the row title is 34 px above the cards instead of 12 and in line with the first card, which starts at x 80, and the rows run to the right edge of the screen. Titles under the cards are dimmer until a card has the focus, and move down with it. See All shows an arrow over its label. Dense Posters and Card Text On Picture follow the same spacing.
- Library grids have slightly smaller posters (260 x 390) with more room between them. A focused poster lifts as on Home, and titles are centered under the posters. The Sort and Filters buttons are slimmer and sit lower, with the grid below them. Filters opens in the middle of the screen with a larger title, and Sort is a little wider. The letters at the right edge are small and faint, except the current one, which is larger on a round mark.
- See All and the poster tabs of Favorites use the library's posters and spacing. See All has a smaller title with the count under it, and its grid starts lower. Favorites shows placeholder cards while it loads, and its empty messages are centered. Search shows larger posters (240 x 360), four across beside the keyboard and still in rows by kind. Before you type, and when nothing is found, its message is centered in the results area.

- Errors show a triangle with a larger title and a dimmer second line, and empty pages a smaller title and text. Their buttons are the taller flat pills used on Home. The player's error box is as high as its message needs. Toasts and the Options hint use Inter SemiBold.
- Home, a library's Recommended tab, Now Playing, New Episodes and a title opened without a preview show a turning ring while they load. Pages with placeholder cards keep those.
- Roku's own dialogs (messages, keyboard, PIN) use the app's neutral grey and white. Their buttons and keys are unchanged.

### Fixed

- Errors use one color: the error panel's icon is the red used elsewhere instead of orange, the error line of Items without Poster is red too, and the "Autoplay may still start" note is the warning yellow.

## [1.23.0] - 2026-12-24

### Added

- A picture buffer on Home, Library, See All, Favorites and Search: the pictures just past the cards on screen, and the backdrop of the title the focus is heading to, load early in hidden Posters at the cards' own decode size, so the device can reuse them when the card comes on screen. On Home and Search rows it looks past the cards actually on screen, wherever the floating focus sits in them, and Home asks for no backdrop while a banner marquee rotates. It starts a moment after the focus rests, runs two loads at a time, holds at most 10 card pictures (3 MiB decoded) and one backdrop, asks the server for nothing the lists don't already hold, and follows Backdrop style Off. It is let go of when its page is hidden or closed, on a profile or server change, when playback starts, on suspend, after 90 seconds without movement and while the memory level is low or critical (on models without a per-app memory limit, until the device itself reports normal). Failed buffer loads are silent. Diagnostics gets one throttled `Cove: pictures` line (loaded ahead, reused, dropped, estimated KB, why it was released).

### Changed

- An Emby server that answers 404 or 405 for the Home sections is asked once per session (per server, user and version) instead of on every Home load. Timeouts, network errors, 401, 403 and every 5xx are asked again.
- See All's refresh back to a card reads each loaded card once and shows the collected list as it is, instead of copying it twice and scanning it for the card.

## [1.22.0] - 2026-12-24

### Added

- Season lists show up to three lines of each episode's summary, and Options on an episode has "Read Summary" for the whole text (not for an unwatched episode while Hide spoilers is on, or one without a summary).
- A person's biography cut at four lines now ends in "..." with MORE, which opens the whole text in the same panel.
- The full-text panel shows the title's tagline under its name when the server has one.
- The player controls show a short summary of what is playing under the title and details line: up to two lines, hidden with the controls, narrowed beside Playback Info, and left out when the item has none or Hide spoilers keeps an unwatched episode's back.

### Changed

- Details no longer shows Play, From Beginning or Trailer for music, photos and books, which Cove can't play. Recently Added lists films, shows, episodes, videos and collections only.
- "Add to Playlist" is no longer offered: playlists can't be opened yet.
- Reset All Settings also clears the saved Bazarr address, user name and password.
- `npm test` builds first, Node 22 to 26 is declared (`engines`, `.nvmrc`), and CI runs the monochrome UI image test. The README no longer says the rings and badges are green. PRIVACY.md notes the stored Bazarr password and the `api_key` in Emby stream addresses.

### Fixed

- Show Playback Info appears at once and stays over the controls and subtitles: the panel moves clear of them (under the title block or sleep timer, above the buttons and captions, with fewer lines if needed) and hides only under the pickers, side panels, error box and loading screen.
- Jellyfin seek previews skip tile entries with missing, zero, fractional or oversized sizes and fall back to the clock.
- A series rating asked for one profile or limit is never kept for, or acted on by, another after Who's watching? or a limit change.
- The latest deep link wins: older answers, including a late sign-in expiry, no longer open over it or replace the link held for sign-in.
- A failed "Ask who's watching" save shows the failure notice and the switch returns to the stored value.
- A malformed MediaSources list no longer stops Details or the player.
- A seek frame whose file couldn't be written is not treated as cached.
- See All no longer fades an earlier title's backdrop over the current one when the focus moves A, B, A.

## [1.21.0] - 2026-12-22

### Fixed

- Emby seek previews load from valid BIF indexes without parsing on the render thread.
- See All continues past filtered titles, stops repeated pages and ignores replies after Back.
- Library settings survive failed registry moves. Refused sign-ins stay cleared while storage recovers.
- Live updates and Now Playing sessions come only from the current connection.
- CI catches analyzer process failures and error messages on either output stream.

## [1.20.0] - 2026-12-21

### Fixed

- Details rejects malformed season lists and keeps the existing tabs when refreshed counts are invalid or out of order.
- Person pages use the initial when artwork tags are malformed and release completed record and favorite requests.

## [1.19.0] - 2026-12-21

### Added

- Search offers session-only recent selections, Clear history, wider groups and retries for failed groups.
- Library Options adds independent Favorites, A–Z, Clear and scoped Discover. Person pages show credits progressively with Retry and More.

### Fixed

- Whitespace no longer restarts a completed search. Search and Library follow title IDs across reorders.
- Clear resets grouping. Library paging handles omitted counts and repeated pages. Invalid list responses report errors.
- Limited profiles skip search history and unsafe discovery directories.

## [1.18.0] - 2026-12-21

### Added

- Details shows playback choices, focused action labels, episode resume context, numbered headings and upcoming air dates.
- Customize Home with a reversible row and banner preview, poster density and per-profile rotation.

### Changed

- Shortened the Home banner and moved movie, series and episode details over full-screen artwork. Complete seasons show watched counts. Episode stills show ratings or availability when supplied.

- Home uses compact actions, a single progress bar and row and item IDs to restore selection.
- Because You Watched uses permitted history. Clearing a saved position requires confirmation.
- Playback Info moves beside the next episode card and yields to controls and subtitle cues.

### Fixed

- Press OK on the current season after episodes load to reach Show All or the first available season action without switching seasons.

- Prevented Roku captions from appearing alongside the selected subtitle or when subtitles are Off.

## [1.17.0] - 2026-12-20

### Added

- Choose a lower quality cap when available after an early stop or repeated start timeout. Retry uses the displayed position.

### Changed

- Refreshed player controls, seek previews, audio and subtitle choices, and Playback Info.
- The compact Next episode card shows the remaining seconds, a still and episode details when available. Back to Credits dismisses the card. Autoplay can still start at the end. Back during the end countdown stops playback.

## [1.16.0] - 2026-12-20

### Added

- Press `*` on a library movie or series for watched status, Favorites, Details, Library Options and authorized item-only metadata refresh.
- Movie and Episode Details group actions and media icons in a single row on a translucent panel. Left/Right moves across the row; Down enters the next section.

### Changed

- Covered lists release artwork through their displayed cards. Opening Details and returning keeps library URLs and focus in place, including when more items arrive while browsing.
- Settings builds category controls when you open a category. The overview follows the selected background, and Remote help explains category navigation.

### Fixed

- A memory warning preserves the incoming backdrop on Home, Library and See All. Covered Details pages release both artwork layers and restore the preview until the full image is ready.
- Only card failures within ten minutes of a memory warning can trigger Home picture recovery. Diagnostics still record other image failures.
- Home reports the first visible, reachable row from launch separately from content arrival and identifies retries.

## [1.15.1] - 2026-12-20

### Fixed

- Season actions now target the season shown after rapid navigation. Reversing a preview applies a late Next Up result unless you already chose a season.
- The episode guide continues past a first page hidden by profile restrictions.
- Late sign-in checks no longer invalidate a renewed session. Quick Connect keeps its code visible while users load, and incomplete sign-in replies leave saved profiles intact.
- Discovery and sign-in show explicit server ports without displaying private URL details.
- Playback errors keep their original message and recovery selection. Audio checks stop when a stream is replaced, and Instant Replay captions follow the selected version.

## [1.15.0] - 2026-12-20

### Added

- Clear Search below the keyboard. Clearing cancels pending requests and forgets the session query.
- Open any of the nine Settings categories from an overview. Back returns to the overview.
- Measure time to the first usable Home row and log memory warnings on Roku.

### Changed

- Server selection, sign-in and Quick Connect use the current theme and larger row backgrounds.
- The episode guide follows Left and Right immediately and loads the season after a 300 ms pause. OK loads it immediately. Down opens the episodes as soon as they’re ready.
- Covered pages release card pictures sooner. Home retains up to eight banner previews.

## [1.14.0] - 2026-12-19

### Added

- Choose Navy in Settings → General → Appearance → Theme. Monochrome remains the default.

### Changed

- Cove always opens on Home.
- Down from the bar goes to Play, then to your rows.
- Home banner shows recently added movies and series by default. Choose From Home Rows to follow the focused first-row card.
- Library, Browse, See All and Favorites poster grids now fit six posters per row.
- Shared loading, empty and error panels keep placeholders out of the focus path. Retry in Search and Favorites requests only failed lists.

## [1.13.0] - 2026-12-19

### Fixed

- Fixed a stall before playback when Roku returns the item request number as a boxed integer.
- Playback now offers Try Again when the server returns missing, mismatched or unavailable item details.
- Home now shows title logos in their original colours and keeps the text title when artwork is missing or fails to load.

### Changed

- Monochrome controls and a full-width Home banner follow the focused card. Play resumes, OK opens details and Options includes Favorites.
- Up goes directly to the selected tab. Down enters a library or profile menu, or resets the page to its first card. OK on the active tab resets it too.
- Search leads the strip when enabled and opens over the current page. Back restores the caller. Details and person pages stay full screen.
- Back on the bar returns to Home. Only Back on Home with the Home tab focused exits. Selecting Home from another tab keeps focus on the bar. Removed the bar’s Options shortcut.
- Text tabs are centered separately from Search. The bar fades when browsing and previews menus after a short pause.

### Fixed

- Switching library tabs cancels Shuffle and preserves filtered paging. Backdrops follow the focused card.
- Series pages respect confirmed seasons and keep focus when changing titles.
- Fixed stale buffer indicators, seek previews for alternate versions, and late Up Next replies.
- Favorites keeps the selected row visible and opens the first populated tab after Retry. Now Playing hides empty progress fills.

## [1.12.0] - Not released separately (shipped in 1.13.0)

### Changed

- A top bar replaces the sidebar. Each profile can hide and reorder tabs and open Settings from the profile menu.
- Home features a larger banner with title artwork, Play or Resume and page dots. Outlined cards and green progress rings make it easier to find where you left off.
- Movies and Series have refreshed recommendations, a larger Browse grid and an alphabet rail.
- Details groups playback choices beside the title. The player has a white timeline, chapter marks, updated subtitle controls and episode prompts.
- Search, Favorites, Now Playing and the nine Settings tabs share the same typography and focus cues.

### Fixed

- Home keeps focus and spacing as logos load, shows time remaining on long episode captions and returns to Home when the app resumes.
- Library tabs keep their own results, and Browse can recover while shelves load.
- Details restores one focus indicator and refreshes the More menu after changes.
- Late replies no longer overwrite newer results in Search, Favorites, Now Playing, playback overlays, administration and Diagnostics.

### Removed

- The old Glass3D preview and its unused artwork. Sideloaded builds still include the monochrome gallery under Settings → About → Diagnostics.

[1.12.0]: https://github.com/ldoctoru/cove-roku/compare/v1.11.3...Development
