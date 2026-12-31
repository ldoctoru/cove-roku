' (v1.10.3 PL-1 / JX-6) The error-driven stops of the deployed player, run by tests/scripts/player-failed-stop.test.js:
' report, reportFailedStop, retryConverted, restartAt, showPlayError, onWatchdog, onVideoError, onEarlyEnd,
' errorFallback, close and markIfWatched (and, for PL-2, onPicked, seekToChapter, jumpChapter, applySeek and
' currentPos) are taken from build/staging/components/player/PlayerScreen.brs; the player around
' them is stubbed here. Every request (fire) and every new stream (PlayTask / startTitle) is recorded in
' order, so the test reads which Stopped reports go out, with which body, and before which new stream.
sub Main()
    t_begin("player-failed-stop")
    t_case("prefirst_video_error_failed_stop_before_converted_retry")
    t_pfs_prefirst_video_error()
    t_case("prefirst_watchdog_failed_stop_before_converted_retry")
    t_pfs_prefirst_watchdog()
    t_case("prefirst_after_restart_uses_last_position")
    t_pfs_prefirst_last_position()
    t_case("started_video_error_same_retry_plain_stop")
    t_pfs_started_same_retry()
    t_case("started_second_error_converted_retry_plain_stop")
    t_pfs_started_converted_retry()
    t_case("started_error_panel_plain_stop_once")
    t_pfs_started_panel()
    t_case("prefirst_error_panel_failed_stop_before_try_again")
    t_pfs_prefirst_panel()
    t_case("user_back_stops_unchanged")
    t_pfs_user_back()
    t_case("user_restart_unchanged")
    t_pfs_user_restart()
    t_case("prefirst_back_in_credits_not_marked_watched")
    t_pfs_prefirst_back_credits()
    t_case("error_panel_back_in_credits_not_marked_watched")
    t_pfs_panel_back_credits()
    t_case("ordinary_stop_in_credits_marked_watched")
    t_pfs_ordinary_stop_credits()
    t_case("chapter_tools_ignored_before_first_frame")
    t_pfs_prefirst_chapters()
    t_case("queued_seek_dropped_before_first_frame")
    t_pfs_prefirst_queued_seek()
    t_case("chapter_tools_seek_after_first_frame")
    t_pfs_started_chapters()
    t_case("recovery panel and picker")
    t_recovery()
    t_case("aac decoder error: the converted retry doesn't copy the audio")
    t_aac_error()
    t_case("PLAYER-010 five minutes of playing give the retries back")
    t_decay()
    t_case("PLAYER-028 a stall after the first frame takes the retry path")
    t_stall()
    t_case("the panel after a stall or a failed retry says why")
    t_stopTexts()
    t_case("PLAYER-028 no stall while paused, seeking, loading or closing")
    t_noStall()
    t_case("session facts")
    t_facts()
    t_case("Playback Info: the connection row, within the panel's rows")
    t_connectionRow()
    t_case("Audio Output limit: a picked track above it isn't switched in place")
    t_audio_limit()
    t_case("the check after an in-place switch belongs to its session")
    t_audio_staleCheck()
    t_end()
end sub

' ---- the player around the extracted subs
function t_timer() as object
    return { control: "" }
end function

function t_noScene() as dynamic
    return invalid
end function

sub t_setFocus(isOn as boolean)
    m.focused = isOn
end sub

' A title resumed at 40:00 (item.start), its first session ps1 (Direct Play, Emby) asked at 39:50 (Rewind on
' resume): loading, no frame yet
sub t_player()
    m.events = []
    m.encodingStops = 0
    m.infoEpoch = 0
    m.deferAudio = -1
    m.loadNote = ""
    m.ffClock = {}
    m.pbInfo = invalid
    m.top = { item: { id: "i1", start: 2400 }, server: { type: "emby", url: "http://nas:8096", userId: "u1" }, getScene: t_noScene }
    ' (no item details yet: the real markIfWatched marks nothing; the credits cases set them)
    m.info = invalid
    m.marks = { credits: 0 }
    m.session = { itemId: "i1", mediaSourceId: "ms1", playSessionId: "ps1", method: "DirectPlay", streamFormat: "mkv" }
    m.stopReported = false
    m.started = false
    m.closing = false
    m.pending = []
    m.failed = false
    m.lastPos = 0
    m.startAt = 2390
    m.retried = false
    m.sameRetried = false
    m.reqMode = "direct"
    m.video = { position: 0, state: "buffering", errorMsg: "", errorCode: 0, control: "", duration: 7200 }
    m.subPos = 0
    m.opts = { maxBitrate: 0, burn: false, sub: -1, audio: -1, defaultAudio: -1, sourceId: "ms1" }
    m.playState = ""
    m.pausedByPicker = false
    m.pauseOnStart = false
    m.convertMemo = {}
    m.audioMemo = {}
    m.audioSteps = {}
    m.audioAuto = false
    m.sd = { segSince: 0 }
    m.subJump = invalid
    m.status = { visible: true }
    m.picker = invalid
    m.osd = { opacity: 1 }
    m.osdShown = false
    m.errorPanel = { message: "", index: 0, buttons: [], setFocus: t_setFocus }
    m.errorBox = { visible: false }
    m.errorAt = 0
    m.errorWhy = ""
    m.playTask = invalid
    m.audioSwitchId = ""
    m.thumbStream = invalid
    for each k in ["progressTimer", "watchdog", "subTimer", "startDiagTimer", "countdown", "hideTimer", "seekTimer", "thumbTimer", "noticeTimer", "holdTimer", "closeTimer"]
        m[k] = t_timer()
    end for
    m.methodTimer = invalid
    m.audioCheckTimer = invalid
    m.replayTimer = invalid
    m.seekTarget = -1.0
    m.subLayer = { position: 0, clear: false }
    m.health = invalid
