' The player's playback reports, run by tests/scripts/player-reporting.test.js on the deployed PlayerScreen subs
' (report, playEpisode, restartAt, reportFailedStop, noteJump, close, ...), the player around them faked here.
sub Main()
    t_begin("player-reporting")
    t_case("PLAYER-013 next episode before the first frame: one Stopped at the resume point")
    t_pr_next_before_frame()
    t_case("PLAYER-013 restart before the first frame: one Stopped, before the new stream")
    t_pr_restart_before_frame()
    t_case("PLAYER-013 nothing extra: no session, already reported, an intro")
    t_pr_nothing_extra()
    t_case("PLAYER-019 Failed only when the session never started")
    t_pr_failed_flag()
    t_case("PLAYER-020 the Video node reads 0: the last position or the resume point goes out")
    t_pr_unknown_zero()
    t_case("PLAYER-020 Start over: 0 is known")
    t_pr_start_over()
    t_end()
end sub

sub t_pr_next_before_frame()
    t_player()
    playEpisode({ Id: "e2", Type: "Episode", SeriesName: "Show", Name: "Second" })
    t_stop(2400, "next")
    t_eq(m.stops[0].Failed, invalid, "next: not a failure")
    t_eq(m.stops[0].ItemId, "e1", "next: for the title left")
    t_eq(m.marks_, 0, "next: no watched mark before the first frame")
    t_eq(m.top.item.id, "e2", "next: the next title")
    ' playing: as before
    t_player()
    t_playing(3000.0)
    playEpisode({ Id: "e2", Type: "Episode", SeriesName: "Show", Name: "Second" })
    t_stop(3000, "next while playing")
    t_eq(m.marks_, 1, "next while playing: the watched check runs")
end sub

sub t_pr_restart_before_frame()
    t_player()
    restartAt(0)
    t_stop(2400, "restart")
    t_eq(m.stops[0].Failed, invalid, "restart: not a failure")
    t_eq(m.order, "stopped,start,", "restart: Stopped before the new stream")
    t_eq(m.startedAt, 2390, "restart: at the same start")
    ' again while the new stream is still being prepared: that session's Stopped is out
    restartAt(0)
    t_eq(m.stops.count(), 1, "second restart: no second Stopped")
end sub

sub t_pr_nothing_extra()
    t_player()
    m.session = invalid
    playEpisode({ Id: "e2" })
    t_eq(m.stops.count(), 0, "no session: nothing")
    t_player()
    m.stopReported = true
    playEpisode({ Id: "e2" })
    t_eq(m.stops.count(), 0, "already reported (error panel, Up Next): nothing")
    t_player()
    m.intro = true
    restartAt(0)
    t_eq(m.stops.count(), 0, "an intro: nothing")
end sub

sub t_pr_failed_flag()
    t_player()
    m.failed = true
    restartAt(0)
    t_stop(2400, "never started")
    t_eq(m.stops[0].Failed, true, "never started: Failed")
    t_player()
    t_playing(3000.0)
    m.failed = true
    restartAt(3000.0)
    t_stop(3000, "played, then an error")
    t_eq(m.stops[0].Failed, invalid, "played, then an error: not Failed, so the server saves the position")
end sub

sub t_pr_unknown_zero()
    t_player()
    t_playing(0.0)
    close()
    t_stop(2400, "started, node at 0, nothing reported yet")
    t_player()
    t_playing(3000.0)
    report("/Sessions/Playing/Progress", false)
    m.video.position = 0.0
    close()
    t_stop(3000, "started, node at 0 after a report")
    t_player()
    t_playing(0.0)
    report("/Sessions/Playing/Progress", false)
    t_eq(m.last.PositionTicks, 24000000000&, "a progress report doesn't clear the resume point either")
    t_player()
    m.top.item.start = 0.0
    t_playing(0.0)
    close()
    t_stop(0, "a title from its beginning")
end sub

