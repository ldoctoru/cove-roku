' (PLAYER-069) The player page of tests/brs/player-fallback.brs: the deployed PlayerScreen subs, and stand-ins for what
' they call around the fallback chain. Requests, reports and stray key actions go into m.global.trail, in order.
sub init()
    if not m.global.hasField("trail") then m.global.addFields({ trail: "", request: {} })
    m.video = m.top.findNode("video")
    m.keys = m.top.findNode("keys")
    m.errorBox = m.top.findNode("errorBox")
    m.errorGlass = m.top.findNode("errorGlass")
    m.errorPanel = m.top.findNode("errorPanel")
    m.errorPanel.observeField("chosen", "onErrorChoice")
    m.errorPanel.observeField("drawnHeight", "placeErrorBox")
    m.video.observeField("state", "onVideoState")
end sub

' A film to resume at 40:00 (39:50 with Rewind on resume), started as the player does; a: { type, burn }
sub setup(a as object)
    m.closing = true
    m.video.state = "none"
    m.closing = false
    m.global.trail = ""
    m.top.server = { type: a.type, url: "http://nas:8096", userId: "u1", token: "t0ken" }
    m.top.item = { id: "i1", title: "Film", start: 2400 }
    m.opts = { maxBitrate: 0, burn: a.burn = true, sub: -1, audio: -1, defaultAudio: -1, sourceId: "ms1" }
    if a.burn = true then m.opts.sub = 2
    m.info = invalid
    m.tracks = invalid
    ' (a film with these audio tracks: [index, codec, channels, language], the first one the default)
    if a.audio <> invalid
        streams = []
        for each au in a.audio
            streams.push({ Type: "Audio", Index: au[0], Codec: au[1], Channels: au[2], Language: au[3], IsDefault: streams.count() = 0 })
        end for
        m.info = { MediaSources: [{ Id: "ms1", Container: "mp4", MediaStreams: streams }] }
        m.tracks = Tracks_fromItem(m.info, "ms1")
        m.opts.defaultAudio = a.audio[0][0]
        if a.pick <> invalid then m.opts.audio = a.pick
    end if
    m.marks = { credits: 0 }
    m.session = invalid
    m.stoppedSession = ""
    m.sessions = 0
    m.stopReported = false
    m.convertMemo = {}
    m.audioMemo = {}
    m.audioSteps = {}
    m.audioAuto = a.auto = true
    m.global.request = {}
    m.devCaps = {}
    m.nsRetried = false
    m.retried = false
    m.sameRetried = false
    m.started = false
    m.failed = false
    m.playTask = invalid
    m.orphans = []
    m.waitItem = false
    m.lastPos = 0
    m.subPos = 0
    m.subGen = 0
    m.subJump = invalid
    m.playState = ""
    m.pausedByPicker = false
    m.deferAudio = -1
    m.loadNote = ""
    m.infoEpoch = 0
    m.seekTarget = -1.0
    m.sd = { segSince: 0, tickAt: -1 }
    m.subLayer = { clear: false, cues: [], visible: true }
    m.subsOn = false
    m.picker = invalid
    m.recoveryPicker = invalid
    m.osdShown = false
    m.holdKey = ""
    m.errorWhy = ""
    m.osd = { opacity: 0 }
    for each k in ["status", "loader", "still", "upNext", "action"]
        m[k] = { visible: false }
    end for
    for each k in ["watchdog", "progressTimer", "subTimer", "startDiagTimer", "countdown", "hideTimer", "seekTimer", "thumbTimer", "noticeTimer", "holdTimer", "closeTimer"]
        m[k] = { control: "" }
    end for
    m.errorBox.visible = false
    focusPlayer()
    startTitle(2390)
end sub

' The server answers the pending PlaybackInfo with a stream
sub answer(a as object)
    m.sessions = m.sessions + 1
    m.video.state = "buffering"
    ' (with the audio decision PlayTask adds, for a Roku with Dolby and no DTS)
    planned = Playback_audioPlan(m.playTask.options, { ac3: true, eac3: true }, m.top.server.type = "jellyfin")
    m.playTask.stream = { url: "http://nas:8096/v", headers: [], streamFormat: a.format, method: a.method, mediaSourceId: m.opts.sourceId, playSessionId: "ps" + m.sessions.toStr(), audioPolicy: planned.audioPolicy }
end sub

' ... or it fails (as PlayTask sets it: the kind first)
sub fail(a as object)
    m.playTask.errorKind = a.kind
    m.playTask.error = a.text
end sub

