# Test index

Many test files are named after the version or ticket they came with. This index finds them by area. How the two sets
run is in the main [README](../README.md#tests).

- `brs/<name>.test.brs`: unit tests of the pure namespaces, run by `node tests/run.js <name>`.
- `scripts/<name>.test.js`: Node tests and component harnesses, run by `node --test tests/scripts/<name>.test.js`.
- `fixtures/*.json`: invented server answers (no real server, user or key), read as `pkg:/fixtures/<name>.json` by the unit tests.
- `brs/*.brs` without `.test`: the stubs and cases of a harness; the first lines name the test that runs them.

New tests: name the file after the area, not the version, and put the finding or test id in the case name
(`PLAYER-T-057 ...`).

Don't build while tests run in the same checkout: both use `build/`, and the build empties `build/staging`. Use one git
worktree per parallel run.

## By area

| Area | `brs/` (`.test.brs`) | `scripts/` (`.test.js`) |
|---|---|---|
| Player: fallback chain, retries, error panel | v182-play, v183, v185, aacprofile | player-fallback, player-failed-stop |
| Player: failed server answers | http-failures | task-failures, http-failures |
| Player: reports, resume point, watched mark | playback-reports, engine131, v1103, v187 | player-reporting, player-failed-stop |
| Player: stream choice, device profile | playback, h264level, devicecaps, aacprofile, v171-speed, v172, v183, v187 | |
| Player: audio and subtitle choice | language-match, tracks, serieslangs, v173, v190-account | subtitle-owner |
| Player: audio policy (stereo, surround limits, fallback, Playback Info) | audio-policy, audio-requests | player-fallback, player-failed-stop |
| Player: subtitle parsing, clock, drawing | subs, v181, v191 | subtitle-layer, v1105-components |
| Player: controls, seeking, Up Next, look | playerlook, playernav, playerstart, playerv13, playercleanup, bif-index, v152-player, v16-player | player-look, player-guards, player-seek-clamp, player-cleanup |
| Bazarr | bazarr-auth, bazarr-entry, bazarr-errors, bazarr-match, bazarr-search, bazarr-translate | v111-bazarr |
| Home | homebanner, homelayout, home-sections, v16-home, v17-banner, v17-nav, v171-core, v18-cards, v190-home, v1180 | home-look, v1180-home, v1230-performance |
| Library, See All | library, library-item, browse-look, seeall-page, v184, v186-grouping | browse-look, v1104-components, v1220-fixes |
| Details | detailshead, detailslook, detailspreview, quickplay, summaries, v152-screens, v18-details, v186-details | details-look, guide-roadmap |
| Search, Favorites, Now Playing | searchlook | find-look, search-roadmap, v1104-components |
| Settings | setrows, settingslook, prefs, backdrop-style, v186-settings | settings-look, connect-roadmap, overview-roadmap |
| Profiles, sign-in, servers, registry | pins, servers, registry-recovery, ratings, v1103, v1104, v1106, v152-core, v16-core, v182-core | address-move, v1105-components, v1106-components |
| Navigation and shell | navpage, navprefs, navutil, shellnav | shell-bar, shell-pages, instant-resume |
| Live updates, notices | v17-answers, v17-live, v171-live | live-owner |
| Admin | missingart, v18-admin, v18fix | |
| Pictures and memory | picbuffer, v192 | picture-lifecycle, cinematic, images-roadmap, v1230-performance |
| Look, shared components | mono-tokens, ui-components | look-tokens, mono-assets, ui-components, ui-round1, status-panel |
| Diagnostics, helpers | apitiming, clock, dates, util, v17-diag, v1220 | |
| Build, release, the runner itself | | analyzer, brs-runner, channel-icons, check-firmware-syntax, check-shadowing, convert-cove-prints, licence-gate, releasing, set-version |

## Player audit scenarios

Behaviour tests for the audit's test plan (`docs/player-audit/12_TEST_PLAN.md`):

| Test ids | Where |
|---|---|
| PLAYER-T-007, -008, -009, -055 to -058, -078 | `scripts/player-fallback.test.js` |
| PLAYER-T-006, -075, -076, -077 | `scripts/task-failures.test.js` |
| PLAYER-T-070 to -074 | both |
