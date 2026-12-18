# Changelog

This project follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [1.12.1] - Unreleased

### Fixed

- Switching library tabs cancels Shuffle and preserves filtered paging. Backdrops follow the focused card.
- Series pages respect confirmed seasons and keep focus when changing titles.
- Fixed stale buffer indicators, seek previews for alternate versions, and late Up Next replies.
- Favorites keeps the selected row visible and opens the first populated tab after Retry. Now Playing hides empty progress fills.

## [1.12.0] - Unreleased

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
