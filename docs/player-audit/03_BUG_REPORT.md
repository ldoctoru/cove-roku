# 03 Bug report

Cove for Roku, snapshot Development 0efe1d0 (v1.24.0), audit date 2026-12-30. Static audit: no device, no live server.

Findings are consolidated from workers A-F (89 worker findings -> 76 final entries; mapping in 16_FINDINGS.csv and per entry below). IDs are PLAYER-001..PLAYER-076. Status vocabulary: **confirmed** = defect proven by code inspection (and for a few, by a script replay); **risk** = potential risk that needs device/server evidence; **enhancement** = improvement, tech debt or test gap (all P4); **rejected** = not a defect. No P0/P1 finding exists.

Counts (non-rejected): confirmed 27 (P2 1, P3 11, P4 15), risk 30 (P3 16, P4 14), enhancement 17 (P4), rejected 2.

Proposed patches are text diffs only and are NOT applied anywhere; the snapshot is read-only. 'Verified by consolidator' = yes (cited lines re-read in the snapshot) / partly / no (worker report only).


## A. Confirmed defects (27)

### PLAYER-001: Error panel survives a title switch started by voice/transport next/skip; new title plays blind

- **Severity:** P2
- **Status:** confirmed
- **Confidence:** Confirmed by code inspection (path); voice trigger Requires hardware validation
- **Category:** State/lifecycle
- **Affected platform:** Roku (roInput voice/transport)
- **Affected server:** Both
- **Affected component:** handleTransport / resetState / onState
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 5074-5143, 228-336, 1710, 1932, 2023
- **Function:** handleTransport / resetState / onState
- **Worker IDs merged:** A-001
- **Verified by consolidator:** yes
- **Description:** handleTransport has no errorBox check. After a video error / early end / no-start panel m.session is still valid, so next/skip call playEpisode(m.next). begin() runs resetState(), which never hides errorBox nor clears m.errorWhy. onState (1710) returns early while errorBox is visible, so the new title never reaches m.started.
- **Evidence:** Consolidator re-read: resetState (228-336) contains no `errorBox.visible = false` (grep: the only `errorBox.visible = false` is line 2023, retryFromPanel); onState line 1710 `if m.closing = true or (m.errorBox <> invalid and m.errorBox.visible) then return`; handleTransport 5074-5110 has guards for m.closing, still, upNext and `m.session = invalid` only.
- **Root cause:** The error panel is cleared only by retryFromPanel; other entry points into begin() assume it is hidden. Key input is blocked by the panel (3038) but the transport entry is not.
- **Reproduction steps:** Make a stream fail twice so the error panel is visible, then say 'next episode' / send transport Skip on an episode that has a next item.
- **Expected:** Panel dismissed and the next episode plays normally (or the command is rejected).
- **Actual or predicted:** Predicted: next title loads and plays under the panel; onState ignores every state so m.started stays false: no Playing report, no progress timer, no first-frame handling, no watchdog action. Back then reports a Failed Stopped for the new session; audio plays behind an unusable panel.
- **User impact:** Stuck panel with sound; wrong server state for the new episode.
- **Recommended correction:** In resetState set m.errorBox.visible=false, m.errorWhy="" and close m.recoveryPicker; and in handleTransport return {status:"error"} while m.errorBox.visible.
- **Proposed patch:**

```diff
--- a/src/components/player/PlayerScreen.bs
+++ b/src/components/player/PlayerScreen.bs
@@ function handleTransport(evt as object) as object
     if m.closing then return { status: "error.no-media" }
+    if m.errorBox.visible then return { status: "error" }
     ok = { status: "success" }
@@ sub resetState()
     refreshPrefs()
+    m.errorBox.visible = false
+    m.errorWhy = ""
(m.errorBox is bound at PlayerScreen.bs:28, before init calls resetState at 187; closing m.recoveryPicker is not included; before applying, check on the branch that no path calls resetState() while the error panel must stay visible)
```
(Proposed only; NOT applied anywhere.)

- **Regression test:** Scene-level test: set errorBox visible, call handleTransport({command:"next"}); assert status error, or after begin() assert errorBox hidden.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-002: A failed subtitle download (any HTTP >= 400) escalates to a forced video transcode (burn-in)

- **Severity:** P3
- **Status:** confirmed
- **Confidence:** Confirmed by code inspection
- **Category:** Unnecessary transcode / subtitles
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** Playback.cueStep / subtitle fetch handler
- **File path:** src/source/Playback.bs; src/components/player/PlayerScreen.bs
- **Line numbers:** Playback.bs:863-873; PlayerScreen.bs:1534-1541
- **Function:** Playback.cueStep / subtitle fetch handler
- **Worker IDs merged:** B-001
- **Verified by consolidator:** yes
- **Description:** For a text subtitle, if the SRT download answers HTTP >= 400 and no cues exist yet, cueStep returns "burnIn". The player sets opts.burn=true and restarts the session so the server re-encodes the video (burn path forces VideoBitrate <= 20 Mbit/s, MaxWidth 1920, no stream copy; Playback.bs:355-383).
- **Evidence:** Consolidator re-read: `if code >= 400 then return "burnIn"` (Playback.bs:871); PlayerScreen.bs:1534-1541 `m.opts.burn = true ... restartAt(m.video.position)`.
- **Root cause:** Any HTTP error is read as 'the server cannot send this as text', including 401, 403, 429, 5xx and a deleted file (404).
- **Reproduction steps:** Start a title with a text subtitle while the server's /Subtitles/{i}/Stream.srt answers 500/503.
- **Expected:** Only a definite 'unsupported format' answer (400/415/501) leads to burn-in; other errors retry once or show a toast.
- **Actual or predicted:** Predicted: restart with a full video transcode (a 4K HDR title re-encoded to 1080p H.264 SDR), a gap in picture, a server transcode session.
- **User impact:** Unexpected quality loss and server load from a transient error.
- **Recommended correction:** Map only 400/415/501 to "burnIn"; treat 401/403 as auth and 404/408/429/5xx as "failed" with retry (reuse subRetryWhole).
- **Proposed patch:**

```diff
--- a/src/source/Playback.bs
+++ b/src/source/Playback.bs
@@ function cueStep(code as integer, cueCount as integer, piece as boolean, haveCues as boolean) as string
-        if code >= 400 then return "burnIn"
+        if code = 400 or code = 415 or code = 501 then return "burnIn"
         return "failed"
(existing tests that expect burnIn for other 4xx/5xx codes must be updated; behaviour change to be approved)
```
(Proposed only; NOT applied anywhere.)

- **Regression test:** cueStep tests for 401, 404, 429, 500, 503 (expect not burnIn) and 400/415 (expect burnIn).
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-003: Regional/underscore language tags (ro-RO, en-US, en-GB) are not normalised; no test covers them

- **Severity:** P3
- **Status:** confirmed
- **Confidence:** High (code + replay by worker C, re-run by consolidator)
- **Category:** Language matching
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** codesOfLanguage / sameLanguage / forcedFits
- **File path:** src/source/Tracks.bs; src/source/Prefs.bs
- **Line numbers:** Tracks.bs:94-103, 129-140, 286-298, 716-724; Prefs.bs:790-816
- **Function:** codesOfLanguage / sameLanguage / forcedFits
- **Worker IDs merged:** C-001, F-002
- **Verified by consolidator:** yes
- **Description:** The only normalisation is lowercase + trim + lookup in a 22-language table of 2/3-letter codes. Anything with '-' or '_' falls to [c], which matches nothing else. Bazarr.sameLanguage strips the region, Tracks does not. No test covers ro-RO/en-US/en-GB (F: grep of tests/ returns nothing).
- **Evidence:** Consolidator re-read of Tracks.bs:92-103 (returns [c] when not in table) and re-ran c_scripts/lang_match.py: ro-RO audioIn=None, en-US audioIn=None, en-GB audioIn=None, ro_RO/en_US/eng-US None; track=ro-RO wanted=ro match=None; ro/ron/rum/RO/Romanian/en/eng OK.
- **Root cause:** No region stripping and no ISO 639-2 B/T alias table beyond the 22 listed languages.
- **Reproduction steps:** File with audio tagged en-US; series memory or account language en.
- **Expected:** Match. Preferred audio chosen; forced subtitles started; in-place Roku audio mapping works.
- **Actual or predicted:** Preferred audio ignored (falls back to the file default); forcedFits false so forced subtitles are not started; sameLanguage fails so an in-place switch becomes a server restart.
- **User impact:** Wrong audio/subtitle at start for files tagged with a region; unnecessary restarts.
- **Recommended correction:** In codesOfLanguage/sameLanguage split on '-'/'_' and use the base subtag before the table lookup.
- **Proposed patch:**

```diff
--- a/src/source/Tracks.bs
+++ b/src/source/Tracks.bs
@@ function codesOfLanguage(code as string) as object
         c = LCase(code.trim())
+        for each sep in ["-", "_"]
+            p = c.instr(sep)
+            if p > 0 then c = Left(c, p)
+        end for
         if c = "" then return []
(covers codesOfLanguage only; sameLanguage at Tracks.bs:716-724 needs the same treatment - not verified here)
```
(Proposed only; NOT applied anywhere.)

- **Regression test:** Table test of the nine variants above in both directions (also closes F-002).
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-004: Commentary detection is label-substring only; Romanian and audio-description tracks are not skipped

- **Severity:** P3
- **Status:** confirmed
- **Confidence:** High (code); downgraded from worker C's P2
- **Category:** Audio selection
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** isCommentary / audioInLanguage
- **File path:** src/source/Tracks.bs
- **Line numbers:** 84-90, 109-126, 129-140
- **Function:** isCommentary / audioInLanguage
- **Worker IDs merged:** C-002
- **Verified by consolidator:** yes
- **Description:** isCommentary knows only: commentary, kommentar, commentaire, comentario, commento. Not Romanian comentariu/comentarii, and there is no audio-description detection at all.
- **Evidence:** Consolidator re-read: Tracks.bs:84-90 list of exactly those five words.
- **Root cause:** Heuristic word list; neither server exposes a flag for commentary/AD.
- **Reproduction steps:** MKV where track 1 = English 5.1 (not default), track 2 = 'Audio Description' English (default flag). Start with wanted=[eng].
- **Expected:** AD/commentary never auto-picked.
- **Actual or predicted:** AD narration plays (audioInLanguage prefers the default-flagged track).
- **User impact:** Surprise narration over every episode; a 'Comentariu regizor' track flagged default is selected.
- **Recommended correction:** Extend the word list (Romanian, AD words; whole-word 'AD'); look at the track Title separately from the label.
- **Proposed patch:**

```diff
--- a/src/source/Tracks.bs
+++ b/src/source/Tracks.bs
@@ function isCommentary(label as string) as boolean
-        for each w in ["commentary", "kommentar", "commentaire", "comentario", "commento"]
+        for each w in ["commentary", "kommentar", "commentaire", "comentario", "commento", "comentariu", "audio description", "audiodeskription"]
(whole-word 'AD' matching needs real code, not shown)
```
(Proposed only; NOT applied anywhere.)

- **Regression test:** Table of titles -> bool.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-005: Subtitle language pick ignores forced / SDH when several tracks share a language

- **Severity:** P3
- **Status:** confirmed
- **Confidence:** High (code); downgraded from worker C's P2
- **Category:** Subtitle selection
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** subByCode / subForLanguage / startSub
- **File path:** src/source/Tracks.bs
- **Line numbers:** 241-266, 274-283, 309-322, 334-361
- **Function:** subByCode / subForLanguage / startSub
- **Worker IDs merged:** C-003
- **Verified by consolidator:** yes
- **Description:** subByCode/subForLanguage return the first track in file order matching language and pass (external-text, text, any). Neither skips forced, prefers non-forced, nor distinguishes SDH/HI. forced is used only by defaultSub when no language preference exists.
- **Evidence:** Consolidator re-read: Tracks.bs:309-322 loop has no `s.forced` test.
- **Root cause:** First-match selection; the series memory stores only the language.
- **Reproduction steps:** MKV with ron forced (index 3, first) then ron full (index 4); preference Romanian.
- **Expected:** Full, non-forced, non-SDH track unless the user chose forced/SDH.
- **Actual or predicted:** Index 3 (signs-only) is selected.
- **User impact:** User has Romanian subtitles on but sees only foreign-language lines, or SDH text where a clean track exists.
- **Recommended correction:** Score candidates: external+text, not forced, not SDH, default flag; remember the track signature as well as the language.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Three same-language subtitles in each order.
- **Implementation effort:** M
- **Regression risk:** Medium

### PLAYER-006: A picked image subtitle (PGS/VobSub/DVB) forces a full video transcode, including 4K HDR to 1080p H.264

