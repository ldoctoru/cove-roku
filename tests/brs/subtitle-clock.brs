' (v1.10.5 CQ-02) The subtitle path from the Task's answer to the drawn text, run by
' tests/scripts/v1105-components.test.js. Taken from build/staging/components/player/PlayerScreen.brs: onResponse
' (the ApiTask response observer), onSubProbe, requestSubPart, showCues, liftSubs, onSubTick, subClockNow,
' syncSubClock, onState, onPosition, subSyncReport, noteJump and resetSubSync; the layer is the real SubtitleLayer
' node. Stubbed here: the Video node (an AA whose state/position the test sets before it calls onState/onPosition,
' as its observers would), the 10 Hz timer (t_sc_tick runs onSubTick only while the player has it started), the
' wall time behind both roTimespans (t_sc_wait moves it), the ApiTask (runSubTask records the request; the test
' hands its answer to onResponse) and the rest of the player (OSD, loading ring, progress reports, segments).
' The order follows CQ-02: resume near 967 s, a partial then the whole SRT, pause mid-cue, seek to a new cue with
' one pre-seek position during buffering, then the landed position and play.
sub Main()
    t_begin("subtitle-clock")
    t_case("resume_piece_then_whole_pause_seek")
    t_sc_resume_pause_seek()
    t_case("pause_stops_the_clock_and_the_timer")
    t_sc_pause_holds()
    t_end()
end sub

' ---- fakes: one wall clock behind every roTimespan the player keeps
function t_sc_span() as object
    s = { markAt: GetGlobalAA().tNow }
    s.Mark = t_sc_spanMark
    s.TotalMilliseconds = t_sc_spanMs
    return s
end function

sub t_sc_spanMark()
    m.markAt = GetGlobalAA().tNow
end sub

function t_sc_spanMs() as integer
    return GetGlobalAA().tNow - m.markAt
end function

sub t_sc_wait(ms as integer)
    g = GetGlobalAA()
    g.tNow = g.tNow + ms
end sub

' The 10 Hz timer: 100 ms pass, and onSubTick runs only while the player has the timer started
sub t_sc_tick(n as integer)
    for i = 1 to n
        t_sc_wait(100)
        if m.subTimer.control = "start" then onSubTick()
    end for
end sub

' The Video node's observers: the field changes, then the player's callback runs
sub t_sc_state(st as string)
    m.video.state = st
    onState()
end sub

sub t_sc_report(pos as float)
    m.video.position = pos
    onPosition()
end sub

' The ApiTask's answer to request i (cues as its SRT parse gives them), through the response observer
sub t_sc_answer(i as integer, cues as object)
    req = m.reqs[i]
    task = { id: "task" + i.toStr() }
    task.isSameNode = t_sc_same
    m.pending.push(task)
    ev = { node: task, data: { code: 200, cues: cues, tag: req.tag, savedTo: "" } }
    ev.getRoSGNode = t_sc_evNode
    ev.getData = t_sc_evData
    onResponse(ev)
end sub

function t_sc_same(other as object) as boolean
    return m.id = other.id
end function

function t_sc_evNode() as object
    return m.node
end function

function t_sc_evData() as object
    return m.data
end function

function t_sc_text() as string
    for each child in m.subLayer.getChildren(-1, 0)
        if child.subtype() = "Label" then return child.text
    end for
    return ""
end function

' ---- the player around the extracted subs, resuming at 967 s with English (index 3) on
sub t_sc_player()
    GetGlobalAA().tNow = 1000000
    m.global = CreateObject("roSGNode", "Node")
    m.top = { server: { id: "srv1", url: "http://nas:8096", type: "emby", token: "tok", userId: "u1" }, item: { id: "item1" } }
    m.session = { mediaSourceId: "src1" }
    m.tracks = { subs: [{ index: 3, isText: true, language: "ro", label: "Romanian" }], audio: [] }
    m.opts = { sub: 3, burn: false }
    m.pf = { subBottom: 10, seg: { intro: "ask", credits: "ask" } }
    m.subLayer = CreateObject("roSGNode", "SubtitleLayer")
    m.subTimer = { control: "" }
    m.hideTimer = { control: "" }
    m.watchdog = { control: "" }
    m.status = { visible: false }
    m.still = { visible: false }
    m.upNext = { visible: false }
    m.marks = { introStart: -1, introEnd: -1, credits: 0, creditsEnd: 0 }
    m.video = { state: "none", position: 0.0, notificationInterval: 0.5, duration: 2700.0 }
    m.sdWall = t_sc_span()
    m.subClock = t_sc_span()
    m.subPos = 967.0
    m.speed = 1.0
    m.seekTarget = -1
    m.osdShown = false
    m.started = true
    m.startAt = 967.0
    m.closing = false
    m.failed = false
    m.pending = []
    m.subGen = 1
    m.subFresh = 0
    m.subFetching = false
    m.subUpTo = -1.0
    m.subsOn = false
    m.subCacheKey = "item1|src1|3"
    m.subLoadReplay = false
    m.subWhole = {}
    m.subFailed = false
    m.subAutoRetried = false
    m.subLoadClock = invalid
    m.actionKind = ""
    m.introDismissed = false
    m.creditsDismissed = false
    m.next = invalid
    m.prevVideoState = ""
    m.reqs = []
    resetSubSync()
end sub

function t_sc_piece() as object
    return [{ s: 966.5, e: 969.0, t: "Bună!" }, { s: 1100.0, e: 1102.0, t: "Mai târziu." }]
end function

function t_sc_whole() as object
    return [{ s: 2.0, e: 3.0, t: "Start" }, { s: 966.5, e: 969.0, t: "Bună!" }, { s: 1199.5, e: 1201.0, t: "După salt." }, { s: 1201.5, e: 1203.0, t: "Următorul." }]
