' Seek targets and pause of the deployed player (tests/scripts/player-seek-clamp.test.js): seekBy, jumpTo,
' seekToChapter, jumpChapter, applySeek, currentPos, togglePause, handleTransport and onState are taken from
' build/staging/components/player/PlayerScreen.brs; the player around them is stubbed here.
sub Main()
    t_begin("player-seek-clamp")
    t_case("PLAYER-017 a chapter near the end stops 5 s before it")
    t_chapterEnd()
    t_case("PLAYER-023 no negative target on media shorter than 5 s")
    t_shortMedia()
    t_case("targets inside the film and at its ends are unchanged")
    t_ordinary()
    t_case("PLAYER-025 voice seek adds to a pending target")
    t_voicePending()
    t_case("PLAYER-016 Play pauses while buffering")
    t_pauseBuffering()
    t_case("PLAYER-016 voice pause while buffering")
    t_voicePauseBuffering()
    t_case("PLAYER-016 the loading ring goes when the pause lands")
    t_pauseHidesRing()
    t_end()
end sub

' Playing at atSec of a video of d seconds
sub t_player(atSec as float, d as float)
    m.closing = false
    m.session = { method: "DirectPlay" }
    m.started = true
    m.video = { position: atSec, duration: d, state: "playing", control: "", notificationInterval: 0.5 }
    m.seekTarget = -1.0
    m.seekTimer = { control: "" }
    m.hideTimer = { control: "" }
    m.subTimer = { control: "" }
    m.subLayer = { position: 0 }
    m.thumbs = invalid
    m.thumbStream = invalid
    m.pf = { jump: 30, skip: 10, rewind: 0 }
    m.still = { visible: false }
    m.upNext = { visible: false }
    m.errorBox = { visible: false }
    m.chapters = []
    m.jumps = []
    m.osdCalls = 0
    m.resumes = 0
    m.ring = false
    ' (read by onState)
    m.prevVideoState = "playing"
    m.playState = "playing"
    m.startClock = invalid
    m.sd = {}
    m.subJump = invalid
    m.subClock = invalid
    m.subPos = atSec
    m.subsOn = false
    m.speed = 1.0
    m.pauseClock = invalid
end sub

sub focusPlayer()
end sub

sub noteInput()
end sub

sub drawControls()
end sub

sub updateCenter()
end sub

sub startDeferredThumbs()
end sub

sub showOsd(autoHide as boolean, area = "row" as string)
    m.osdCalls = m.osdCalls + 1
end sub

sub showLoading(pct as integer, note as string)
    m.ring = true
end sub

sub hideLoading()
    m.ring = false
end sub

sub noteJump(t as float)
    m.jumps.push(t)
end sub

sub syncSubClock(t as float)
end sub

sub report(path as string, paused as boolean)
end sub

function chapterEntries() as object
    return m.chapters
end function

function positionSpeech(atSec as float) as string
    return ""
end function

sub resumeVideo()
    m.resumes = m.resumes + 1
    m.video.control = "resume"
end sub

' Every place that takes the target of a jump got the same one
sub t_landed(at as float, what as string)
    t_eq(m.video.seek, at, what + ": the video")
    t_eq(m.subLayer.position, at, what + ": the subtitles")
    t_eq(m.jumps, [at], what + ": the jump noted")
end sub

sub t_chapterEnd()
    t_player(100, 7192)
    seekToChapter({ id: "9", start: 7190 })
    t_landed(7187, "chapter at 7190 of 7192")
    t_player(100, 7192)
    m.chapters = [{ index: 0, name: "One", start: 0 }, { index: 1, name: "Two", start: 7190 }]
    jumpChapter(1)
    t_eq(m.seekTarget, 7187, "Next Chapter: the same place")
end sub

