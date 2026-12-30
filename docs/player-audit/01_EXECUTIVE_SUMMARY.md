# 01 Executive summary: Cove for Roku player audit

Cove for Roku, snapshot Development 0efe1d0 (v1.24.0), audit date 2026-12-30. Static audit: no device, no live server. Target: Cove for Roku (BrightScript/SceneGraph), servers Jellyfin (primary) and Emby.

## 1. Verdict

**Release recommendation: CONDITIONAL RELEASE** (applies to snapshot Development 0efe1d0, v1.24.0; **provisional**).

- No P0 and no P1 was found; a verified P0 would have blocked release. There is **one** confirmed P2 (PLAYER-001: error panel survives a voice/transport 'next', code path verified by the consolidator) and 11 confirmed P3 defects.
- Not NOT READY FOR PRODUCTION: no verified P0 or P1 exists, so nothing blocks release on current evidence.
- Not READY WITH MINOR CORRECTIONS: playback reliability and performance/memory have **no device measurements** in this audit, Emby was never tested, and 16 P3 risks wait on hardware/server evidence.
- Not INSUFFICIENT EVIDENCE: the code paths were read in depth, 27 defects were confirmed in code (the cited lines of the highest-severity ones re-read by the consolidator), and the repository's own gates pass (lint 0, build 0, brs 7512 checks / 0 failed, node 216/216).
- **Conditions:** (1) fix PLAYER-001 or accept it knowingly (small, low-risk change); (2) run the hardware checklist H1-H6 and H20 and server items S1-S3 in 15_VALIDATION_RESULTS.md, in particular Emby level 5.x (PLAYER-029); (3) decide the confirmed P3 behaviour changes (PLAYER-002, PLAYER-005, PLAYER-006) with Liviu.

## 2. Counts (consolidated)

89 worker findings (A 17, B 18, C 15, D 15, E 13, F 11) -> **76 final findings** after merging shared root causes (13 merged away) and 2 rejections. Mapping: 16_FINDINGS.csv (worker_id column) and each entry in 03_BUG_REPORT.md.

| Status | P0 | P1 | P2 | P3 | P4 | Total |
|---|---|---|---|---|---|---|
| Confirmed defects | 0 | 0 | 1 | 11 | 15 | 27 |
| Potential risks | 0 | 0 | 0 | 16 | 14 | 30 |
| Enhancements (all P4) | 0 | 0 | 0 | 0 | 17 | 17 |
| Rejected | - | - | - | - | - | 2 |
| **Total non-rejected** | 0 | 0 | 1 | 27 | 46 | 74 |

Definitions: *confirmed* = defect proven by code inspection (some by script replay) - effect on a device may still Require hardware validation; *risk* = plausible from code but needs device/server evidence; *enhancement* = improvement, tech debt or test gap, P4 by construction. Severity was re-checked and not inflated: 21 final findings carry a lower severity than at least one worker gave (list in 03_BUG_REPORT.md section E); none was raised.

## 3. Scorecard (provisional)

Scoring rule (explicit, applied mechanically from 16_FINDINGS.csv): start at 100 per category; deduct P2 confirmed 10; P3 confirmed 5; P3 risk 3; P4 confirmed 2; P4 risk 1; enhancements 0, except tech-debt/test items in Code quality and Automated testing (1 each) and the two test-gap findings PLAYER-068 and PLAYER-069 (10 each, because the area that holds the only P2 is untested). Each finding is charged to one category only. Unscored enhancements: 17 in total, so UI/UX and Audio and subtitles are higher than a full UX review would give.