- **Severity:** P3
- **Status:** confirmed
- **Confidence:** High (code); downgraded from worker C's P2 (documented design limitation)
- **Category:** Burn-in / transcoding
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** Playback.infoBody / burnsSub
- **File path:** src/source/Playback.bs; src/components/player/PlayerScreen.bs
- **Line numbers:** Playback.bs:116-126, 154-162, 175-200, 355-380, 645; PlayerScreen.bs:2900-2905, 1536-1540
- **Function:** Playback.infoBody / burnsSub
- **Worker IDs merged:** C-004
- **Verified by consolidator:** yes
- **Description:** isText false -> opts.burn=true -> SubtitleMethod=Encode, MaxWidth=1920, H.264 re-encode capped at <= 20 Mbit/s; Emby additionally disables stream copy. Picking or leaving an image track restarts the stream. The label says '(burned in)' but not 'converts video'.
- **Evidence:** Consolidator re-read: Playback.bs:359-362 MaxWidth 1920 when (opts.burn and opts.sub >= 0); `SubtitleMethod=Encode` when burnsSub (Playback.bs:~370).
- **Root cause:** Roku has no image-subtitle renderer in this design; no OCR.
- **Reproduction steps:** On a 4K HDR remux, choose a PGS track.
- **Expected:** User warned before a lossy conversion.
- **Actual or predicted:** Silent drop to SDR 1080p, server CPU load, stream restart with a gap.
- **User impact:** Silent quality loss on 4K HDR titles.
- **Recommended correction:** Label '(burned in - converts video)', warn when the source is HDR/4K, optional 'Prefer text subtitles'.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** playbackInfo URL/profile for a PGS pick asserts documented transcoding and label.
- **Implementation effort:** S (label) / L (more)
- **Regression risk:** Low

### PLAYER-007: {...} and <...> stripping removes real text from subtitles

- **Severity:** P3
- **Status:** confirmed
- **Confidence:** High (replay by worker C, re-run by consolidator)
- **Category:** SRT parsing
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** Subs.parseSrt
- **File path:** src/source/Subs.bs
- **Line numbers:** 21 (regex; worker cited 16-17, 47-48)
- **Function:** Subs.parseSrt
- **Worker IDs merged:** C-005
- **Verified by consolidator:** yes
- **Description:** The same regex `<[^>]*>|\{[^}]*\}` strips HTML and ASS override tags, and also brace sound-effect annotations and angle-bracket text. Double spaces are left behind.
- **Evidence:** Consolidator re-read Subs.bs:21 and re-ran parse_srt.py: '{MUSIC PLAYING}' -> '' ; '{door slams} Hei!' -> 'Hei!' ; 'I <3 you > all' -> 'I  all' ; '3 < 5 si 7 > 4' -> '3  4'.
- **Root cause:** One regex for two different syntaxes.
- **Reproduction steps:** SRT with '{MUSIC PLAYING}' or '3 < 5 and 7 > 4'.
- **Expected:** Text kept; only real tags removed.
- **Actual or predicted:** Lines lost or words cut; if all lines vanish the cue is dropped.
- **User impact:** Lost sound cues (SDH), words cut from sentences.
- **Recommended correction:** Strip {\...} only (backslash after the brace) and '<' followed by /?letter; collapse spaces.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** The four lines above.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-008: HTML entities in subtitles are not decoded

- **Severity:** P3
- **Status:** confirmed
- **Confidence:** High (replay + grep by consolidator)
- **Category:** SRT/WebVTT parsing
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** Subs.parseSrt
- **File path:** src/source/Subs.bs
- **Line numbers:** 15-50 (no decode step)
- **Function:** Subs.parseSrt
- **Worker IDs merged:** C-006
- **Verified by consolidator:** yes
- **Description:** The parser handles tags but never entities. WebVTT requires &amp; &lt; &gt; &nbsp; &lrm;.
- **Evidence:** Consolidator grep of src for '&amp;|&nbsp;|&lt;': only a CatalogTile.xml comment. parse_srt.py: 'Tom &amp; Jerry' -> 'Tom &amp; Jerry'; 'a &lt;b&gt; &nbsp; c' unchanged.
- **Root cause:** No entity decoding step.
- **Reproduction steps:** Play a subtitle containing &amp;.
- **Expected:** '&' shown.
- **Actual or predicted:** Literal '&amp;' on screen.
- **User impact:** Visible glitch in some subtitle files.
- **Recommended correction:** Decode the six named entities and numeric &#N; / &#xH; after tag stripping.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** As above.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-009: Playback reports (Start/Progress/Stopped) are fire-and-forget: no retry, no queue

- **Severity:** P3
- **Status:** confirmed
- **Confidence:** Confirmed by code inspection; server effect Requires server validation
- **Category:** Reporting / error handling
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** report / fire
- **File path:** src/components/player/PlayerScreen.bs; src/components/tasks/ApiTask.bs
- **Line numbers:** PlayerScreen.bs:4093-4119 (report), 4276-4294 (fire); ApiTask.bs:65-116
- **Function:** report / fire
- **Worker IDs merged:** B-002, D-005
- **Verified by consolidator:** yes
- **Description:** report() -> fire() makes one attempt (15 s timeout) and ignores the response code. A failed Stopped is only followed by a DELETE ActiveEncodings on Jellyfin. Nothing is retried for Emby or for the report itself.
- **Evidence:** Consolidator re-read fire (PlayerScreen.bs:4276-4294): creates an ApiTask, RUN, no response observer.
- **Root cause:** Reporting is fire-and-forget.
- **Reproduction steps:** Drop Wi-Fi for under 15 s while pressing Back, or restart the server.
- **Expected:** Stopped retried a bounded number of times.
- **Actual or predicted:** Predicted: session stuck on the server dashboard, final resume position lagging by up to 10 s, Watched (>=90 %) only applied if Stopped arrived.
- **User impact:** Stale 'Now Playing', missed Watched mark, lost final resume position.
- **Recommended correction:** Retry Stopped (and failed Progress) 1-3 times with 2 s/5 s back-off, bounded; keep the stopReported dedupe flag.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Task test with stubbed Api.execute returning -1 twice then 204 for Stopped.
- **Implementation effort:** M
- **Regression risk:** Low-Medium

### PLAYER-010: Second isolated mid-film network blip forces a server transcode for the rest of the session (retry counters never decay)

- **Severity:** P3
- **Status:** confirmed
- **Confidence:** Confirmed by code inspection
- **Category:** Error recovery
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** Playback.errorAction / retryConverted
- **File path:** src/source/Playback.bs; src/components/player/PlayerScreen.bs
- **Line numbers:** Playback.bs:299-303; PlayerScreen.bs:1996-2012, 2083-2108, 273
- **Function:** Playback.errorAction / retryConverted
- **Worker IDs merged:** D-003
- **Verified by consolidator:** yes
- **Description:** Error 1 after first frame -> same-stream retry; error 2 -> converted (transcode) retry with convertMemo; error 3 -> panel. The counters are per title, never time-windowed, reset only in resetState/restartAt.
- **Evidence:** Consolidator re-read Playback.bs:299-303: `if convertRetried then "panel"; if started and not sameRetried then "same"; return "convert"`.
- **Root cause:** Counters never decay after a successful recovery.
- **Reproduction steps:** 2 h playback on flaky Wi-Fi, two stalls ending in Video error 30+ min apart.
- **Expected:** Second isolated blip retried the same way.
- **Actual or predicted:** HLS transcode (server CPU, quality loss); a third blip shows the panel despite an hour of healthy playback. Position is preserved.
- **User impact:** Unnecessary transcode and quality drop; panel after 3 blips over a long film.
- **Recommended correction:** Reset sameRetried after N minutes (e.g. 5) of continuous 'playing'.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Pure errorAction test with a clock argument; device network-cut test.
- **Implementation effort:** S
- **Regression risk:** Low-Medium

### PLAYER-011: No differentiated handling of 403/404/429/5xx on stream start; 403 can trigger a re-sign-in check

- **Severity:** P3
- **Status:** confirmed
- **Confidence:** Confirmed by code inspection (403 path partly: PlayTask request kind not re-read)
- **Category:** Network resilience
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** Api.describeFailure / signalRefused
- **File path:** src/source/Api.bs; src/components/tasks/PlayTask.bs; src/components/player/PlayerScreen.bs
- **Line numbers:** Api.bs:598-603, 61-74; PlayTask.bs:21-26; PlayerScreen.bs:1639-1665
- **Function:** Api.describeFailure / signalRefused
- **Worker IDs merged:** D-004
- **Verified by consolidator:** partly
- **Description:** PlaybackInfo failure gives one generic text 'The server answered with error N.' for 403/404/429/5xx; no Retry-After, no automatic back-off (Try Again is user-driven). A 403 from PlaybackInfo is treated as 'sign-in refused' and sets m.global.authRefused (rate-limited to once per 60 s).
- **Evidence:** Consolidator re-read Api.bs: describeFailure special-cases only 401, otherwise 'The server answered with error N.'; signalRefused fires on code 401 or 403 unless kind is one of validate/resumeCheck/authExpired/authCheck/logout/moveCheck.
- **Root cause:** Failure classification is only 401 vs rest.
- **Reproduction steps:** Emby user with 'Allow media playback' off (403) or a proxy returning 429/502.
- **Expected:** 403 -> 'Not allowed to play', 429/503 -> 'Server busy' with Retry-After honoured, 404 -> 'file missing'.
- **Actual or predicted:** Generic code text; 403 may bounce the user to re-sign-in. No loop (Try Again = one new PlayTask).
- **User impact:** Confusing errors; false sign-in prompt.
- **Recommended correction:** Map codes in describeFailure; skip authRefused for kind PlaybackInfo 403 unless the token is invalid.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** describeFailure per code incl. 403/404/429/502/503; mock server.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-012: Seek-preview (BIF) frame files are unbounded and written synchronously on the render thread

- **Severity:** P3
- **Status:** confirmed
- **Confidence:** Confirmed by code inspection; impact Requires hardware validation
- **Category:** Memory / render-thread blocking
- **Affected platform:** Roku
- **Affected server:** Emby (BIF)
- **Affected component:** showPreview / clearThumbFiles
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 3925-3945, 3967-3984
- **Function:** showPreview / clearThumbFiles
- **Worker IDs merged:** D-002
- **Verified by consolidator:** yes
- **Description:** Each new BIF frame index shown while seeking does readFile + writeFile(tmp:/cove_th<gen>_<i>.jpg) on the render thread and records it in m.thumbFiles; nothing evicts until clearThumbFiles().
- **Evidence:** Consolidator re-read PlayerScreen.bs:3925-3945: `if not m.thumbFiles.doesExist(f) ... ba.writeFile(f) ... m.thumbFiles[f] = true`, no count cap.
- **Root cause:** Per-frame JPEG extraction because Poster needs a uri; no LRU.
- **Reproduction steps:** 2 h film, hold FF through the whole bar; repeat 100 seeks.
- **Expected:** Bounded (e.g. <= 40 files).
- **Actual or predicted:** [estimated, not measured] up to duration/BIF-interval files (2 h at 10 s = 720 files, ~7-20 MB in tmp:); one flash read+write per preview step.
- **User impact:** Possible scrubbing jank on low-end HD Rokus; tmp: pressure (device-dependent).
- **Recommended correction:** Cap the map (delete oldest beyond ~32); optionally write in a Task.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Pure Playback.thumbEvict(files, cap) test; device: tmp: file count after 100 seeks.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-013: Stopped is not sent when switching title / restarting before the first frame (close() does send it)

- **Severity:** P4
- **Status:** confirmed
- **Confidence:** Confirmed (inconsistency); server effect Requires server validation
- **Category:** Reporting
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** playEpisode / restartAt / playAfterIntro
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 2636-2639, 2997-3001, 5265; contrast 4016-4017
- **Function:** playEpisode / restartAt / playAfterIntro
- **Worker IDs merged:** A-002
- **Verified by consolidator:** yes
- **Description:** close() reports Stopped before the first frame when a session exists; title switches and pre-first-frame restarts skip it. stopEncoding DELETEs are sent, Stopped is not.
- **Evidence:** Consolidator re-read playEpisode: `if m.started` then `report("/Sessions/Playing/Stopped", false)` (2636-2637).
- **Root cause:** Guard uses m.started instead of Playback.stopReportDue(m.session<>invalid, m.stopReported).
- **Reproduction steps:** Start an episode, while it is still buffering open the OSD and press Next.
- **Expected:** One Stopped for the opened session.
- **Actual or predicted:** None sent for that session; possible phantom 'now playing' until server timeout (UNVERIFIED).
- **User impact:** Stale session in the server dashboard.
- **Recommended correction:** Use the close() condition in these three places (keep intro suppression in report()).
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Unit-test the guard through a helper.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-014: m.pausedByPicker is not reset between titles

