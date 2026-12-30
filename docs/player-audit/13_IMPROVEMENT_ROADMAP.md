# 13 Improvement roadmap

Cove for Roku, snapshot Development 0efe1d0 (v1.24.0), audit date 2026-12-30. Static audit: no device, no live server.
Order follows 14_REMEDIATION_PLAN.md. Complexity/effort/regression risk are the workers' estimates (see 16_FINDINGS.csv); none was validated by implementation. Everything touching playback behaviour needs the hardware/server validation in 15_VALIDATION_RESULTS.md before release.

## Stage 1: Critical stabilization (no P0/P1 exists; this stage is the single P2 plus lifecycle guards)

| Item | Work (findings) | Priority | Benefit | Complexity | Effort | Dependencies | Regression risk | Acceptance criteria |
|---|---|---|---|---|---|---|---|---|
| S1.1 | PLAYER-001, PLAYER-027 - Dismiss the error panel on title switch and block transport commands under panel/picker | P2 (highest in this audit) | No stuck panel with sound; correct session reporting | Low | S | none | Low | handleTransport returns error while errorBox/picker is visible; begin() leaves errorBox hidden; scene-level test passes; no new P0/P1 |
| S1.2 | PLAYER-014, PLAYER-015, PLAYER-045 - Reset pausedByPicker in resetState; m.closing guard in onKeyEvent/begin; clear started/progressTimer in playEpisode | P4 (cheap, same area) | Removes three stale-state races | Low | XS each | WP-1 in 14_REMEDIATION_PLAN.md | Low | Unit tests in the finding entries pass |
| S1.3 | PLAYER-019, PLAYER-020, PLAYER-013 - Reporting semantics: Failed only when not started; explicit 'position known'; Stopped on every session switch | P4 | Fewer lost resume points / ghost sessions | Low | S | Server validation of Failed:true effect (15, section 5) | Low-Medium | reportBody tests; on-server check of resume after a forced mid-film error |
| S1.4 | PLAYER-029, PLAYER-035 - Validate Emby behaviour for level 5.x HLS copy and ActiveEncodings verb (validation first, code only if confirmed) | P3 | Confirms or retires two Emby risks | Medium | M | A live Emby server and a Roku device | Medium | Documented server/device result; code change only on evidence |

## Stage 2: Playback reliability

| Item | Work (findings) | Priority | Benefit | Complexity | Effort | Dependencies | Regression risk | Acceptance criteria |
|---|---|---|---|---|---|---|---|---|
| S2.1 | PLAYER-028 - Buffering stall watchdog after first frame | P3 | No indefinite spinner | Medium | M | Device network-cut test | Medium (false triggers on slow links) | A 2-minute DROP shows a Retry/Back prompt or recovers; no false trigger on a throttled-but-flowing stream |
| S2.2 | PLAYER-010 - Decay the retry counters after N minutes of continuous playing | P3 | Avoids needless transcode and early panel on long films | Low | S | none | Low-Medium | Two blips 30 min apart both use the same-stream retry |
| S2.3 | PLAYER-009 - Bounded retry for Stopped (and failed Progress) | P3 | Fewer ghost sessions / lost resume | Medium | M | none | Low-Medium (no duplicate Stopped) | Stubbed Api returns -1 twice then 204: exactly one accepted Stopped |
| S2.4 | PLAYER-011 - Differentiate 403/404/429/5xx messages; no re-sign-in on PlaybackInfo 403 | P3 | Accurate errors, no false sign-in | Low | S | none | Low | describeFailure table test for each code |
| S2.5 | PLAYER-002 - Only 400/415/501 map to subtitle burn-in | P3 | No surprise transcode on transient errors | Low | S | Product OK for behaviour change | Low | cueStep tests for 401/404/429/500/503 and 400/415 |
| S2.6 | PLAYER-057, PLAYER-044, PLAYER-047 - 'stopping' state wait; early-end clock; item.start type guard | P4 | Robustness | Medium | S-M | Device | Medium | Device restart-loop test; unit tests |

