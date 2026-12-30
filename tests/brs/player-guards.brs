' The player's lifecycle guards, run by tests/scripts/player-guards.test.js on the deployed PlayerScreen subs
' (handleTransport, playEpisode, begin, resetState, onKeyEvent, close, onState, ...), with the player around them
' faked here. m.top.item doesn't run begin by itself: a case calls begin() where the queued onChange would.
sub Main()
    t_begin("player-guards")
    t_case("PLAYER-001 next / skip with the error panel up plays the next title without the panel")
    t_pg_error_next("next")
    t_pg_error_next("skip")
    t_case("PLAYER-001 the quality picker of the error panel goes too")
    t_pg_error_recovery()
    t_case("PLAYER-001 Up Next's countdown with the error panel up")
    t_pg_error_up_next()
    t_case("PLAYER-001 other commands with the error panel up")
    t_pg_error_other()
    t_case("PLAYER-027 commands under a picker")
    t_pg_picker_rejects()
    t_case("PLAYER-027 next closes the picker first, stop closes the player")
    t_pg_picker_next()
    t_case("PLAYER-014 the picker's pause ends with its title")
    t_pg_paused_by_picker()
    t_case("PLAYER-015 keys while closing")
    t_pg_closing_keys()
    t_case("PLAYER-015 a queued begin while closing")
    t_pg_closing_begin()
    t_case("PLAYER-045 closed between the item and its begin")
    t_pg_close_before_begin()
    t_case("without a panel the commands are unchanged")
    t_pg_plain()
    t_case("PLAYER-061 close stops the Playback info and sleep timers")
    t_pg_close_timers()
    t_case("PLAYER-041 a closed player lets go of its running requests")
    t_pg_close_tasks()
    t_case("PLAYER-024 stream sessions of earlier titles are dropped")
    t_pg_sessions()
    t_case("PLAYER-072 a report that isn't sent says why")
    t_pg_report_silent()
    t_end()
end sub

' ---- cases

sub t_pg_error_next(cmd as string)
    t_player()
    t_errorPanel()
    ' (a Skip Intro button left under the panel isn't the one "skip" means)
    m.action.visible = true
    m.actionKind = "intro"
    t_eq(handleTransport({ command: cmd }).status, "success", cmd + ": done")
    t_eq(m.top.item.id, "e2", cmd + ": the next episode")
    t_eq(m.video.doesExist("seek"), false, cmd + ": no seek in the failed video")
    begin()
    t_eq(m.errorBox.visible, false, cmd + ": the panel is gone")
    t_eq(m.errorWhy, "", cmd + ": its reason too")
    t_ok(t_count("focusPlayer") > 0, cmd + ": the remote goes back to the player")
    t_newTitlePlays(cmd)
end sub

sub t_pg_error_recovery()
    t_player()
    t_errorPanel()
    m.recoveryPicker = t_node("recovery")
    m.errorPanel.visible = false
    t_eq(handleTransport({ command: "next" }).status, "success", "next: done")
    begin()
    t_ok(m.recoveryPicker = invalid, "no picker kept")
    t_eq(m.top.removed, "recovery", "taken off the screen")
    t_eq(m.errorPanel.visible, true, "the panel's own content shows again the next time")
    t_newTitlePlays("recovery")
end sub

sub t_pg_error_up_next()
    t_player()
    t_errorPanel()
    m.upNext.visible = true
    m.cardMode = "credits"
    playNext()
    begin()
    t_ok(t_count("focusPlayer") > 0, "the remote goes back to the player")
    t_newTitlePlays("up next")
end sub