- **Severity:** P4
- **Status:** confirmed
- **Confidence:** Confirmed by code inspection
- **Category:** Stale state
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** resetState / playEpisode
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 163, 2700, 2863-2869, 2093, 2993; resetState 228-336 (absent)
- **Function:** resetState / playEpisode
- **Worker IDs merged:** A-003
- **Verified by consolidator:** yes
- **Description:** Opening the Episodes picker from a playing video sets pausedByPicker=true; picking another episode does not call resumeAfterPicker, so the flag survives into the new title and keepPauseOnRestart(started,'paused',true) returns false: a later converted retry of a video the user paused resumes playing.
- **Evidence:** Consolidator grep: pausedByPicker is assigned in init (163), the picker opens (2700, 4359, 4888, 5558), first-frame (1787) and cleared at 1911/2094/2995/2747; not in resetState.
- **Root cause:** Field missing from resetState.
- **Reproduction steps:** Open the Episodes picker while playing, pick another episode, pause, then trigger a converted retry.
- **Expected:** Pause preserved.
- **Actual or predicted:** Restart unpaused.
- **User impact:** Minor.
- **Recommended correction:** Add m.pausedByPicker=false to resetState.
- **Proposed patch:**

```diff
--- a/src/components/player/PlayerScreen.bs
+++ b/src/components/player/PlayerScreen.bs
@@ sub resetState()
     refreshPrefs()
+    m.pausedByPicker = false
(first-frame picker pause at 1787 sets it after begin, so no conflict)
```
(Proposed only; NOT applied anywhere.)

- **Regression test:** Set flag, begin(), assert false.
- **Implementation effort:** XS
- **Regression risk:** Low

### PLAYER-015: onKeyEvent has no m.closing guard: a key in the 0.3 s close window can start another title

- **Severity:** P4
- **Status:** confirmed
- **Confidence:** Probable (needs two inputs within 300 ms)
- **Category:** Lifecycle/race
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** onKeyEvent / playEpisode
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 3027-3041, 284, 4031, 2633-2673
- **Function:** onKeyEvent / playEpisode
- **Worker IDs merged:** A-004
- **Verified by consolidator:** partly
- **Description:** After close() the player stays 0.3 s. A press that reaches playEpisode (OSD Next, Up Next OK) calls stopEncoding() again, sets m.top.item, begin() -> resetState() sets m.closing=false and new requests are issued; done then pops the player. handleTransport is guarded (m.closing) but keys are not.
- **Evidence:** Consolidator re-read onKeyEvent 3027-3040: no m.closing test (code path confirmed; two-input timing not exercised).
- **Root cause:** No closing check at the top of onKeyEvent.
- **Reproduction steps:** Press Back then OK on Up Next within 300 ms.
- **Expected:** Input ignored once closing.
- **Actual or predicted:** Wasted requests; possible orphan conversion (handled by orphans 979-1003).
- **User impact:** Low.
- **Recommended correction:** Return true at the top of onKeyEvent (and in begin) when m.closing.
- **Proposed patch:**

```diff
--- a/src/components/player/PlayerScreen.bs
+++ b/src/components/player/PlayerScreen.bs
@@ function onKeyEvent(key as string, press as boolean) as boolean
     ' (any key: someone is watching)
     noteInput()
+    if m.closing then return true
(placed after the key-release block so endHold() still runs)
```
(Proposed only; NOT applied anywhere.)

- **Regression test:** close() then onKeyEvent("OK") with upNext visible; assert m.top.item unchanged.
- **Implementation effort:** XS
- **Regression risk:** Low

### PLAYER-016: Play/OK cannot pause while the Video node is buffering

- **Severity:** P4
- **Status:** confirmed
- **Confidence:** Confirmed by code inspection; behaviour Requires hardware validation
- **Category:** UX/state
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** togglePause
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 3221-3230, 5109-5114
- **Function:** togglePause
- **Worker IDs merged:** A-005
- **Verified by consolidator:** yes
- **Description:** During mid-play rebuffer or start buffering the Play key shows the OSD but does nothing.
- **Evidence:** Consolidator re-read togglePause: handles only state 'playing' and 'paused' (and seekTarget).
- **Root cause:** Only two states handled.
- **Reproduction steps:** Press Play while the buffering ring shows.
- **Expected:** Pause.
- **Actual or predicted:** Nothing happens.
- **User impact:** Minor.
- **Recommended correction:** Also pause on 'buffering' when m.started (track via playState).
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** state=buffering, togglePause, assert control="pause".
- **Implementation effort:** XS
- **Regression risk:** Low

### PLAYER-017: seekToChapter does not clamp the target (Left/Right and chapter-nav do)

- **Severity:** P4
- **Status:** confirmed
- **Confidence:** Confirmed by code inspection
- **Category:** Seek
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** seekToChapter
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 4373-4389, 4417-4420, 3585, 5037-5049
- **Function:** seekToChapter
- **Worker IDs merged:** A-006
- **Verified by consolidator:** yes
- **Description:** A chapter whose start is within 5 s of the end seeks onto the very end -> Roku 'finished' -> Up Next/stop; seekBy and jumpChapter clamp to d-5.
- **Evidence:** Consolidator re-read seekToChapter: `m.video.seek = c.start` unclamped.
- **Root cause:** No shared clamp helper.
- **Reproduction steps:** Chapter start = duration-1.
- **Expected:** Target <= duration-5.
- **Actual or predicted:** Seek to the end, finish path.
- **User impact:** Premature end/Up Next.
- **Recommended correction:** Share one clampSeek(t).
- **Proposed patch:**

```diff
--- a/src/components/player/PlayerScreen.bs
+++ b/src/components/player/PlayerScreen.bs
@@ sub seekToChapter(c as object)
-    m.video.seek = c.start
-    noteJump(c.start)
-    syncSubClock(c.start)
-    m.subLayer.position = c.start
+    target = c.start
+    d = m.video.duration
+    if d > 0 and target > d - 5 then target = d - 5
+    m.video.seek = target
+    noteJump(target)
+    syncSubClock(target)
+    m.subLayer.position = target
```
(Proposed only; NOT applied anywhere.)

- **Regression test:** Chapter start 7190 with duration 7192 -> target <= 7187.
- **Implementation effort:** XS
- **Regression risk:** Low

### PLAYER-018: Report positions truncated to whole seconds (ticks() uses Int(secs)); a sub-second Stopped becomes 0

- **Severity:** P4
- **Status:** confirmed
- **Confidence:** Confirmed by code inspection; server effect Requires server validation
- **Category:** Time conversion
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** Playback.ticks
- **File path:** src/source/Playback.bs
- **Line numbers:** 787-791; PlayerScreen.bs:4108
- **Function:** Playback.ticks
- **Worker IDs merged:** A-007, B-006, F-003
- **Verified by consolidator:** yes
- **Description:** ticks() truncates (12.9 s -> 12.0 s). Overflow is not an issue (LongInteger multiply 10000000&). A Stopped at < 1 s sends PositionTicks 0 which a server may treat as clear-resume (UNVERIFIED).
- **Evidence:** Consolidator re-read Playback.bs:787-791: `whole = Int(secs); if whole < 0 then whole = 0; return whole * 10000000&`.
- **Root cause:** Deliberate whole-second rounding.
- **Reproduction steps:** Resume a title and press Back within a second of the first frame.
- **Expected:** Position within 0.1 s.
- **Actual or predicted:** Position up to 0.999 s low; 0 for < 1 s.
- **User impact:** Negligible; Stopped at the duration is up to 0.99 s below RunTimeTicks.
- **Recommended correction:** Round to 0.1 s (or ms) and, when started and videoPos <= 0, fall back to lastPos/item.start.
- **Proposed patch:**

```diff
--- a/src/source/Playback.bs
+++ b/src/source/Playback.bs
@@ function ticks(secs as float) as longinteger
-        whole = Int(secs)
-        if whole < 0 then whole = 0
-        return whole * 10000000&
+        tenths = Int(secs * 10)
+        if tenths < 0 then tenths = 0
+        return tenths * 1000000&
(existing tests asserting whole seconds must be updated)
```
(Proposed only; NOT applied anywhere.)

- **Regression test:** ticks(0.9)=9000000; ticks(12.9)=129000000; 0, 1, 6 h boundaries.
- **Implementation effort:** XS
- **Regression risk:** Low

### PLAYER-019: Failed:true Stopped is sent for sessions that played (mid-film error / same-stream retry); Jellyfin then skips the user-data update

