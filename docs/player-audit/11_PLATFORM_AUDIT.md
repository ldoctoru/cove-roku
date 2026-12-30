# 11 Platform audit (Roku SceneGraph)

Cove for Roku, snapshot Development 0efe1d0 (v1.24.0), audit date 2026-12-30. Static audit: no device, no live server.
Source: worker E (docs fetched in its session: Roku manifest docs, the Jan 2026 run_as_process blog, Video node docs incl. `stopping` since OS 12.5, Graphics safe zones), worker D, worker F. The consolidator did not re-fetch any Roku documentation.

## 1. SceneGraph / platform findings

| Topic | Observation | Finding |
|---|---|---|
| Instant Resume | manifest sdk_instant_resume=1 and run_as_process=1 (manifest lines 20-21, consolidator-verified); Roku blog (20 Jan 2026) says the flag is still required for Instant Resume and planned for sunset in OS 15.2; attribute name could not be verified in the manifest docs | PLAYER-043 |
| Video `stopping` state (OS 12.5+) | onState has no `stopping` branch; restart assigns new content after an async PlaybackInfo answer, no wait for `stopped` | PLAYER-057 |
| rsg_version / minimum OS | rsg_version=1.3; no minimum OS declared; newer fields guarded with hasField (streamingSegment, playbackSpeed, playStartInfo, streamInfo, videoFormat). Pattern correct: recorded as an observation, finding rejected | PLAYER-076 |
| Render-thread work | DeviceCaps.get, 8 registry reads per begin, roDeviceInfo diagnostics (GetVideoMode/GetConnectionInfo/GetDisplayProperties), DeleteFile loops; no synchronous HTTP found | PLAYER-046 |
| Observers/timers | 64 observeField vs 14 unobserveField; asymmetry relies on node destruction; per-request task observers without unobserve are single-shot (acceptable per worker E); closed player can be pinned by in-flight tasks <= 120 s | PLAYER-041, PLAYER-070 |
| Fonts/Labels allocation | Font node per label in PlaybackInfoOverlay every 1.5 s tick while enabled | PLAYER-042 |
| Textures | Jellyfin trickplay tile up to 3200x1800 as one Poster; releasePreview clears it; picGate epoch releases picture buffers on openPlayer | PLAYER-040 |
| Safe zones / typography | 88 px margin vs action-safe 96; 20-21 px smallest text; fhd-only canvas | PLAYER-064, PLAYER-065 |
| Voice / transport | manifest flags match docs; handleTransport guards incomplete | PLAYER-001, PLAYER-027 |
| Subtitle font | font:MediumSystemFontFile; system-font coverage of comma-below glyphs unverifiable here | PLAYER-036 |
| Registry / cache | Session subtitle cache via ReadAsciiFile/WriteAsciiFile on UTF-8 text | PLAYER-038 |
| Device identity | DeviceId = getChannelClientId() (channel-scoped) | PLAYER-050 |

## 2. Feature gap table

Classifications used (7): **Fully implemented**, **Partially implemented**, **Missing**, **Unsupported by platform**, **Requires server support**, **Unable to verify**, **Not applicable**. Assumption: the brief's list of seven labels was not part of my inputs; worker E used the first six, and 'Not applicable' is added as the seventh and is used in no row. Where a row has two labels, the first is the code status and the second the dependency.

| Feature | Classification | Evidence |
|---|---|---|
| Smart resume / resume point | Fully implemented | PlayStart 1057; rewind on resume 2751-2764; error resume 1822 |
| Continue watching | Requires server support; Unable to verify (UI) | MainScene.bs:1214-1240 |
| Auto next / countdown | Fully implemented | 2359-2436, 2594-2632 |
| Skip intro/credits/recap/preview | Fully implemented; Requires server support (markers) | 2113-2185, 2205-2297 |
| Chapters (list, prev/next, ticks) | Fully implemented | 4329-4455 (chapter seek clamp: PLAYER-017) |
| Playback speed | Fully implemented where `playbackSpeed` exists; otherwise Unsupported by platform | 4456-4482 |
| Subtitle delay | Partially implemented (+-5 s, text subs only, this title only) | 4866-4890, 2796-2800; PLAYER-060 |
| Audio delay | Missing (no UI; no Roku app API found by worker) / Unable to verify | grep: no audioDelay |
| Subtitle customization | Fully implemented | Subs.styleChoices, SubtitlePanel |
| Preferred audio/subtitle language | Partially implemented (regional tags, forced/SDH, commentary gaps) | 596-706; PLAYER-003, PLAYER-004, PLAYER-005 |
| Per-series prefs | Fully implemented (language only) | 631-636, 2896 |
| Quality selection / auto | Fully implemented | 2678-2690, 3232-3275 |
| Playback statistics / info overlay | Partially implemented (no video level/profile, bit depth, source fps) | 4683-4805; MediaInfo.bs:74-98 |
| Direct play / transcode indicator + reasons | Fully implemented | 4690-4720, MediaInfo.whyConverting; title line 3169-3183 |
| Network recovery | Partially implemented (watchdog + one retry; no auto-reconnect UI; no stall watchdog) | 1871-1895; PLAYER-028 |
| Playback queue | Fully implemented | 728-755 |
| Multiple versions | Fully implemented | 2678-2684 |
| Multi-part media | Unable to verify | not found in player |
| Cinema mode / intros | Fully implemented | 416-459, 5263-5290 |
| HDR indication | Partially implemented (source range in info + title meta; negotiated display mode only logged) | MediaInfo.bs:74-98; 521-522 |
| Audio codec indication | Fully implemented | 4685-4800 |
| Frame rate matching / refresh switching | Unsupported by platform (OS auto adjust refresh rate); app only logs | Playback.bs:569 |
| Trick-play thumbnails | Fully implemented; Requires server support (BIF / Jellyfin tiles) | 3796-3966 |
| Diagnostics | Fully implemented | DiagnosticsScreen.bs, 480-587 |
| Image-subtitle rendering (PGS/VobSub/DVB) | Unsupported by platform in this design (burned in by the server) | PLAYER-006 |
| ASS/SSA styling and positioning | Missing (converted to plain SRT by the server) | PLAYER-059 |

Two rows (image subtitles, ASS) were added by the consolidator from worker C; 'Preferred audio/subtitle language' was changed from worker E's 'Fully implemented' to 'Partially implemented' because of the language-matching findings.
