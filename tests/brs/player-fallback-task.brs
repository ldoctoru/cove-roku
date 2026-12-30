' (PLAYER-069) A stand-in PlayTask: writes how it asks the server into the trail (tests/brs/player-fallback.brs)
sub onControl()
    if m.top.control <> "RUN" then return
    how = "ask:" + Playback_requestMode(m.top.forceTranscode, m.top.options)
    if Util_flag(m.top.options, "noAudioCopy") then how = how + "+noaudiocopy"
    m.global.trail = m.global.trail + how + " "
    ' (what PlayTask would ask for)
    planned = Playback_audioPlan(m.top.options, { ac3: true, eac3: true }, m.top.server.type = "jellyfin")
    p = planned.audioPolicy
    m.global.request = { codecs: Util_join(p.targets, ","), most: p.maxChannels, audio: planned.audio, sub_: planned.sub, copy: p.allowAudioStreamCopy, convert: m.top.forceTranscode }
end sub