- **Severity:** P4
- **Status:** confirmed
- **Confidence:** Confirmed (Cove side by inspection, Jellyfin side per worker B's read of server source); effect Requires server validation
- **Category:** Resume/reporting
- **Affected platform:** Roku
- **Affected server:** Both (esp. Jellyfin)
- **Affected component:** reportFailedStop
- **File path:** src/components/player/PlayerScreen.bs; src/source/Playback.bs
- **Line numbers:** PlayerScreen.bs:1948-1951, 1907, 2097, 2997-2998; Playback.bs:849
- **Function:** reportFailedStop
- **Worker IDs merged:** A-009, B-004
- **Verified by consolidator:** yes
- **Description:** reportFailedStop always sends failed=true even when m.started (Wi-Fi blip after 1 h -> same-stream retry). Jellyfin returns early on playbackFailed (no UpdatePlayState/PlayCount, per worker B), so the final position is only what the last 10 s Progress saved. Downgraded: up to 10 s of position, retry itself restarts at the correct local position.
- **Evidence:** Consolidator re-read PlayerScreen.bs:1948-1951: `report("/Sessions/Playing/Stopped", false, atSec, true)` regardless of m.started; 2997-2998 `if m.failed then reportFailedStop(atSec)`.
- **Root cause:** 'Failed' meant for sessions that never played is reused after the first frame.
- **Reproduction steps:** Force a mid-playback HLS error, let the same-stream retry run, then read the user-data position.
- **Expected:** Position since the last Progress stored.
- **Actual or predicted:** Predicted: up to 10 s of position lost on Jellyfin.
- **User impact:** Small resume-point regression.
- **Recommended correction:** Send Failed only when not m.started.
- **Proposed patch:**

```diff
--- a/src/components/player/PlayerScreen.bs
+++ b/src/components/player/PlayerScreen.bs
@@ sub reportFailedStop(atSec as float)
-    report("/Sessions/Playing/Stopped", false, atSec, true)
+    report("/Sessions/Playing/Stopped", false, atSec, not m.started)
```
(Proposed only; NOT applied anywhere.)

- **Regression test:** reportBody assertions on the restartAt path.
- **Implementation effort:** XS
- **Regression risk:** Low-Medium

### PLAYER-020: Zero position is ambiguous in the Stopped report (lastPos kept on a real 0; Video node reading 0 trusted when started)

- **Severity:** P4
- **Status:** confirmed
- **Confidence:** Confirmed by code inspection (lastPos rule); node-reads-0 Requires hardware validation
- **Category:** Reporting
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** report / stopPositionSecs
- **File path:** src/components/player/PlayerScreen.bs; src/source/Playback.bs
- **Line numbers:** PlayerScreen.bs:4107-4118, 4010, 2416; Playback.bs:825-830
- **Function:** report / stopPositionSecs
- **Worker IDs merged:** B-003, A-011
- **Verified by consolidator:** yes
- **Description:** `if atSec > 0 then m.lastPos = atSec` and the body sends m.lastPos, so a true 0 (Start over then Back) reports the old position. Conversely stopPositionSecs(started=true) trusts m.video.position even if the node reads 0 after stop/finished (code comments PL-1/PL-10).
- **Evidence:** Consolidator re-read PlayerScreen.bs:4107-4108.
- **Root cause:** 0 is used as 'unknown' and also covers a legitimate 0.
- **Reproduction steps:** Resume at 45:00, choose Start over, press Back immediately.
- **Expected:** Stored resume cleared (~0).
- **Actual or predicted:** Stored resume stays at ~45:00; opposite case: Stopped at 0 clears a valid resume.
- **User impact:** Minor and rare.
- **Recommended correction:** Pass an explicit positionKnown flag; `if started and videoPos > 0` in stopPositionSecs.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** stopPositionSecs(true,0,1234,0)=1234; report-position selection with atSec=0 after a seek command.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-021: Log redaction gaps (escaped JSON, Secret=)

- **Severity:** P4
- **Status:** confirmed
- **Confidence:** Confirmed by code inspection
- **Category:** Security / logging
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** Util.redact
- **File path:** src/source/Util.bs; src/components/tasks/QuickConnectTask.bs; src/source/Log.bs
- **Line numbers:** Util.bs:136-139; QuickConnectTask.bs:39; Log.bs:20-27
- **Function:** Util.redact
- **Worker IDs merged:** B-005
- **Verified by consolidator:** no
- **Description:** The regex does not match escaped JSON such as AccessToken\":\"abc (backslash before the quote) and never masks Secret= (Quick Connect) or Pw. No current path logs such text (defense in depth).
- **Evidence:** Worker B only; not re-read by consolidator.
- **Root cause:** Character class does not allow a backslash.
- **Reproduction steps:** Util.redact of JSON text embedded in an error message.
- **Expected:** ***
- **Actual or predicted:** Token left in diagnostics ring/console.
- **User impact:** Defense in depth only.
- **Recommended correction:** Allow \\? before quotes; add secret|pw|password.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Table tests for escaped JSON, Secret=, X-Emby-Token:, Token=%22..%22.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-022: Bazarr.sameLanguage comment claims 3-letter support that the code lacks

- **Severity:** P4
- **Status:** confirmed
- **Confidence:** High (replay)
- **Category:** Bazarr
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** Bazarr.sameLanguage
- **File path:** src/source/Bazarr.bs
- **Line numbers:** 349-364
- **Function:** Bazarr.sameLanguage
- **Worker IDs merged:** C-007
- **Verified by consolidator:** no
- **Description:** Replay: ('ron','ro',False) ('rum','ro',False) ('eng','en',False); comment lists 'eng' as accepted.
- **Evidence:** lang_match.py output (Bazarr line): [('ro','ro',True), ('ron','ro',False), ('rum','ro',False), ('ro-RO','ro',True), ('en:hi','en',True), ('eng','en',False), ('pt-BR','pb',False)].
- **Root cause:** No shared code table.
- **Reproduction steps:** Provider returns 3-letter language.
- **Expected:** Row kept.
- **Actual or predicted:** Row dropped silently ('No subtitles found').
- **User impact:** Rare (Bazarr normally returns code2).
- **Recommended correction:** Share the Tracks code table; fix the comment.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Table test.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-023: seekBy clamp order gives a negative target on media shorter than 5 s

- **Severity:** P4
- **Status:** confirmed
- **Confidence:** Confirmed by consolidator inspection (practical relevance: no real media this short)
- **Category:** Logic
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** seekBy
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 3584-3586
- **Function:** seekBy
- **Worker IDs merged:** F-001
- **Verified by consolidator:** yes
- **Description:** `if target < 0 then target = 0` runs before `if d > 0 and target > d - 5 then target = d - 5`; for d < 5 s the second clamp yields a negative value that reaches m.video.seek.
- **Evidence:** Consolidator re-read PlayerScreen.bs:3584-3586 (exact order as described).
- **Root cause:** Clamp order; seekToChapter/jumpChapter clamp correctly.
- **Reproduction steps:** duration 3 s, delta +1.
- **Expected:** target >= 0.
- **Actual or predicted:** negative seek target.
- **User impact:** None in practice.
- **Recommended correction:** Apply the upper bound first.
- **Proposed patch:**

```diff
--- a/src/components/player/PlayerScreen.bs
+++ b/src/components/player/PlayerScreen.bs
@@ sub seekBy
-    if target < 0 then target = 0
     if d > 0 and target > d - 5 then target = d - 5
+    if target < 0 then target = 0
```
(Proposed only; NOT applied anywhere.)

- **Regression test:** seekBy with duration 3 s, delta +1 -> target >= 0 (PLAYER-T-065).
- **Implementation effort:** XS
- **Regression risk:** Low

### PLAYER-024: Small unbounded per-player collections (bufSessions, orphans, finished fire-tasks)

- **Severity:** P4
- **Status:** confirmed
- **Confidence:** Confirmed existence; impact negligible/UNVERIFIED
- **Category:** State growth
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** onBuffering / orphanPlayTask / fire
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 1254-1266 (bufSessions 124/1263-1265), 985, 4127, 4235-4245
- **Function:** onBuffering / orphanPlayTask / fire
- **Worker IDs merged:** A-015, D-007
- **Verified by consolidator:** yes
- **Description:** m.bufSessions gains one key per stream session and is never cleared (initialised at 124); m.orphans entries are removed only when their task answers; finished ApiTask nodes remain in the scene tasks group until the next fire().
- **Evidence:** Consolidator grep: bufSessions assigned at 124 (init) and 1263-1265 only.
- **Root cause:** No cleanup in resetState/close.
- **Reproduction steps:** Many restarts in one player instance.
- **Expected:** Bounded.
- **Actual or predicted:** Bounded; dozens of keys at most.
- **User impact:** Negligible.
- **Recommended correction:** Clear bufSessions in resetState; cap orphans; optional sweep in onPlayerDone.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Node-count before/after in the stress plan.
- **Implementation effort:** XS
- **Regression risk:** Low

### PLAYER-025: Voice 'seek' uses m.video.position and ignores a pending seek target

- **Severity:** P4
- **Status:** confirmed
- **Confidence:** Confirmed by code inspection (impact minor)
- **Category:** Seek
- **Affected platform:** Roku (voice)
- **Affected server:** Both
- **Affected component:** handleTransport
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 5127 vs currentPos 3570
- **Function:** handleTransport
- **Worker IDs merged:** A-017
- **Verified by consolidator:** no
- **Description:** Voice seek adds to m.video.position; keys use currentPos() which includes a pending seek target.
- **Evidence:** Worker A only.
- **Root cause:** Different position source.
- **Reproduction steps:** Press Right then say 'skip forward 30 seconds' within 0.8 s.
- **Expected:** Relative to the pending target.
- **Actual or predicted:** Relative to the old position.
- **User impact:** Minor.
- **Recommended correction:** Use currentPos().
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Unit test with a pending seekTarget.
- **Implementation effort:** XS
- **Regression risk:** Low

### PLAYER-026: Duplicate full item fetch right after the first frame (checkStreams 'start')

- **Severity:** P4
- **Status:** confirmed
- **Confidence:** Confirmed by code inspection; downgraded from worker D's P3 (impact only estimated)
- **Category:** Duplicate requests / startup
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** onState / checkStreams
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 1782 (worker cited 1790-1795), 5440-5450
- **Function:** onState / checkStreams
- **Worker IDs merged:** D-001
- **Verified by consolidator:** yes
- **Description:** At the first frame the player issues GET /Users/{u}/Items/{id}?Fields=... again to detect subtitles added meanwhile although the same document was loaded seconds earlier (throttled only 5 s by m.streamsClock).
- **Evidence:** Consolidator re-read: `checkStreams("start")` at PlayerScreen.bs:1782 (first frame); function defined at 5440.
- **Root cause:** Feature re-validates tracks unconditionally.
- **Reproduction steps:** Play any episode with the console on; two item GETs.
- **Expected:** Reuse the info just fetched.
- **Actual or predicted:** [estimated] extra multi-KB request + parse during the first seconds.
- **User impact:** Marginally slower start on slow WAN/low-end CPU; extra server load.
- **Recommended correction:** Skip checkStreams('start') when info age < 60 s, or defer to 30 s after first frame.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Pure streamsCheckDue(infoAgeMs, why) test; hardware: count item GETs per open.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-027: Voice/transport commands act underneath pickers and panels

- **Severity:** P4
- **Status:** confirmed
- **Confidence:** Confirmed by code inspection (guards absent); voice flow Requires hardware validation; downgraded from worker E's P3
- **Category:** Voice / focus
- **Affected platform:** Roku voice (roInput)
- **Affected server:** n/a
- **Affected component:** handleTransport
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 5074-5160
- **Function:** handleTransport
- **Worker IDs merged:** E-003
- **Verified by consolidator:** yes
- **Description:** handleTransport guards only still, upNext and closing. With a picker/Subtitles/Chapters panel open, forward/rewind/seek/skip/replay still run: seekBy -> OSD under the panel, applySeek resumes the video while pausedByPicker is true. (The error-panel + next case is PLAYER-001.)
- **Evidence:** Consolidator re-read 5074-5110: no m.picker test.
- **Root cause:** No overlay guard.
- **Reproduction steps:** Open the Subtitles panel, say 'skip forward 30 seconds'.
- **Expected:** Command rejected or panel closed first.
- **Actual or predicted:** Video plays behind the panel; flags inconsistent.
- **User impact:** Minor.
- **Recommended correction:** Return {status:"error"} (or close the picker) when m.picker <> invalid.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** handleTransport with picker set returns non-success and leaves the video paused.
- **Implementation effort:** S
- **Regression risk:** Low


## B. Potential risks (30), need device or server validation

### PLAYER-028: No stall watchdog after the first frame (and none during the PlayTask request except the 30 s HTTP timeout)

- **Severity:** P3
- **Status:** risk
- **Confidence:** Requires hardware validation
- **Category:** Stuck buffering/loading
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** onState / onWatchdog
- **File path:** src/components/player/PlayerScreen.bs; PlayerScreen.xml; PlayTask.bs
- **Line numbers:** 1764, 463, 1047-1048, 1722, 1871-1880; xml:253; PlayTask.bs:23
- **Function:** onState / onWatchdog
- **Worker IDs merged:** A-008, D-008
- **Verified by consolidator:** yes
- **Description:** The 45 s watchdog is stopped at the first frame and onWatchdog returns when m.started. A mid-film stall that neither errors nor recovers leaves the loader up indefinitely (Back still works). Worker A rated P3, worker D P2; consolidated P3 (no device evidence).
- **Evidence:** Consolidator re-read: `m.watchdog.control = "stop"` on first 'playing' (1764); onWatchdog `if m.started or m.closing or m.playTask <> invalid then return` (1872-1873).
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** After N s of buffering offer 'Still buffering - Retry / Back'.
- **Actual or predicted:** Predicted: depends on firmware HLS retry timeouts; long spinner without explanation.
- **User impact:** Long spinner with no explanation.
- **Recommended correction:** Re-arm a longer (e.g. 90 s) buffering watchdog on 'buffering' when m.started, mapped to errorFallback("same").
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Pure test of the timer rule; device network-cut test (DROP, not RST, 2 min).
- **Implementation effort:** M
- **Regression risk:** Medium

### PLAYER-029: Emby: H.264 level >= 5 HLS remux is not capped (PR #310 is Jellyfin-only); convertMemo is not persisted, so a failing first request repeats on every Play

- **Severity:** P3
- **Status:** risk
- **Confidence:** Requires server validation + hardware validation
- **Category:** Playback decision / unnecessary transcode
- **Affected platform:** Roku
- **Affected server:** Emby
- **Affected component:** Playback.profile / h264HlsLevelProfile
- **File path:** src/source/Playback.bs; src/components/player/PlayerScreen.bs
- **Line numbers:** Playback.bs:59-60, 92-102, 299; PlayerScreen.bs:36, 1666, 1695-1697
- **Function:** Playback.profile / h264HlsLevelProfile
- **Worker IDs merged:** A-010, B-008
- **Verified by consolidator:** yes
- **Description:** h264HlsLevelProfile() (VideoLevel <= 42, Container hls) is pushed only when jellyfin=true. On Emby an H.264 level 5.x MKV may be copied into HLS-ts (default Start MKV Files as a Stream ON). The same playlist failed on a Streambar through Jellyfin (error -3, 'invalid or corrupt playlist'). On Emby the Roku error would go to errorAction 'convert' (full server transcode), repeated on every Play because convertMemo lives in the player instance. Rated P2 by worker B, P3 by worker A; consolidated P3: the fallback is bounded and Emby is untested.
- **Evidence:** Consolidator re-read Playback.bs:56-60: `if jellyfin then codecProfiles.push(h264HlsLevelProfile())` with comment 'Emby isn't verified and stays as it was'. Device evidence (PR #310, Liviu, Streambar + Jellyfin): five titles pass; Emby not tested.
- **Root cause:** See description.
- **Reproduction steps:** Emby, an H.264 High@5.1 1080p MKV, Roku Streambar, default settings.
- **Expected:** Direct play, or an Emby re-encode.
- **Actual or predicted:** Predicted: playlist rejected by the Roku, then 45 s watchdog or error -> converted retry (extra latency up to 45 s).
- **User impact:** Slow/failed first start for level >= 5.0 H.264 on Emby.
- **Recommended correction:** Add an Emby-compatible VideoLevel condition (validate on the server first) or persist the memo per item+source for the app session.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Profile-shape test per server type; streamFrom test for an Emby source with Level 51.
- **Implementation effort:** M
- **Regression risk:** Medium

### PLAYER-030: Text subtitle codecs not in isTextCodec are labelled 'burned in' and force a video transcode

- **Severity:** P3
- **Status:** risk
- **Confidence:** Probable (needs server-side check of supported conversions)
- **Category:** Unnecessary transcode
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** Tracks.isTextCodec
- **File path:** src/source/Tracks.bs
- **Line numbers:** Tracks.bs:9-14, 55-66
- **Function:** Tracks.isTextCodec
- **Worker IDs merged:** B-007
- **Verified by consolidator:** yes
- **Description:** Only srt, subrip, ass, ssa, vtt, webvtt, mov_text, text, smi, sami, ttml count as text. Other text formats (e.g. subviewer, microdvd, mpl2, jacosub) are treated as images and go through the burn path although the server can convert text formats to SRT.
- **Evidence:** Consolidator re-read Tracks.bs:9-14: the list is exactly as described.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Take the server's IsTextSubtitleStream / SupportsExternalStream flag instead of a hard-coded list; fall back to the list.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Tracks fixture with IsTextSubtitleStream:true, Codec:'microdvd' expecting isText=true.
- **Implementation effort:** S-M
- **Regression risk:** Low-Medium

### PLAYER-031: 'Start MKV Files as a Stream' defaults ON: every MKV goes through a server HLS remux

- **Severity:** P3
- **Status:** risk
- **Confidence:** Requires hardware validation + server validation
- **Category:** Transcode decisions / design
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** Playback.wantsMkvStream
- **File path:** src/source/Playback.bs; src/components/player/PlayerScreen.bs
- **Line numbers:** Playback.bs:441-450, 498-504, 193; PlayerScreen.bs:907-927
- **Function:** Playback.wantsMkvStream
- **Worker IDs merged:** B-009
- **Verified by consolidator:** yes
- **Description:** wantsMkvStream returns true for any MKV (min bitrate 0), so even a file the Roku can direct-play starts as EnableDirectPlay=false & AllowVideoStreamCopy=true. The author measured 7.8 s -> 1.8 s (per worker B). Costs: server remux on every MKV start; Dolby Vision RPU/HDR10+ dynamic metadata may not survive an ffmpeg copy into mpegts (UNVERIFIED); per-user concurrent transcode limits (handled by nostream fallback).
- **Evidence:** Consolidator re-read Playback.bs:502 `if mkvStreamMinBitrate() <= 0 then return true`.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Keep the default but exempt DV/HDR10+ sources or restrict to sources where Direct Play measured slow; add a diagnostics line.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** wantsMkvStream with a DV profile 8 source (policy decision).
- **Implementation effort:** S
- **Regression risk:** Medium

### PLAYER-032: DTS passthrough accepts every DTS flavour with no profile condition

- **Severity:** P3
- **Status:** risk
- **Confidence:** Requires hardware validation
- **Category:** Audio decision
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** Playback.profile
- **File path:** src/source/Playback.bs; src/source/DeviceCaps.bs
- **Line numbers:** Playback.bs:20-24; DeviceCaps.bs:27
- **Function:** Playback.profile
- **Worker IDs merged:** B-010
- **Verified by consolidator:** yes
- **Description:** With the preference on and canDecodeAudio('dts'), the DirectPlay audio list gets dts,dca with no AudioProfile/channel condition; servers use codec dts for core, DTS-HD MA/HRA and DTS:X, so lossless variants direct-play. Whether the Roku/receiver accept them is hardware dependent.
- **Evidence:** Consolidator re-read Playback.bs:20-24: dts/dca appended without conditions when Prefs.dtsPassthrough() and caps.dts.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Add a VideoAudio CodecProfile for dts with an AudioProfile condition unless hardware testing shows lossless passes.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Profile test with dtsPassthrough=on expecting the extra condition.
- **Implementation effort:** S
- **Regression risk:** Low-Medium

### PLAYER-033: No capability detection for VP9, AV1, MPEG-2, VC-1, Opus: always converted

- **Severity:** P3
- **Status:** risk
- **Confidence:** Requires hardware validation
- **Category:** Unnecessary transcode
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** Playback.profile / DeviceCaps.get
- **File path:** src/source/Playback.bs; src/source/DeviceCaps.bs
- **Line numbers:** Playback.bs:14-20, 75; DeviceCaps.bs:7-32
- **Function:** Playback.profile / DeviceCaps.get
- **Worker IDs merged:** B-011
- **Verified by consolidator:** yes
- **Description:** DirectPlay video list is h264 + hevc (if decodable); audio list aac/mp3/flac/eac3/ac3(/dts). VP9, AV1, Opus, Vorbis are never offered, so they are always converted even on models that may decode them.
- **Evidence:** Consolidator re-read Playback.bs:14-20: video list is h264 (+hevc); audio list as above.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Extend DeviceCaps.get() with canDecodeVideo for vp9/av1 and canDecodeAudio for opus; add to DirectPlay only when true.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Profile tests with a stubbed caps dictionary.
- **Implementation effort:** M
- **Regression risk:** Medium

### PLAYER-034: One shared codec list for all DirectPlay containers

- **Severity:** P3
- **Status:** risk
- **Confidence:** Requires hardware validation
- **Category:** Playback decision
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** Playback.profile
- **File path:** src/source/Playback.bs
- **Line numbers:** Playback.bs:74-76
- **Function:** Playback.profile
- **Worker IDs merged:** B-012
- **Verified by consolidator:** no
- **Description:** A single DirectPlayProfile covers mkv, mp4, m4v, mov and ts with one audio list, so FLAC/MP3 in mp4/mov/ts or HEVC in mov/ts direct-play if the codec string matches. Roku support per container/codec pair is UNVERIFIED; a failure shows as an error followed by the bounded converted retry.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Split into per-container profiles from Roku's documented support after hardware testing.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Profile-shape tests per container.
- **Implementation effort:** M
- **Regression risk:** Medium

### PLAYER-035: Emby ActiveEncodings cleanup verb/route not confirmed in current docs

- **Severity:** P3
- **Status:** risk
- **Confidence:** Requires server validation
- **Category:** Orphaned transcodes
- **Affected platform:** Roku
- **Affected server:** Emby
- **Affected component:** stopEncoding / stopEncodingFor
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 4046-4068
- **Function:** stopEncoding / stopEncodingFor
- **Worker IDs merged:** B-013
- **Verified by consolidator:** partly
- **Description:** Cove sends DELETE /Videos/ActiveEncodings?DeviceId&PlaySessionId three times (0, 2, 6 s). Emby's current REST reference (per worker B's search snippets) lists POST /Videos/ActiveEncodings/Delete; DELETE comes from the older Emby.ApiClient. Emby Stopped is reported (third-party note) not to end the encoder. If DELETE were dropped every Emby remux/transcode would orphan until server idle timeout.
- **Evidence:** Consolidator re-read PlayerScreen.bs:4046-4068: path is /Videos/ActiveEncodings?DeviceId=...&PlaySessionId=..., fire("DELETE", ...) at 0/2000/6000 ms. Emby doc claims not re-verified (Emby docs not fetched by consolidator).
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** On Emby, if DELETE returns 404/405 fall back to POST /Videos/ActiveEncodings/Delete (same query) and remember the working form.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** fire fallback test with a 405.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-036: Romanian comma-below glyphs in drawn subtitles depend on the Roku system font

