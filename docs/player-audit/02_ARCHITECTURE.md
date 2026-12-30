# 02 Architecture

Cove for Roku, snapshot Development 0efe1d0 (v1.24.0), audit date 2026-12-30. Static audit: no device, no live server.
Sources: worker F (metrics, diagrams, dead code, debt), worker A (lifecycle trace). Dependency claims were 'not machine-verified beyond reading imports' (worker F).

## 1. Metrics (worker F, wc -l / grep)

| Metric | Value |
|---|---|
| Player-related source files inspected (worker F's count) | 25 (components/player 6 .bs + 6 .xml = 12; tasks PlayTask/ApiTask/CapsTask = 3; source Playback, MediaInfo, Tracks, DeviceCaps, Subs, SubSync, Api, PlayerLook, PlayerNav, QuickPlay = 10) |
| Lines in those 25 files | 11,514 |
| Files under src (whole app) / sub+function definitions in .bs | 425 / 3,151 |
| PlayerScreen.bs | 5,587 lines, 269 subs/functions, 32 m.global references, 2 try/catch |
| Longest functions (lines to next definition) | init 173, onPicked 170, playbackInfoLines 123, onKeyEvent 119, resetState 111, onState 104, onResponse 96, handleTransport 89, showPreview 85, onSubProbe 85, onSubSearch 83, onStream 74, onPosition 73, onInfo 70, begin 61 |
| Observers in PlayerScreen.bs (worker D) | 64 observeField, 14 unobserveField |
| Timers (worker D) | 11 declared in PlayerScreen.xml + pbTimer, methodTimer, audioCheckTimer, replayTimer, sleepTimer created dynamically |
| Tests | 231 files in tests/brs (90 *.test.brs, the rest scene/page harness), 853 cases; 44 node .js files in tests/scripts (+2 python) |
| TODO/FIXME/HACK in src | 0 |

## 2. Architecture (Mermaid)

```mermaid
flowchart LR
  MainScene --> PlayerScreen
  PlayerScreen --> Playback & MediaInfo & Tracks & DeviceCaps & Subs & SubSync & PlayerLook & PlayerNav & Clock & Servers & Util & Log
  PlayerScreen -- creates --> PlayTask & ApiTask
  PlayTask --> DeviceCaps & Playback & Tracks & Api
  ApiTask --> Api & Subs & Playback
  PlayerScreen --> SubtitleLayer & SubtitlePanel & ChapterPanel & PlaybackInfoOverlay & ErrorPanel
  PlayerScreen -. m.global .-> subCache & subCacheOrder & subFileSeq & lastPlay & theme
  Api --> Servers
```

No circular module dependencies were found in the imports of the player set (Playback/Tracks/Api/Subs are leaf-ish; Api -> Servers -> Util one way). Dependencies flow components -> source.

## 3. Playback lifecycle (Mermaid sequence)

```mermaid
sequenceDiagram
  participant U as User
  participant P as PlayerScreen
  participant T as PlayTask
  participant S as Server
  participant V as Video node
  U->>P: select item (item.start = resume)
  P->>T: run(itemId, options, forceTranscode)
  T->>S: POST /Items/{id}/PlaybackInfo
  S-->>T: MediaSources
  T->>T: capForcesEncode, streamFrom
  T-->>P: stream (DirectPlay/Remux/Transcode URL) or error(http|nostream)
  P->>V: content + play
  P->>S: POST /Sessions/Playing
  V-->>P: state=playing (m.started)
  loop progress timer (10 s)
    P->>S: POST /Sessions/Playing/Progress
  end
  alt video error
    P->>P: fallback: same stream, then converted retry, then error panel
  end
  U->>P: Back / end / next episode
  P->>S: POST /Sessions/Playing/Stopped (once per PlaySessionId)
  P->>S: DELETE /Videos/ActiveEncodings (Emby; Jellyfin only if Stopped fails)
  P-->>U: done=true
```

## 4. Lifecycle trace, select item to back (worker A, line numbers refer to src/ of the snapshot)

1. DetailsScreen.bs:1684-1692 builds {id,title,subtitle,start}, `m.top.play = p` (Home Play key: MainScene.bs:781-786; QuickPlay.bs:131).
2. MainScene.onPlay 1023 -> startPlayer 1032 -> openPlayer 1195: createObject("PlayerScreen"), observe `done`, push, `p.item = item` (onChange="begin", PlayerScreen.xml:21).
3. PlayerScreen.init 20-190: ~25 observers/timers, m.video observers state/position (134-135), resetState() 187, buildTools() 189.
4. begin 339: resetState 340, visitGen++ 342, rewind-on-resume 361-366, showLoading 376, watchdog start 383, user-pref GET 385, optional intros GET 388, then pre-fetched info 389-393 or requestInfo 395/588.
5. onResponse 4138 (dropped if m.closing 4150) -> startWhenReady 460 (watchdog stop 463).
6. onInfo 637: tracks, markers, chooseStartAudio 662, start subtitle 665-693, segments GET 695 (Jellyfin), episodes GET 696-699 -> startTitle 1665 -> startInMode 1701 -> start 896.
7. start 896: orphan previous PlayTask 906, `planStartAudio` 919, PlayTask created + observers + RUN 928-935. PlayTask.bs:23 POST PlaybackInfo (30 s timeout).
8. onStream 1005: stale-check 1008, m.session 1033, stopReported=false 1038, watchdog restart 1047-48, ContentNode 1050-1057, video.content 1061, loadTextSub 1066, video.control="play" 1069.
9. onState 1709: playing -> watchdog stop 1764, first frame 1768: report Playing 1776, progressTimer 1777, startMethodCheck 1779, checkStreams 1782, deferred audio 1792.
10. Steady state: onPosition 2113 (0.5 s), onProgressTimer 1838 (10 s) -> report Progress; keys onKeyEvent 3027; seekBy 3576 -> seekTimer 0.8 s -> applySeek 3701.
11. End: Video finished 1795 -> onFinished 2359 -> Up Next card + countdown, autoPlayNext 2594 -> playEpisode 2633 -> m.top.item 2673 -> step 4; or close(duration) 2416.
12. Back: onKeyEvent 3089 -> leavePlayer 5252 -> close 3987: closing=true, timers stop 3991-4006, stop position 4010, Stopped 4017, markIfWatched 4024, stopEncoding 4025, orphan PlayTask 4027, closeTimer 4031.
13. finish 4042 -> m.top.done=true -> MainScene.onPlayerDone 1215: markStale, pop 270 (detachScreen sets stopNow -> close() no-op) -> previous screen reloads.
Other exits: deep link / app suspend -> MainScene.stopPlayers 674 -> stopNow -> close(); Roku Home -> customSuspend 2406 -> stopPlayers.

```mermaid
flowchart TD
    D[DetailsScreen / Home Play key] -->|play event| MS[MainScene.onPlay 1023 -> startPlayer 1032 -> openPlayer 1195]
    MS -->|push + item set| B[PlayerScreen.begin 339 / resetState 228]
    B --> G{info + user pref + intros}
    G -->|ApiTask GET onResponse 4138| SWR[startWhenReady 460]
    SWR --> OI[onInfo 637]
    OI --> ST[startTitle 1665 -> start 896]
    ST --> PT[PlayTask: POST PlaybackInfo 30 s]
    PT -->|stream| OS[onStream 1005: video.content, control=play]
    PT -->|error nostream| FB[nextStartMode / startInMode 1701]
    PT -->|error http| ERR[showPlayError 1897]
    OS --> V((Video node))
    V -->|state| OST[onState 1709]
    V -->|position 0.5 s| OP[onPosition 2113]
    OST -->|playing first| FF[report Playing, progressTimer 10 s, watchdog stop]
    OST -->|error / watchdog 45 s| EF[errorFallback 2067: same -> convert -> panel]
    EF --> RC[restartAt 2985 / retryConverted 2083]
    RC --> ST
    EF --> ERR
    OST -->|finished| OF[onFinished 2359]
    OF -->|next + autoNext| UN[Up Next card, countdown 2420]
    UN --> PE[playEpisode 2633 -> item set -> begin]
    OF -->|else| CL
    V --> KEY[onKeyEvent 3027]
    KEY -->|Back| CL[close 3987: Stopped, markIfWatched, stopEncoding, closeTimer 0.3 s]
    KEY -->|seek| SK[seekBy -> seekTimer 0.8 s -> applySeek 3701]
    CL --> FN[finish 4042 -> done]
    FN --> DONE[MainScene.onPlayerDone 1215 -> pop -> previous screen]
```

## 5. Global and module state

m.global: subCache, subCacheOrder (<= 8 files), subFileSeq, lastPlay, theme, backdropStyle, apiLegacyOrigins, picGate.epoch (all bounded per worker D); guarded with hasField at 7 sites. Everything else lives in `m.*` of PlayerScreen (resetState is 111 lines; a missed reset is the root cause of PLAYER-001, PLAYER-014). convertMemo and bufSessions are per PlayerScreen instance (a new node per opening, so no cross-opening growth) but convertMemo is therefore also not remembered across Plays (PLAYER-029).

## 6. Dead code (worker F; name-count = 1 across 3,151 definitions; name-based, a string callFunc would be missed)

17 unreferenced: displayLang (details/DetailsScreen.bs:3518), libSummary (SettingsPages.bs:413), Subs.currentLabel (Subs.bs:357), LibGrid.placeholderCount (:69), Items.kindText (:215), Items.criticScore (:239), Items.peopleNames (:335), Admin.cachedFlag (:21), Live.userDataIds (:321), Speak.hush (:52), PicBuffer.worstCaseBytes (:45), NavUtil.rowIndexByTitle (:149), PicMem.kindOfId (:44), DeviceCaps.playbackLine (:166), Prefs.segmentSkipOf (:129), MediaInfo.runtimeText (:348), ShellNav.barBottom (:174). Player-related: Subs.currentLabel, DeviceCaps.playbackLine, MediaInfo.runtimeText. Finding: PLAYER-071.

## 7. Other debt checks (worker F)

- Hardcoded hosts in player files: none (user-address helpers in Util.bs:168-178: https then http then :8096 default port, deliberate).
- Empty catch blocks: none; try/catch in ApiTask:48 and PlayTask.
- `if x = invalid then return` guards: 40 sites in PlayerScreen; several silent (PLAYER-072).
- Naming: camelCase functions; tests named by version/ticket (PLAYER-073).
- Deprecated APIs: none flagged by bsc/bslint.
- Observer registration (~30 in init) vs removal (~8, tasks only): correctness relies on node destruction (PLAYER-070).

## 8. Existing test coverage map (worker F)

| Area | Covered by | Gap |
|---|---|---|
| Decision logic / streamFrom | playback, h264level, v187, v172, v171-speed | no AC3/DTS-specific decision case by name beyond engine131/v187; no 4K/HEVC cap boundary |
| Fallback chain | engine131 partly, player-failed-stop | onPlayError state machine (PlayerScreen 1639-2090) has no behavioural test (PLAYER-069) |
| Reporting | v185 stopReportDue, v1103, v187 encodingDeletes, player-failed-stop | report() itself, progress cadence, paused flag |
| Ticks/time | test_resumeAtOf | no boundary cases for ticks()/seconds() (PLAYER-018) |
| Track selection / language | tracks.test, v152-player, v173, serieslangs | no region codes (ro-RO, en-US, en-GB) (PLAYER-003); no eng/en audio default case |
| Subtitle parsing | subs.test, v181 (BOM, CRLF), v191 | no diacritics, no non-UTF-8, no overlapping cue case (PLAYER-039) |
| Seek | v1103 seekReady, playernav | seekBy/applySeek/chapter clamp untested (PLAYER-023, PLAYER-017) |
| Next episode | v1180-credits, details-play | countdown/Back/last-episode not tested |
| Error panel | player-failed-stop (js reads source text) | Back key flow, Try Again, Without Subtitles |
| HTTP errors | bazarr-errors, status-panel (429) | PlayTask/ApiTask 401/404/5xx and malformed JSON not tested (PLAYER-068) |
| Lifecycle | picture-lifecycle (images only) | player observer/timer cleanup untested |
| UI focus | playernav, player-look-* | error panel / picker focus stack |

Most 'player' brs tests exercise pure helper functions; PlayerScreen's 5.6k lines are mostly reached only through source-text assertions (js) and look/scene harnesses.
