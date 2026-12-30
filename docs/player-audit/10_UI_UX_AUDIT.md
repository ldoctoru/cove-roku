# 10 UI/UX audit

Cove for Roku, snapshot Development 0efe1d0 (v1.24.0), audit date 2026-12-30. Static audit: no device, no live server.
Source: worker E (read key/overlay/state/error/seek/info/menu/voice paths in full). Focus behaviour is from code only; on-device behaviour Requires hardware validation.

## 1. Key map (PlayerScreen.onKeyEvent, PlayerScreen.bs:3027-3141 unless noted)

Release events only end a Left/Right hold (3029-3032) and return false. Every press calls noteInput (3037). Rows are in evaluation order.

| State / overlay | Back | OK | Play | Options (*) | Replay | Left/Right | Up/Down | Rewind/FF |
|---|---|---|---|---|---|---|---|---|
| Error panel (3039-3042; ErrorPanel.bs:163-183) | close() (3039) | panel button | swallowed | swallowed | swallowed | panel buttons L/R | swallowed | swallowed |
| 'Still watching?' (3043-3046, stillKey 4980-4991) | = 'No' (4987) | button | = Yes (4984) | swallowed | swallowed | toggle button | swallowed | swallowed |
| Up Next, credits mode (3047-3050, creditsCardKey 2548-2567) | Back to Credits (2559) | Play Now / Back to Credits | **Play Now** (2551; intended, see PLAYER-075) | hides card, opens menu (2564) | falls through | toggle (2554) | falls through (shows OSD) | falls through |
| Up Next, end mode (3051-3059) | stop countdown + close() (3054-3056) | Play Now | Play Now | swallowed | swallowed | swallowed | swallowed | swallowed |
| Skip button focused (3060-3070) | dismissAction (3063) | useAction (3061) | hide button, then pause (3067) | hide, menu | hide, replay | hide, then seek | hide, show OSD | hide, jump |
| None of the above, any OSD state | - | - | togglePause (3083) | showMenu (3073) | instantReplay (3076) | - | - | jumpStreakSeek (3079) |
| Controls hidden (3088-3099) | leavePlayer (3090), immediate exit (PLAYER-063) | togglePause | (above) | (above) | (above) | holdSeek | showOsd | (above) |
| Controls shown, row (3125-3136) | hide OSD if playing (3105-3110); leavePlayer if paused (3103-3104); cancels pending seek first (3098-3101) | useControl (3134) | togglePause | menu | replay | move along row, no wrap | Up -> bar (3131); Down no-op | jump |
| Controls shown, bar (3117-3124) | as above | applySeek + row (3121-3123) | togglePause (does nothing while buffering, PLAYER-016) | menu | replay | holdSeek (3117) | Down -> row; Up no-op | jump |
| Picker / Subtitles / Chapter panel (focus on node) | cancel (Picker.bs:127-130, ChapterPanel.bs:44-49, SubtitlePanel.bs:218-224) | choose | **swallowed** (Picker.bs:131; PLAYER-066) | cancel | swallowed | Left = cancel in Picker/ChapterPanel | move | swallowed |
| Voice (main.bs -> MainScene.bs:2385-2393 -> PlayerScreen.bs:5074-5160) | n/a | n/a | play/resume | n/a | replay | n/a | n/a | forward/rewind/seek/startover/next/skip/nowplaying/stop (guards: PLAYER-001, PLAYER-027) |

## 2. Focus

Focus holder per state: keys group (hidden/OSD), action (Skip button over bare video, 2252-2260), upNext, still, errorPanel, picker; restored on focusedChild by onFocusChanged (4306-4323). Closing: close() -> closeTimer -> done (4042-4044); MainScene refocuses the top page (MainScene.bs:1214-1240). No lost/invisible focus and no focus trap found: every modal handles Back. Multiple overlays are serialised (openPicker closes the previous picker 2698-2705; picker over still/upNext prevented by the focusPlayer guard 2252-2253; placePlaybackInfo repositions the info panel 4548-4557).

## 3. Checked, no defect found (worker E)

Controls auto-hide (hideTimer restarted on every key, not hidden while paused/seeking/picker); progress bar/seek preview (BIF thumbs, chapter ticks, elapsed/remaining/'Ends at', preview clamped); loading ring + % driven by bufferingStatus, watchdog 45 s -> one converted retry -> panel; early end/error panel (Try Again / Choose quality / Play Without Subtitles); next-episode countdown, 'still watching' after N auto-plays, sleep timer; voice manifest flags (supports_voice_roinput, supports_etc_seek, supports_etc_next); ContentNode fields and control values; focus restoration after close; registry reads once per title.

## 4. UI/UX findings

| Final ID | Title | Severity | Status | Verified |
|---|---|---|---|---|
| PLAYER-025 | Voice 'seek' uses m.video.position and ignores a pending seek target | P4 | confirmed | no |
| PLAYER-027 | Voice/transport commands act underneath pickers and panels | P4 | confirmed | yes |
| PLAYER-043 | Instant Resume depends on run_as_process, which Roku announced for sunset | P3 | risk | partly |
| PLAYER-060 | Subtitle delay is limited to +-5 s and is per title only | P4 | enhancement | no |
| PLAYER-062 | Seeking while paused silently resumes playback via raw control='resume' | P4 | enhancement | yes |
| PLAYER-063 | Back exits playback immediately when controls are hidden and when paused with controls shown | P4 | enhancement | no |
| PLAYER-064 | Text outside Roku safe zones (88 px margin) | P4 | enhancement | no |
| PLAYER-065 | Smallest type is 20-21 px on a 1080 canvas | P4 | enhancement | no |
| PLAYER-066 | Playback menu pauses video and menus swallow transport keys (Play/Replay/Rewind/FF do nothing while open) | P4 | enhancement | no |
| PLAYER-067 | Raw platform error text in the user-facing error panel | P4 | enhancement | no |
| PLAYER-006 | A picked image subtitle (PGS/VobSub/DVB) forces a full video transcode, including 4K HDR to 1080p H.264 | P3 | confirmed | yes |
| PLAYER-016 | Play/OK cannot pause while the Video node is buffering | P4 | confirmed | yes |

**Rejected:** PLAYER-075 (Play on the credits card): 'Play = Play Now' is intended per the code comment at PlayerScreen.bs:~2543.

## 5. Safe zones and type size

Roku FHD action-safe 1726x970 at (96,53), title-safe 1534x866 at (192,106) (per worker E's reading of Roku docs). The app margin is 88 px: 8 px outside action-safe horizontally; all text outside title-safe (PLAYER-064). Smallest type 20-21 px on a 1080 canvas; manifest ui_resolutions=fhd only (PLAYER-065). Subtitles use a separate bottom preference.