- **Severity:** P3
- **Status:** risk
- **Confidence:** Low-Medium; UNVERIFIED; downgraded from worker C's P2
- **Category:** Fonts / rendering
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** Subs.style
- **File path:** src/source/Subs.bs; SubtitleLayer.bs
- **Line numbers:** Subs.bs:167 (fontUri); SubtitleLayer.bs:16-23
- **Function:** Subs.style
- **Worker IDs merged:** C-008
- **Verified by consolidator:** yes
- **Description:** Subtitle text uses font:MediumSystemFontFile, never src/fonts. The bundled Inter covers every Romanian character; the Roku system font coverage cannot be inspected here. If U+0218/0219/021A/021B are missing they would render as boxes while cedilla forms work; there is no fallback.
- **Evidence:** Consolidator re-read Subs.bs:167 `fontUri: "font:MediumSystemFontFile"`. Script result (font_cmap.py, re-run): all 14 characters (ă â î ș ț Ă Â Î Ș Ț ş ţ Ş Ţ) = True in Inter-Regular, Inter-Medium and Inter-Bold; this says nothing about the system font.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Draw subtitles with bundled Inter (adjust fontSize/metrics) or map comma-below to cedilla if a probe shows a missing glyph.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** On-device screenshot of the layer sample text with the 14 characters.
- **Implementation effort:** S-M
- **Regression risk:** Low

### PLAYER-037: In-place audio switch maps by list position and verifies against its own choice

- **Severity:** P3
- **Status:** risk
- **Confidence:** Medium (code); UNVERIFIED on device
- **Category:** Audio track switch
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** Tracks.rokuAudioTrack / onAudioSwitchCheck
- **File path:** src/source/Tracks.bs; src/components/player/PlayerScreen.bs
- **Line numbers:** Tracks.bs:731-761; PlayerScreen.bs:2930-2982
- **Function:** Tracks.rokuAudioTrack / onAudioSwitchCheck
- **Worker IDs merged:** C-009
- **Verified by consolidator:** no
- **Description:** With equal track counts it uses rokuTracks[at] where 'at' is the position in the server audio list; only the language is compared (sameLanguage, where '' / und match anything). Two tracks of the same language could be swapped if the Roku orders differently, and onAudioSwitchCheck compares to the id it requested, so a mapping mismatch is not detected.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Require a unique language in the list or compare codec/channels; else restart through the server.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Mapping test with two same-language tracks.
- **Implementation effort:** M
- **Regression risk:** Low

### PLAYER-038: Session subtitle cache uses ReadAsciiFile/WriteAsciiFile on UTF-8 text

- **Severity:** P3
- **Status:** risk
- **Confidence:** Low; UNVERIFIED
- **Category:** Encoding
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** ApiTask readCached / saveCached
- **File path:** src/components/tasks/ApiTask.bs; src/source/Api.bs
- **Line numbers:** ApiTask.bs:69, 85; Api.bs:152-157
- **Function:** ApiTask readCached / saveCached
- **Worker IDs merged:** C-010
- **Verified by consolidator:** partly
- **Description:** First load uses getString() (UTF-8); cache reuse uses the ASCII file APIs. If they differ on a firmware, ă î ș ț would show correctly the first time and be corrupted after 'subtitle reuse'. Never exercised with non-ASCII by static analysis.
- **Evidence:** Consolidator confirmed the API names exist at ApiTask.bs:69 (ReadAsciiFile) and :85 (WriteAsciiFile); runtime behaviour not verifiable here.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Verify the round-trip on a device; if lossy, store with a UTF-8-safe API.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Device round-trip of 'Stefan Tepes ăâî' (with comma-below forms) written and read back.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-039: Legacy Romanian encodings (Windows-1250 / ISO-8859-2) rely entirely on the server; no test

- **Severity:** P3
- **Status:** risk
- **Confidence:** Medium (C); Low (F)
- **Category:** Encoding
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** Subs.parseSrt
- **File path:** src/source/Subs.bs; src/source/Playback.bs
- **Line numbers:** Subs.bs parseSrt (BOM strip only); Playback.bs:857-861
- **Function:** Subs.parseSrt
- **Worker IDs merged:** C-011, F-005
- **Verified by consolidator:** no
- **Description:** Cove reads the server's SRT. Servers convert external files to UTF-8 only if charset detection succeeds; short Romanian files are commonly mis-detected. Cove has no U+FFFD/mojibake check and no user override; cedilla (ş ţ) and comma-below (ș ț) are never unified. BOM and CRLF are tested (test_v181_parse_crlf_bom); diacritics and legacy encodings are not.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Detect mojibake and tell the user; document the server-side setting; add diacritics tests.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Parse tests with diacritics; Latin-2 bytes (PLAYER-T-030).
- **Implementation effort:** M
- **Regression risk:** Low

### PLAYER-040: Jellyfin trickplay tile image may be a very large texture on HD Rokus

- **Severity:** P3
- **Status:** risk
- **Confidence:** Requires hardware validation; downgraded from worker D's P2 (no measurement)
- **Category:** Image/texture memory
- **Affected platform:** Roku
- **Affected server:** Jellyfin
- **Affected component:** trickplayInfo / showPreview / releasePreview
- **File path:** src/source/Playback.bs; src/components/player/PlayerScreen.bs
- **Line numbers:** Playback.bs:1066-1100; PlayerScreen.bs:3886, 3959, 5545
- **Function:** trickplayInfo / showPreview / releasePreview
- **Worker IDs merged:** D-009
- **Verified by consolidator:** partly
- **Description:** A Jellyfin default 320 px, 10x10 tile sheet is one 3200x1800 image (~23 MB decoded RGBA [estimated]) loaded as a single Poster when the user scrubs; released on hide, but each new tile allocates another while the previous is freed asynchronously.
- **Evidence:** Consolidator confirmed the source comment (PlayerScreen.bs:3886 'a Jellyfin tile image is up to 3200 x 1800') and `img.width = 320 * th.cols` (3959). Memory size is an estimate, not measured.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Measure first; if bad, request a smaller trickplay width or disable preview on low-limit devices (GetChannelMemoryLimit).
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** 100 seeks across tile boundaries on an HD-class device; read available memory and r2d2_bitmaps.
- **Implementation effort:** M
- **Regression risk:** Medium