' The first frame showed and the video plays at this position
sub frame(a as object)
    m.started = true
    m.playState = "playing"
    m.watchdog.control = "stop"
    m.video.state = "playing"
    m.video.position = a.at
    m.subPos = a.at
end sub

sub videoError(a as object)
    m.video.errorCode = a.code
    m.video.errorMsg = a.msg
    m.video.position = 0
    m.video.state = "error"
end sub

' (the states before an error are the test's own: frame, answer)
sub onVideoState()
    if m.video.state = "error" then onState()
end sub

sub output(a as object)
    Util_writeText("audioChannels", a.value)
end sub

sub fallbackOff(a as object)
    Util_writeText("audioFallback", a.value)
end sub

' The same film again from a menu: another quality, or another version (a.source)
sub restart(a as object)
    if a.source <> invalid then m.opts.sourceId = a.source
    if a.audio <> invalid then m.opts.audio = a.audio
    if a.paused = true
        ' (only paused, no restart)
        m.playState = "paused"
        if a.sub_ <> invalid then m.opts.sub = a.sub_
        return
    end if
    restartAt(a.at)
end sub

' The title is asked for again while its request is still out; the old request answers afterwards
sub lateAnswer(a as object)
    old = m.playTask
    restartAt(a.at)
    old.stream = { url: "http://nas:8096/old", headers: [], streamFormat: "hls", method: "Transcode", mediaSourceId: "ms1", playSessionId: "psOld" }
end sub

function look(_a as object) as object
    ids = ""
    for each b in m.errorPanel.buttons
        ids = ids + b.id + " "
    end for
    session = ""
    if m.session <> invalid then session = m.session.playSessionId
    return {
        session: session, trail: m.global.trail.trim(), panel: m.errorBox.visible, focused: m.errorPanel.isInFocusChain(), keysFocused: m.keys.isInFocusChain(),
        text: m.errorPanel.message, buttons: ids.trim(), index: m.errorPanel.index, asking: m.playTask <> invalid,
        startAt: m.startAt, closing: m.closing, closeTimer: m.closeTimer.control, watchdog: m.watchdog.control, sub_: m.opts.sub, burn: m.opts.burn, orphans: m.orphans.count(),
        request: m.global.request, audio: m.opts.audio, defer: m.deferAudio, pauseOnStart: m.pauseOnStart, steps: m.audioSteps.count()
    }
end function

' ---- what the chain calls around it
sub t_note(what as string)
    m.global.trail = m.global.trail + what + " "
end sub

' "stop@2400" / "stop!@2400" (Failed) for a Stopped report, "end" for the DELETE that ends a conversion (its two late repeats
' left out), the path for anything else
sub fire(method as string, path as string, body as string, delay = 0 as integer, fallbackPath = "" as string, onFailPath = "" as string)
    if path = "/Sessions/Playing/Stopped"
        b = ParseJson(body)
        what = "stop"
        if b.Failed = true then what = "stop!"
        t_note(what + "@" + Int(b.PositionTicks / 10000000).toStr())
    else if method = "DELETE"
        if delay = 0 then t_note("end")
    else
        t_note(path)
    end if
end sub

sub showLoading(pct as integer, note as string)
    m.loader.visible = true
end sub

sub hideLoading()
    m.loader.visible = false
    m.loadNote = ""
end sub

sub setLoadPct(pct as integer)
end sub

sub ownBuffer(atSec as float, segmented as boolean)
end sub

sub drawTitleMeta()
end sub

sub drawControls()
end sub

sub playerMark(stepName as string)
end sub

sub startMark(text as string)
end sub

sub thumbsForStream(s as object)
end sub

sub startContentMarks(s as object)
end sub

sub loadTextSub()
end sub

function speedSupported() as boolean
    return false
end function

sub updateSubNote()
end sub

' (the interpreter's nodes have no getScene)
sub Toasts_notify(text as string, icon = "" as string)
end sub

sub discardPending()
end sub

sub clearThumbFiles()
end sub

sub releaseCardStills()
end sub

sub noteInput()
end sub

' (keys that reached the player under the panel)
sub showOsd(autoHide as boolean, area = "row" as string)
    t_note("KEY:osd")
end sub

sub showMenu()
    t_note("KEY:menu")
end sub

sub togglePause()
    t_note("KEY:pause")
end sub

sub holdSeek(key as string)
    t_note("KEY:seek")
end sub

sub jumpStreakSeek(key as string)
    t_note("KEY:jump")
end sub

sub instantReplay()
    t_note("KEY:replay")
end sub

sub leavePlayer()
    t_note("KEY:leave")
end sub
