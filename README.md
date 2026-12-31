# Cove for Roku

Cove is a free, open-source **Emby and Jellyfin** client for Roku TVs and players: your own media server's
films, shows and libraries on a clean, full-screen TV interface. It is the TV companion to
[Cove for macOS](https://github.com/J0n4e/cove) and has a top bar designed for the Roku remote. Each profile keeps its own Home, menus and languages, a live connection keeps watched marks and Now Playing current, it follows your Jellyfin or Emby account settings, and server admins can manage the server from the TV.
Written in BrightScript / SceneGraph with the [BrighterScript](https://github.com/rokucommunity/brighterscript) tooling.
Licence: GPL-3.0, with OFL fonts; future AGPL-3.0 view-layer ports stay AGPL-3.0 (see [License](#license)).

Cove has no accounts, analytics, ads or tracking. It talks only to the servers you add (see [Privacy and security](#privacy-and-security)).

[Latest release](https://github.com/ldoctoru/cove-roku/releases/latest) · [Changelog](CHANGELOG.md)

## Documentation

Installing, every setting, troubleshooting by symptom, and how to report a problem: [docs/README.md](docs/README.md).

## Features

**Look and screenshots**

Screenshots from earlier versions may show a sidebar. Since 1.13.0, navigation runs across the top of the screen.

- **Home** opens with a shorter banner, a featured title, Play or Resume and a row of dots showing your place in the banner.
- **Movies and Series** pair recommended rows with a larger Browse grid. The selected card lifts slightly and has a white outline. White rings show resume progress, and white badges mark new, 4K or watched titles.
- **Details** keeps Play in focus when you open a title. The **Player** puts a white timeline and chapter marks above the controls.
- **Search, Favorites, Now Playing and Settings** use the same dark backgrounds, Inter lettering and white focus cues.
- Library pages show a faint picture of the focused title in the background, fading softly as you move. **Backdrop style** (Settings → General → Appearance, per profile): Dim or Off (no backdrop pictures).

**Servers and sign-in**
- Emby and Jellyfin servers, several at a time. Sign in with user name and password, or with **Quick Connect** on Jellyfin.
- **Finds servers on your home network**, so there's no address to type.
- https is tried first; a plain-http server outside your home network shows "This connection isn't encrypted" before you sign in. A sign-in stays tied to the address it was made on.

**Profiles and kids**
- **Several profiles per server** with **Who's watching?** at launch, each with its own Continue Watching and favorites, and **its own settings**: Home rows and banner, top bar tabs, library filters and names, audio and subtitle language, and subtitle style. Theme music is chosen per profile too. Servers, quality, DTS and Remote settings stay shared on the TV.
- A **PIN per profile** (only a salted hash is stored) and a **maximum rating per profile** (G, PG, PG-13, R): titles above it are hidden everywhere. PIN checks run in the background, so a wrong PIN never freezes the screen. A limited profile can't change its own limit or PINs, can't see admin tools, needs the parent PIN to hide or rename libraries, and unrated episodes follow their series' rating.

**Details**

Movies, series and episodes use full-screen artwork when enabled. Select MORE to read a long synopsis (on a person's page, a long biography); Options on an episode has Read Summary. Details shows playback choices, labels focused actions and pairs resumable episodes with time left. Upcoming episodes show air dates when available. On a movie or episode, move right through the actions to choose audio, subtitles or quality when available. On a series, use Left and Right on the season tabs, then Down to browse episodes. OK opens episode details and Play starts an available episode.

**Home**

- Press **✱ → Customize Home** or **✱ → More Options → Customize Home** on a card. Up/Down selects, Left/Right moves a row or changes a value, and OK toggles a row or selects Apply or Cancel. Back discards the draft. The preview uses loaded titles and placeholders. Apply saves to the current profile.
- Choose eight or nine posters, logos or text, and rotation off or every 9 or 15 seconds. Rotation cycles the current selection. Refresh fetches a new selection. Server layout controls row order and visibility, with library switches retained. Cove keeps its own order for fallback.
- Recently Added follows server imports. Recently Released follows premiere dates. Removing a title from Continue Watching asks before clearing its saved position.
- Use the **top bar** to search and switch pages. Reorder or hide tabs per profile. Open the profile menu for Settings or to switch profiles.
- A **banner** that shows Newest, Random Picks, Favorites (from the libraries on Home, or the whole server when none has a Home row) or titles from your rows, refreshed when Home loads or every 15 / 30 / 60 minutes.
- **Continue Watching and Next Up cards** show the title and a grey line ("S2:E3 · Name · 23m left") under the picture, with a single white progress bar for unfinished titles. Settings → Home → Card Text: Under Picture (default) or On Picture, per profile.
- Rows: Continue Watching, Next Up, Upcoming Episodes, Recently Added, Recently Released, Favorites, a row per library, and **My Media**: your libraries as wide tiles with their own artwork, like Emby. Turn rows on or off, reorder them, or use the server's Home layout, including **Emby 4.10's Home sections** (Spotlight and Dynamic Media).
- **Because You Watched** rows (off by default, 1 to 3 rows) from the server's recommendations.
- A **See All** card at the end of every row opens the whole list as a grid.
- **New episodes:** a notice when a show you follow (a favorite, or one you've started) gets a new episode, and a **New** entry in the menu that lists them, with Mark All as Read. Settings → Home: My Shows, Everything or Off.
- A library's Home row, My Media tile and top bar entry are all set separately.
- **Uses your server account's settings** until you change them in Cove: subtitle language and mode (Always, Only Forced, None, Smart), autoplay of the next episode, Hide played in latest, and libraries left out of Latest. Settings shows where each value comes from ("from your Jellyfin account"). On Jellyfin, audio starts in the track the server picks for you (Original Language, tracks remembered per title).

**Libraries and pages**
- On a movie or series in Browse or Recommended, press **\*** for watched status, Favorites, admin metadata refresh or Details. Whole-series watched changes require confirmation. Back or **\*** cancels. Choose **Library Options** for Shuffle, Sort, Filters, A–Z, Clear, Discover (where available) and More in Browse or the tabs in Recommended.
- **Search** starts after two trimmed characters. Right moves to results, Left returns to the keyboard. Down reaches Clear. Move right from Clear for All groups or Retry on partial results. Back from All groups returns to that button. Play still acts on the focused title.
- **Recent searches** appear beside an empty keyboard. Press Right, then Up or Down and OK to reuse a term or clear history, including recall. Only selected results add to the four recent terms per server and profile. Recall and history stay in memory until exit. Removing a profile, signing out or changing a rating policy clears session history. Limited profiles have no history or Search directories for people and collections.
- **Library Options** combines watch status with Favorites. A–Z filters by prefix (choose # for names before A). Clear removes filters and grouping while retaining the library, sort and direction. Discover offers genres in the current library and Collections in movie libraries. Details genre and studio links search across libraries. Release dates, source width, minimum score and studio directories await verified server support.
- **People** show Movies and Shows as they arrive. Retry a failed row or select More at the end of a full selection to browse all available credits of that type. Back returns to the person. A refreshed list follows the same title when loaded, otherwise the nearest available position. Deep library returns initially load at most 420 cards.
- Libraries with sort, order, genre, A-Z and show filters (remembered per library), Collections, Shuffle, page jumps with Rewind / Fast Forward, Favorites in sections, Now Playing, Search in rows, and actor pages.
- **Movie, series and episode pages** with a big background picture, title logo, info line (★ score, critics' score, year or air date, runtime, rating, genres, Ends at), and **Audio** and **Subtitles** choices right on the page.
- Buttons: **Play / Resume**, From Beginning, Trailer, Watched, Favorite and **⋯ More** (Add to Collection, Add to Playlist, Playback Info, Quality / Version, Go to Collection / Series / Season, Refresh Metadata for admins). On a collection, **Play Collection** plays its films back to back, in order; the ▶ key on a collection card does the same. Play is always focused when a page opens or you come back to it.
- **About** starts with the key facts ("4K · HDR10 · Dolby Atmos 7.1 · 58 GB"), lists up to 3 subtitles then "+N more", and shows the file's format, size and date added; the file path only for admins. On a collection, Play resumes the film you started, watched or not.
- Progress with the time remaining, tagline, description and Director; seasons and episodes, Cast & Crew, More Like This, Extras, collections, media info and chapters, and Hide spoilers.
- **For server admins:** **Manage Server** (Settings → Connect → Administration: server version and active streams, Scan All Libraries, scheduled tasks with Run / Stop, Restart Server), **Watch Activity** (⋯ More on a film, episode or series: who watched it, how far, when), and **Items without Poster / Backdrop** on library pages, with Refresh per title or **Refresh All Missing**. On Jellyfin, Manage Server also says when seek thumbnails (trickplay) or skip markers are missing.

**Playback**
- Direct Play whenever the Roku can, otherwise the server converts; the server is told the real play method. **MKV files start as a stream** (the server repackages them, video and audio copied, HDR kept), so they start in 1–3 seconds instead of 7–8 on Roku OS 16; Settings → Playback → MKV Files turns it off. The device profile comes from what the Roku reports (4K, HDR10, HLG, Dolby Vision, HEVC, audio formats).
- Player controls in one block at the bottom: timeline with thumbnails, hold-to-seek and Fast Forward / Rewind runs, previous / next episode, jump buttons, episodes, audio, subtitles, quality, chapters, playback speed, "Ends at" and playback info.
- Subtitles drawn by Cove in your style (or the Roku's caption style), with subtitle delay and always load my language. External subtitle files come first and load in pieces, so they start quickly; subtitles added on the server appear without reopening. A series' subtitle language is used from every start (details page, Home card, next episode), and subtitles stay in sync after pause, seek or buffering.
- **Next episode** shows the time left, episode details and a thumbnail when available. During credits, Left/Right moves between **Play Now** and **Back to Credits** while the timer runs. OK selects, Play starts the next episode and Back dismisses the card. If the episode finishes with the card visible, autoplay can advance immediately. After dismissal a new countdown can appear at the end. Press Back then to stop, or OK/Play to continue. With autoplay enabled and countdown Off, playback can advance at the end without a countdown.
- Skip intro / recap / credits per segment (Ask, Skip automatically or Don't show), also found from **chapter names** (Intro, Recap, Credits...) when the server has no markers, Are you still watching? (episodes only), sleep timer, Cinema Mode, and search and download subtitles from the player.
- Switching the audio track during Direct Play changes it in place where the Roku can, instead of restarting. Start quality for home network and internet, preferred audio, DTS passthrough, and rewind on resume. After an early stop or repeated start timeout, **Choose quality** retries from the displayed time when a lower bitrate cap is available. Back cancels the choice. Other recovery options include **Try Again** and, for burned-in subtitles, **Play Without Subtitles**.
- **Audio settings** (Settings → Playback → Audio) for TV speakers, soundbars and receivers; the video isn't converted for them:
  - **Audio Output**: Auto, Stereo 2.0, Surround 5.1 or Surround 7.1. With Stereo 2.0 the server mixes surround tracks down to stereo, which helps when voices are too quiet on TV speakers.
  - **Stereo Processing**: Auto, Prefer Device (the Roku or your equipment mixes the original track) or Prefer Server.
  - **Prefer Native Stereo Track** (off, per profile): starts the file's own stereo track in the same language.
  - **Audio Compatibility Fallback** (on): when the Roku can't decode a track, only the audio is converted first, then the video too.
  - Details, examples and limits (no night mode or dialogue enhancement): [docs/audio-management.md](docs/audio-management.md).
- **Subtitles (Bazarr)**: with your Bazarr server set up in Settings → Connect → Bazarr (https address, Bazarr's Basic authentication user name and password, Test Connection), the player's Subtitles menu and a film's or episode's ⋯ More find the title in Bazarr, search its providers in a language and download a subtitle, or translate one of the title's subtitle files to another language. The new subtitle joins the Subtitles list once the server has added it.
- **Theme music** (off by default): the server's theme song plays while a show's (or movie's) page is open.

**Settings**
- Same format as Cove for Mac: tabs across the top (General, Home, Libraries, Subtitles, Playback, Connect, Profiles, Remote, About) and sections with the label on the left and the value on the right.
- **What's New** after an update, and again from Settings → About.
- **Diagnostics** (Settings → About): version, Roku model, server, the last play method and Cove's latest log lines, for a photo instead of a debug console.
- **Playback Info** starts with the title ("Show · S1:E3 · Name") and says why the server converts, if it does. For the audio it keeps apart the source, what was requested, what the server reports as delivered (or Unknown) and the Roku's reported output.

**Roku integration**
- A **live connection** to the server (Roku OS 16 and later; otherwise Cove checks every few seconds as before): a title watched or favourited on another device updates its card in place without reloading Home, new titles refresh Recently Added, and Now Playing updates live without polling.
- Instant Resume, Roku Search deep links, and voice and transport controls ("pause", "skip forward 30 seconds", Instant Replay).
- The **Audio Guide** reads Cove's own buttons, cards, settings and player controls.

## Requirements

- **A media server** the Roku can reach: **Emby Server 4.8 or later**, or **Jellyfin 10.8 or later**. Cove uses the Jellyfin 10.9+ routes and falls back to the older ones. Older servers may work but aren't supported.
- **A Roku player or TV** with a current Roku OS. The interface is drawn at 1920×1080 (FHD), and the Roku scales it for 720p TVs. 4K, HDR and Dolby Vision depend on the model and the TV; Cove asks the Roku what it can play.
- Developed and tested on a **Roku Streambar 9102X** (Roku OS 16).

## Install

Cove isn't in the Roku Streaming Store yet. Until it is, install it as a developer app ("sideloading"):

1. **Enable developer mode** (once): on the Roku remote press **Home ×3, Up ×2, Right, Left, Right, Left, Right**.
   Accept the agreement, set a password and let the Roku restart. It shows its address, e.g. `http://192.168.1.50`.
2. Download `cove-roku.zip` and `SHA256SUMS.txt` from the [latest release](https://github.com/ldoctoru/cove-roku/releases/latest)
   and check the zip: `sha256sum -c SHA256SUMS.txt` (macOS: `shasum -a 256 -c SHA256SUMS.txt`).
3. On a computer on the same network, open `http://<roku-ip>`, sign in as `rokudev` with your password, choose **Upload**,
   pick the zip and press **Install with zip**. Cove starts and stays installed until another developer build replaces it.

**First start:** Cove looks for servers on your network, or you choose **Add a server** and type its address
(`192.168.1.20:8096`, `https://media.example.com`). Sign in, or use Quick Connect on Jellyfin. When a server has 2 or more
profiles, **Who's watching?** opens at launch. Add profiles, PINs and rating limits in **Settings → Profiles**.

## Privacy and security

- [Privacy Policy](PRIVACY.md): what Cove stores on the Roku (servers, sign-in tokens, profiles, settings) and what it sends to your server.
- [Security Policy](SECURITY.md): how to report a vulnerability privately, and how to verify a release.
- [Terms of Use](TERMS.md).

## Build from source

You need Node.js 22 (as in CI) and npm.

```sh
npm ci
npm run build        # bslint + BrighterScript compile + package → out/cove-roku.zip, then check-shadowing and
                     # check-firmware-syntax
npm test             # unit tests on the build output (run npm run build first)
npm run lint         # checks only, no package
ROKU_HOST=192.168.1.50 ROKU_PASSWORD=... npm run deploy   # build and sideload to your Roku
```

Debug console: `telnet <roku-ip> 8085` (Cove's `Cove:` log lines, BrightScript errors and crashes). Sign-in tokens
are hidden from the log.

### Scripts

- **`scripts/check-shadowing.js`** runs after `bsc` as part of `npm run build`. It fails when a namespace function's
  name is used as a value in `build/staging`. BrighterScript emits that when a parameter or local shadows a sibling
  namespace function, and it crashes on the Roku with "Type Mismatch" without any compile error. The check matches
  every `Namespace_fn` not followed by `(`, including inside strings and after code on a line. So it can report a
  false positive but not miss a real one: rename the local.
- **`scripts/set-version.js`**: `node scripts/set-version.js 1.0.1` writes the version into `package.json`,
  `package-lock.json` and `src/manifest` (the version PR). In CI on a tag, `--tag vX.Y.Z RUN` fails unless the tag
  equals the `package.json` version, then stamps `build_version` = patch × 1000 + (run number mod 1000), which stays
  at or below 65535. See [RELEASING.md](RELEASING.md).
- **`scripts/make-ui-assets.py`** draws the UI images in `src/images/ui` (9-patches, masks, gradients, icons).
  Use the pinned Pillow: `python3 -m venv .venv && .venv/bin/pip install -r scripts/requirements.txt`, then
  `.venv/bin/python scripts/make-ui-assets.py` (`npm run assets` with that Python first on PATH). `--check` only compares,
  `--font PATH` and `--out DIR` override the defaults. It draws into a temporary folder, then writes new and changed files
  and deletes the ones it no longer makes, except the hand-made lock and two critic icons listed in `HAND_MADE`. The label
  font is the vendored DejaVu Sans Bold 2.37 (`scripts/fonts`, free licence in `LICENSE-DejaVu.txt`). CI regenerates
  the images and fails if they differ from the committed ones.
- **`scripts/make-channel-icons.py`** draws the channel icons, the splash screens and `logo.png` in `src/images`, with the
  same pinned Pillow and the app's own Inter Bold (`src/fonts`).
- **`scripts/deploy.js`** sideloads `out/cove-roku.zip` to `ROKU_HOST` (`npm run deploy`).

### Tests

`npm test` runs two sets of tests (CI runs it on every PR):
- **BrightScript unit tests** (`tests/run.js`: `tests/brs/*.test.brs`) on the compiled
  output in `build/staging/source`, in the Node
  BrightScript interpreter [`@rokucommunity/brs`](https://github.com/rokucommunity/brs). They cover the pure helpers
  (Ratings, HomeLayout, NavPrefs, Subs, Util, Pins, DetailsHead, MissingArt, Bazarr and more). `tests/brs-mocks.js` adds an
  in-memory `roRegistrySection` and an `roEVPDigest` based on Node's crypto, and gives `roRegex.replaceAll` Roku's `\1`
  back-references. Each `sub test_*()` in a test file runs in order, with the `t_eq` / `t_ok` asserts from
  `tests/brs/assert.brs`. `node tests/run.js util` runs one file. A file fails when it has no `sub test_<name>()`
  case, a `test*` sub or function of another form (at a line start or after a `:` separator), or no assertion at
  all.
- **Node tests** (`node --test tests/scripts/*.test.js`): the scripts (set-version,
  check-shadowing, check-firmware-syntax, convert-cove-prints), the test runner itself, the channel-icon test, the
  RELEASING.md provenance step (the attestation's source commit is the peeled release tag) and the
  **component harnesses**. A harness takes named subs from the deployed component code in `build/staging/components`
  and runs them in the interpreter with a stub file from `tests/brs/` (Main, fakes for the rest of the screen, the
  cases): MainScene (profile and server selection, address moves, the parent-PIN lock), PlayerScreen (failed stop,
  subtitle reload, the subtitle answer → clock → drawing path with Video state/position callbacks), the real
  SubtitleLayer node, and
  Home, Library, See All, Search, Now Playing, the Home/Notices/Shuffle Tasks (paging, refresh, stale answers), and
  Bazarr (the BazarrTask sign-in and requests with fixture answers, the Subtitles (Bazarr) steps, the player's
  entry point).
- **Channel icon test** (`tests/scripts/test_channel_icons.py`): the committed `src/images/icon_focus_*`, `splash_*` and
  `logo.png` must be what `scripts/make-channel-icons.py` draws: flat, without colour, on black, with the icons centred in
  the safe area. It needs the pinned Pillow
  (`python3 -m unittest discover -s tests/scripts -p test_channel_icons.py`); `npm test` runs it when that Pillow is
  there and otherwise reports it as skipped with the reason. CI's `ui-assets` job always runs it.

Not covered: anything that needs a Roku. The harnesses don't run whole screens: the SceneGraph render thread, focus
and key handling, real Video playback and its observers firing, timers, Tasks and the network are stubbed; screen
layout, remote navigation and playback on Emby and Jellyfin are checked by hand on a Roku (Streambar 9102X).

### Layout

```
src/manifest              app metadata; the version comes from the version PR (scripts/set-version.js), CI adds the build number on tags
src/source/               main.bs (entry point) and the shared namespaces (Api, Items, Playback, Subs, Ratings, Pins, Servers, Prefs, ...)
src/components/           SceneGraph components (.xml + .bs): MainScene, home, details, library, player, settings, tasks, ...
src/images/               icons, splash, logo (scripts/make-channel-icons.py); ui/ is generated by scripts/make-ui-assets.py
scripts/                  build, version, asset and deploy helpers (see Scripts)
tests/                    unit tests (npm test)
.github/workflows/        CI: build, tests, Roku Static Channel Analysis, UI assets and channel icon checks, releases
```

## Contributing

- `Development` is the default branch and it is protected. Open a pull request into `Development` from a feature
  branch. The `build` check (bslint, compile, unit tests, Roku Static Channel Analysis) must pass.
- Run `npm run build && npm test` before pushing. Follow bslint's style, and don't name a parameter or local like a
  namespace (`items` next to `Items`) or like a namespace function.
- Releases go `Development` → `main` → a `vX.Y.Z` tag: see [RELEASING.md](RELEASING.md).
- Report security problems privately (see [SECURITY.md](SECURITY.md)), not in a public issue.

## Credits

- Original project: [J0n4e/cove](https://github.com/J0n4e/cove), an Emby media player for macOS. Cove for Roku follows its
  design and server logic; no Swift code is used.
- DejaVu fonts (used only at build time, for generated icons): see `scripts/fonts/LICENSE-DejaVu.txt`.
- Monochrome tvOS-style look: follows the design spec of [Silo Roku](https://github.com/Silo-Server/silo-roku)
  (AGPL-3.0, commit c3223d5). See [NOTICE](NOTICE).
- Inter 4.1 fonts (`src/fonts`, SIL Open Font License 1.1): see `src/fonts/OFL.txt` and `src/fonts/SOURCE`.

## License

Cove for Roku is GPL-3.0, the same licence as the original Cove project. See [LICENSE](LICENSE).

- The current code contains no AGPL-3.0 code from [Silo Roku](https://github.com/Silo-Server/silo-roku): the
  design tokens and generated images are written for Cove from its published spec values.
- Future view-layer ports from Silo Roku (commit c3223d5), where present, stay AGPL-3.0. Each one says
  `Adapted from Silo Roku (AGPL-3.0)` in its header. GPL-3.0 section 13 allows this combination, and the
  AGPL-3.0 section 13 network source obligation then applies to the combined work as a whole, not only to those
  files. The combined work is distributed with its complete source (this repository).
- The Inter fonts in `src/fonts` are under the SIL Open Font License 1.1 (`src/fonts/OFL.txt`).
- The Silo name, logo and wordmark are trademarks. They are not covered by these licences, and Cove does not use
  them.

[NOTICE](NOTICE) lists what is adapted and where it comes from.