sub t_pg_error_other()
    for each cmd in ["play", "pause", "forward", "rewind", "replay", "startover", "seek"]
        t_player()
        t_errorPanel()
        t_ok(Left(handleTransport({ command: cmd, duration: 30 }).status, 5) = "error", cmd + ": refused")
        t_eq(m.errorBox.visible, true, cmd + ": the panel stays")
        t_eq(t_count("osd"), 0, cmd + ": no controls under it")
    end for
    t_player()
    t_errorPanel()
    t_eq(handleTransport({ command: "nowplaying" }).status, "success", "what's playing: answered")
    t_eq(t_count("osd"), 0, "what's playing: no controls under the panel")
    t_player()
    t_errorPanel()
    m.next = invalid
    t_eq(handleTransport({ command: "next" }).status, "error.generic", "no next episode")
    t_eq(m.errorBox.visible, true, "no next episode: the panel stays")
    t_player()
    t_errorPanel()
    t_eq(handleTransport({ command: "stop" }).status, "success", "stop")
    t_eq(m.closing, true, "stop: leaves the player")
end sub

sub t_pg_picker_rejects()
    for each cmd in ["play", "resume", "pause", "forward", "rewind", "replay", "startover", "seek", "skip"]
        t_player()
        t_picker()
        m.action.visible = true
        m.actionKind = "intro"
        t_ok(Left(handleTransport({ command: cmd, duration: 30 }).status, 5) = "error", cmd + ": refused")
        t_eq(m.video.control, "pause", cmd + ": the video stays paused")
        t_eq(m.video.doesExist("seek"), false, cmd + ": no jump")
        t_eq(m.seekTarget, -1, cmd + ": no jump queued")
        t_eq(t_count("osd"), 0, cmd + ": no controls under the panel")
        t_ok(m.picker <> invalid, cmd + ": the panel stays")
        t_eq(m.pausedByPicker, true, cmd + ": closing it still plays on")
    end for
    t_player()
    t_picker()
    r = handleTransport({ command: "nowplaying" })
    t_eq(r.status, "success", "what's playing: answered")
    t_eq(r.nowPlaying.title, "Show - Pilot", "what's playing: the title")
    t_eq(t_count("osd"), 0, "what's playing: no controls under the panel")
end sub

sub t_pg_picker_next()
    for each cmd in ["next", "skip"]
        t_player()
        t_picker()
        t_eq(handleTransport({ command: cmd }).status, "success", cmd + ": done")
        t_ok(m.picker = invalid, cmd + ": the old title's panel is closed")
        t_eq(m.top.removed, "picker", cmd + ": taken off the screen")
        begin()
        t_eq(m.top.item.id, "e2", cmd + ": the next episode")
        t_newTitlePlays(cmd)
        t_eq(m.video.control, "play", cmd + ": it isn't paused at its first frame")
    end for
    t_player()
    t_picker()
    t_eq(handleTransport({ command: "stop" }).status, "success", "stop")
    t_eq(m.closing, true, "stop: leaves the player")
    t_ok(m.picker = invalid, "stop: no panel left to pick from while it closes")
end sub

sub t_pg_paused_by_picker()
    t_player()
    m.pausedByPicker = true
    m.posKnown = true
    playEpisode(m.next)
    begin()
    t_eq(m.posKnown, false, "PLAYER-020 a new title's position isn't known yet")
    t_eq(m.pausedByPicker, false, "a new title starts without it")
    t_eq(Playback_keepPauseOnRestart(true, "paused", m.pausedByPicker), true, "the user's pause survives a retry")
end sub

sub t_pg_closing_keys()
    t_player()
    m.upNext.visible = true
    m.cardMode = "end"
    close()
    n = m.events.count()
    t_eq(onKeyEvent("OK", true), true, "OK is taken")
    t_eq(m.top.item.id, "e1", "OK on Up Next starts nothing")
    t_eq(m.events.count(), n, "nothing more is sent")
    m.holdKey = "right"
    t_eq(onKeyEvent("right", false), false, "a release")
    t_ok(t_count("endHold") = 1, "still ends a hold")
end sub

sub t_pg_closing_begin()
    t_player()
    playEpisode(m.next)
    close()
    n = t_count("info")
    begin()
    t_eq(m.closing, true, "still closing")
    t_eq(t_count("info"), n, "the new title isn't asked for")