### PLAYER-041: Closed player kept alive by in-flight tasks (up to 120 s)

- **Severity:** P3
- **Status:** risk
- **Confidence:** Requires hardware validation
- **Category:** Node retention
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** discardPending / requestSubPart
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 4133-4137, 1473, 3842, 985
- **Function:** discardPending / requestSubPart
- **Worker IDs merged:** D-011
- **Verified by consolidator:** no
- **Description:** Task nodes observing 'response' with a callback in the player keep the PlayerScreen alive until the task ends; discard deletes the file but does not cancel the transfer. After Back a slow BIF (<= 60 s) or subtitle piece (<= 120 s) could pin the player subtree.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** In close(), unobserveField('response') on each pending task.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Node count (sgnodes roots) / available memory over 2 min, repeated 50 times.
- **Implementation effort:** XS
- **Regression risk:** Low

### PLAYER-042: Playback Info refresh allocates Font/Label nodes every 1.5 s even when the panel is hidden

- **Severity:** P3
- **Status:** risk
- **Confidence:** Probable (Requires hardware validation)
- **Category:** Performance / memory
- **Affected platform:** Roku
- **Affected server:** Both (low-end Roku)
- **Affected component:** refreshPlaybackInfo / addRowLabel
- **File path:** src/components/player/PlayerScreen.bs; src/components/player/PlaybackInfoOverlay.bs
- **Line numbers:** PlayerScreen.bs:4559-4570, 4683-4805; PlaybackInfoOverlay.bs:18-52
- **Function:** refreshPlaybackInfo / addRowLabel
- **Worker IDs merged:** E-004
- **Verified by consolidator:** partly
- **Description:** m.pbInfo.lines is rebuilt on every tick with no change detection; addRowLabel creates one Font node per label; pbInfo.visible=false does not stop the timer; askSessionInfo network call every 3 s.
- **Evidence:** Consolidator re-read refreshPlaybackInfo (4559-4570: lines rebuilt each tick; stops only when m.closing) and PlaybackInfoOverlay.bs:40-46 (`createObject("roSGNode","Font")` per label). Cost on device not measured.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Share two Font nodes, skip the rebuild when lines are identical, stop the timer while hidden.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Setting lines twice with the same content creates no new children.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-043: Instant Resume depends on run_as_process, which Roku announced for sunset

- **Severity:** P3
- **Status:** risk
- **Confidence:** Requires hardware validation; downgraded from worker E's P2 (could not verify the 15.2 outcome or the attribute name)
- **Category:** Platform lifecycle
- **Affected platform:** Roku OS >= 15.2
- **Affected server:** n/a
- **Affected component:** customSuspend / customResume
- **File path:** src/manifest; src/components/MainScene.bs
- **Line numbers:** manifest:16-21; MainScene.bs customSuspend/customResume (~2405-2470)
- **Function:** customSuspend / customResume
- **Worker IDs merged:** E-005
- **Verified by consolidator:** partly
- **Description:** The app's suspend/resume model relies on sdk_instant_resume=1 and run_as_process=1 (manifest lines 20-21). Worker E cites a Roku blog (20 Jan 2026) that the flag is 'currently still required for Instant Resume' and planned for sunset in OS 15.2. Neither the 15.2 outcome nor that sdk_instant_resume is a documented attribute name could be verified.
- **Evidence:** Consolidator confirmed manifest lines 20-21 (sdk_instant_resume=1, run_as_process=1). Roku blog content not re-fetched.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Re-check the current Roku Instant Resume docs and test on OS 15.2+.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Device: Home -> relaunch during playback resumes the page, no stuck player.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-044: Early-end heuristic reads the subtitle clock (m.subPos)

- **Severity:** P4
- **Status:** risk
- **Confidence:** UNVERIFIED
- **Category:** Playback correctness
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** onState finished branch / syncSubClock
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 1800, 1369-1375, 2126
- **Function:** onState finished branch / syncSubClock
- **Worker IDs merged:** A-012
- **Verified by consolidator:** no
- **Description:** endedEarly(m.subPos, ...) uses a variable maintained for subtitle sync and overwritten by jump targets; a seek target or an ignored report during subJump can differ from the true position when 'finished' fires.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Track m.lastVideoPos from onPosition separately.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Early-end decision test with a pending jump.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-045: playEpisode leaves m.started=true and progressTimer running until the queued begin runs

- **Severity:** P4
- **Status:** risk
- **Confidence:** UNVERIFIED (hardware timing)
- **Category:** Lifecycle/race
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** playEpisode / markIfWatched
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 2633-2673, 3993, 4024, 4089
- **Function:** playEpisode / markIfWatched
- **Worker IDs merged:** A-013
- **Verified by consolidator:** no
- **Description:** If close() runs between `m.top.item = ni` and begin, markIfWatched would POST PlayedItems for the NEW item id with the OLD position (only when the old position was in the credits and < 90 %).
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Set m.started=false and stop progressTimer inside playEpisode after reporting.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** close() between item set and begin; assert no PlayedItems for the new id.
- **Implementation effort:** XS
- **Regression risk:** Low

### PLAYER-046: Synchronous work on the render thread at each title start (DeviceCaps.get, 8 registry reads, roDeviceInfo diagnostics, DeleteFile loops)

- **Severity:** P4
- **Status:** risk
- **Confidence:** UNVERIFIED (not measured)
- **Category:** Render-thread blocking
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** refreshPrefs / startContentMarks / clearThumbFiles
- **File path:** src/components/player/PlayerScreen.bs; src/source/DeviceCaps.bs
- **Line numbers:** PlayerScreen.bs:214-226, 496-522, 1684, 3967-3985, 4029
- **Function:** refreshPrefs / startContentMarks / clearThumbFiles
- **Worker IDs merged:** A-014, D-014, E-012
- **Verified by consolidator:** partly
- **Description:** ~8 canDecode* calls once per player, 8 registry reads on every begin and picker close, roDeviceInfo (GetVideoMode/GetConnectionInfo/GetDisplayProperties) for diagnostics before video.content is set, and one DeleteFile per preview file on close. No synchronous HTTP on the render thread was found (all network via ApiTask/PlayTask).
- **Evidence:** Consolidator re-read PlayerScreen.bs:3974-3978 (one DeleteFile per thumb file) and the 8-read refreshPrefs call at resetState:229. Costs not measured.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Cache DeviceCaps in m.global; batch prefs; gate diagnostics calls behind a setting.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Measure start latency with and without the diagnostics calls.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-047: Possible type mismatch on item.start in begin()

- **Severity:** P4
- **Status:** risk
- **Confidence:** UNVERIFIED (producers not fully traced)
- **Category:** Null/type access
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** begin
- **File path:** src/components/player/PlayerScreen.bs; src/components/MainScene.bs
- **Line numbers:** PlayerScreen.bs:359-363; MainScene.bs:781
- **Function:** begin
- **Worker IDs merged:** A-016
- **Verified by consolidator:** no
- **Description:** `m.startAt = it.start; if rw>0 and m.startAt > 1` where start comes from an action payload; elsewhere Util.toNumber(m.top.item.start) is used (4010). An invalid start would raise a type mismatch.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Util.toNumber(it.start) at 359.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** begin() with item.start invalid.
- **Implementation effort:** XS
- **Regression risk:** Low

### PLAYER-048: Emby gets Authorization: MediaBrowser first rather than X-Emby-Authorization (fallback on 401 may resend a POST once)

- **Severity:** P4
- **Status:** risk
- **Confidence:** Requires server validation
- **Category:** Auth
- **Affected platform:** Roku
- **Affected server:** Emby
- **Affected component:** Api.headers / afterAuth
- **File path:** src/source/Api.bs
- **Line numbers:** 17-33, 610-634
- **Function:** Api.headers / afterAuth
- **Worker IDs merged:** B-014
- **Verified by consolidator:** no
- **Description:** Fallback to X-Emby-Authorization + X-Emby-Token on 401 covers a refusal, but POST bodies are resent once, so the first state-changing request after sign-in may be sent twice. Worker B: no correction required.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** None required; add a test of an Emby 401->200 sequence on PlaybackInfo.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Emby 401->200 sequence on a POST.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-049: Direct Play URL is hand-built; DirectStreamUrl is ignored

- **Severity:** P4
- **Status:** risk
- **Confidence:** Probable
- **Category:** URL building
- **Affected platform:** Roku
- **Affected server:** Both (Emby more)
- **Affected component:** Playback.streamFrom
- **File path:** src/source/Playback.bs
- **Line numbers:** 331-343
- **Function:** Playback.streamFrom
- **Worker IDs merged:** B-016
- **Verified by consolidator:** no
- **Description:** URL is /Videos/{id}/stream?static=true&MediaSourceId&PlaySessionId&DeviceId plus a token; the container->streamFormat mapping defaults to mp4 for containers other than mkv/ts, so a future container (e.g. avi) would be mislabelled.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Use the server-provided URL when present; keep the hand-built URL as fallback.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** streamFrom with DirectStreamUrl present.
- **Implementation effort:** S
- **Regression risk:** Low-Medium

### PLAYER-050: DeviceId comes from getChannelClientId()

- **Severity:** P4
- **Status:** risk
- **Confidence:** Requires hardware validation
- **Category:** Auth lifecycle
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** Util.deviceId
- **File path:** src/source/Util.bs
- **Line numbers:** 146-148
- **Function:** Util.deviceId
- **Worker IDs merged:** B-017
- **Verified by consolidator:** no
- **Description:** Stable per channel/device but channel-scoped; may change if the channel is removed and re-added (to be confirmed). A new id creates a new device entry on the server.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Persist the first value in the registry and reuse it.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Device: reinstall and compare ids.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-051: AutoOpenLiveStream=true without LiveStreamId handling

- **Severity:** P4
- **Status:** risk
- **Confidence:** Probable
- **Category:** Orphaned server resources
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** Playback.infoQuery / reportBody
- **File path:** src/source/Playback.bs
- **Line numbers:** 176, 805-820
- **Function:** Playback.infoQuery / reportBody
- **Worker IDs merged:** B-018
- **Verified by consolidator:** no
- **Description:** PlaybackInfo always asks to open live streams automatically, but reports and cleanup never carry LiveStreamId. The app plays no Live TV channels; only library items backed by a live-stream source (some STRM/HDHomeRun sources) would matter. Not reproduced.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Send AutoOpenLiveStream=false unless RequiresOpening; or pass LiveStreamId to Stopped.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Server test with a live-stream-backed item.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-052: Subtitle wrap: over-wide word and no line cap; UCase for Small Caps may not upper-case Romanian letters on firmware

- **Severity:** P4
- **Status:** risk
- **Confidence:** Medium; UNVERIFIED
- **Category:** Layout
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** wrapLine
- **File path:** src/components/player/SubtitleLayer.bs
- **Line numbers:** 140-225, 132
- **Function:** wrapLine
- **Worker IDs merged:** C-014
- **Verified by consolidator:** no
- **Description:** wrapLine breaks only at spaces; a cue with > 4-5 lines at 'Larger' can overflow. Width uses Label.boundingRect (no byte-vs-char bug found).
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Hard-break long words; cap lines; test Romanian text at all sizes.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Device screenshot at all sizes.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-053: No cap on subtitle cue count or download size; whole list copied thread->render

- **Severity:** P4
- **Status:** risk
- **Confidence:** Medium / Probable
- **Category:** Memory
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** parseSrt / showCues
- **File path:** src/source/Subs.bs; SubtitleLayer.bs; src/components/player/PlayerScreen.bs
- **Line numbers:** Subs.bs parseSrt; SubtitleLayer.bs:25-43; PlayerScreen.bs:1581-1583, 1664-1668
- **Function:** parseSrt / showCues
- **Worker IDs merged:** C-015, D-013
- **Verified by consolidator:** no
- **Description:** A pathological file (e.g. ASS with thousands of karaoke lines: 50-100k cues) is fully parsed and held. Normal files (<= 3k cues) are fine; a 3 h anime ~3-6k cues [estimated] a few hundred KB.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Reject text > ~5 MB and cues > ~20 k (log line).
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Parse a synthetic 100k-cue file.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-054: Sequential start chain adds round trips before the first frame

- **Severity:** P4
- **Status:** risk
- **Confidence:** Probable (timings not measured)
- **Category:** Startup time
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** begin / startWhenReady
- **File path:** src/components/player/PlayerScreen.bs; PlayTask.bs
- **Line numbers:** PlayerScreen.bs:339-379, 460-483, 1100; PlayTask.bs:17-26
- **Function:** begin / startWhenReady
- **Worker IDs merged:** D-010
- **Verified by consolidator:** no
- **Description:** Critical path = [item info (skipped when the details page hands it over; Home Play key / queue / Next episode request it)] -> PlaybackInfo POST -> set content -> Roku manifest/segments. Per request a new roUrlTransfer + TLS handshake [estimated 100-400 ms WAN each].
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Measure with the existing playerMark lines; prefetch next-episode info during credits.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Capture playerMark lines for details-page open vs Home Play key vs Next episode.
- **Implementation effort:** M
- **Regression risk:** Low-Medium

