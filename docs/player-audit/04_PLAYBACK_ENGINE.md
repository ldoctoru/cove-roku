# 04 Playback engine

Cove for Roku, snapshot Development 0efe1d0 (v1.24.0), audit date 2026-12-30. Static audit: no device, no live server.
Source: worker A (read PlayerScreen.bs in full for engine paths). Line numbers refer to src/ of the snapshot. Consolidator re-read: onState 1710, resetState 228-336, watchdog 1764/1871-1873, errorAction, seekBy, togglePause, seekToChapter, playEpisode, reportFailedStop.

## 1. There is no single state variable

Player state is implied by combinations of: Video node `state` (none/buffering/playing/paused/stopped/finished/error), m.started, m.closing, m.failed, m.playTask, m.errorBox.visible, m.upNext.visible, m.still.visible, m.seekTarget, m.subJump, m.waitItem/waitUser/waitIntros. This is the structural reason for PLAYER-001 and PLAYER-014 (a flag that resetState does not reset) and a contributor to PLAYER-070.

| Cove state | Condition (code) |
|---|---|
| idle | after resetState (228-336), before begin data arrives |
| loading | m.waitItem/waitUser/waitIntros (begin 381-388), watchdog 45 s armed (383) |
| requesting-stream | m.playTask <> invalid (start 928-935); NO watchdog armed (stopped at 463) |
| buffering(start) | Video buffering, m.started=false; watchdog armed at onStream 1047-48 |
| playing | Video playing, m.started=true (onState 1761-1777) |
| paused | Video paused (onState 1793) |
| buffering(mid) | Video buffering, m.started=true -> showLoading 1722; NO watchdog (PLAYER-028) |
| seeking | m.seekTarget >= 0 (pending 0.8 s, seekBy 3586-3590) or m.subJump <> invalid (noteJump 1205) |
| stopping | m.closing=true (close 3989) until closeTimer 0.3 s -> finish 4042 |
| finished | Video finished -> onFinished 2359 (Up Next card, m.cardMode) or close |
| error | m.errorBox.visible (showPlayError 1932); onState ignores everything (1710) |
| recovering | retryConverted 2083 / restartAt 2985 / errorFallback 2067: m.started=false, new PlayTask in flight |

## 2. State transition diagram (Mermaid, worker A)

```mermaid
stateDiagram-v2
    [*] --> idle: init 20 / begin 339 (resetState 228)
    idle --> loading: begin 376-395 (showLoading, watchdog 383)
    loading --> error: info!=200 / watchdog item (472, 1880)
    loading --> requestingStream: startWhenReady 460 -> onInfo 637 -> start 896
    requestingStream --> bufferingStart: onStream 1005 (content set, control=play 1069, watchdog 1048)
    requestingStream --> recovering: onPlayError nostream, nextStartMode (1648-1655)
    requestingStream --> error: onPlayError http (1660)
    bufferingStart --> playing: Video playing, first frame (1768)
    bufferingStart --> recovering: watchdog 45 s -> retryConverted (1886) / video error -> errorFallback (1821)
    bufferingStart --> error: watchdog after retry (1891) / error after convert (1824)
    playing --> paused: pause key / picker (3225, 2702)
    paused --> playing: resumeVideo 2751
    playing --> bufferingMid: Video buffering (1722)
    bufferingMid --> playing: Video playing
    playing --> seeking: seekBy/holdSeek/jumpStreakSeek 3576-3698
    seeking --> playing: applySeek 3701 (video.seek) / Back cancels (3104)
    playing --> recovering: video error, first -> same restartAt (2070)
    recovering --> requestingStream: start 896 (m.started=false)
    playing --> finished: Video finished (1795) -> onFinished 2359
    finished --> requestingStream: autoPlayNext 2594 -> playEpisode 2633 -> item set -> begin
    finished --> stopping: close(duration) 2416 / Back on card
    playing --> stopping: Back leavePlayer 5252 / close 3987
    paused --> stopping: Back
    error --> stopping: Back (3039)
    error --> recovering: retryFromPanel 2022
    error --> requestingStream: voice/transport next (5137/5143) - PLAYER-001 (panel stays visible)
    stopping --> [*]: closeTimer 0.3 s -> finish 4042 -> done -> MainScene.onPlayerDone 1215
```