end sub

sub t_pg_close_before_begin()
    t_player()
    ' in the credits (from 1000 s) and under 90 % of 1200 s: the stop marks the episode watched
    ' (details without UserData: with it, the first mark already keeps a second one from going out)
    m.info = {}
    m.marks = { credits: 1000 }
    m.video.position = 1010
    m.progressTimer.control = "start"
    playEpisode(m.next)
    t_eq(t_sent("/PlayedItems/e1"), 1, "the old episode is marked")
    t_eq(m.started, false, "the old title no longer counts as playing")
    t_eq(m.progressTimer.control, "stop", "no progress report for it")
    close()
    t_eq(t_sent("/PlayedItems/e2"), 0, "the new episode isn't marked")
    t_eq(t_sent("/Sessions/Playing/Stopped"), 1, "one Stopped")
end sub

sub t_pg_plain()
    t_player()
    t_eq(handleTransport({ command: "forward" }).status, "success", "forward")
    t_eq(m.seekTarget, 130, "forward: 30 s ahead")
    t_player()
    m.action.visible = true
    m.actionKind = "intro"
    t_eq(handleTransport({ command: "skip" }).status, "success", "skip intro")
    t_eq(m.video.seek, 90, "skip intro: to its end")
    t_eq(m.top.item.id, "e1", "skip intro: the same title")
    t_player()
    t_eq(handleTransport({ command: "nowplaying" }).nowPlaying.title, "Show - Pilot", "what's playing")
    t_eq(t_count("osd"), 1, "what's playing: the controls show")
    t_player()
    m.next = invalid
    t_eq(handleTransport({ command: "next" }).status, "error.generic", "no next episode")
    t_player()
    t_eq(handleTransport({ command: "next" }).status, "success", "next")
    t_eq(m.top.item.id, "e2", "next: the next episode")
end sub

sub t_pg_close_timers()
    t_player()
    m.pbTimer = t_node("pbTimer")
    m.sleepTimer = t_node("sleepTimer")
    m.pbTimer.control = "start"
    m.sleepTimer.control = "start"
    close()
    t_eq(m.pbTimer.control, "stop", "Playback info timer")
    t_eq(m.sleepTimer.control, "stop", "sleep timer")
    t_player()
    m.pbTimer = invalid
    m.sleepTimer = invalid
    close()
    t_eq(m.closing, true, "neither was made: closes the same")
end sub

sub t_pg_close_tasks()
    t_player()
    m.tasksHolder = { kept: [], appendChild: t_keep }
    path = "tmp:/cove-cleanup-test.srt"
    WriteAsciiFile(path, "x")
    running = t_task("run", { cacheTo: path })
    done = t_task("done", {})
    m.pending = [running, done]
    m.pbTask = t_task("run", {})
    m.methodTask = t_task("run", {})
    m.subSearchTask = t_task("run", {})
    m.streamsTask = t_task("run", {})
    close()
    for each t in [running, done, m.pbTask, m.methodTask, m.subSearchTask, m.streamsTask]
        t_eq(t.un_response, true, "its answer no longer comes to the player")
    end for
    t_eq(running.discard, true, "a download still running keeps no file")
    t_eq(createObject("roByteArray").readFile(path), false, "a subtitle file already written is deleted")
    t_eq(m.tasksHolder.kept.count(), 5, "the running ones end on their own in the scene, the finished one doesn't go there")
    m.tasksHolder = invalid
    for each k in ["pbTask", "methodTask", "subSearchTask", "streamsTask"]
        m[k] = invalid
    end for
end sub

function t_task(state as string, request as object) as object
    return { state: state, request: request, discard: false, un_response: false, unobserveField: t_unobserve }
end function
sub t_keep(n as object)
    m.kept.push(n)
end sub

