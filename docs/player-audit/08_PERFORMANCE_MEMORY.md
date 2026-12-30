# 08 Performance and memory

Cove for Roku, snapshot Development 0efe1d0 (v1.24.0), audit date 2026-12-30. Static audit: no device, no live server.

## 1. Measured vs estimated

**Measured (executed):** only `npm run lint` and `npm run build` (static analysis/packaging: exit 0, 0 diagnostics) and the brs/node test suites (see 15_VALIDATION_RESULTS.md). The node suite wall time (618 s) is the only timing figure and concerns the test harness, not the app.

**Nothing about runtime performance or memory on a Roku was measured.** Every size/time figure below is `[estimated]` by the workers from code and must not be quoted as a measurement.

| Statement | Class | Source |
|---|---|---|
| lint: bsc + bslint 0 diagnostics | MEASURED (executed) | worker D and E baseline; worker F exit 0 |
| Extra item GET at first frame: tens-hundreds of ms of server time, one extra TLS handshake | [estimated] | D-001 -> PLAYER-026 |
| BIF tmp: files: 2 h @ 10 s = 720 files x 10-30 KB = ~7-20 MB; render-thread flash read+write per preview step | [estimated] | D-002 -> PLAYER-012 |
| Jellyfin tile sheet 3200x1800 ~ 23 MB decoded RGBA | [estimated] | D-009 -> PLAYER-040 |
| Per request new roUrlTransfer + TLS handshake 100-400 ms WAN | [estimated] | D-010 -> PLAYER-054 |
| 2 h playback ~ 720 progress-report Task creations | [estimated from code] | D-012 -> PLAYER-055 |
| Log: bursts ~30-40 lines at start, ~5 per seek/state change | [estimated] | D-015 -> PLAYER-056 |
| Subtitle cue list: 3 h anime ~ 3-6 k cues, a few hundred KB | [estimated] | D-013 -> PLAYER-053 |
| BIF download 8 s after first frame; sub piece in parallel with control=play | code fact (not timed) | worker D positives |

## 2. Facts established from code (worker D)

- Observers: 64 observeField / 14 unobserveField in PlayerScreen.bs; most on the player's own children and die with the node; cross-node ones are tasks and pickers. close() unobserves nothing; MainScene.pop() removes the node.
- Timers: close() stops 12; pbTimer and sleepTimer are not in the list (PLAYER-061; consolidator: refreshPlaybackInfo stops pbTimer itself when m.closing).
- Log ring 200 lines; tasks batch 20 lines / 0.5 s; steady-state lines are throttled (SubSync.segLine <= 1/30 s after the first 2; cueLine >= 2 s gap when drift > 0.25 s else 2 min).
- Existing memory instrumentation in the app: roAppMemoryMonitor (main.bs:35-41, warning events 80/85/90/95 %), periodic 'Cove: memory' line every 300 s (PicMem.tickSecs), fallback EnableLowGeneralMemoryEvent (main.bs:43-46), Diagnostics screen shows KB available / % of limit (DiagnosticsScreen.bs:209-217). GetMemoryLevel is not used anywhere; PicMem.bs:79 says texture count is only on telnet 8080 r2d2_bitmaps; no port-8085 `free` command is used in code (existence on a given firmware unverified).
- m.global state across openings is bounded: subCache/subCacheOrder (<= 8 files), subFileSeq, lastPlay, apiLegacyOrigins, picGate.epoch. convertMemo and bufSessions are per instance.
- Positive observations: BIF download deferred 8 s after first frame and cancelled on Back; trickplay fetched lazily; all network I/O in Task threads (ParseJson, SRT parse, readBif off the render thread); every ApiTask request has a timeout (15 s default, PlaybackInfo 30 s, BIF 60 s, subtitle piece 120 s); watchdog 45 s; bounded error ladder; picGate epoch bump on openPlayer releases picture buffers; releasePreview clears the trickplay texture.

## 3. Memory and resource findings