sub t_shortMedia()
    t_player(1, 3)
    seekBy(1)
    t_eq(m.seekTarget, 0, "seekBy forward")
    applySeek()
    t_landed(0, "seekBy applied")
    t_player(1, 3)
    seekToChapter({ id: "1", start: 2 })
    t_landed(0, "chapter")
    t_player(1, 3)
    m.chapters = [{ index: 0, name: "One", start: 0 }, { index: 1, name: "Two", start: 2.5 }]
    jumpChapter(1)
    t_eq(m.seekTarget, 0, "Next Chapter")
    t_player(1, 3)
    t_eq(handleTransport({ command: "seek", duration: "1", direction: "forward" }).status, "success.seek-end", "voice seek status")
    t_landed(0, "voice seek")
    t_player(1, 3)
    handleTransport({ command: "startover" })
    t_landed(0, "voice start over")
end sub

sub t_ordinary()
    t_player(100, 7200)
    seekBy(30)
    seekBy(30)
    t_eq(m.seekTarget, 160, "presses add up")
    t_player(3, 7200)
    seekBy(-30)
    t_eq(m.seekTarget, 0, "back past the start")
    t_player(7190, 7200)
    seekBy(30)
    t_eq(m.seekTarget, 7195, "forward past the end")
    t_player(100, 0)
    seekBy(30)
    t_eq(m.seekTarget, 130, "duration unknown: only the start limits")
    t_player(100, 7200)
    seekToChapter({ id: "2", start: 3600.5 })
    t_landed(3600.5, "a chapter inside the film")
    t_player(100, 0)
    seekToChapter({ id: "2", start: 3600 })
    t_landed(3600, "a chapter, duration unknown")
end sub

sub t_voicePending()
    t_player(100, 7200)
    seekBy(60)
    t_eq(handleTransport({ command: "seek", duration: "30", direction: "forward" }).status, "success", "forward: status")
    t_landed(190, "forward 30 s from the pending 160")
    t_eq(m.seekTarget, -1, "the pending jump is replaced")
    t_player(20, 7200)
    seekBy(60)
    t_eq(handleTransport({ command: "seek", duration: "30", direction: "backward" }).status, "success", "backward: not the start")
    t_landed(50, "backward 30 s from the pending 80")
    t_player(100, 7200)
    handleTransport({ command: "seek", duration: "30", direction: "forward" })
    t_landed(130, "nothing pending: from the position")
    t_player(10, 7200)
    t_eq(handleTransport({ command: "seek", duration: "30", direction: "backward" }).status, "success.seek-start", "past the start")
    t_landed(0, "past the start")
end sub

sub t_pauseBuffering()
    t_player(100, 7200)
    m.video.state = "buffering"
    togglePause()
    t_eq(m.video.control, "pause", "buffering in mid-film")
    t_eq(m.osdCalls, 1, "the controls show")
    ' before the first frame the start goes on, as before
    t_player(0, 0)
    m.started = false
    m.video.state = "buffering"
    togglePause()
    t_eq(m.video.control, "", "loading: nothing to pause yet")
    ' a pending jump still lands first
    t_player(100, 7200)
    m.video.state = "buffering"
    seekBy(30)
    togglePause()
    t_landed(130, "a pending jump")
    t_eq(m.video.control, "", "a pending jump: no pause")
    t_player(100, 7200)
    togglePause()
    t_eq(m.video.control, "pause", "playing: pauses")
    m.video.state = "paused"
    togglePause()
    t_eq(m.resumes, 1, "paused: plays on")
end sub

sub t_voicePauseBuffering()
    t_player(100, 7200)
    m.video.state = "buffering"
    t_eq(handleTransport({ command: "pause" }).status, "success", "buffering in mid-film: status")
    t_eq(m.video.control, "pause", "buffering in mid-film")
    t_player(0, 0)
    m.started = false
    m.video.state = "buffering"
    t_eq(handleTransport({ command: "pause" }).status, "error.redundant", "loading: status as before")
    t_eq(m.video.control, "", "loading: nothing to pause yet")
    t_player(100, 7200)
    m.video.state = "paused"
    t_eq(handleTransport({ command: "pause" }).status, "error.redundant", "paused already")
end sub

sub t_pauseHidesRing()
    t_player(100, 7200)
    m.video.state = "buffering"
    onState()
    t_eq(m.ring, true, "buffering: the ring shows")
    togglePause()
    m.video.state = "paused"
    onState()
    t_eq(m.ring, false, "paused: the ring is gone")
end sub
