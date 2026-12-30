# 15 Validation results

Cove for Roku, snapshot Development 0efe1d0 (v1.24.0), audit date 2026-12-30. Static audit: no device, no live server.

## 1. Commands actually executed (by workers, on scratch copies; snapshot untouched)

| Command | By | Exit | Result |
|---|---|---|---|
| npm run lint | worker F (also D and E as baseline) | 0 | bsc OK, 0 diagnostics |
| npm run build | worker F | 0 | bsc + check-shadowing 129 files OK + check-firmware-syntax 257 files OK; package built |
| node tests/run.js (brs suite) | worker F | 0 | 7512 checks passed, 0 failed, 90 files, 853 cases (54 source files) |
| node --test tests/scripts/*.test.js | worker F | 0 | 216 tests, 216 pass, 0 fail, 618 s (run alone) |
| node --test tests/scripts (first attempt, concurrently with npm run build) | worker F | n/a (discarded) | 99 spurious ENOENT mkdtemp failures because the build wipes build/; discarded (kept as scratch/node_run1_raced.out); the re-run alone passed. A 600 s foreground attempt was killed by the tool timeout, not by a test failure |
| python3 -I c_scripts/lang_match.py | worker C; re-run by consolidator | 0 | output quoted in 07_AUDIO_SUBTITLES.md section 3.1 |
| python3 -I c_scripts/parse_srt.py | worker C; re-run by consolidator | 0 | output quoted in 07 section 3.2 |
| python3 -I c_scripts/font_cmap.py | worker C; re-run by consolidator | 0 | output quoted in 07 section 3.3 |
| python3 -I verification script over 16_FINDINGS.csv | consolidator | see section 8 | counts printed in section 8 |

Note: worker D did not run `npm test` (it builds into the tree); worker F ran the suites on a copy at /opt/data/cache/scratch/audit-run with node_modules symlinked. The lint/build/test results describe the snapshot's own quality gates; they say nothing about on-device behaviour.

### Test scenarios (12_TEST_PLAN.md)

92 designed scenarios: 17 PASS (named existing tests inside the passing brs run), 75 NOT EXECUTED, 0 FAIL, 0 BLOCKED, 0 NOT APPLICABLE.

## 2. What was NOT run, and why

| Not run | Why |
|---|---|
| Any playback on a Roku device (all device scenarios, memory, CPU, start latency, stress plan, voice flows) | No device available to the audit; the host cannot reach the LAN. All performance and playback-reliability statements are static |
| Any live Jellyfin or Emby server request (PlaybackInfo, reports, ActiveEncodings, subtitle endpoints) | Same: no server access; Emby behaviour taken from public docs/snippets (worker B) |
| Stress test (50 openings, 100 seeks, 2 h playback, network drops) | Needs a device; design only (08_PERFORMANCE_MEMORY.md section 4) |
| Memory measurement | Needs a device; every size is [estimated] |
| Fault injection (403/404/429/5xx, malformed JSON, invalid HLS) | Needs a server/proxy and device; 09_NETWORK_RECOVERY.md is code-derived |
| 75 of the 92 scenarios | Need a device or new tests; the audit is read-only |
| Roku and Emby documentation re-fetch by the consolidator | Out of scope; consolidator re-read only the snapshot and the findings |
| Application of any proposed patch | Forbidden; patches are text only |

## 3. Hardware validation checklist for Liviu (step by step)

Use a sideloaded build of snapshot 0efe1d0 with Diagnostics visible. Capture the console on telnet 8085 (the app logs 'Cove: ...' lines) and record the device model and OS version for every result. Do not record server addresses or tokens in the results. Mark each step PASS / FAIL / NOT TESTED and attach the log excerpt.

| Step | Action | Check | Finding |
|---|---|---|---|
| H1 | Play the five PR #310 titles on Streambar + Jellyfin (MKV streaming ON), then each with MKV streaming OFF | Start, no error -3; note the H.264 level of each title (the audit does not know them) | PLAYER-029 |
| H2 | Same Streambar against an Emby server with an H.264 level 5.0/5.1 MKV (default settings) | Does the HLS copy fail (error -3) and fall to a converted stream? Time from Play to first frame; is the transcode repeated on the second Play? | PLAYER-029 |
| H3 | Make a stream fail twice so the error panel shows; then send transport/voice 'next' or 'skip' (on an episode with a next item) | Predicted: panel stays visible while the next title plays behind it. How to inject the command without voice is not established by the inputs | PLAYER-001, PLAYER-027 |
| H4 | During playback cut the server link without RST (e.g. DROP rule) for 2 min, then restore | Does the node raise error or stay in buffering? Spinner duration; position after recovery | PLAYER-028, PLAYER-010 |
| H5 | Two separate network blips >= 30 min apart in one film | Second blip: same-stream retry or converted stream? Panel after the third? | PLAYER-010 |
| H6 | Press Back with the server unreachable (< 15 s outage), then reconnect | Server dashboard session state; resume point; any Stopped received | PLAYER-009 |
| H7 | Play files whose audio track is tagged en-US / ro-RO with account/series language en / ro | Preferred audio chosen? Forced subtitle started? In-place switch or restart? | PLAYER-003 |
| H8 | Play a file with a default-flagged 'Audio Description' track and a Romanian 'Comentariu' track | Which track starts | PLAYER-004 |
| H9 | File with forced + full subtitles of the same language in each order | Which subtitle starts | PLAYER-005 |
| H10 | Pick a PGS subtitle on a 4K HDR title | Does the server transcode to SDR 1080p? Is there a warning? | PLAYER-006 |
| H11 | Make the subtitle endpoint answer 500/503 (reverse proxy) for a text subtitle | Does the player restart with a burn-in transcode? | PLAYER-002 |
| H12 | Show a Romanian SRT containing ă â î ș ț Ă Â Î Ș Ț ş ţ Ş Ţ on several models/OS versions; small-caps setting on and off | Boxes/blank glyphs? Correct upper-casing? | PLAYER-036, PLAYER-052 |
| H13 | Write/read 'Ștefan Țepeș ăâî' through the session subtitle cache (play, restart, reuse subtitle) | Same text after cache reuse? | PLAYER-038 |
| H14 | SRT with {MUSIC PLAYING}, '3 < 5 and 7 > 4', '&amp;' | On-screen text | PLAYER-007, PLAYER-008 |
| H15 | Emby with BIF previews: 100 seeks on a 2 h film | tmp: file count, scrubbing smoothness | PLAYER-012 |
| H16 | Jellyfin trickplay (320 px tile, 10x10) on an HD-class Roku: 100 seeks across tile boundaries | Available memory, memory-warning events, r2d2_bitmaps | PLAYER-040 |
| H17 | 50 openings / 20 episode transitions / 2 h playback per the stress plan | Memory drift, node count, first-frame trend | 08 section 4; PLAYER-041, PLAYER-024 |
| H18 | Open Subtitles panel, then say 'skip forward 30 seconds' | Does the video resume behind the panel? | PLAYER-027 |
| H19 | Pause, press Right on the timeline, wait 1 s | Does playback resume? Is that acceptable (product decision)? | PLAYER-062 |
| H20 | Home -> relaunch during playback on OS 15.2 or later | Instant Resume works? Player stopped, page restored? | PLAYER-043 |
| H21 | Direct-play DTS, DTS-HD MA, TrueHD, Opus, VP9, AV1 on the receiver chain with DTS passthrough on and off | What the Roku/receiver actually accept | PLAYER-032, PLAYER-033, PLAYER-034 |
| H22 | Dolby Vision P5/P8 and HDR10+ MKV with MKV streaming ON vs OFF | Is dynamic metadata preserved? | PLAYER-031 |
| H23 | Press Play while the buffering ring shows; Back while paused with controls shown | Behaviour | PLAYER-016, PLAYER-063 |
| H24 | Resume a title, press Back within 1 s of the first frame; Start over then Back immediately | Resume point stored on the server | PLAYER-018, PLAYER-020 |

## 4. Fault-injection items (reverse proxy)

Return 400, 401, 403, 404, 429 (with Retry-After), 500, 502, 503 on PlaybackInfo and on the subtitle endpoint; return a malformed JSON body with HTTP 200; return a truncated/invalid HLS playlist; hang a connection past 30 s. Compare with the matrix in 09_NETWORK_RECOVERY.md and record deviations.

## 5. Server validation items (live Jellyfin/Emby)

| No. | Item | Finding |
|---|---|---|
| S1 | Emby: does CodecProfile Container hls + VideoLevel apply to an HLS copy decision, or is an H.264 level 5.x MKV copied unmodified? | PLAYER-029 |
| S2 | Emby: does `DELETE /Videos/ActiveEncodings?DeviceId&PlaySessionId` still work, or only `POST /Videos/ActiveEncodings/Delete`? Does Emby Stopped end the encoder? | PLAYER-035 |
| S3 | Jellyfin and Emby: effect of Failed:true on a started session (UpdatePlayState/PlayCount, resume position) | PLAYER-019 |
| S4 | Both: is a missing Stopped cleared by the server's timeout, and after how long (ghost session)? | PLAYER-009, PLAYER-013 |
| S5 | Both: Stopped with PositionTicks 0 - does it clear the resume point? | PLAYER-018, PLAYER-020 |
| S6 | Both: text-subtitle conversion support for codecs outside isTextCodec; IsTextSubtitleStream/SupportsExternalStream flags | PLAYER-030 |
| S7 | Both: StartTimeTicks effect on HLS start latency | PLAYER-058 |
| S8 | Emby: 401 -> 200 sequence on a POST (double send harmless?) | PLAYER-048 |
| S9 | Both: AutoOpenLiveStream with live-stream-backed items | PLAYER-051 |
| S10 | Both: charset detection for Windows-1250 Romanian SRT files | PLAYER-039 |
| S11 | Both: concurrent-transcode limits and 'transcoding disabled' policy with MKV streaming ON | PLAYER-031 |

## 6. Audit coverage and exclusions

**Inspected.** Worker F counted 25 player-related source files (11,514 lines) of 425 files under src. Counting every file named in the six workers' 'files read' lists (some read only by grep, some in part), 39 distinct file names: Account.bs, Api.bs, ApiTask.bs, Bazarr.bs, CapsTask.bs, ChapterPanel.bs, Clock.bs, DeviceCaps.bs, Diag.bs, DiagnosticsScreen.bs, ErrorPanel.bs, Items.bs, ItemsTask.bs, Log.bs, MainScene.bs, MediaInfo.bs, PicBuffer.bs, PicMem.bs, Picker.bs, PlayTask.bs, Playback.bs, PlaybackInfoOverlay.bs, PlayerLook.bs, PlayerNav.bs, PlayerScreen.bs, PlayerScreen.xml, Prefs.bs, QuickConnectTask.bs, QuickPlay.bs, README.md, SubSync.bs, Subs.bs, SubtitleLayer.bs, SubtitlePanel.bs, SubtitlePanel.xml, Tracks.bs, Util.bs, main.bs, manifest. The consolidator re-read the cited lines of 8 files in the snapshot (PlayerScreen.bs, Playback.bs, Tracks.bs, Subs.bs, Api.bs, ApiTask.bs, PlaybackInfoOverlay.bs, manifest) plus the seven findings inputs, the three scripts and F_testplan.csv.

**Coverage caveats from the workers.** PlayerScreen.bs (5,587 lines) was read in full only for the engine paths (worker A); subtitle sync, BIF thumbnails, Bazarr, subtitle search and the playback-info overlay were only skimmed (A); other tasks (HomeTask, LiveTask, AdminTask, Bazarr, Notices) were only grepped for auth/logging patterns (B); ChapterPanel, SubtitlePanel, PlaybackInfoOverlay, the rest of Playback.bs and Api.bs were not read in depth (D); subtitle download/BIF/Bazarr/sub-sync skimmed (E).

**Exclusions.** No device or server execution; no performance or memory measurement; no Live TV paths (the app has none per worker B); no review of non-player screens (library, search, settings beyond the player's needs); no security review beyond log redaction and token scope; no review of build/CI configuration; the upstream Jellyfin source and Emby docs were consulted only by worker B.

**Consolidator verification.** Of 74 non-rejected findings, verified by re-reading the cited lines: yes 31, partly 9, no (worker report only) 34. All P2 and P3 confirmed findings except PLAYER-011 (partly) are verified 'yes'; no finding had to be dropped for lack of confirmation. Verified P2/P3 list:

| ID | Severity | Status | Verified |
|---|---|---|---|
| PLAYER-001 | P2 | confirmed | yes |
| PLAYER-002 | P3 | confirmed | yes |
| PLAYER-003 | P3 | confirmed | yes |
| PLAYER-004 | P3 | confirmed | yes |
| PLAYER-005 | P3 | confirmed | yes |
| PLAYER-006 | P3 | confirmed | yes |
| PLAYER-007 | P3 | confirmed | yes |
| PLAYER-008 | P3 | confirmed | yes |
| PLAYER-009 | P3 | confirmed | yes |
| PLAYER-010 | P3 | confirmed | yes |
| PLAYER-011 | P3 | confirmed | partly |
| PLAYER-012 | P3 | confirmed | yes |
| PLAYER-028 | P3 | risk | yes |
| PLAYER-029 | P3 | risk | yes |
| PLAYER-030 | P3 | risk | yes |
| PLAYER-031 | P3 | risk | yes |
| PLAYER-032 | P3 | risk | yes |
| PLAYER-033 | P3 | risk | yes |
| PLAYER-035 | P3 | risk | partly |
| PLAYER-036 | P3 | risk | yes |
| PLAYER-038 | P3 | risk | partly |
| PLAYER-040 | P3 | risk | partly |
| PLAYER-042 | P3 | risk | partly |
| PLAYER-043 | P3 | risk | partly |

## 7. Unverified assumptions

- Roku decode capability of any model (every `caps` cell in 06); Atmos/DV/HDR10+ pass-through; DTS-HD lossless acceptance.
- Emby behaviour (level cap, ActiveEncodings verb, auth shape, Stopped ending the encoder): docs/snippets only.
- Jellyfin Failed:true behaviour: worker B's reading of upstream master source; not tested against the Jellyfin version actually deployed.
- That the Roku Video node can read position 0 after stop/finished (code comments PL-1/PL-10 only).
- Whether sdk_instant_resume is a documented manifest attribute and what Roku OS 15.2 did with run_as_process.
- That the time/size figures in 08 are of the right order: all are estimates.
- The author's measurement 7.8 s -> 1.8 s for MKV streaming is quoted from worker B, not re-measured.
- Line numbers cited by workers drift by a few lines in places (e.g. checkStreams('start') is at 1782, worker D cited 1790-1795; Subs.bs regex is at line 21); the consolidator corrected the ones it re-read.
- The levels of the five PR #310 titles; whether any is H.264 level > 4.2.

## 8. Consolidation checks (python3 -I over 16_FINDINGS.csv)

```
rows 76
status {'confirmed': 27, 'risk': 30, 'enhancement': 17, 'rejected': 2}
sev(non-rejected) {'P2': 1, 'P3': 27, 'P4': 46}
status x sev {('confirmed', 'P2'): 1, ('confirmed', 'P3'): 11, ('confirmed', 'P4'): 15, ('risk', 'P3'): 16, ('risk', 'P4'): 14, ('enhancement', 'P4'): 17}
verified {'yes': 31, 'partly': 9, 'no': 34}
worker ids 89 unique 89
unknown final IDs referenced: []
03 headings 76
03 section E rows 24 lowered (excl 061,075,076): 21
```
(These are the counts used in every file; the script is run with python3 -I.)