end sub

' The first frame showed and the video plays at 20:34.5
sub t_playing()
    m.started = true
    m.video.state = "playing"
    m.video.position = 1234.5
    m.subPos = 1234.5
    m.playState = "playing"
end sub

sub fire(method as string, path as string, body as string, delay = 0 as integer, fallbackPath = "" as string, onFailPath = "" as string)
    parsed = invalid
    if body <> "" then parsed = ParseJson(body)
    m.events.push({ kind: "fire", path: path, body: parsed, session: Util_toText(m.session.playSessionId) })
end sub

function t_playTask() as object
    task = { kind: "start", at: m.startAt, mode: m.reqMode, observeField: t_field }
    m.events.push(task)
    return task
end function

sub ownBuffer(atSec as float, segmented as boolean)
end sub

sub showLoading(pct as integer, note as string)
end sub

sub drawTitleMeta()
end sub

sub startTitle(atSec as float)
    m.events.push({ kind: "start", at: atSec, mode: "title" })
end sub

sub stopEncoding()
    m.encodingStops = m.encodingStops + 1
end sub

sub hideLoading()
end sub

sub closePicker()
end sub

sub clearSubText(why as string)
end sub

sub rememberMode(mode as string)
end sub

function isIntro() as boolean
    return false
end function

function effectiveAudio() as integer
    if m.opts.audio >= 0 then return m.opts.audio
    return m.opts.defaultAudio
end function

function langKey() as string
    return ""
end function

sub resumeAfterPicker()
end sub

sub orphanPlayTask(t as object)
end sub

sub clearThumbFiles()
end sub

' (review19 PR7) the Up Next stills let go on close
sub releaseCardStills()
end sub

' (PL-2) the chapter tools' surroundings: every jump that really happens is recorded
sub focusPlayer()
end sub

sub noteJump(t as float)
    m.events.push({ kind: "jump", at: t })
end sub

sub syncSubClock(atSec as float)
end sub

sub drawControls()
end sub

sub showOsd(autoHide as boolean, area = "row" as string)
end sub

function positionSpeech(atSec as float) as string
    return ""
end function

' Three chapters: 0:00, 30:00, 1:00:00
function chapterEntries() as object
    return [{ index: 0, name: "Opening", start: 0 }, { index: 1, name: "Middle", start: 1800 }, { index: 2, name: "Late", start: 3600 }]
end function

function t_getData() as object
    return m.data
end function

' A chapter chosen in the Chapters panel (ChapterPanel's "chosen" event, as onPicked gets it)
sub t_pickChapter(id as string, start as float)
    onPicked({ data: { purpose: "chapter", id: id, start: start }, getData: t_getData })
end sub

' No seek reached the Video node and nothing is queued
sub t_noSeek(what as string)
    t_eq(m.video.seek, invalid, what + ": no seek")
    t_eq(m.seekTarget, -1, what + ": nothing queued")
    t_eq(t_at("jump"), -1, what + ": no jump")
end sub

' ---- helpers
function t_stops() as object
    out = []
    for each e in m.events
        if e.kind = "fire" and e.path = "/Sessions/Playing/Stopped" then out.push(e)
    end for
    return out
end function

' The position of the first event of a kind (-1: none)
function t_at(kind as string) as integer
    for i = 0 to m.events.count() - 1
        e = m.events[i]
        if e.kind = kind and (kind <> "fire" or e.path = "/Sessions/Playing/Stopped") then return i
    end for
    return -1
end function

' One Stopped for ps1, Failed, at secs; when a new stream started, after the Stopped
sub t_failedStop(secs as float, what as string)
    stops = t_stops()
    t_eq(stops.count(), 1, what + ": one Stopped report")
    if stops.count() <> 1 then return
    t_eq(stops[0].session, "ps1", what + ": for the failed session")
    t_eq(stops[0].body.Failed, true, what + ": Failed: true")
    t_eq(stops[0].body.PositionTicks, Playback_ticks(secs), what + ": at " + Int(secs).toStr() + " s")
    started = t_at("start")
    if started >= 0 then t_ok(t_at("fire") < started, what + ": sent before the retry's new stream")
end sub

' One Stopped for ps1 without a Failed key, at secs
sub t_plainStop(secs as float, what as string)
    stops = t_stops()
    t_eq(stops.count(), 1, what + ": one Stopped report")
    if stops.count() <> 1 then return
    t_eq(stops[0].body.Failed, invalid, what + ": no Failed key")
    t_eq(stops[0].body.PositionTicks, Playback_ticks(secs), what + ": at " + Int(secs).toStr() + " s")
    started = t_at("start")
    if started >= 0 then t_ok(t_at("fire") < started, what + ": sent before the new stream")
end sub

' The PlayedItems marks sent (the real markIfWatched)
function t_marks() as object
    out = []
    for each e in m.events
        if e.kind = "fire" and e.path.instr("/PlayedItems/") >= 0 then out.push(e)
    end for
    return out
end function

' (v1.10.3 PL-1 / JX-6) A 2-hour title (positive duration), its credits at 1:40:00, resumed at 1:43:20: in the
' credits and under 90 %, so a stop there is the one the player marks watched itself
sub t_creditsTitle()
    m.top.item.start = 6200
    m.startAt = 6190
    m.info = { UserData: { Played: false } }
    m.marks = { credits: 6000 }
end sub