## Stage 3: Performance and memory (measure first; no number in this audit is measured)

| Item | Work (findings) | Priority | Benefit | Complexity | Effort | Dependencies | Regression risk | Acceptance criteria |
|---|---|---|---|---|---|---|---|---|
| S3.1 | PLAYER-026, PLAYER-012, PLAYER-041 - Skip duplicate item GET at first frame; cap BIF tmp: files; unobserve pending tasks on close | P3/P4 | Less server load and render-thread work | Low | S | Stress baseline (08, section 4) | Low | Item GET count per open = 1 (+ menu); tmp: files <= cap after 100 seeks; node count flat after Back |
| S3.2 | PLAYER-042, PLAYER-046, PLAYER-056 - PlaybackInfoOverlay change detection and shared fonts; cache DeviceCaps/prefs; throttle drift logging | P3/P4 | Less GC pressure on low-end | Low | S | none | Low | Same lines -> no child recreation; measured start latency does not regress |
| S3.3 | PLAYER-040 - Jellyfin trickplay texture size on HD Rokus | P3 (after measurement) | Avoid memory warnings | Medium | M | Memory measurement | Medium | No memory-warning event over 100 seeks on an HD-class device |
| S3.4 | PLAYER-053, PLAYER-055, PLAYER-054, PLAYER-024 - Cue/file caps; reuse report task; prefetch next-episode info; clear bufSessions | P4 | Bounded resources, faster Next | Medium | M | Measure first | Low-Medium | Measured improvement or documented no-change |

## Stage 4: UX

| Item | Work (findings) | Priority | Benefit | Complexity | Effort | Dependencies | Regression risk | Acceptance criteria |
|---|---|---|---|---|---|---|---|---|
| S4.1 | PLAYER-003, PLAYER-004, PLAYER-005 - Language normalisation, commentary/AD words, forced/SDH-aware subtitle choice | P3 | Right audio/subtitle by default | Low-Medium | S/S/M | none | Low/Low/Medium | Table tests in each finding |
| S4.2 | PLAYER-006 - Label image subtitles as converting video; warn on HDR/4K | P3 | No silent quality loss | Low | S | none | Low | Label text test |
| S4.3 | PLAYER-007, PLAYER-008 - Fix tag stripping and entity decoding | P3 | Subtitle text correctness | Low | S | none | Low | The four replay lines and entity cases |
| S4.4 | PLAYER-016, PLAYER-017, PLAYER-025 - Pause while buffering; chapter clamp; voice seek from pending target | P4 | Small input correctness | Low | XS | none | Low | Unit tests in entries |
| S4.5 | PLAYER-062, PLAYER-063, PLAYER-066, PLAYER-067, PLAYER-064, PLAYER-065, PLAYER-060 - Product-decision UX items: seek-while-paused, Back while paused, menu keys, error wording, safe zones, type size, subtitle delay range | P4 | Polish | Low-Medium | S-M | Product decisions by Liviu | Medium for 062 | Per decision |

## Stage 5: Architecture and tests

| Item | Work (findings) | Priority | Benefit | Complexity | Effort | Dependencies | Regression risk | Acceptance criteria |
|---|---|---|---|---|---|---|---|---|
| S5.1 | PLAYER-068, PLAYER-069 - Harness for PlayTask/ApiTask failure paths; extract fallback decisions into pure Playback functions with table tests | P4 (test gap, high value) | Protects the area where PLAYER-001 lives | Medium-High | M + L | none | Medium | PLAYER-T-006..-009, -055..-058, -070..-078 become executed |
| S5.2 | PLAYER-070 - Split PlayerScreen.bs incrementally (reporting, subtitle download, up-next) | P4 | Fewer missed resets | High | XL | Stage 5 tests first (characterisation) | High | No behaviour change; suite stays green |
| S5.3 | PLAYER-071, PLAYER-072, PLAYER-073, PLAYER-074, PLAYER-021, PLAYER-061 - Dead code, log on silent returns, test naming/index, build isolation for tests, redaction gaps, close() timers | P4 | Hygiene | Low | XS-S | none | Low | Lint/build/tests green; redaction table tests |