sub t_pr_start_over()
    t_player()
    t_playing(2700.0)
    report("/Sessions/Playing/Progress", false)
    noteJump(0.0)
    m.video.position = 0.0
    close()
    t_stop(0, "the node reads 0")
    ' (the seek hasn't landed: the node still reads the old position)
    t_player()
    t_playing(2700.0)
    report("/Sessions/Playing/Progress", false)
    noteJump(0.0)
    close()
    t_stop(0, "the node still reads the old position")
    ' (and landed, played on for a while)
    t_player()
    t_playing(2700.0)
    noteJump(0.0)
    m.subJump.playing = true
    m.video.position = 12.9
    close()
    t_eq(m.stops[0].PositionTicks, 129000000, "played on: the real position")
    ' (Start over, then a restart, then Back while it loads)
    t_player()
    t_playing(2700.0)
    noteJump(0.0)
    m.video.position = 0.0
    restartAt(0.0)
    t_eq(m.stops[0].PositionTicks, 0, "restart after Start over")
    m.session = { itemId: "e1", mediaSourceId: "ms1", playSessionId: "ps2", method: "DirectPlay" }
    m.stopReported = false
    close()
    t_eq(m.stops.count(), 2, "Back while the restart loads")
    t_eq(m.stops[1].PositionTicks, 0, "still 0, not the old resume point")
end sub

' ---- helpers

' One Stopped, at secs
sub t_stop(secs as integer, what as string)
    t_eq(m.stops.count(), 1, what + ": one Stopped")
    if m.stops.count() = 0 then m.stops.push({ PositionTicks: -1, Failed: "none" })
    t_eq(m.stops[0].PositionTicks, secs * 10000000&, what + ": at " + secs.toStr() + " s")
end sub

function t_timer() as object
    return { control: "" }
end function

' Episode e1 resumed at 40:00 (39:50 with Rewind on resume), its stream asked for, no frame yet
sub t_player()
    m.stops = []
    m.last = invalid
    m.order = ""
    m.startedAt = -1
    m.marks_ = 0
    m.intro = false
    m.top = { item: { id: "e1", title: "Show", subtitle: "Pilot", start: 2400.0 }, server: { type: "emby", url: "http://nas:8096", userId: "u1" } }
    m.video = { position: 0.0, state: "buffering", control: "", duration: 7200.0 }
    for each k in ["progressTimer", "watchdog", "subTimer", "startDiagTimer", "countdown", "hideTimer", "seekTimer", "thumbTimer", "noticeTimer", "holdTimer", "closeTimer"]
        m[k] = t_timer()
    end for
    for each k in ["methodTimer", "audioCheckTimer", "replayTimer", "playTask", "collection", "queue", "subJump", "thumbStream", "sessionMaxBitrate", "startClock", "preInfo"]
        m[k] = invalid
    end for
    m.errorBox = { visible: false }
    m.sd = { segSince: 0 }
    m.sdWall = createObject("roTimespan")
    m.convertMemo = {}
    m.subLang = ""
    m.pending = []
    m.lastPos = 0
    m.posKnown = false
    m.stopReported = false
    m.started = false
    m.closing = false
    m.failed = false
    m.retried = false
    m.tracks = { sourceId: "", audio: [], subs: [] }
    m.opts = { sub: -1, audio: -1, sourceId: "ms1" }
    m.session = { itemId: "e1", mediaSourceId: "ms1", playSessionId: "ps1", method: "DirectPlay" }
    m.startAt = 2390.0
    m.playState = ""
    m.pausedByPicker = false
end sub

sub t_playing(atSec as float)
    m.started = true
    m.playState = "playing"
    m.video.state = "playing"
    m.video.position = atSec
end sub

sub fire(method as string, path as string, body as string, delay = 0 as integer, fallbackPath = "" as string, onFailPath = "" as string)
    m.last = ParseJson(body)
    if path = "/Sessions/Playing/Stopped"
        m.stops.push(m.last)
        m.order = m.order + "stopped,"
    end if
end sub
sub startTitle(atSec as float)
    m.startedAt = atSec
    m.order = m.order + "start,"
end sub
sub markIfWatched(atSec as float)
    m.marks_ = m.marks_ + 1
end sub
function isIntro() as boolean
    return m.intro
end function
function effectiveAudio() as integer
    return -1
end function
function titleKey() as string
    return "e1"
end function
sub stopEncoding()
end sub
sub cancelAudioCheck()
end sub
sub clearSubText(why as string)
end sub
sub discardPending()
end sub
sub orphanPlayTask(t as object)
end sub
sub clearThumbFiles()
end sub
sub releaseCardStills()
end sub