' ---- cases
sub t_pfs_prefirst_video_error()
    t_player()
    m.video.state = "error"
    onVideoError()
    t_ok(t_at("start") >= 0, "a converted retry started")
    if t_at("start") >= 0 then t_eq(m.events[t_at("start")].mode, "convert", "converted")
    t_failedStop(2400, "video error before the first frame")
end sub

sub t_aac_error()
    ' (Audio Compatibility Fallback off: the chain as before it; with it: tests/brs/player-fallback.brs)
    CreateObject("roRegistrySection", "Cove").write("audioFallback", "off")
    ' an ordinary error: the retry may copy the audio
    t_player()
    m.video.errorMsg = "malformed data"
    onVideoError()
    t_ok(not Util_flag(m.events[t_at("start")].options, "noAudioCopy"), "other error: audio copy allowed")
    ' the Roku's AAC error before the first frame
    t_player()
    m.video.errorCode = -5
    m.video.errorMsg = "malformed data"
    m.video.errorStr = "decoder:pump:Unsupported AAC stream"
    onVideoError()
    t_eq(m.events[t_at("start")].mode, "convert", "converted retry")
    t_ok(Util_flag(m.events[t_at("start")].options, "noAudioCopy"), "without audio copy")
    ' the retry fails too: the panel, no other request
    m.playTask = invalid
    n = m.events.count()
    onVideoError()
    t_ok(m.errorBox.visible, "then the error panel")
    for i = n to m.events.count() - 1
        t_ok(m.events[i].kind <> "start", "no second retry")
    end for
    ' the title started again later in this player (fresh options), and another version of it
    m.errorBox.visible = false
    m.opts = { maxBitrate: 0, burn: false, sub: -1, audio: -1, defaultAudio: -1, sourceId: "ms1" }
    start(0, true)
    t_ok(Util_flag(m.opts, "noAudioCopy"), "remembered for this title")
    m.playTask = invalid
    m.opts.sourceId = "ms2"
    start(0, true)
    t_ok(not Util_flag(m.opts, "noAudioCopy"), "not for another version")
    ' the error comes only from the converted stream: Try Again asks without audio copy
    t_player()
    m.retried = true
    m.video.errorStr = "decoder:pump:Unsupported AAC stream"
    onVideoError()
    t_ok(m.errorBox.visible and t_at("start") = -1, "already converted: the panel")
    retryFromPanel("retry")
    t_ok(Util_flag(m.events[t_at("start")].options, "noAudioCopy"), "Try Again: without audio copy")
end sub

sub t_pfs_prefirst_watchdog()
    t_player()
    onWatchdog()
    t_ok(t_at("start") >= 0, "a converted retry started")
    t_failedStop(2400, "no start in 45 s")
end sub

sub t_pfs_prefirst_last_position()
    ' (a restart at 30:00 reported its position; the new stream fails before its first frame)
    t_player()
    m.lastPos = 1800
    m.startAt = 1800
    onVideoError()
    t_failedStop(1800, "after a restart")
end sub

sub t_pfs_started_same_retry()
    t_player()
    t_playing()
    m.video.state = "error"
    onVideoError()
    t_ok(t_at("start") >= 0, "the same stream started again")
    if t_at("start") >= 0 then t_eq(m.events[t_at("start")].mode, "title", "the same stream (restartAt)")
    t_plainStop(1234.5, "a mid-film error (PLAYER-019: it played, not Failed)")
end sub

sub t_pfs_started_converted_retry()
    t_player()
    t_playing()
    m.sameRetried = true
    onVideoError()
    t_ok(t_at("start") >= 0, "a converted retry started")
    if t_at("start") >= 0 then t_eq(m.events[t_at("start")].mode, "convert", "converted")
    t_plainStop(1234.5, "a second mid-film error")
    m.events = []
    t_player()
    t_playing()
    m.subPos = 6000
    m.video.position = 6000
    onEarlyEnd()
    t_plainStop(6000, "an early end")
end sub

sub t_pfs_started_panel()
    t_player()
    t_playing()
    m.retried = true
    onVideoError()
    t_eq(t_at("start"), -1, "no retry left: the error panel")
    t_ok(m.errorBox.visible, "the error panel shows")
    t_plainStop(1234.5, "the error panel")
    ' (Back from the panel: no second Stopped)
    close()
    t_eq(t_stops().count(), 1, "Back after the panel: still one Stopped")
end sub

sub t_pfs_prefirst_panel()
    t_player()
    m.retried = true
    m.opts.burn = true
    m.opts.sub = 2
    m.watchdog.control = "start"
    m.video.errorMsg = "Decoder failed"
    onVideoError()
    m.errorPanel.index = 1
    onWatchdog()
    t_ok(m.errorPanel.message.instr("Decoder failed") >= 0 and m.errorPanel.index = 1, "late watchdog preserves decoder error and recovery selection")
    t_eq(m.watchdog.control, "stop", "terminal failure disarms watchdog")
    t_failedStop(2400, "queued watchdog after video error")
    t_player()
    m.retried = true
    onWatchdog()
    t_eq(t_at("start"), -1, "no retry left: the error panel")
    t_failedStop(2400, "the error panel before the first frame")
    close()
    t_eq(t_stops().count(), 1, "Back after the panel: still one Stopped")
end sub

sub t_pfs_user_back()
    t_player()
    t_playing()
    close()
    t_plainStop(1234.5, "Back while playing")
    t_player()
    close()
    t_plainStop(2400, "Back while loading")
end sub

sub t_pfs_user_restart()
    t_version_replay()
    t_audio_replacement()
    ' (an audio switch through the server while playing)
    t_player()
    t_playing()
    restartAt(m.video.position)
    t_plainStop(1234.5, "a restart while playing")
    t_ok(t_at("fire") < t_at("start"), "a restart: Stopped before the new stream, as before")
    ' (PLAYER-013: and while loading, at the resume point)
    t_player()
    restartAt(0)
    t_plainStop(2400, "a restart while loading")
    t_ok(t_at("start") >= 0, "a restart while loading: the new stream")