## Stage 6: Premium features (all need device/server evidence first)

| Item | Work (findings) | Priority | Benefit | Complexity | Effort | Dependencies | Regression risk | Acceptance criteria |
|---|---|---|---|---|---|---|---|---|
| S6.1 | PLAYER-033, PLAYER-034, PLAYER-032, PLAYER-031, PLAYER-030 - Capability-driven codec lists (VP9/AV1/Opus), per-container profiles, DTS profile condition, MKV remux policy for DV/HDR10+, server text-subtitle flag | P3 risks | Fewer transcodes; better HDR fidelity | Medium-High | M each | Hardware matrix of Roku models | Medium | Device matrix results; no regression of PR #310 titles |
| S6.2 | PLAYER-059, PLAYER-060, PLAYER-039, PLAYER-036, PLAYER-038 - ASS handling option, wider/persistent subtitle delay, legacy-encoding help, bundled-font subtitles, UTF-8-safe cache | P3/P4 | Subtitle quality | Medium-High | M-L | Device checks (15, section 3) | Medium | Per item |
| S6.3 | PLAYER-058, PLAYER-048, PLAYER-049, PLAYER-050, PLAYER-051 - StartTimeTicks, Emby auth shape test, DirectStreamUrl, persisted DeviceId, AutoOpenLiveStream | P4 | Server-correctness polish | Low-Medium | S each | Server validation | Low-Medium | Server validation results |
| S6.4 | n/a - Audio delay control (Missing in feature gap table; Roku app API not found by worker E) | P4 | Feature parity | Unknown | Unknown | Platform investigation | n/a | Feasibility documented |

## Quick wins (XS/S effort, Low regression risk, no hardware dependency to implement)

| Final ID | Title | Severity | Effort | Regression risk |
|---|---|---|---|---|
| PLAYER-014 | m.pausedByPicker is not reset between titles | P4 | XS | Low |
| PLAYER-015 | onKeyEvent has no m.closing guard: a key in the 0.3 s close window can start another title | P4 | XS | Low |
| PLAYER-016 | Play/OK cannot pause while the Video node is buffering | P4 | XS | Low |
| PLAYER-017 | seekToChapter does not clamp the target (Left/Right and chapter-nav do) | P4 | XS | Low |
| PLAYER-023 | seekBy clamp order gives a negative target on media shorter than 5 s | P4 | XS | Low |
| PLAYER-024 | Small unbounded per-player collections (bufSessions, orphans, finished fire-tasks) | P4 | XS | Low |
| PLAYER-025 | Voice 'seek' uses m.video.position and ignores a pending seek target | P4 | XS | Low |
| PLAYER-047 | Possible type mismatch on item.start in begin() | P4 | XS | Low |
| PLAYER-061 | close() does not stop pbTimer/sleepTimer or discard streams/pb/method tasks | P4 | XS | Low |
| PLAYER-072 | Silent early returns in report() leave no diagnostics | P4 | XS | Low |
| PLAYER-003 | Regional/underscore language tags (ro-RO, en-US, en-GB) are not normalised; no test covers them | P3 | S | Low |
| PLAYER-007 | {...} and <...> stripping removes real text from subtitles | P3 | S | Low |
| PLAYER-008 | HTML entities in subtitles are not decoded | P3 | S | Low |
| PLAYER-004 | Commentary detection is label-substring only; Romanian and audio-description tracks are not skipped | P3 | S | Low |
| PLAYER-001 | Error panel survives a title switch started by voice/transport next/skip; new title plays blind | P2 | S | Low |
| PLAYER-026 | Duplicate full item fetch right after the first frame (checkStreams 'start') | P4 | S | Low |

Quick wins still need their regression test (AGENTS.md section 7) and a normal lint/build/test run; 'Low' is the worker's estimate.