The `error --> requestingStream` edge is the defect path of PLAYER-001 (consolidator addition to worker A's diagram).

## 3. Error-fallback chain (verified from code by worker A; errorAction re-read by consolidator)

- Stream request phase (onPlayError 1639): errorKind="nostream" -> Playback.nextStartMode(reqMode, burns): direct -> remux -> convert -> remux; ONE automatic retry per title (m.nsRetried, 1651); then panel why="nostream". HTTP failure -> panel why="PlaybackInfo".
- Video error (onVideoError 1813 -> errorFallback 2067 -> Playback.errorAction): started & !sameRetried -> `same` (restartAt, once); else !retried -> `convert` (retryConverted, once); else panel. Counters never decay (PLAYER-010).
- Watchdog (onWatchdog 1871): item-load -> panel "item"; no start -> retryConverted once -> panel "no start". Not active after the first frame (PLAYER-028).
- Panel retryFromPanel 2022: item -> begin; others -> convert (or nextStartMode for nostream, reqMode for PlaybackInfo) via startInMode.
- convertMemo is per player instance (not persisted): a title needing conversion repeats its failing first request on every new Play (PLAYER-029).
- Termination: nsRetried, sameRetried, retried are reset only in resetState (275-282) and restartAt (3007) / nosubs (2042); no infinite loop found.

## 4. Verified-OK checklist (worker A, no defect)

- Stale PlayTask answers (isSameNode 1008, 1641; orphan conversions ended 979-1003); stale info/episodes replies (visitGen + PlayerLook.ownedAnswer 4167, 4183; segments by itemId 4185).
- Duplicate observers: one-time registrations in init; Picker/recovery picker unobserved on close (2719-2720, 1998-1999).
- Timers: all stopped in close() 3991-4006; resetState stops startDiag/notice/countdown/watchdog/thumb/method. Not stopped by resetState: progressTimer, hideTimer, holdTimer, replayTimer, audioCheckTimer (harmless per worker A).
- Double Stopped: single gate m.stopReported (4100-4106), cleared only by a new session (1038).
- Watched marking: needsPlayedMark (Playback.bs:1172) only for credits < 90 %; Back before first frame / from the error panel never marks (4021); intros never reported (4097).
- Time conversion: ticks -> LongInteger 10,000,000 (Playback.bs:787-797); no Int overflow in the report path (see also PLAYER-018 for truncation).
- Hold/jump seek clamped to d-5 and >= 0 (3584-3585; but see PLAYER-023 for the short-media order and PLAYER-017 for chapters), dropped before first frame (3706), cancelled by title change (seekTarget=-1 in resetState 252), hold capped at 20 s (3642).

## 5. Engine findings

| Final ID | Title | Severity | Status | Verified |
|---|---|---|---|---|
| PLAYER-001 | Error panel survives a title switch started by voice/transport next/skip; new title plays blind | P2 | confirmed | yes |
| PLAYER-010 | Second isolated mid-film network blip forces a server transcode for the rest of the session (retry counters never decay) | P3 | confirmed | yes |
| PLAYER-011 | No differentiated handling of 403/404/429/5xx on stream start; 403 can trigger a re-sign-in check | P3 | confirmed | partly |
| PLAYER-014 | m.pausedByPicker is not reset between titles | P4 | confirmed | yes |
| PLAYER-015 | onKeyEvent has no m.closing guard: a key in the 0.3 s close window can start another title | P4 | confirmed | partly |
| PLAYER-016 | Play/OK cannot pause while the Video node is buffering | P4 | confirmed | yes |
| PLAYER-017 | seekToChapter does not clamp the target (Left/Right and chapter-nav do) | P4 | confirmed | yes |
| PLAYER-023 | seekBy clamp order gives a negative target on media shorter than 5 s | P4 | confirmed | yes |
| PLAYER-028 | No stall watchdog after the first frame (and none during the PlayTask request except the 30 s HTTP timeout) | P3 | risk | yes |
| PLAYER-044 | Early-end heuristic reads the subtitle clock (m.subPos) | P4 | risk | no |
| PLAYER-045 | playEpisode leaves m.started=true and progressTimer running until the queued begin runs | P4 | risk | no |
| PLAYER-057 | Video 'stopping' state (OS 12.5+) is not modelled; restart relies on timing | P4 | risk | no |