sub t_pg_sessions()
    t_player()
    m.bufSessions = { a: true, b: true, c: true }
    m.bufSession = "c"
    resetState()
    t_eq(m.bufSessions.count(), 1, "one left")
    t_eq(m.bufSessions.doesExist("c"), true, "the last stream's, whose late segments must still be told apart")
    m.bufSessions = {}
    resetState()
    t_eq(m.bufSessions.count(), 0, "none before the first segmented stream")
end sub

sub t_pg_report_silent()
    t_player()
    m.coveRing = []
    m.session = invalid
    report("/Sessions/Playing/Stopped", false)
    t_eq(m.coveRing.count(), 1, "no session: one line")
    t_ok(t_logged("no play session"), "no session: the reason")
    report("/Sessions/Playing/Progress", false)
    t_eq(m.coveRing.count(), 1, "not on every progress report")
    t_player()
    m.coveRing = []
    m.intro = true
    report("/Sessions/Playing", false)
    t_eq(m.coveRing.count(), 1, "an intro: one line")
    t_ok(t_logged("intro"), "an intro: the reason")
    t_eq(t_sent("/Sessions/Playing"), 0, "and nothing sent, as before")
    m.intro = false
    m.coveRing = invalid
end sub

function t_logged(part as string) as boolean
    for each entry in m.coveRing
        if entry.instr(part) >= 0 then return true
    end for
    return false
end function

' ---- helpers

' The new title's stream plays: onState must see its first frame
sub t_newTitlePlays(what as string)
    m.session = { itemId: "e2", mediaSourceId: "ms2", playSessionId: "ps2", method: "DirectPlay", streamFormat: "mkv" }
    m.video.position = 0
    m.video.control = "play"
    m.video.state = "playing"
    onState()
    t_eq(m.started, true, what + ": the first frame counts")
    t_eq(m.progressTimer.control, "start", what + ": progress reports run")
    t_eq(t_sent("/Sessions/Playing"), 1, what + ": the server hears it plays")
end sub

' As showPlayError leaves the player after a second video error
sub t_errorPanel()
    m.started = false
    m.failed = true
    m.stopReported = true
    m.video.state = "error"
    m.errorWhy = "video error"
    m.errorBox.visible = true
end sub

' A side panel opened over the playing video, which it paused
sub t_picker()
    m.picker = t_node("picker")
    m.pausedByPicker = true
    m.video.state = "paused"
    m.video.control = "pause"
end sub

function t_count(what as string) as integer
    n = 0
    for each e in m.events
        if e = what then n = n + 1
    end for
    return n
end function

function t_sent(ending as string) as integer
    n = 0
    for each e in m.events
        if Left(e, 5) = "POST " and Right(e, Len(ending)) = ending then n = n + 1
    end for
    return n
end function

' ---- the player around the extracted subs

function t_node(name as string) as object
    return { name: name, visible: true, purpose: "menu", control: "", opacity: 0, text: "", unobserveField: t_unobserve, setFocus: t_setFocus, isInFocusChain: t_notFocused, removeChildrenIndex: t_removeIndex, getChildCount: t_noChildren }
end function

sub t_unobserve(name as string)
    m["un_" + name] = true
end sub
sub t_setFocus(isOn as boolean)
    m.focused = isOn
end sub
function t_notFocused() as boolean
    return false
end function
sub t_removeIndex(n as integer, at as integer)
end sub
function t_noChildren() as integer
    return 0
end function
function t_findNode(id as string) as object
    return m.found
end function
sub t_removeChild(n as object)
    m.removed = n.name
end sub