| Final ID | Title | Severity | Status | Evidence class |
|---|---|---|---|---|
| PLAYER-012 | Seek-preview (BIF) frame files are unbounded and written synchronously on the render thread | P3 | confirmed | static; unmeasured |
| PLAYER-024 | Small unbounded per-player collections (bufSessions, orphans, finished fire-tasks) | P4 | confirmed | static; unmeasured |
| PLAYER-026 | Duplicate full item fetch right after the first frame (checkStreams 'start') | P4 | confirmed | static; unmeasured |
| PLAYER-040 | Jellyfin trickplay tile image may be a very large texture on HD Rokus | P3 | risk | static; unmeasured |
| PLAYER-041 | Closed player kept alive by in-flight tasks (up to 120 s) | P3 | risk | static; unmeasured |
| PLAYER-042 | Playback Info refresh allocates Font/Label nodes every 1.5 s even when the panel is hidden | P3 | risk | static; unmeasured |
| PLAYER-046 | Synchronous work on the render thread at each title start (DeviceCaps.get, 8 registry reads, roDeviceInfo diagnostics, DeleteFile loops) | P4 | risk | static; unmeasured |
| PLAYER-053 | No cap on subtitle cue count or download size; whole list copied thread->render | P4 | risk | static; unmeasured |
| PLAYER-054 | Sequential start chain adds round trips before the first frame | P4 | risk | static; unmeasured |
| PLAYER-055 | A new Task node + thread + connection per progress report (2 h ~ 720 tasks) | P4 | risk | static; unmeasured |
| PLAYER-056 | Log.line cost per line (redact regexes + roDateTime + print + cross-thread write) | P4 | risk | static; unmeasured |

What persists across 50 openings (worker D's answer, code only): nothing unbounded found; a few small per-instance collections (PLAYER-024) and, on a slow link, players pinned by in-flight tasks for up to 120 s (PLAYER-041, unverified).

## 4. Stress-test design (NOT EXECUTED; no device available; do not run on devices from this audit)

**Setup.** Sideload a build with Diagnostics visible; telnet 8085 for the BrightScript console (Cove lines incl. 'Cove: memory' every 300 s and 'Cove: player <ms> <step>' playerMark lines); 8080 `r2d2_bitmaps` for texture memory (as referenced in PicMem.bs); `sgnodes roots|all` on 8085 to count nodes; ECP `query/app-state`. Verify per firmware whether a `free`/`chanperf` command exists before relying on it. In-app: Settings -> About -> Diagnostics (available memory, % of limit, registry space).

**What to measure at baseline / after / peak for every scenario:** KB available, % of limit, texture bytes, node count, tmp: file count, first-frame ms (playerMark), memory-warning events (80/85/90/95 %), log lines/min, Task creations, server session count and active encodings, number of Stopped reports vs sessions. Baseline = Home idle; after = Home idle + 30 s settle.

| Scenario | Steps | Measure | Pass criterion (proposed, not yet validated) |
|---|---|---|---|
| 50 openings | Details -> Play -> first frame -> Back x 50 (Emby and Jellyfin); variant with Back at 2 s | KB avail and % limit after each 10; node count; tmp: files; first-frame ms trend; 'memory low' events | avail drift < 3 MB; node count flat; tmp: <= 8 sub files + 0 BIF; first-frame ms not growing |
| 100 seeks | 2 h film, alternating hold-FF scrubs and +-10/30 s jumps | tmp: file count (PLAYER-012), texture bytes at preview, subtick late lines, memory level; Jellyfin tile boundary crossings (PLAYER-040) | no warning event; tmp: files <= cap |
| 50 pause/resume | pause 5 s / resume | Progress+Ping report count, 'Cove: video' state lines, loader state, subtitle clock re-anchor | one report per transition, no stuck loader |
| 30 subtitle changes | cycle Off/text/other/burned | Task nodes live, subCache <= 8, restart count for burn-in, RAM | cache <= 8, no growth |
| 30 audio changes | in-place vs restart | restarts, new PlaySessionIds, convertMemo keys (log), stop-report count = session count | no duplicate Stopped |
| 20 episode transitions | Up Next auto, Next button, Episodes panel | first-frame ms each; pending/orphans; BIF files from the previous episode deleted; KB avail | flat memory, tmp: only the current BIF |
| 2 h playback | Direct Play + one transcode run; Wi-Fi and Ethernet; controlled network drop (30 s, 3 min) mid-run | KB avail every 300 s, Task creations (~720 expected [estimated]), log lines/min, CPU via 8085 chanperf if available | avail drift < 5 MB; no memory-warning; recovery as traced (PLAYER-010, PLAYER-028) |

Low-end targets: an HD-only Roku Express/LT-class device and one 4K stick; run each scenario on both. Also inject server faults (403/404/429/503 via reverse proxy, malformed JSON, 1 MB+ playlist) to exercise 09_NETWORK_RECOVERY.md. Thresholds above are proposals from worker D, not measured limits.

## 5. Top performance improvements

See 01_EXECUTIVE_SUMMARY.md section 4 (ranked list).