end sub

sub t_pfs_prefirst_back_credits()
    t_player()
    t_creditsTitle()
    t_ok(m.video.duration > 0, "a positive duration")
    close()
    t_plainStop(6200, "Back before the first frame")
    t_eq(t_marks().count(), 0, "Back before the first frame: not marked watched")
    t_eq(m.info.UserData.Played, false, "Back before the first frame: not taken as played")
end sub

sub t_pfs_panel_back_credits()
    ' (no start before the first frame, no retry left: the error panel, then Back)
    t_player()
    t_creditsTitle()
    m.retried = true
    onWatchdog()
    t_ok(m.errorBox.visible, "the error panel shows")
    close()
    t_failedStop(6200, "the error panel before the first frame")
    t_eq(t_marks().count(), 0, "Back from the error panel: not marked watched")
    t_eq(m.info.UserData.Played, false, "Back from the error panel: not taken as played")
    ' (and a session that played into the credits, then failed with no retry left)
    m.events = []
    t_player()
    t_creditsTitle()
    t_playing()
    m.video.position = 6200
    m.subPos = 6200
    m.retried = true
    onVideoError()
    t_ok(m.errorBox.visible, "the error panel shows after a mid-credits error")
    close()
    t_plainStop(6200, "the error panel in the credits")
    t_eq(t_marks().count(), 0, "Back from the error panel in the credits: not marked watched")
end sub

sub t_pfs_ordinary_stop_credits()
    t_player()
    t_creditsTitle()
    t_playing()
    m.video.position = 6200
    m.subPos = 6200
    close()
    t_plainStop(6200, "Back in the credits")
    marks = t_marks()
    t_eq(marks.count(), 1, "Back in the credits after the first frame: marked watched, as before")
    if marks.count() = 1 then t_eq(marks[0].path, "/Users/u1/PlayedItems/i1", "the watched mark: the user's PlayedItems")
    t_eq(m.info.UserData.Played, true, "taken as played")
end sub

