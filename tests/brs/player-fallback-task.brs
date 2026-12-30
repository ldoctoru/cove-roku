' (PLAYER-069) A stand-in PlayTask: writes how it asks the server into the trail (tests/brs/player-fallback.brs)
sub onControl()
    if m.top.control <> "RUN" then return
    how = "ask:" + Playback_requestMode(m.top.forceTranscode, m.top.options)
    if Util_flag(m.top.options, "noAudioCopy") then how = how + "+noaudiocopy"
    m.global.trail = m.global.trail + how + " "
end sub
