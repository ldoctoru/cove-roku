' (v1.23.0 A) The DEPLOYED MainScene side of the picture buffer's gate (m.global.picGate = { epoch, off, reason }),
' run by tests/scripts/v1230-performance.test.js: memory level low / critical holds every buffer off until normal,
' and a profile or server change (reset), playback and suspend release them.
sub Main()
    t_begin("picgate")
    m.global = createObject("roSGNode", "Node")
    m.global.addFields({ picGate: { epoch: 0, off: false, reason: "" }, liveWantSessions: false })
    m.stack = []
    m.screens = createObject("roSGNode", "Group")
    m.memReleasedAt = 0
    m.memWarnAt = 0
    m.failsSinceWarn = 0
    m.top = { memEvent: {} }
    m.released = []

    t_case("low_level_holds_the_buffers_off_and_normal_lets_them_back")
    m.top.memEvent = { level: "low", avail: 1000, pct: 82, why: "event" }
    onMemEvent()
    t_ok(m.global.picGate.off, "off at low")
    t_eq(m.global.picGate.reason, "memory low", "reason")
    e1 = m.global.picGate.epoch
    m.top.memEvent = { level: "critical", avail: 500, pct: 92, why: "event" }
    onMemEvent()
    t_ok(m.global.picGate.off, "still off at critical")
    t_eq(m.global.picGate.epoch, e1, "already off: no new release")
    m.top.memEvent = { level: "normal", avail: 90000, pct: 40, why: "tick" }
    onMemEvent()
    t_ok(not m.global.picGate.off, "on again at normal")
    e3 = m.global.picGate.epoch
    t_ok(e3 > e1, "each change is a new epoch")
    m.top.memEvent = { level: "normal", avail: 90000, pct: 41, why: "tick" }
    onMemEvent()
    t_eq(m.global.picGate.epoch, e3, "a normal tick while on changes nothing")

    t_case("a_guess_of_normal_does_not_end_a_device_low")
    ' (a model without a per-app limit: no percentage; only the device's own level says how memory is)
    m.top.memEvent = { level: "low", avail: 1000, pct: invalid, why: "device level" }
    m.memReleasedAt = 0
    onMemEvent()
    t_ok(m.global.picGate.off, "off at the device's low")
    m.top.memEvent = { level: "normal", avail: 1000, pct: invalid, why: "every 5 min" }
    onMemEvent()
    t_ok(m.global.picGate.off, "a tick with no percentage cannot tell: still off")
    m.top.memEvent = { level: "normal", avail: 1000, pct: invalid, why: "device level" }
    onMemEvent()
    t_ok(not m.global.picGate.off, "on again when the device says normal")

    t_case("releases_keep_the_level_and_change_the_epoch")
    e = m.global.picGate.epoch
    releasePicBuffers("playback")
    t_ok(m.global.picGate.epoch > e, "a new epoch")
    t_eq(m.global.picGate.reason, "playback", "reason")
    t_ok(not m.global.picGate.off, "not held off by a playback")
    m.top.memEvent = { level: "low", avail: 1000, pct: 82, why: "event" }
    m.memReleasedAt = 0
    onMemEvent()
    releasePicBuffers("suspend")
    t_ok(m.global.picGate.off, "a release while low stays off")

    t_case("a_new_server_or_profile_releases")
    m.top.memEvent = { level: "normal", avail: 90000, pct: 40, why: "tick" }
    onMemEvent()
    e = m.global.picGate.epoch
    reset(createObject("roSGNode", "Group"))
    t_ok(m.global.picGate.epoch > e, "reset releases")
    t_eq(m.global.picGate.reason, "profile or server change", "reason")
    t_end()
end sub

sub releasePictures(lvl as string)
end sub

function nowSecs() as integer
    return 1000
end function

sub detachScreen(s as object)
end sub

sub push(s as object)
end sub

sub liveQueueSync()
end sub
