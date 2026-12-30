# 14 Remediation plan

Cove for Roku, snapshot Development 0efe1d0 (v1.24.0), audit date 2026-12-30. Static audit: no device, no live server.
Ordered work packages. Branch names follow `agent/claude-<task>` (AGENTS.md section 3); nothing was created, pushed or applied. Every package needs lint, build and the test suites green plus a regression test per finding (AGENTS.md sections 3 and 7). Merges and releases need Liviu's explicit OK.

Order rationale: WP-1 first (the only P2, small, low risk); WP-2..WP-4 and WP-6 are Low-risk and device-independent (WP-5 is Medium: it changes default selections and needs Liviu's OK); WP-7 and WP-9 need hardware/server evidence; WP-13 enables safer later work; WP-15..WP-18 follow evidence.

| Package | Suggested branch | Finding IDs | Scope | Tests to add | Risk |
|---|---|---|---|---|---|
| WP-1 | agent/claude-player-error-panel-guard | PLAYER-001, PLAYER-027, PLAYER-014, PLAYER-015, PLAYER-045 | Error-panel/transport guards, pausedByPicker reset, closing guard, playEpisode state | Scene-level tests: handleTransport with errorBox visible and with picker set; resetState hides panel; close() then onKeyEvent; set flag then begin() | Low |
| WP-2 | agent/claude-player-seek-clamp | PLAYER-017, PLAYER-023, PLAYER-025, PLAYER-016 | Shared clampSeek for chapters and seekBy; voice seek from currentPos(); pause while buffering | chapter 7190/duration 7192 (PLAYER-T-069), duration 3 s delta +1 (PLAYER-T-065), voice seek with pending target, togglePause on buffering | Low |
| WP-3 | agent/claude-player-reporting | PLAYER-013, PLAYER-018, PLAYER-019, PLAYER-020 | Stopped on every session switch; ticks rounding; Failed only if not started; positionKnown flag | ticks 0, 0.9, 12.9, 6 h (PLAYER-T-035..-041); reportBody for restartAt; stopPositionSecs(true,0,1234,0) | Low-Medium |
| WP-4 | agent/claude-subtitle-http-classification | PLAYER-002, PLAYER-011 | cueStep mapping; describeFailure per code; no authRefused on PlaybackInfo 403 | cueStep 401/404/429/500/503 vs 400/415; describeFailure 403/404/429/502/503 | Low |
| WP-5 | agent/claude-language-matching | PLAYER-003, PLAYER-004, PLAYER-005, PLAYER-022 | Region tags, commentary/AD words, forced/SDH scoring, Bazarr code table | Nine language variants both ways; title table; three same-language subtitles in each order | Medium (changes defaults; needs Liviu's OK) |
| WP-6 | agent/claude-srt-parser-fixes | PLAYER-007, PLAYER-008, PLAYER-053, PLAYER-052 | Tag regex, entity decoding, cue cap, long-word wrap | The four tag lines, entity cases, 100k-cue fixture | Low |
| WP-7 | agent/claude-retry-decay-watchdog | PLAYER-010, PLAYER-028, PLAYER-057 | Retry counter decay, buffering watchdog, wait for stopped | Pure errorAction with clock; device network-cut and restart-loop tests | Medium (needs device validation) |
| WP-8 | agent/claude-preview-and-pending-cleanup | PLAYER-012, PLAYER-041, PLAYER-061, PLAYER-024, PLAYER-026 | BIF file cap, unobserve pending tasks, timers in close(), bufSessions clear, skip duplicate item GET | thumbEvict, timer-scan test, streamsCheckDue, node-count stress step | Low |
| WP-9 | agent/claude-emby-validation | PLAYER-029, PLAYER-035, PLAYER-048 | Validation first, then Emby level condition / persisted memo / DELETE fallback only on evidence | Profile-shape per server; fire fallback on 405; Emby 401->200 POST | Medium (Emby semantics unverified) |
| WP-10 | agent/claude-redaction-and-logs | PLAYER-021, PLAYER-072, PLAYER-056 | Util.redact gaps, log on silent returns, drift log throttle | Redaction table tests; log capture | Low |
| WP-11 | agent/claude-playbackinfo-overlay-perf | PLAYER-042, PLAYER-046 | Overlay change detection and shared fonts; cache DeviceCaps/prefs | Same lines -> no child recreation; cache hit test | Low |
| WP-12 | agent/claude-report-retry | PLAYER-009 | Bounded Stopped retry | Stubbed Api -1, -1, 204 | Low-Medium |
| WP-13 | agent/claude-tests-fallback-and-failures | PLAYER-068, PLAYER-069, PLAYER-073, PLAYER-074 | Harness for PlayTask/ApiTask failures; pure fallback decisions; test index; build isolation | PLAYER-T-006..-009, -055..-058, -070..-078 | Medium |
| WP-14 | agent/claude-player-ux-polish | PLAYER-006, PLAYER-062, PLAYER-063, PLAYER-064, PLAYER-065, PLAYER-066, PLAYER-067, PLAYER-060 | Burn-in label/warning and product-decision UX items | Label test; per-decision key-flow tests | Medium for 062 |
| WP-15 | agent/claude-codec-capabilities | PLAYER-033, PLAYER-034, PLAYER-032, PLAYER-031, PLAYER-030 | Capability-driven codec lists and policies | Profile tests with stubbed caps; device matrix | Medium (hardware dependent; after validation) |
| WP-16 | agent/claude-measure-then-optimise | PLAYER-040, PLAYER-054, PLAYER-055, PLAYER-053 | Trickplay texture, start chain, report task reuse after measurement | Stress scenarios in 08 | Medium |
| WP-17 | agent/claude-platform-checks | PLAYER-043, PLAYER-036, PLAYER-037, PLAYER-038, PLAYER-039, PLAYER-044, PLAYER-047, PLAYER-049, PLAYER-050, PLAYER-051, PLAYER-058, PLAYER-059 | Instant Resume contract, font fallback, audio mapping, cache encoding, legacy encodings and server polish after device/server evidence | Device checks in 15 | Low-Medium |
| WP-18 | agent/claude-architecture-cleanup | PLAYER-070, PLAYER-071 | Incremental split and dead-code removal | Characterisation tests first | High for the split |

Coverage: 74 of 74 non-rejected findings are mapped to a work package.

Rejected findings (PLAYER-075, PLAYER-076) need no work.