### PLAYER-055: A new Task node + thread + connection per progress report (2 h ~ 720 tasks)

- **Severity:** P4
- **Status:** risk
- **Confidence:** Probable
- **Category:** Task lifecycle / CPU / network
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** fire
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 1880-1897, 4223-4245
- **Function:** fire
- **Worker IDs merged:** D-012
- **Verified by consolidator:** partly
- **Description:** Each Progress report is a new ApiTask; finished ones are removed on the next fire (<= 1-2 alive). 2 h ~ 720 creations [estimated from code]. Not a leak; cost on weak CPUs unknown.
- **Evidence:** Consolidator re-read fire (4276-4294): new ApiTask per call, finished children removed on the next call.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Measure; if a problem, reuse one report task.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Count Task creations over 2 h.
- **Implementation effort:** M
- **Regression risk:** Medium

### PLAYER-056: Log.line cost per line (redact regexes + roDateTime + print + cross-thread write)

- **Severity:** P4
- **Status:** risk
- **Confidence:** Probable
- **Category:** Logging
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** Log.line
- **File path:** src/source/Log.bs
- **Line numbers:** 22-48
- **Function:** Log.line
- **Worker IDs merged:** D-015
- **Verified by consolidator:** no
- **Description:** Steady-state rate is throttled; bursts ~35 lines at start and ~5 per seek/state change [estimated]. Subtitle drift logging could run for a whole film.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** Measure lines/min over 2 h; consider a >= 10 s gap for drift lines.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Lines/min measurement.
- **Implementation effort:** XS
- **Regression risk:** Low

### PLAYER-057: Video 'stopping' state (OS 12.5+) is not modelled; restart relies on timing

- **Severity:** P4
- **Status:** risk
- **Confidence:** Requires hardware validation
- **Category:** Video lifecycle
- **Affected platform:** Roku OS >= 12.5
- **Affected server:** n/a
- **Affected component:** onState / restartAt
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 1709-1811, 2985-3016, 1047-1063
- **Function:** onState / restartAt
- **Worker IDs merged:** E-010
- **Verified by consolidator:** no
- **Description:** Per Roku Video docs (cited by worker E), setting control play/prebuffer or seek while 'stopping' is unsafe. New content is only assigned after an async PlaybackInfo answer; a fast cached answer could race.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** Requires hardware/server validation; not reproduced in this audit.
- **Expected:** See recommended correction.
- **Actual or predicted:** Predicted from code; not observed.
- **User impact:** See description.
- **Recommended correction:** On restart wait for 'stopped' before assigning content.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Device restart-loop test.
- **Implementation effort:** M
- **Regression risk:** Medium


## C. Enhancements, tech debt and test gaps (17, all P4)

### PLAYER-058: StartTimeTicks is never sent to PlaybackInfo

- **Severity:** P4
- **Status:** enhancement
- **Confidence:** Requires server validation
- **Category:** Resume / transcode
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** Playback.infoQuery
- **File path:** src/source/Playback.bs; src/components/player/PlayerScreen.bs
- **Line numbers:** Playback.bs:175-195; PlayerScreen.bs:1057
- **Function:** Playback.infoQuery
- **Worker IDs merged:** B-015
- **Verified by consolidator:** no
- **Description:** Both servers accept StartTimeTicks; Cove relies on Roku PlayStart over a full-length HLS playlist, so ffmpeg starts at 0 and restarts near the resume point on the first far segment request (throw-away start, latency on large resumes).
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** See description.
- **Expected:** See recommended correction.
- **Actual or predicted:** See description.
- **User impact:** See description.
- **Recommended correction:** Measure; if resume latency on HLS is high, send StartTimeTicks.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Resume-latency measurement.
- **Implementation effort:** S
- **Regression risk:** Medium

### PLAYER-059: ASS/SSA styling, positioning and karaoke are lost (server converts to plain SRT)

- **Severity:** P4
- **Status:** enhancement
- **Confidence:** Medium
- **Category:** Subtitle formats
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** subtitle fetch
- **File path:** src/source/Playback.bs; Subs.bs
- **Line numbers:** Playback.bs:116-126, 857; Subs.bs:17
- **Function:** subtitle fetch
- **Worker IDs merged:** C-012
- **Verified by consolidator:** no
- **Description:** All text codecs are fetched as SRT, so {\an8}, \pos, karaoke and signs layers come out as bottom-centred plain lines; literal \N is not converted by the parser (replay: stays literal). isTextCodec accepts smi/sami/ttml but subtitleProfiles does not list them.
- **Evidence:** parse_srt.py (re-run): 'Dialog\\NSecond line (ASS \\N literal)' unchanged; '{\\k25}ka{\\k30}ra' -> 'kara'.
- **Root cause:** See description.
- **Reproduction steps:** See description.
- **Expected:** See recommended correction.
- **Actual or predicted:** See description.
- **User impact:** See description.
- **Recommended correction:** Option to burn ASS, or drop cues whose raw text had \pos.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** ASS fixtures.
- **Implementation effort:** L
- **Regression risk:** Medium

### PLAYER-060: Subtitle delay is limited to +-5 s and is per title only

- **Severity:** P4
- **Status:** enhancement
- **Confidence:** High (code comment)
- **Category:** Subtitles
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** subtitle delay
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 244-246, 4866-4890
- **Function:** subtitle delay
- **Worker IDs merged:** C-013
- **Verified by consolidator:** no
- **Description:** A release with a constant offset (e.g. +8 s) cannot be corrected; the next episode resets to 0; no per-series memory.
- **Evidence:** Consolidator re-read PlayerScreen.bs:244-246: comment 'for this title only: a new title starts at 0', `m.subLayer.delay = 0.0`.
- **Root cause:** See description.
- **Reproduction steps:** See description.
- **Expected:** See recommended correction.
- **Actual or predicted:** See description.
- **User impact:** See description.
- **Recommended correction:** Widen to +-30 s with larger steps; store per series/track.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Delay persistence test.
- **Implementation effort:** M
- **Regression risk:** Low

### PLAYER-061: close() does not stop pbTimer/sleepTimer or discard streams/pb/method tasks

- **Severity:** P4
- **Status:** enhancement
- **Confidence:** Confirmed by code inspection; mitigated (refreshPlaybackInfo stops pbTimer once m.closing); downgraded from confirmed defect to enhancement
- **Category:** Timers/tasks lifecycle
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** close
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 3987-4033, 4538-4543, 4559-4563
- **Function:** close
- **Worker IDs merged:** D-006
- **Verified by consolidator:** yes
- **Description:** close() stops 12 timers but not pbTimer or sleepTimer. Consolidator re-read: refreshPlaybackInfo stops pbTimer itself when m.closing, so the effect is bounded to one 1.5 s tick; sleepTimer was not re-read.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** See description.
- **Expected:** See recommended correction.
- **Actual or predicted:** See description.
- **User impact:** See description.
- **Recommended correction:** Stop pbTimer/sleepTimer in close(); add tasks to m.pending.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Unit scan: every Timer created in PlayerScreen is stopped in close().
- **Implementation effort:** XS
- **Regression risk:** Low

### PLAYER-062: Seeking while paused silently resumes playback via raw control='resume'

- **Severity:** P4
- **Status:** enhancement
- **Confidence:** Confirmed by code inspection; Requires product decision (may be intended); downgraded from worker E's P3
- **Category:** Playback state / UX
- **Affected platform:** Roku
- **Affected server:** n/a
- **Affected component:** applySeek / seekToChapter / jumpTo
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 3716, 4387, 5047; contrast resumeVideo 2751-2764
- **Function:** applySeek / seekToChapter / jumpTo
- **Worker IDs merged:** E-002
- **Verified by consolidator:** yes
- **Description:** Left/Right scrub on the paused timeline, chapter jump or voice seek ends with playback running; this bypasses resumeVideo (rewind-on-resume, pauseClock reset).
- **Evidence:** Consolidator re-read PlayerScreen.bs:3716 `if m.video.state = "paused" then m.video.control = "resume"` (applySeek) and 4387 (seekToChapter).
- **Root cause:** See description.
- **Reproduction steps:** See description.
- **Expected:** See recommended correction.
- **Actual or predicted:** See description.
- **User impact:** See description.
- **Recommended correction:** Resume only on explicit OK/Play after a scrub; otherwise stay paused (product decision).
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Scrub while paused keeps state 'paused'.
- **Implementation effort:** S
- **Regression risk:** Medium

### PLAYER-063: Back exits playback immediately when controls are hidden and when paused with controls shown

- **Severity:** P4
- **Status:** enhancement
- **Confidence:** Confirmed by code inspection (documented design)
- **Category:** Navigation
- **Affected platform:** Roku
- **Affected server:** n/a
- **Affected component:** onKeyEvent
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 3088-3091, 3103-3104; xml:5-13
- **Function:** onKeyEvent
- **Worker IDs merged:** E-006
- **Verified by consolidator:** no
- **Description:** Pausing shows the controls; Back to dismiss them ends the session and reports Stopped (and may mark watched near the end). Resume point is saved so it is recoverable.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** See description.
- **Expected:** See recommended correction.
- **Actual or predicted:** See description.
- **User impact:** See description.
- **Recommended correction:** First Back while paused hides controls, second exits; or accept as design.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Key-flow test.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-064: Text outside Roku safe zones (88 px margin)

- **Severity:** P4
- **Status:** enhancement
- **Confidence:** Confirmed against Roku docs; visual impact Requires hardware validation
- **Category:** UI / safe margins
- **Affected platform:** Roku
- **Affected server:** n/a
- **Affected component:** layout
- **File path:** src/components/player/PlayerScreen.xml; src/components/player/PlayerScreen.bs
- **Line numbers:** xml title/meta/summary translation [88,60]/[88,118]/[88,154]; PlayerScreen.bs:3303-3350, 88, 2225-2232
- **Function:** layout
- **Worker IDs merged:** E-007
- **Verified by consolidator:** no
- **Description:** Roku FHD action-safe 1726x970 at (96,53); title-safe 1534x866 at (192,106) (per worker E). The 88 px margin is 8 px outside action-safe horizontally; all text sits outside title-safe. Only matters on TVs that overscan.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** See description.
- **Expected:** See recommended correction.
- **Actual or predicted:** See description.
- **User impact:** See description.
- **Recommended correction:** Inset to >= 96 px.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Layout screenshot.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-065: Smallest type is 20-21 px on a 1080 canvas

- **Severity:** P4
- **Status:** enhancement
- **Confidence:** Probable
- **Category:** Typography
- **Affected platform:** Roku
- **Affected server:** n/a
- **Affected component:** layout
- **File path:** src/components/player/PlayerScreen.xml; SubtitlePanel.xml
- **Line numbers:** PlayerScreen.xml:173,179,243; SubtitlePanel.xml:39,42
- **Function:** layout
- **Worker IDs merged:** E-008
- **Verified by consolidator:** no
- **Description:** ui_resolutions=fhd only, so HD TVs get a scaled canvas (~13-14 px at 720p). Hints/captions hard to read at 10 ft.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** See description.
- **Expected:** See recommended correction.
- **Actual or predicted:** See description.
- **User impact:** See description.
- **Recommended correction:** Floor of 24 px for informational text.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Layout screenshot on a 720p display.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-066: Playback menu pauses video and menus swallow transport keys (Play/Replay/Rewind/FF do nothing while open)

- **Severity:** P4
- **Status:** enhancement
- **Confidence:** Confirmed by code inspection
- **Category:** UX / navigation
- **Affected platform:** Roku
- **Affected server:** n/a
- **Affected component:** openPicker
- **File path:** src/components/player/PlayerScreen.bs; Picker.bs; ChapterPanel.bs
- **Line numbers:** PlayerScreen.bs:2698-2705; Picker.bs:125-131; ChapterPanel.bs:44-49
- **Function:** openPicker
- **Worker IDs merged:** E-009
- **Verified by consolidator:** no
- **Description:** Opening * pauses playback (pause pings continue); resuming requires Back. Not a trap (Back always works).
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** See description.
- **Expected:** See recommended correction.
- **Actual or predicted:** See description.
- **User impact:** See description.
- **Recommended correction:** Forward 'play' to resumeAfterPicker or document.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Picker key test.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-067: Raw platform error text in the user-facing error panel