' (v1.10.3 PL-2) Loading, no frame yet: the Chapters panel's pick and Previous / Next Chapter do nothing (no seek,
' nothing queued for later, the position and the subtitle clock stay where they were)
sub t_pfs_prefirst_chapters()
    t_player()
    t_pickChapter("1", 1800)
    t_noSeek("chapter picked while loading")
    jumpChapter(1)
    t_noSeek("next chapter while loading")
    t_eq(m.seekTimer.control, "", "next chapter while loading: no delayed jump started")
    jumpChapter(-1)
    t_noSeek("previous chapter while loading")
    applySeek()
    t_noSeek("the delay timer firing while loading")
    t_eq(m.video.position, 0, "position unchanged")
    t_eq(m.subLayer.position, 0, "subtitle position unchanged")
    t_eq(m.video.control, "", "playback not resumed by a chapter")
end sub

' (v1.10.3 PL-2) A jump queued before the first frame (or left queued when a restart cleared the first frame)
' does not land when the delay timer fires: it would seek from 0 or a stale base
sub t_pfs_prefirst_queued_seek()
    t_player()
    m.seekTarget = 1800
    applySeek()
    t_noSeek("a jump queued while loading")
    ' playing: Next Chapter queues 30:00, then a restart before the 0.8 s delay ends
    t_player()
    t_playing()
    jumpChapter(1)
    t_eq(m.seekTarget, 1800, "next chapter queued while playing")
    restartAt(m.video.position)
    t_eq(m.started, false, "restart: loading again")
    applySeek()
    t_eq(m.video.seek, invalid, "the queued chapter does not land on the new stream")
    t_eq(m.seekTarget, -1, "the queued chapter is dropped")
    t_eq(t_at("jump"), -1, "no jump")
end sub

' (v1.10.3 PL-2) Control: after the first frame the chapter tools seek as before
sub t_pfs_started_chapters()
    t_player()
    t_playing()
    t_pickChapter("2", 3600)
    t_eq(m.video.seek, 3600, "chapter picked: seeks at once")
    t_eq(m.subLayer.position, 3600, "chapter picked: subtitles follow")
    t_ok(t_at("jump") >= 0, "chapter picked: jump noted")
    m.video.seek = invalid
    m.events = []
    jumpChapter(1)
    t_eq(m.seekTarget, 1800, "next chapter: 30:00 queued")
    t_eq(m.seekTimer.control, "start", "next chapter: the delayed jump starts")
    t_eq(m.video.seek, invalid, "next chapter: not yet applied")
    applySeek()
    t_eq(m.video.seek, 1800, "next chapter: applied when the delay ends")
    t_eq(m.seekTarget, -1, "next chapter: queue cleared")
    m.video.seek = invalid
    jumpChapter(-1)
    t_eq(m.seekTarget, 0, "previous chapter: 0:00 queued (20:34 is past the first chapter's start)")
    applySeek()
    t_eq(m.video.seek, 0, "previous chapter: applied")
end sub

function t_hasField(name as string) as boolean
    return m.doesExist(name)
end function

sub t_output(channels as string)
    CreateObject("roRegistrySection", "Cove").write("audioChannels", channels)
end sub

' A Direct Play film with English 5.1 (2), English stereo (3) and Romanian 5.1 (4); the Roku lists the same three
sub t_audio_film(channels as string)
    t_player()
    t_playing()
    t_output(channels)
    streams = []
    m.video.availableAudioTracks = []
    for each a in [[2, "eac3", 6, "eng"], [3, "aac", 2, "eng"], [4, "ac3", 6, "rum"]]
        streams.push({ Type: "Audio", Index: a[0], Codec: a[1], Channels: a[2], Language: a[3], IsDefault: a[0] = 3 })
        m.video.availableAudioTracks.push({ Track: a[0].toStr(), Language: a[3] })
    end for
    m.info = { MediaSources: [{ Id: "ms1", Container: "mp4", MediaStreams: streams }] }
    m.tracks = Tracks_fromItem(m.info, "ms1")
    m.opts.defaultAudio = 3
    m.opts.audioRules = Prefs_audioRules()
    m.video.hasField = t_hasField
    m.video.audioTrack = ""
    m.video.currentAudioTrack = ""
    m.audioCheckTimer = t_timer()
    m.collection = invalid
    m.top.server.id = "s1"
end sub

sub t_audio_limit()
    for each c in [["2", 2, false], ["2", 4, false], ["6", 2, true], ["auto", 2, true], ["bogus", 4, true]]
        t_audio_film(c[0])
        what = "Audio Output " + c[0] + ", track " + c[1].toStr() + ": "
        onPicked({ data: { purpose: "audio", id: c[1].toStr() }, getData: t_getData })
        t_eq(m.opts.audio, c[1], what + "the picked track is kept")
        t_eq(m.video.audioTrack <> "", c[2], what + "switched in place")
        t_eq(t_at("start") < 0, c[2], what + "or a new session")
        if not c[2] and t_at("start") >= 0 then t_eq(m.events[t_at("start")].at, 1234.5, what + "at the same position")
    end for
    ' stereo to stereo stays in place
    t_audio_film("2")
    m.opts.audio = 2
    m.opts.defaultAudio = 2
    onPicked({ data: { purpose: "audio", id: "3" }, getData: t_getData })
    t_eq([m.video.audioTrack, t_at("start")], ["3", -1], "a stereo track: in place")
    ' paused before the pick: the new session comes back paused
    t_audio_film("2")
    m.playState = "paused"
    onPicked({ data: { purpose: "audio", id: "4" }, getData: t_getData })
    t_eq(m.pauseOnStart, true, "paused stays paused")
    t_output("auto")
end sub

' (the timer of a switch in the last title, firing in the next one that already plays)
sub t_audio_staleCheck()
    t_audio_film("auto")
    t_ok(switchAudioInPlace(2), "switched")
    m.session = { itemId: "i2", mediaSourceId: "ms9", playSessionId: "ps9", method: "DirectPlay", streamFormat: "mp4" }
    m.video.currentAudioTrack = "1"
    m.opts.audio = -1
    onAudioSwitchCheck()
    t_eq(t_at("start"), -1, "the next title isn't restarted")
    t_eq(m.audioSwitchId, "", "the check is over")
end sub

sub t_audio_replacement()
    for each mode in ["same", "quality", "convert"]
        t_player()
        t_playing()
        m.tracks = { audio: [{ index: 2, language: "eng" }] }
        m.video.hasField = t_hasField
        m.video.availableAudioTracks = [{ Track: "wanted", Language: "eng" }]
        m.video.audioTrack = ""
        m.video.currentAudioTrack = "other"
        m.audioCheckTimer = t_timer()
        t_ok(switchAudioInPlace(2), "Direct Play verification armed")
        if mode = "quality" then restartAt(m.video.position)
        if mode = "convert" then retryConverted(m.video.position, "test")
        if mode <> "same"
            m.session.playSessionId = "ps2"
            t_playing()
            m.events = []
        end if
        onAudioSwitchCheck()
        t_eq(t_at("start") >= 0, mode = "same", "only current audio mismatch restarts: " + mode)
    end for
end sub

sub chooseStartAudio()
end sub

sub buildTools()
end sub

function reuseSubLoad() as boolean
    return false
end function

sub clearSubs()
    m.requestedSub = ""
end sub

sub startSubLoad(index as integer, forReplay as boolean)
    if forReplay then m.requestedSub = m.session.mediaSourceId + "/" + index.toStr()
end sub

sub t_version_replay()
    for each english in [true, false]
        t_player()
        t_playing()
        other = [{ Type: "Subtitle", Index: 3, Language: "fra", Codec: "srt" }]
        if english then other.push({ Type: "Subtitle", Index: 5, Language: "eng", Codec: "srt" })
        m.info = { MediaSources: [{ Id: "ms1", MediaStreams: [{ Type: "Subtitle", Index: 3, Language: "eng", Codec: "srt" }] }, { Id: "ms2", MediaStreams: other }] }
        m.tracks = Tracks_fromItem(m.info, "ms1")
        m.replaySub = 3
        onPicked({ data: { purpose: "version", id: "ms2" }, getData: t_getData })
        m.session.mediaSourceId = m.opts.sourceId
        loadTextSub()
        if english then t_eq(m.requestedSub, "ms2/5", "replay follows English text on replacement version")
        if not english then t_eq(m.requestedSub, "", "no matching replay subtitle skips download")
    end for
end sub

sub noteInput()
end sub

sub draw()
end sub

function t_yes() as boolean
    return true
end function

sub t_child(child as object)
end sub

sub t_field(name as string, callback = "" as string)
end sub

function t_node() as object
    return m.node
end function

function t_same(node as object) as boolean
    return node.serial = m.serial
end function

function t_picker() as object
    m.serial = Util_toNumber(m.serial) + 1
    return { serial: m.serial, observeField: t_field, unobserveField: t_field, setFocus: t_setFocus, isSameNode: t_same }
end function

sub t_recovery()
    for each early in [true, false]
        t_player()
        m.holdKey = ""
        m.top.appendChild = t_child
        m.top.removeChild = t_child
        m.top.hasFocus = t_yes
        m.retried = true
        m.opts.audio = 4
        m.opts.burn = true
        m.opts.sub = 2
        expected = 2390
        stamp = "39:50"
        if early
            t_playing()
            m.video.position = 0
            m.playState = "paused"
            expected = 1234.5
            stamp = "20:34"
            onEarlyEnd()
        else
            onWatchdog()
        end if
        panel = { top: m.errorPanel, list: m.errorPanel.buttons, key: ErrorPanelKey, speak: speakPanel }
        t_ok(panel.top.message.instr("*") < 0 and panel.top.message.instr("Retry from " + stamp) >= 0, "accurate recovery time, no shortcut")
        t_eq(panel.list.count(), 3, "retry, quality, burn relief")
        if panel.list.count() = 3
            t_eq(panel.list[0].id, "retry", "retry first")
            t_eq(panel.list[2].id, "nosubs", "burn relief retained")
            t_ok(not panel.key("left", true) and onKeyEvent("left", true), "bounded")
            t_ok(not panel.key("options", true) and onKeyEvent("options", true), "no star shortcut")
            t_ok(panel.key("right", true), "quality focus")
            t_eq(panel.spoken, "Choose quality, button, 2 of 3", "speech")
            t_ok(panel.key("right", true) and not panel.key("right", true), "right bound")
            t_ok(panel.key("left", true), "back to quality")
            before = m.events.count()
            for each key in ["back", "left", "options", "0", "7", "6000000"]
                t_ok(panel.key("OK", true), "panel OK")
                onErrorChoice({ data: panel.top.chosen, getData: t_getData })
                p = m.recoveryPicker
                panel.top.focused = false
                p.focused = false
                onFocusChanged()
                t_ok(p.focused, "picker owns focus")
                ev = { node: p, getRoSGNode: t_node, getData: t_getData, data: { id: key } }
                if key = "back" or key = "left" or key = "options"
                    picker = { top: p, key: PickerKey }
                    t_ok(picker.key(key, true) and p.cancelled, "picker cancel")
                    onRecoveryCancel(ev)
                else
                    onRecoveryPick(ev)
                end if
                if key <> "6000000"
                    t_ok(m.errorBox.visible and panel.top.index = 1 and panel.top.focused, "origin restored")
                    t_eq(m.events.count(), before, "no traffic")
                end if
            end for
            onRecoveryPick(ev)
            t_eq(m.events.count(), before + 1, "one request")
            t_ok(m.events[before].control = "RUN" and m.events[before].forceTranscode, "converted PlayTask submitted")
            t_eq(m.events[before].options.maxBitrate, 6000000, "submitted cap")
            t_eq(m.events[before].at, expected, "captured time")
            t_eq(m.events[before].mode, "convert", "conversion retained")
            t_ok(m.opts.audio = 4 and m.opts.sub = 2 and m.opts.burn and m.opts.sourceId = "ms1", "tracks and version")
            t_eq(m.pauseOnStart, early, "pause intent")
            t_eq(m.sessionMaxBitrate, 6000000, "session cap")
            t_eq(t_stops().count(), 1, "one failed stop")
            t_eq(m.encodingStops, 1, "one encoding cleanup")
            if early
                t_plainStop(1234.5, "early stop at last anchor")
            else
                t_failedStop(2400, "protect resume before first frame")
            end if
            m.playTask = invalid
            onWatchdog()
            t_ok(m.errorBox.visible and m.events.count() = before + 1, "second failure, no loop")
            t_eq(recoveryCaps().count(), 1, "only 3 below 6")
            onRecoveryPick(ev)
            t_ok(m.errorBox.visible, "late OK ignored")
        end if
    end for
    t_player()
    m.retried = true
    m.subPos = 0
    onEarlyEnd()
    t_eq(m.errorAt, 2390, "missing anchor uses request position")
    t_player()
    m.opts.burn = true
    m.opts.sub = 2
    m.reqMode = "convert"
    showPlayError("No stream", 0, "nostream")
    t_eq(m.errorPanel.buttons.count(), 1, "no exhausted retry")
    t_eq(m.errorPanel.buttons[0].id, "nosubs", "burn only")
    t_player()
    m.waitItem = true
    m.visitGen = 1
    onWatchdog()
    t_eq(m.errorPanel.buttons.count(), 1, "item timeout unchanged")
    m.waitItem = false
    t_player()
    m.top.appendChild = t_child
    m.top.removeChild = t_child
    m.opts.maxBitrate = 10000000
    m.retried = true
    onWatchdog()
    t_eq(recoveryCaps().count(), 2, "6 and 3 only")
    openRecoveryPicker()
    p = m.recoveryPicker
    onRecoveryPick({ node: p, getRoSGNode: t_node, getData: t_getData, data: { id: "10000000" } })
    t_ok(m.errorBox.visible and t_at("start") = -1, "same explicit cap ignored")
    t_player()
    m.opts.maxBitrate = 3000000
    m.retried = true
    onWatchdog()
    t_eq(m.errorPanel.buttons.count(), 1, "minimum")
    t_ok(onKeyEvent("back", true) and m.closing, "Back leaves")
end sub

' The health tick with the state seen for this many ms already
sub t_healthTick(st as string, ms as integer)
    m.sdWall = { ms: ms, TotalMilliseconds: t_wallMs }
    m.video.state = st
    m.health = { state: st, at: m.video.position, since: 0 }
    m.ended = checkHealth()
end sub

function t_wallMs() as integer
    return m.ms
end function

sub t_decay()
    ' a direct stream: the second blip, long after the first, is again the same stream
    t_player()
    t_playing()
    m.sameRetried = true
    t_healthTick("playing", 299000)
    t_eq(m.sameRetried, true, "under 5 minutes: still used")
    t_healthTick("playing", 300000)
    t_eq(m.ended, false, "the tick goes on")
    t_eq(m.sameRetried, false, "5 minutes: the retry is back")
    m.video.state = "error"
    onVideoError()
    t_eq(m.convertMemo.count(), 0, "no conversion")
    t_eq(m.sameRetried, true, "the same stream once more")
    ' a converted stream: once more as it was, then the panel
    t_player()
    t_playing()
    m.sameRetried = true
    m.retried = true
    m.convertMemo[titleKey()] = "convert"
    t_healthTick("playing", 300000)
    t_eq(m.retried, false, "converted: the retry is back")
    m.video.state = "error"
    onVideoError()
    t_eq(m.errorBox.visible, false, "converted: no panel for an isolated blip")
    startInMode(2500, "convert")
    m.playTask = invalid
    t_playing()
    m.video.state = "error"
    onVideoError()
    t_eq(m.errorBox.visible, true, "converted: a second error soon after shows the panel")
end sub

sub t_stall()
    t_player()
    t_playing()
    m.subPos = m.video.position
    t_healthTick("buffering", 89000)
    t_eq(m.ended, false, "under 90 s: nothing")
    t_eq(t_stops().count(), 0, "under 90 s: no Stopped")
    t_healthTick("buffering", 90000)
    t_eq(m.ended, true, "90 s: handled")
    t_eq(m.sameRetried, true, "first the same stream")
    t_eq(m.errorBox.visible, false, "no panel yet")
    t_eq(t_stops().count(), 1, "one Stopped")
    t_eq(m.health = invalid, true, "the next stream counts from the start")
    ' a jump that never landed resumes at its target, not at the old position
    t_player()
    t_playing()
    m.subPos = 5000
    m.sameRetried = true
    m.retried = true
    t_healthTick("buffering", 90000)
    t_eq(m.errorBox.visible, true, "no retry left: the panel")
    t_eq(m.errorAt, 5000, "at the jump's target")
    t_eq(m.video.control, "stop", "the video is stopped")
    t_eq(m.encodingStops, 1, "the conversion is ended once")
end sub

' The error panel's text for each play method and cause, no retry left
sub t_stopTexts()
    for each method in ["Transcode", "DirectStream", "DirectPlay"]
        for each why in ["stall", "video error", "early end", "no start", "audio error"]
            t_player()
            m.sameRetried = true
            m.retried = true
            m.session.method = method
            if why <> "no start" then t_playing()
            m.video.errorMsg = "Decoder failed"
            m.video.errorCode = -3
            if why = "audio error" then m.video.errorMsg = "Unsupported audio format"
            if why = "stall" then t_healthTick("buffering", 90000)
            if why = "early end" then onEarlyEnd()
            if why = "no start" then onWatchdog()
            if why = "video error" or why = "audio error" then onVideoError()
            text = m.errorPanel.message
            what = method + ", " + why + ": " + text
            t_eq(m.errorBox.visible, true, "the panel, " + what)
            t_eq(m.errorPanel.buttons[0].id, "retry", "Try Again first, " + what)
            blamed = text.instr("convert") >= 0 and text.instr("connection") >= 0 and text.instr("Quality menu") >= 0
            t_eq(blamed, method <> "DirectPlay" and why <> "audio error", what)
            if why = "video error" then t_ok(text.instr("Decoder failed  (-3)") > 0, "the Roku's reason stays, " + what)
            if why = "stall" and method = "DirectPlay" then t_ok(text.startsWith("The video stopped loading. Retry from"), "as before, " + what)
        end for
    end for
end sub

sub t_noStall()
    for each what in ["paused", "pause asked", "scrubbing", "not started", "closing", "asking", "panel"]
        t_player()
        t_playing()
        st = "buffering"
        if what = "paused" then st = "paused"
        if what = "pause asked" then m.video.control = "pause"
        if what = "scrubbing" then m.seekTarget = 3000
        if what = "not started" then m.started = false
        if what = "closing" then m.closing = true
        if what = "asking" then m.playTask = {}
        if what = "panel" then m.errorBox.visible = true
        t_healthTick(st, 600000)
        t_eq(m.ended, false, what + ": nothing")
        t_eq(t_stops().count(), 0, what + ": no Stopped")
        t_eq(m.sameRetried, false, what + ": no retry used")
    end for
end sub

' The row's place, and every row a conversion can have at once: within the 26 the panel shows
sub t_connectionRow()
    t_player()
    m.playTask = invalid
    m.speed = 1.5
    m.speedId = "1.5"
    m.tracks = { subs: [] }
    m.top.item.title = "Film"
    m.session.method = "Transcode"
    m.session.url = "http://nas:8096/v?TranscodeReasons=VideoCodecNotSupported"
    m.session.audioPolicy = Playback_audioPlan({ audio: -1 }, {}, false).audioPolicy
    m.info = { MediaSources: [{ Id: "ms1", Container: "mkv", Size: 9000000000#, Bitrate: 9000000, MediaStreams: [{ Type: "Video", Index: 0, Codec: "hevc", Width: 3840, Height: 2160 }, { Type: "Audio", Index: 1, Codec: "ac3", Channels: 6, IsDefault: true }] }] }
    m.opts.defaultAudio = 1
    m.pbServer = { itemId: "i1", info: { VideoCodec: "h264", AudioCodec: "aac", AudioChannels: 2, Width: 1920, Height: 1080, Bitrate: 8000000, Framerate: 60, CompletionPercentage: 40 } }
    m.video.hasField = t_yesField
    m.video.getField = t_videoField
    lines = playbackInfoLines()
    keys = []
    for each l in lines
        keys.push(l.k)
    end for
    t_eq([keys[0], keys[1], keys[2]], ["Title", "Play method", "Connection"], "near the top")
    t_eq(lines[2].v, "Local network (by address)", "from the server's address")
    t_eq(keys.count(), 25, "every row there is: " + FormatJson(keys))
    t_ok(keys.count() <= PlayerLook_infoBounds(false, false, false, false).rows, "all fit without the controls")
    t_eq(keys[keys.count() - 1], "Speed", "the last one too")
    m.session.method = "DirectPlay"
    m.top.server.url = "https://emby.example.com"
    t_eq(playbackInfoLines()[2], { k: "Connection", v: "Remote (by address)" }, "direct play, a domain")
    m.top.server.url = ""
    t_eq(playbackInfoLines()[2].v, "Unknown", "no address")
end sub

function t_yesField(_name as string) as boolean
    return true
end function

function t_videoField(name as string) as dynamic
    if name = "streamInfo" then return { streamBitrate: 8000000, measuredBitrate: 20000000, isUnderrun: true }
    if name = "streamingSegment" then return { segBitrateBps: 8000000, width: 1920, height: 1080 }
    return "h264"
end function

sub t_facts()
    t_player()
    m.session.method = "Transcode"
    m.infoEpoch = 2
    m.factSeq = 0
    good = { NowPlayingItem: { Id: "i1" }, PlayState: { MediaSourceId: "ms1" }, TranscodingInfo: { Bitrate: 42 } }
    bad = { NowPlayingItem: { Id: "other" }, TranscodingInfo: { Bitrate: 99 } }
    tag = { itemId: "i1", playSessionId: "ps1", epoch: 2, seq: 2, deviceId: "d" }
    r = { code: 200, tag: tag, json: [bad, good] }
    ev = { data: r, getData: t_getData }
    onPbSession(ev)
    t_eq(m.pbServer.info.Bitrate, 42, "active second")
    r.json = [bad]
    tag.epoch = 1
    onPbSession(ev)
    t_eq(m.pbServer.info.Bitrate, 42, "same title stale epoch")
    tag.epoch = 2
    tag.seq = 1
    onPbSession(ev)
    t_eq(m.pbServer.info.Bitrate, 42, "out of order")
    tag.seq = 3
    r.json = [good, good]
    onPbSession(ev)
    t_ok(m.pbServer = invalid, "ambiguous hidden")
    m.global = { hasField: t_hasField }
    m.methodTimer = t_timer()
    m.methodTries = 1
    m.session.url = ""
    m.speed = 1
    m.tracks = { subs: [] }
    m.video.hasField = t_hasField
    exact = { Id: "login", DeviceId: "d", PlaySessionId: "ps1", NowPlayingItem: { Id: "i1" }, TranscodingInfo: { IsVideoDirect: true, IsAudioDirect: true, Bitrate: 5000000 } }
    tag.seq = 4
    r.json = [good, exact]
    onMethodInfo(ev)
    t_eq(m.session.method, "DirectStream", "matching copy flags correct method")
    t_eq(m.pbServer.info.Bitrate, 5000000, "play id outranks item")
    lines = FormatJson(playbackInfoLines())
    t_ok(lines.instr("Server video") >= 0 and lines.instr("Stream bitrate") >= 0, "normal server rows")
    t_ok(lines.instr("Quality cap") >= 0 and lines.instr("Reason") < 0, "cap shown without invented reason")
    m.session.remux = true
    m.session.url = "stream?TranscodeReasons=DirectPlayError"
    lines = FormatJson(playbackInfoLines())
    t_ok(lines.instr("Start MKV") >= 0 and lines.instr("Direct play error") < 0, "intentional remux is not a playback error")
    m.session.remux = false
    m.session.url = ""
    tag.seq = 5
    r.json = [good]
    onPbSession(ev)
    lines = FormatJson(playbackInfoLines())
    t_ok(lines.instr("Server audio") < 0 and lines.instr("Server video") < 0 and lines.instr("Position") >= 0, "missing facts omitted, local position retained")
    tag.seq = 6
    r.json = [bad, good, good]
    onMethodInfo(ev)
    t_ok(m.pbServer = invalid and m.methodTimer.control = "start", "ambiguous method defers")
    for each other in [{ DeviceId: "elsewhere" }, { PlayState: { MediaSourceId: "other" } }, { PlaySessionId: "old" }, { NowPlayingItem: { Id: "other" } }]
        other.TranscodingInfo = good.TranscodingInfo
        t_ok(Playback_sessionFacts([other], m.session, "d") = invalid, "conflict rejected")
    end for
    singleton = { Id: "login", TranscodingInfo: good.TranscodingInfo }
    t_eq(Playback_sessionFacts([singleton], m.session, "d").Bitrate, 42, "single device-filtered answer")
    t_ok(Playback_sessionFacts([bad, singleton], m.session, "d") = invalid, "no unidentified fallback among multiple")
    tag.seq = 7
    r.json = [exact]
    onPbSession(ev)
    resetSessionInfo()
    onPbSession(ev)
    onMethodInfo(ev)
    t_ok(m.pbServer = invalid and m.methodTimer.control = "stop", "restart retires both callbacks")
    tag.epoch = m.infoEpoch
    tag.playSessionId = "old"
    onPbSession(ev)
    t_ok(m.pbServer = invalid, "stale request id")
    tag.playSessionId = "ps1"
    m.closing = true
    onPbSession(ev)
    t_ok(m.pbServer = invalid, "closed player")
end sub