end function

' The piece of the next 5 minutes asked at the resume position, as startSubLoad asks it
sub t_sc_start()
    requestSubPart("piece", 3, false, 1267.0, "")
    t_sc_state("buffering")
    t_sc_report(967.0)
    t_sc_state("playing")
end sub

' ---- cases
sub t_sc_resume_pause_seek()
    t_sc_player()
    t_sc_start()
    t_eq(m.reqs.count(), 1, "the piece asked")
    t_eq(m.reqs[0].tag.part, "piece", "first request: the piece")
    t_eq(t_sc_text(), "", "nothing drawn before an answer")

    ' the piece arrives: drawn on the next ticks of the running clock, and the whole track is asked
    t_sc_answer(0, t_sc_piece())
    t_eq(m.pending.count(), 0, "the answered task leaves the pending list")
    t_ok(m.subsOn, "subtitles on")
    t_eq(m.subTimer.control, "start", "showCues starts the timer while playing")
    t_eq(m.reqs.count(), 2, "the piece asks for the whole track")
    t_eq(m.reqs[1].tag.part, "whole", "second request: the whole track")
    t_sc_tick(1)
    t_eq(t_sc_text(), "Bună!", "the cue at the resume position, 100 ms in")
    t_sc_wait(400)
    t_sc_report(967.5)
    t_sc_tick(3)
    t_eq(t_sc_text(), "Bună!", "still shown after the next report")

    ' the whole track replaces the piece mid-cue: the same cue stays
    t_sc_answer(1, t_sc_whole())
    t_eq(t_sc_text(), "Bună!", "the whole track keeps the cue shown")
    t_sc_tick(1)
    t_eq(t_sc_text(), "Bună!", "and on the next tick")
    t_ok(not m.subFetching, "nothing more to fetch")

    ' pause mid-cue: the timer stops, the text stays, the clock holds where it was
    t_sc_state("paused")
    t_eq(m.subTimer.control, "stop", "paused: the timer rests")
    held = subClockNow()
    t_ok(held > 967.8 and held < 968.2, "paused: the clock at about 968.0, got " + held.toStr())
    t_sc_wait(10000)
    t_sc_tick(5)
    t_eq(t_sc_text(), "Bună!", "paused: the cue stays")
    t_ok(Abs(subClockNow() - held) < 0.001, "paused 10 s: the clock didn't move")

    ' seek to 1200 while paused (the seek target), buffering, the old position reported once
    noteJump(1200.0)
    t_sc_state("buffering")
    t_ok(Abs(subClockNow() - 1200.0) < 0.001, "buffering after the seek: the clock at the target, got " + subClockNow().toStr())
    t_sc_wait(300)
    t_sc_report(968.0)
    t_ok(Abs(subClockNow() - 1200.0) < 0.001, "the pre-seek report is ignored, got " + subClockNow().toStr())
    t_sc_wait(200)
    m.video.position = 1200.2
    t_sc_state("playing")
    t_eq(m.subTimer.control, "start", "playing again: the timer runs")
    t_sc_tick(1)
    t_eq(t_sc_text(), "După salt.", "the cue at the seek target")
    t_sc_report(1200.2)
    t_eq(m.subJump, invalid, "the landed report ends the jump")
    t_sc_tick(4)
    t_eq(t_sc_text(), "După salt.", "the cue stays until its end")
    t_sc_report(1200.7)
    t_sc_tick(4)
    t_eq(t_sc_text(), "", "the cue expires at 1201.0")
    t_sc_report(1201.2)
    t_sc_tick(4)
    t_eq(t_sc_text(), "Următorul.", "the following cue drawn")
    t_sc_report(1201.7)
    t_sc_tick(5)
    t_sc_report(1202.2)
    t_sc_tick(5)
    t_sc_report(1202.7)
    t_sc_tick(5)
    t_eq(t_sc_text(), "", "blank after the last cue")
end sub

' Paused: no ticks redraw, and the clock doesn't add the pause on top when playing resumes
sub t_sc_pause_holds()
    t_sc_player()
    t_sc_start()
    t_sc_answer(0, t_sc_whole())
    t_sc_tick(2)
    t_eq(t_sc_text(), "Bună!", "drawn")
    t_sc_state("paused")
    t_sc_wait(60000)
    t_sc_state("playing")
    t_sc_tick(1)
    t_ok(subClockNow() < 967.5, "after a 60 s pause the clock goes on from 967.3, got " + subClockNow().toStr())
    t_eq(t_sc_text(), "Bună!", "the cue still shown after the pause")
    t_sc_report(967.4)
    t_sc_tick(20)
    t_sc_report(969.4)
    t_sc_tick(1)
    t_eq(t_sc_text(), "", "the cue ends on time after the pause")
end sub

' ---- the rest of the player
sub runSubTask(req as object)
    m.reqs.push(req)
end sub

sub updateSubNote()
end sub

sub showLoading(a as dynamic, b as dynamic)
end sub

sub hideLoading()
end sub

sub updateCenter()
end sub

sub showOsd(shown as boolean)
end sub

sub updateBar(p as dynamic)
end sub

sub report(path as string, paused as boolean)
end sub

function segmentAt(p as dynamic) as dynamic
    return invalid
end function

function creditsCardDue(p as dynamic) as boolean
    return false
end function

sub hideAction()
end sub

sub onStreamSeg()
end sub

function videoNodeObject(name as string) as dynamic
    return invalid
end function

sub rememberSubCache(key as string, path as string)
end sub

sub forgetSubCache(key as string)
end sub

sub startSubDownload(index as integer, forReplay as boolean)
end sub

sub restartAt(at as float)
end sub