' Episode e1 playing at 1:40 of 20:00, with e2 next
sub t_player()
    m.events = []
    m.top = {
        item: { id: "e1", title: "Show", subtitle: "Pilot", start: 0.0 },
        server: { type: "emby", url: "http://nas:8096", userId: "u1" },
        found: t_node("found"), removed: "", findNode: t_findNode, removeChild: t_removeChild
    }
    m.next = { Id: "e2", Type: "Episode", SeriesName: "Show", Name: "Second" }
    m.video = { position: 100, state: "playing", control: "play", duration: 1200, notificationInterval: 0.5 }
    for each k in ["progressTimer", "watchdog", "subTimer", "startDiagTimer", "countdown", "hideTimer", "seekTimer", "thumbTimer", "noticeTimer", "holdTimer", "closeTimer", "osd", "action", "upNext", "still", "status", "errorBox", "errorPanel", "subLayer", "keys", "loader"]
        m[k] = t_node(k)
    end for
    for each k in ["action", "upNext", "still", "errorBox"]
        m[k].visible = false
    end for
    for each k in ["picker", "recoveryPicker", "pbInfo", "methodTimer", "audioCheckTimer", "replayTimer", "playTask", "sessionMaxBitrate", "startClock", "ffClock", "preInfo", "collection", "queue", "thumbs", "thumbStream", "subJump", "subClock", "pauseClock", "stoppedSession"]
        m[k] = invalid
    end for
    m.errorWhy = ""
    m.pending = []
    m.orphans = []
    m.keepClock = false
    m.visitGen = 0
    m.autoCount = 0
    m.lastInput = createObject("roTimespan")
    m.sdWall = createObject("roTimespan")
    m.sd = { tickAt: -1, rate0Wall: -1, lastRepWall: -1 }
    m.holdKey = ""
    m.subLang = ""
    m.subsOn = false
    m.bufSessions = {}
    resetState()
    m.events = []
    m.next = { Id: "e2", Type: "Episode", SeriesName: "Show", Name: "Second" }
    m.pf.jump = 30
    m.marks.introEnd = 90
    m.session = { itemId: "e1", mediaSourceId: "ms1", playSessionId: "ps1", method: "DirectPlay", streamFormat: "mkv" }
    m.started = true
    m.playState = "playing"
    m.pausedByPicker = false
end sub

sub fire(method as string, path as string, body as string, delay = 0 as integer, fallbackPath = "" as string, onFailPath = "" as string)
    m.events.push(method + " " + path)
end sub
sub requestInfo()
    m.events.push("info")
end sub
sub get(path as string, tag as object)
end sub
sub showOsd(autoHide as boolean, area = "row" as string)
    m.events.push("osd")
end sub
' (as the player's own: not while a card, the question, a picker or the error panel has the remote)
sub focusPlayer()
    if m.picker <> invalid or m.still.visible or m.upNext.visible or m.errorBox.visible then return
    m.events.push("focusPlayer")
end sub
sub endHold()
    m.events.push("endHold")
    m.holdKey = ""
end sub
sub hideAction()
    m.action.visible = false
    m.actionKind = ""
end sub
function currentPos() as float
    return m.video.position
end function
function speedSupported() as boolean
    return false
end function
function isIntro() as boolean
    return m.intro = true
end function
function effectiveAudio() as integer
    return -1
end function
function positionSpeech(atSec as float) as string
    return ""
end function
function tasksHolder() as dynamic
    return invalid
end function
function takePreInfo(id as string) as dynamic
    return invalid
end function
sub resetSubSync()
end sub
sub clearSubs()
end sub
sub placePlaybackInfo()
end sub
sub orphanPlayTask(t as object)
end sub
sub ownBuffer(from as float, live as boolean)
end sub
sub releaseCardStills()
end sub
sub clearThumbFiles()
end sub
sub drawTitleMeta()
end sub
sub showLoading(pct as integer, note as string)
end sub
sub hideLoading()
end sub
sub startMark(text as string)
end sub
sub startModeMark(prefix as string, always as boolean)
end sub
sub playerMark(stepName as string)
end sub
sub firstFrameLine()
end sub
sub startFirstFrameMarks()
end sub
sub startMethodCheck()
end sub
sub checkStreams(why as string)
end sub
sub syncSubClock(atSec as float)
end sub
sub updateCenter()
end sub
sub noteJump(t as float)
end sub