| Category | Weight | Score (0-100) | Evidence | Deductions (finding -points) |
|---|---|---|---|---|
| Playback reliability | 20 | 77 | static evidence only | PLAYER-001 -10; PLAYER-014 -2; PLAYER-015 -2; PLAYER-016 -2; PLAYER-017 -2; PLAYER-023 -2; PLAYER-044 -1; PLAYER-045 -1; PLAYER-057 -1 |
| Server integration | 15 | 77 | static evidence only (worker B also read Jellyfin server source; Emby docs via search snippets; no live server) | PLAYER-002 -5; PLAYER-009 -5; PLAYER-013 -2; PLAYER-019 -2; PLAYER-020 -2; PLAYER-035 -3; PLAYER-048 -1; PLAYER-049 -1; PLAYER-050 -1; PLAYER-051 -1 |
| Performance and memory | 15 | 77 | static evidence only (nothing measured) | PLAYER-012 -5; PLAYER-024 -2; PLAYER-026 -2; PLAYER-040 -3; PLAYER-041 -3; PLAYER-042 -3; PLAYER-046 -1; PLAYER-053 -1; PLAYER-054 -1; PLAYER-055 -1; PLAYER-056 -1 |
| Codec compatibility | 10 | 77 | static evidence only; one narrow device result (PR #310, Liviu, Streambar + Jellyfin, five titles) not counted as coverage | PLAYER-006 -5; PLAYER-029 -3; PLAYER-030 -3; PLAYER-031 -3; PLAYER-032 -3; PLAYER-033 -3; PLAYER-034 -3 |
| Audio and subtitles | 10 | 60 | executed evidence: pure-logic replay scripts (python3 -I); no device | PLAYER-003 -5; PLAYER-004 -5; PLAYER-005 -5; PLAYER-007 -5; PLAYER-008 -5; PLAYER-022 -2; PLAYER-036 -3; PLAYER-037 -3; PLAYER-038 -3; PLAYER-039 -3; PLAYER-052 -1 |
| Error recovery | 10 | 87 | static evidence only | PLAYER-010 -5; PLAYER-011 -5; PLAYER-028 -3 |
| UI/UX | 10 | 93 | static evidence only | PLAYER-025 -2; PLAYER-027 -2; PLAYER-043 -3 |
| Code quality | 5 | 91 | executed evidence: npm run lint exit 0, npm run build exit 0 | PLAYER-018 -2; PLAYER-021 -2; PLAYER-047 -1; PLAYER-061 -1; PLAYER-070 -1; PLAYER-071 -1; PLAYER-072 -1 |
| Automated testing | 5 | 78 | executed evidence: brs suite 7512 checks / node suite 216 tests | PLAYER-068 -10; PLAYER-069 -10; PLAYER-073 -1; PLAYER-074 -1 |

**Weighted score: 78.7 / 100 - PROVISIONAL** (sum of score x weight / 100). It is a static-analysis score: it shows where defects were found, not how the app performs on a Roku.

**Evidence coverage: 33.3%** of categories (3 of 9: Audio and subtitles, Code quality, Automated testing) have executed evidence; weighted by category weight it is 20%. Conservative reading: Playback reliability, Performance and memory, Server integration, Error recovery and UI/UX have no device measurement; Codec compatibility has one narrow device result (PR #310, Jellyfin only) that is not counted. Scores for 'static evidence only' categories are probably optimistic: runtime defects that only a device or server run would reveal are not deducted.

## 4. Top 10 defects (confirmed, by impact)

1. **PLAYER-001** (P2, confirmed): Error panel survives a title switch started by voice/transport next/skip; new title plays blind
2. **PLAYER-002** (P3, confirmed): A failed subtitle download (any HTTP >= 400) escalates to a forced video transcode (burn-in)
3. **PLAYER-010** (P3, confirmed): Second isolated mid-film network blip forces a server transcode for the rest of the session (retry counters never decay)
4. **PLAYER-009** (P3, confirmed): Playback reports (Start/Progress/Stopped) are fire-and-forget: no retry, no queue
5. **PLAYER-011** (P3, confirmed): No differentiated handling of 403/404/429/5xx on stream start; 403 can trigger a re-sign-in check
6. **PLAYER-003** (P3, confirmed): Regional/underscore language tags (ro-RO, en-US, en-GB) are not normalised; no test covers them
7. **PLAYER-005** (P3, confirmed): Subtitle language pick ignores forced / SDH when several tracks share a language
8. **PLAYER-004** (P3, confirmed): Commentary detection is label-substring only; Romanian and audio-description tracks are not skipped
9. **PLAYER-006** (P3, confirmed): A picked image subtitle (PGS/VobSub/DVB) forces a full video transcode, including 4K HDR to 1080p H.264
10. **PLAYER-007** (P3, confirmed): {...} and <...> stripping removes real text from subtitles

Top risks awaiting evidence: PLAYER-028 (no stall watchdog after first frame), PLAYER-029 (Emby H.264 level >= 5 HLS remux uncapped), PLAYER-031 (MKV remux default and DV/HDR10+), PLAYER-040 (Jellyfin trickplay texture on HD Rokus).

## 5. Top 10 performance improvements (none measured)

1. **PLAYER-026** (P4, confirmed): Duplicate full item fetch right after the first frame (checkStreams 'start')
2. **PLAYER-012** (P3, confirmed): Seek-preview (BIF) frame files are unbounded and written synchronously on the render thread
3. **PLAYER-041** (P3, risk): Closed player kept alive by in-flight tasks (up to 120 s)
4. **PLAYER-042** (P3, risk): Playback Info refresh allocates Font/Label nodes every 1.5 s even when the panel is hidden
5. **PLAYER-040** (P3, risk): Jellyfin trickplay tile image may be a very large texture on HD Rokus
6. **PLAYER-054** (P4, risk): Sequential start chain adds round trips before the first frame
7. **PLAYER-055** (P4, risk): A new Task node + thread + connection per progress report (2 h ~ 720 tasks)
8. **PLAYER-046** (P4, risk): Synchronous work on the render thread at each title start (DeviceCaps.get, 8 registry reads, roDeviceInfo diagnostics, DeleteFile loops)
9. **PLAYER-053** (P4, risk): No cap on subtitle cue count or download size; whole list copied thread->render
10. **PLAYER-056** (P4, risk): Log.line cost per line (redact regexes + roDateTime + print + cross-thread write)

All benefits are code-based estimates; the stress plan (08, section 4) must be run before and after.

## 6. Top 10 UX improvements

1. **PLAYER-006** (P3, confirmed): A picked image subtitle (PGS/VobSub/DVB) forces a full video transcode, including 4K HDR to 1080p H.264
2. **PLAYER-005** (P3, confirmed): Subtitle language pick ignores forced / SDH when several tracks share a language
3. **PLAYER-004** (P3, confirmed): Commentary detection is label-substring only; Romanian and audio-description tracks are not skipped
4. **PLAYER-016** (P4, confirmed): Play/OK cannot pause while the Video node is buffering
5. **PLAYER-063** (P4, enhancement): Back exits playback immediately when controls are hidden and when paused with controls shown
6. **PLAYER-066** (P4, enhancement): Playback menu pauses video and menus swallow transport keys (Play/Replay/Rewind/FF do nothing while open)
7. **PLAYER-067** (P4, enhancement): Raw platform error text in the user-facing error panel
8. **PLAYER-060** (P4, enhancement): Subtitle delay is limited to +-5 s and is per title only
9. **PLAYER-064** (P4, enhancement): Text outside Roku safe zones (88 px margin)
10. **PLAYER-065** (P4, enhancement): Smallest type is 20-21 px on a 1080 canvas

## 7. Unnecessary-transcoding findings

PLAYER-002 (subtitle HTTP error -> burn-in), PLAYER-006 (image subtitle -> 4K HDR to 1080p SDR, no warning), PLAYER-030 (text codecs outside the list), PLAYER-010 (second blip -> transcode for the rest of the session), PLAYER-029 (Emby level 5.x -> full transcode every Play, predicted), PLAYER-033 and PLAYER-034 (VP9/AV1/Opus always converted; per-container list), PLAYER-031 (every MKV remuxed by default, not a transcode). Details: 06_CODEC_COMPATIBILITY.md section 5.

## 8. Memory and resource findings

PLAYER-012 (BIF tmp: files unbounded, render-thread writes), PLAYER-040 (Jellyfin tile texture ~23 MB [estimated]), PLAYER-041 (closed player pinned by in-flight tasks up to 120 s), PLAYER-042 (PlaybackInfo overlay Font/Label churn), PLAYER-024 (small per-instance collections), PLAYER-053 (uncapped cue list), PLAYER-055 (task per progress report), PLAYER-046 (render-thread device/registry calls). **No memory or CPU figure was measured.**

## 9. Missing functionality

Audio delay (Missing; no Roku app API found by worker E); multi-part media (Unable to verify); image-subtitle rendering (Unsupported by platform in this design: burned in by the server); ASS/SSA styling (PLAYER-059); persistent/wider subtitle delay (PLAYER-060); frame-rate matching (Unsupported by platform: OS setting); info overlay lacks video level/profile, bit depth, source fps (Partially). Full table: 11_PLATFORM_AUDIT.md section 2.

## 10. Test execution summary

Executed: `npm run lint` exit 0; `npm run build` exit 0 (check-shadowing 129 files OK, check-firmware-syntax 257 files OK); `node tests/run.js` exit 0 with 7512 checks, 0 failed, 90 files, 853 cases; `node --test tests/scripts` exit 0, 216 tests, 216 pass. Scenario plan: 92 designed, **17 PASS** (named existing tests), **75 NOT EXECUTED**, 0 FAIL. No device, no live server, no stress test, no memory measurement was possible (host cannot reach the LAN): all of that is NOT EXECUTED / Requires hardware validation, and no performance number is stated as measured. Details: 15_VALIDATION_RESULTS.md.

## 11. Recommended implementation order

1. WP-1 (PLAYER-001, PLAYER-027 and three P4 lifecycle guards) - only P2, small. 2. WP-2/WP-3/WP-4 (seek clamps, reporting, subtitle HTTP mapping) - low risk, no device needed. 3. WP-5/WP-6 (language matching, SRT parser) - after Liviu approves the default-behaviour changes. 4. Run hardware checklist H1-H6, H20 and server items S1-S3, then WP-7/WP-9 (retry decay + stall watchdog; Emby). 5. WP-8/WP-11/WP-12 (resource cleanup, overlay, report retry). 6. WP-13 tests in parallel from the start. 7. WP-14..WP-18 after evidence or product decisions. Full list: 14_REMEDIATION_PLAN.md; stages: 13_IMPROVEMENT_ROADMAP.md.

## 12. Outstanding validation requirements

Hardware: H1-H24 in 15_VALIDATION_RESULTS.md (priority H1-H6, H20). Server: S1-S11 (priority S1-S3). Fault injection and the stress plan are design only. The scorecard and the verdict must be re-issued once H1-H6 and S1-S3 have results.

## 13. Rejected findings

- PLAYER-075 (worker E-001, Play key on the credits card starts the next episode): **rejected as a defect**. The code comment at PlayerScreen.bs:~2543 documents 'Play = Play Now' as intended (consolidator re-read: 'Keys on the credits card: OK uses the focused button, Play = Play Now, ...').
- PLAYER-076 (worker E-013, no declared minimum OS): rejected as a finding; worker E itself describes the hasField guard pattern as correct (observation only).

Noted: PLAYER-023 (seekBy negative target for media shorter than 5 s) is confirmed (consolidator re-read PlayerScreen.bs:3584-3586) but stays P4 because no real media is that short.

## 14. Document set

01 this file; 02 architecture; 03 bug report (every finding, required format); 04 playback engine; 05 Jellyfin/Emby; 06 codec matrix; 07 audio/subtitles; 08 performance/memory; 09 network recovery; 10 UI/UX; 11 platform; 12 test plan (92 scenarios); 13 roadmap; 14 remediation; 15 validation; 16 findings CSV.

## 15. Second independent review

The deliverables were re-read once after generation, and checked mechanically with a `python3 -I` script over 16_FINDINGS.csv (output embedded in 15_VALIDATION_RESULTS.md section 8). The script confirmed: 76 rows with unique IDs; status counts 27 / 30 / 17 / 2 (confirmed / risk / enhancement / rejected); severities of the 74 non-rejected findings P2 1, P3 27, P4 46 (P0 and P1 are 0); every one of the 89 worker IDs maps to exactly one final ID; 76 finding headings in 03_BUG_REPORT.md; no `PLAYER-nnn` reference in any file points to a non-existent ID; the 12_TEST_PLAN.md totals (92, PASS 17, NOT EXECUTED 75) equal worker F's.

What the second pass changed (contradictions or unsupported statements found in the first draft):

1. **Lowered-severity count.** The draft said 14 findings had a lower severity than a worker's rating; the table in 03 section E held fewer rows than that, and enumerating the findings gave 21 (PLAYER-054, -055, -059, -060 and -063 were missing from the table). Rows added; the text now says 21 and the script confirms 21 rows (24 rows in the table minus PLAYER-061, -075, -076 which are status changes, not severity lowering).
2. **Verdict wording.** The draft bullet 'Not READY FOR PRODUCTION / not NOT READY' was ambiguous; replaced by a plain statement that no verified P0/P1 exists.
3. **Evidence-coverage sentence.** Removed the phrase 'upper-confidence-bounded estimate' (meaningless); replaced with: scores of static-only categories are probably optimistic.
4. **15 section 8** pointed to a section of 01 that did not hold the counts; the script output is now embedded in 15 itself.
5. **15 unverified assumptions.** Removed a reference to 'Jellyfin 10.10 builds in use' (not supported by any input); replaced with 'the Jellyfin version actually deployed'.
6. **14 order rationale** claimed WP-2..WP-6 are all low risk, while WP-5 (language matching) is Medium because it changes defaults; corrected. Branch of WP-14 renamed to a neutral name.
7. **11 feature gap table.** The draft stated a row count for worker E's table (22) that was wrong (it has 24 rows); the claim was removed and the two consolidator-added rows and the changed 'Preferred language' row are disclosed instead.
8. **10 findings table** listed unrelated findings; replaced by PLAYER-006 and PLAYER-016 as the only extra UX-relevant entries.
9. **Line citations corrected from the snapshot:** checkStreams('start') is at PlayerScreen.bs:1782 (worker D cited 1790-1795); the SRT tag regex is at Subs.bs:21 (worker C cited 16-17 and 47-48).
10. **Severity conflicts between workers resolved to one value** and recorded: A-008 P3 vs D-008 P2 -> P3; A-010 P3 vs B-008 P2 -> P3; A-009 P3 vs B-004 P4 -> P4; A-011 P3 vs B-003 P4 -> P4.

Not done in the second pass: no re-fetch of Roku or Emby documentation and no upstream Jellyfin source re-check; no device or server run. Items the consolidator could not re-read stay marked 'no' or 'partly' in the 'Verified by consolidator' column (31 yes, 9 partly, 34 no among the 74 non-rejected findings).