- **Severity:** P4
- **Status:** enhancement
- **Confidence:** Confirmed by code inspection
- **Category:** Error wording
- **Affected platform:** Roku
- **Affected server:** n/a
- **Affected component:** onVideoError
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 1822-1824
- **Function:** onVideoError
- **Worker IDs merged:** E-011
- **Verified by consolidator:** no
- **Description:** Message: "This video can't be played on this Roku. " + Util.redact(video.errorMsg) + "  (" + errorCode + ")"; no suggested action except Choose quality for early end/no start. Credentials are redacted.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** See description.
- **Expected:** See recommended correction.
- **Actual or predicted:** See description.
- **User impact:** See description.
- **Recommended correction:** Map known errorCodes to actions; keep the code as a small suffix.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Error-mapping table test.
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-068: No tests for PlayTask/ApiTask failure paths (401/404/429/5xx, empty body, malformed JSON, invalid HLS)

- **Severity:** P4
- **Status:** enhancement
- **Confidence:** High; severity rescaled to P4 (a missing test is not a runtime defect; priority carried in the roadmap); worker F rated P3
- **Category:** Test gap / error handling
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** PlayTask / ApiTask
- **File path:** src/components/tasks/PlayTask.bs; ApiTask.bs
- **Line numbers:** PlayTask.bs:1-56; ApiTask.bs
- **Function:** PlayTask / ApiTask
- **Worker IDs merged:** F-004
- **Verified by consolidator:** no
- **Description:** PlayTask maps any non-200 to errorKind 'http'; r.json may be invalid on a 200 with a bad body, so streamFrom returns invalid -> 'nostream' (misleading message). A harness with a mocked Api is needed.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** See description.
- **Expected:** See recommended correction.
- **Actual or predicted:** See description.
- **User impact:** See description.
- **Recommended correction:** Add a harness with mocked Api and table tests per status.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** PLAYER-T-006, -070..-078.
- **Implementation effort:** M
- **Regression risk:** Low

### PLAYER-069: Fallback state machine and error-panel key flow are verified only by source-text assertions

- **Severity:** P4
- **Status:** enhancement
- **Confidence:** High; severity rescaled to P4 (test gap); worker F rated P2
- **Category:** Test gap
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** onPlayError / onErrorChoice
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 1639-2090, 3038
- **Function:** onPlayError / onErrorChoice
- **Worker IDs merged:** F-006
- **Verified by consolidator:** no
- **Description:** ~450 lines (onPlayError/onErrorChoice/Back-with-error-panel) are covered by tests/scripts/player-failed-stop.test.js (reads source text) and pure helpers, not by behaviour. PLAYER-001 sits in exactly this untested area.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** See description.
- **Expected:** See recommended correction.
- **Actual or predicted:** See description.
- **User impact:** See description.
- **Recommended correction:** Extract the decision into Playback (pure) and test table-driven.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** PLAYER-T-007..-009, -055..-058.
- **Implementation effort:** L
- **Regression risk:** Medium

### PLAYER-070: PlayerScreen.bs is a 5,587-line, 269-function component with state sprawl

- **Severity:** P4
- **Status:** enhancement
- **Confidence:** High; worker F rated P3
- **Category:** Maintainability
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** n/a
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** whole file (init 173 lines, resetState 111 lines)
- **Function:** n/a
- **Worker IDs merged:** F-007
- **Verified by consolidator:** no
- **Description:** One component owns OSD, subtitles, fallback, reporting, up-next, thumbnails and pickers. ~30 observeField vs ~8 unobserveField; correctness relies on the node being destroyed; missed resets (PLAYER-001, -014) come from the 111-line resetState.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** See description.
- **Expected:** See recommended correction.
- **Actual or predicted:** See description.
- **User impact:** See description.
- **Recommended correction:** Split into helper modules (reporting, subtitle download, up-next) incrementally.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Characterisation tests first.
- **Implementation effort:** XL
- **Regression risk:** High

### PLAYER-071: 17 unreferenced functions (3 player-related)

- **Severity:** P4
- **Status:** enhancement
- **Confidence:** Medium (name-based grep; callFunc by string would be missed)
- **Category:** Dead code
- **Affected platform:** Roku
- **Affected server:** n/a
- **Affected component:** n/a
- **File path:** multiple
- **Line numbers:** see 02_ARCHITECTURE.md section 6
- **Function:** n/a
- **Worker IDs merged:** F-008
- **Verified by consolidator:** no
- **Description:** Subs.currentLabel, DeviceCaps.playbackLine, MediaInfo.runtimeText (player-related) and 14 others.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** See description.
- **Expected:** See recommended correction.
- **Actual or predicted:** See description.
- **User impact:** See description.
- **Recommended correction:** Verify no string callFunc first, then delete.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Build + full test run.
- **Implementation effort:** XS
- **Regression risk:** Low

### PLAYER-072: Silent early returns in report() leave no diagnostics

- **Severity:** P4
- **Status:** enhancement
- **Confidence:** Medium
- **Category:** Observability
- **Affected platform:** Roku
- **Affected server:** Both
- **Affected component:** report
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 4095-4099
- **Function:** report
- **Worker IDs merged:** F-009
- **Verified by consolidator:** no
- **Description:** `if s = invalid then return` / isIntro() return without a log; a missing session on Stopped is invisible.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** See description.
- **Expected:** See recommended correction.
- **Actual or predicted:** See description.
- **User impact:** See description.
- **Recommended correction:** Add Log.line.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** Log capture test.
- **Implementation effort:** XS
- **Regression risk:** Low

### PLAYER-073: Tests named by version/ticket (test_v181_..., test_r4_...) hinder coverage mapping

- **Severity:** P4
- **Status:** enhancement
- **Confidence:** Medium
- **Category:** Test hygiene
- **Affected platform:** Roku
- **Affected server:** n/a
- **Affected component:** n/a
- **File path:** tests/brs
- **Line numbers:** tests/brs/v1103.test.brs, v185.test.brs, ...
- **Function:** n/a
- **Worker IDs merged:** F-010
- **Verified by consolidator:** no
- **Description:** Names are version/ticket-coded, not area-named.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** See description.
- **Expected:** See recommended correction.
- **Actual or predicted:** See description.
- **User impact:** See description.
- **Recommended correction:** Rename or add an index.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** n/a
- **Implementation effort:** S
- **Regression risk:** Low

### PLAYER-074: Node suite takes ~10 min and races with the build (build/ is wiped)

- **Severity:** P4
- **Status:** enhancement
- **Confidence:** High
- **Category:** Test infra
- **Affected platform:** Roku
- **Affected server:** n/a
- **Affected component:** n/a
- **File path:** package.json; tests/scripts
- **Line numbers:** n/a
- **Function:** n/a
- **Worker IDs merged:** F-011
- **Verified by consolidator:** no
- **Description:** npm test runs build (pretest) which deletes build/, and tests under tests/scripts write into build/; running them in parallel with a build produced 99 ENOENT failures in worker F's first attempt (discarded). The 216-test suite took 618 s alone.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** See description.
- **Expected:** See recommended correction.
- **Actual or predicted:** See description.
- **User impact:** See description.
- **Recommended correction:** Document/enforce strict order; isolate the build directory per test.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** n/a
- **Implementation effort:** S
- **Regression risk:** Low


## D. Rejected findings (2)

### PLAYER-075: REJECTED: Play/Pause key on the credits Up Next card starts the next episode

- **Severity:** rejected (worker P3)
- **Status:** rejected
- **Confidence:** Rejected
- **Category:** Navigation
- **Affected platform:** Roku
- **Affected server:** n/a
- **Affected component:** creditsCardKey
- **File path:** src/components/player/PlayerScreen.bs
- **Line numbers:** 2548-2553, 3047-3050
- **Function:** creditsCardKey
- **Worker IDs merged:** E-001
- **Verified by consolidator:** yes
- **Description:** Worker E reported that Play on the credits card calls playNext() instead of pausing. Rejected as a defect: the code comment at PlayerScreen.bs:~2543 documents 'Play = Play Now' as intended behaviour (verified by consolidator: 'Keys on the credits card: OK uses the focused button, Play = Play Now, Left / Right move, Back = Back to Credits').
- **Evidence:** Consolidator re-read PlayerScreen.bs:2543-2553: comment states the mapping; code `else if key = "OK" or key = "play"` -> playNext().
- **Root cause:** See description.
- **Reproduction steps:** See description.
- **Expected:** See recommended correction.
- **Actual or predicted:** See description.
- **User impact:** See description.
- **Recommended correction:** None (could be a product decision, not a defect).
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** n/a
- **Implementation effort:** n/a
- **Regression risk:** n/a

### PLAYER-076: REJECTED: No declared minimum OS; newer fields guarded only per use

- **Severity:** rejected (worker P4)
- **Status:** rejected
- **Confidence:** Rejected
- **Category:** Compatibility
- **Affected platform:** Roku
- **Affected server:** n/a
- **Affected component:** n/a
- **File path:** src/manifest; src/components/player/PlayerScreen.bs
- **Line numbers:** manifest; PlayerScreen.bs:93-94, 4456-4458, 525-531
- **Function:** n/a
- **Worker IDs merged:** E-013
- **Verified by consolidator:** no
- **Description:** Worker E's own note: the hasField guard pattern is correct and the risk low; no defect or action is described, so it is recorded as an observation and not as a finding.
- **Evidence:** Worker-reported; not re-read by consolidator.
- **Root cause:** See description.
- **Reproduction steps:** See description.
- **Expected:** See recommended correction.
- **Actual or predicted:** See description.
- **User impact:** See description.
- **Recommended correction:** None.
- **Proposed patch:**

Not proposed: evidence is not sufficient for a minimal diff, or the change needs a design/product decision.

- **Regression test:** n/a
- **Implementation effort:** n/a
- **Regression risk:** n/a


## E. Severity and status changes against the worker reports

| Final ID | Worker ID(s) | Worker severity | Final | Reason |
|---|---|---|---|---|
| PLAYER-029 | A-010 (P3) / B-008 (P2) | P3 / P2 | P3 risk | Emby behaviour untested; fallback is bounded; PR #310 evidence is Jellyfin-only |
| PLAYER-028 | A-008 (P3) / D-008 (P2) | P3 / P2 | P3 risk | No device evidence of an unrecoverable stall |
| PLAYER-004 | C-002 | P2 | P3 confirmed | Heuristic gap; wrong track is manually switchable; affects specific files |
| PLAYER-005 | C-003 | P2 | P3 confirmed | Wrong variant selected but fixable in the menu |
| PLAYER-006 | C-004 | P2 | P3 confirmed | Documented design limitation (no image-subtitle renderer); the defect is the missing warning |
| PLAYER-036 | C-008 | P2 | P3 risk | Only a cmap of the bundled font could be checked, not the system font |
| PLAYER-040 | D-009 | P2 | P3 risk | No measurement; memory size is an estimate |
| PLAYER-043 | E-005 | P2 | P3 risk | Could not verify the Roku 15.2 outcome nor the attribute name |
| PLAYER-069 | F-006 | P2 | P4 enhancement | A missing test is not a runtime defect; priority is carried in the roadmap |
| PLAYER-068 | F-004 | P3 | P4 enhancement | Same reason |
| PLAYER-070 | F-007 | P3 | P4 enhancement | Maintainability, no runtime effect |
| PLAYER-026 | D-001 | P3 | P4 confirmed | Impact only estimated |
| PLAYER-027 | E-003 | P3 | P4 confirmed | Only picker-panel part remains (error-panel part is PLAYER-001) |
| PLAYER-062 | E-002 | P3 | P4 enhancement | Possibly intended; needs a product decision |
| PLAYER-019 | A-009 (P3) / B-004 (P4) | P3 / P4 | P4 confirmed | At most ~10 s of resume position; retry restarts at the right local position |
| PLAYER-020 | A-011 (P3) / B-003 (P4) | P3 / P4 | P4 confirmed | Rare; node-reads-0 is based on code comments only |
| PLAYER-054 | D-010 | P3 | P4 risk | Probable; timings not measured |
| PLAYER-055 | D-012 | P3 | P4 risk | Probable; not a leak, cost unmeasured |
| PLAYER-059 | C-012 | P3 | P4 enhancement | Known conversion limitation, a feature request rather than a defect |
| PLAYER-060 | C-013 | P3 | P4 enhancement | Feature limitation (+-5 s, per title), documented in code |
| PLAYER-063 | E-006 | P3 | P4 enhancement | Documented design (header comment PlayerScreen.xml:5-13) |
| PLAYER-061 | D-006 (confirmed P4) | P4 confirmed | P4 enhancement | refreshPlaybackInfo stops pbTimer itself when m.closing (consolidator re-read) |
| PLAYER-075 | E-001 | P3 | rejected | Play = Play Now is documented as intended at PlayerScreen.bs:~2543 |
| PLAYER-076 | E-013 | P4 | rejected | Observation only; worker E states the pattern is correct |
