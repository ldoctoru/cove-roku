' (v1.10.3 PL-1 / JX-6) The error-driven stops of the deployed player, run by tests/scripts/player-failed-stop.test.js:
' report, reportFailedStop, retryConverted, restartAt, showPlayError, onWatchdog, onVideoError, onEarlyEnd,
' errorFallback, close and markIfWatched are taken from build/staging/components/player/PlayerScreen.brs; the player around
' them is stubbed here. Every request (fire) and every new stream (startInMode / startTitle) is recorded in
' order, so the test reads which Stopped reports go out, with which body, and before which new stream.
sub Main()
    t_begin("player-failed-stop")
    t_case("prefirst_video_error_failed_stop_before_converted_retry")
    t_pfs_prefirst_video_error()
    t_case("prefirst_watchdog_failed_stop_before_converted_retry")
    t_pfs_prefirst_watchdog()
    t_case("prefirst_after_restart_uses_last_position")
    t_pfs_prefirst_last_position()
    t_case("started_video_error_same_retry_failed_stop")
    t_pfs_started_same_retry()
    t_case("started_second_error_converted_retry_failed_stop")
    t_pfs_started_converted_retry()
    t_case("started_error_panel_failed_stop_once")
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
end sub

' A title resumed at 40:00 (item.start), its first session ps1 (Direct Play, Emby) asked at 39:50 (Rewind on
' resume): loading, no frame yet
sub t_player()
    m.events = []
    m.top = { item: { id: "i1", start: 2400 }, server: { type: "emby", url: "http://nas:8096", userId: "u1" }, getScene: t_noScene }
    ' (no item details yet: the real markIfWatched marks nothing; the credits cases set them)
    m.info = invalid
    m.marks = { credits: 0 }
    m.session = { itemId: "i1", mediaSourceId: "ms1", playSessionId: "ps1", method: "DirectPlay", streamFormat: "mkv" }
    m.stopReported = false
    m.started = false
    m.closing = false
    m.failed = false
    m.lastPos = 0
    m.startAt = 2390
    m.retried = false
    m.sameRetried = false
    m.reqMode = "direct"
    m.video = { position: 0, state: "buffering", errorMsg: "", errorCode: 0, control: "", duration: 7200 }
    m.subPos = 0
    m.opts = { burn: false, sub: -1, audio: -1, defaultAudio: -1, sourceId: "ms1" }
    m.playState = ""
    m.pausedByPicker = false
    m.pauseOnStart = false
    m.convertMemo = {}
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

sub startInMode(atSec as float, mode as string)
    m.events.push({ kind: "start", at: atSec, mode: mode })
end sub

sub startTitle(atSec as float)
    m.events.push({ kind: "start", at: atSec, mode: "title" })
end sub

sub stopEncoding()
end sub

sub hideLoading()
end sub

sub closePicker()
end sub

sub clearSubText(why as string)
end sub

sub rememberMode(mode as string)
end sub

function titleKey() as string
    return "i1|ms1"
end function

function isIntro() as boolean
    return false
end function

function effectiveAudio() as integer
    return -1
end function

function videoErrorText() as string
    return "(test)"
end function

sub orphanPlayTask(t as object)
end sub

sub clearThumbFiles()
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
    t_failedStop(1234.5, "a mid-film error")
end sub

sub t_pfs_started_converted_retry()
    t_player()
    t_playing()
    m.sameRetried = true
    onVideoError()
    t_ok(t_at("start") >= 0, "a converted retry started")
    if t_at("start") >= 0 then t_eq(m.events[t_at("start")].mode, "convert", "converted")
    t_failedStop(1234.5, "a second mid-film error")
    m.events = []
    t_player()
    t_playing()
    m.subPos = 6000
    m.video.position = 6000
    onEarlyEnd()
    t_failedStop(6000, "an early end")
end sub

sub t_pfs_started_panel()
    t_player()
    t_playing()
    m.retried = true
    onVideoError()
    t_eq(t_at("start"), -1, "no retry left: the error panel")
    t_ok(m.errorBox.visible, "the error panel shows")
    t_failedStop(1234.5, "the error panel")
    ' (Back from the panel: no second Stopped)
    close()
    t_eq(t_stops().count(), 1, "Back after the panel: still one Stopped")
end sub

sub t_pfs_prefirst_panel()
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
    ' (an audio switch through the server while playing)
    t_player()
    t_playing()
    restartAt(m.video.position)
    t_plainStop(1234.5, "a restart while playing")
    t_ok(t_at("fire") < t_at("start"), "a restart: Stopped before the new stream, as before")
    ' (and while loading: no Stopped, as before)
    t_player()
    restartAt(0)
    t_eq(t_stops().count(), 0, "a restart while loading: no Stopped, as before")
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
    t_failedStop(6200, "the error panel in the credits")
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
