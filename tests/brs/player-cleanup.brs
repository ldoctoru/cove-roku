' PLAYER-026 / PLAYER-056: the track list check at the first frame and the sync lines' pace, on the deployed
' PlayerScreen subs (tests/scripts/player-cleanup.test.js). The ApiTask and the wall clock are fakes.
sub Main()
    t_begin("player-cleanup")
    t_case("PLAYER-026 no second item request right after the player's own")
    t_pc_streams()
    t_case("PLAYER-056 drift lines at most every 10 s")
    t_pc_drift()
    t_end()
end sub

sub t_pc_streams()
    t_pc_player()
    requestInfo()
    checkStreams("start")
    t_eq(m.made, 0, "the tracks were read moments ago: not asked again")
    checkStreams("menu")
    t_eq(m.made, 1, "the Subtitles menu still asks, at once")
    t_pc_player()
    checkStreams("start")
    t_eq(m.made, 1, "details handed over by another page (age unknown): asked")
    t_pc_player()
    requestInfo()
    m.tracks = { sourceId: "", audio: [], subs: [] }
    checkStreams("start")
    t_eq(m.made, 1, "no tracks known yet: asked")
end sub

sub t_pc_drift()
    m.video = { state: "playing", position: 100.0, notificationInterval: 0.5 }
    m.speed = 1.0
    m.subsOn = false
    m.subJump = invalid
    m.subClock = invalid
    m.seekTarget = -1
    m.subLayer = { shownCue: 1, shownStart: 100.0 }
    m.sdWall = { ms: 0, TotalMilliseconds: t_pc_ms }
    m.coveRing = []
    ' a cue every 2.5 s for a minute, Cove's clock 1 s off
    m.sd = { cueLast: -1, repWall: -1 }
    for i = 0 to 24
        m.sdWall.ms = i * 2500
        onCueShown()
    end for
    t_eq(m.coveRing.count(), 7, "cue lines in a minute")
    ' position jumps every 2.5 s for a minute
    m.coveRing = []
    m.sd = { posJumpLast: -1, lastRep: 0.0, lastRepWall: -1, rate0Wall: -1, rate0Pos: 0.0, rateOffLast: -1, jumpLast: -1, jumpMore: 0 }
    for i = 0 to 24
        subSyncReport(i * 60.0, i * 2500)
    end for
    t_eq(m.coveRing.count(), 6, "position jump lines in a minute")
    m.coveRing = invalid
end sub

function t_pc_ms() as integer
    return m.ms
end function

sub t_pc_player()
    m.made = 0
    m.top = { item: { id: "i1" }, server: { type: "emby", url: "http://nas:8096", userId: "u1" } }
    m.visitGen = 1
    m.streamsClock = invalid
    m.infoClock = invalid
    m.tracks = { sourceId: "s", audio: [{ index: 1 }], subs: [] }
end sub

function t_pc_task() as object
    m.made = m.made + 1
    return { request: invalid, control: "", observeField: t_pc_observe }
end function
sub t_pc_observe(name as string, callback as string)
end sub

sub get(path as string, tag as object)
end sub
function subClockNow() as float
    return m.video.position + 1
end function
function videoNodeObject(name as string) as dynamic
    return { video: m.video.position }
end function
