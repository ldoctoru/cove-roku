' v1.8.2 playback fixes (review 9): pure helpers (P-1 no-stream retry, R-1 full flag set, P-2 per-title
' memory, P-5 session quality)

function t_v182p_srv(kind as string) as object
    return { url: "http://srv:8096", userId: "u1", type: kind }
end function

function t_v182p_opts() as object
    return { audio: -1, sub: -1, burn: false, maxBitrate: 0, defaultAudio: 1, sourceId: "" }
end function

' ---- R-1: every forced non-direct request sends the full flag set
sub test_v182p_r1_audio_track_full_flags()
    o = t_v182p_opts()
    o.audio = 2
    for each kind in ["emby", "jellyfin"]
        q = Playback_infoQuery(t_v182p_srv(kind), false, o)
        t_ok(q.instr("EnableDirectPlay=false") > 0, kind + " other audio: no direct play")
        t_ok(q.instr("EnableDirectStream=false") > 0, kind + " other audio: no direct stream either")
        t_ok(q.instr("AllowVideoStreamCopy=true") > 0, kind + " other audio: video copied")
        t_ok(q.instr("AllowAudioStreamCopy=true") > 0, kind + " other audio: audio copy allowed")
        t_eq(q.split("EnableDirectStream=").count() - 1, 1, kind + " one EnableDirectStream")
    end for
    o.audio = 1
    q = Playback_infoQuery(t_v182p_srv("emby"), false, o)
    t_ok(q.instr("EnableDirectPlay") < 0 and q.instr("EnableDirectStream") < 0, "the default audio: unchanged query")
end sub

sub test_v182p_r1_stricter_flags_win()
    o = t_v182p_opts()
    o.audio = 2
    q = Playback_infoQuery(t_v182p_srv("emby"), true, o)
    t_eq(q.split("AllowVideoStreamCopy=").count() - 1, 1, "forced: one AllowVideoStreamCopy")
    t_ok(q.instr("AllowVideoStreamCopy=false") > 0, "forced: the video is converted")
    o.sub = 3
    o.burn = true
    q = Playback_infoQuery(t_v182p_srv("emby"), false, o)
    t_eq(q.split("AllowVideoStreamCopy=").count() - 1, 1, "Emby burn-in: one AllowVideoStreamCopy")
    t_ok(q.instr("AllowVideoStreamCopy=false") > 0, "Emby burn-in: encoded")
    o.remux = true
    q = Playback_infoQuery(t_v182p_srv("emby"), false, o)
    t_eq(q.split("EnableDirectStream=").count() - 1, 1, "burn-in + remux: one EnableDirectStream")
end sub

' ---- P-1: the request's mode and the next, different one
sub test_v182p_requestMode()
    o = t_v182p_opts()
    t_eq(Playback_requestMode(false, o), "direct", "plain request")
    t_eq(Playback_requestMode(true, o), "convert", "forced conversion")
    o.remux = true
    t_eq(Playback_requestMode(false, o), "remux", "MKV as a stream / asked remux")
    t_eq(Playback_requestMode(true, o), "convert", "forced wins over remux")
    o.remux = false
    o.audio = 2
    t_eq(Playback_requestMode(false, o), "remux", "another audio track: a server stream")
    o.audio = -1
    o.sub = 4
    o.burn = true
    t_eq(Playback_requestMode(false, o), "remux", "burn-in: a server stream")
end sub

sub test_v182p_nextStartMode_never_repeats()
    t_eq(Playback_nextStartMode("direct", false), "remux", "direct -> remux")
    t_eq(Playback_nextStartMode("remux", false), "convert", "remux -> convert")
    t_eq(Playback_nextStartMode("convert", false), "remux", "convert -> remux")
    t_eq(Playback_nextStartMode("direct", true), "convert", "burn-in: direct -> convert")
    t_eq(Playback_nextStartMode("remux", true), "convert", "burn-in: remux -> convert")
    t_eq(Playback_nextStartMode("convert", true), "", "burn-in after a conversion: nothing different left")
    for each last in ["direct", "remux", "convert"]
        for each burns in [false, true]
            t_ok(Playback_nextStartMode(last, burns) <> last, "never the same request: " + last)
        end for
    end for
end sub

' the remux retry really asks without direct play and without direct stream, copies allowed
sub test_v182p_remux_retry_query()
    o = t_v182p_opts()
    o.remux = true
    q = Playback_infoQuery(t_v182p_srv("emby"), false, o)
    t_ok(q.instr("EnableDirectPlay=false") > 0 and q.instr("EnableDirectStream=false") > 0, "remux: neither direct way")
    t_ok(q.instr("AllowVideoStreamCopy=true") > 0, "remux: copy where the codecs fit")
    t_ok(q <> Playback_infoQuery(t_v182p_srv("emby"), false, t_v182p_opts()), "differs from the plain request")
end sub

' ---- P-2: per title and version, the mode it needed
sub test_v182p_rememberedMode()
    memo = {}
    k = Playback_convertKey("it1", "src1")
    t_eq(Playback_rememberedMode(memo, k), "direct", "nothing remembered")
    memo[k] = "convert"
    t_eq(Playback_rememberedMode(memo, k), "convert", "needed converting: converting again")
    t_eq(Playback_rememberedMode(memo, Playback_convertKey("it1", "src2")), "direct", "another version: the usual request")
    t_eq(Playback_rememberedMode(memo, Playback_convertKey("it2", "src1")), "direct", "another title")
    memo[Playback_convertKey("it3", "")] = "remux"
    t_eq(Playback_rememberedMode(memo, Playback_convertKey("it3", "")), "remux", "a remux is kept too")
    memo.bad = "x"
    t_eq(Playback_rememberedMode(memo, "bad"), "direct", "unknown value")
    t_eq(Playback_rememberedMode(invalid, k), "direct", "no memory")
end sub

sub test_v182p_startNote()
    t_eq(Playback_startNote("convert"), "Converting the video for this Roku...", "converting says so")
    t_eq(Playback_startNote("remux"), "", "a remux isn't a conversion")
    t_eq(Playback_startNote("direct"), "", "plain start")
    t_eq(Playback_startNote("direct", "Converting the video for this Roku..."), "", "an old Converting line goes")
    t_eq(Playback_startNote("remux", "Converting the video for this Roku..."), "", "an old Converting line goes (remux)")
    t_eq(Playback_startNote("direct", "The subtitles couldn't load as text. Adding them to the picture..."), "The subtitles couldn't load as text. Adding them to the picture...", "the burn-in line stays")
    t_eq(Playback_startNote("convert", "x"), "Converting the video for this Roku...", "converting wins")
end sub

' ---- P-5: the quality picked in the player for the next titles of the same session
sub test_v182p_sessionBitrate()
    t_eq(Playback_sessionBitrate(0, invalid), 0, "nothing picked: Settings default (automatic)")
    t_eq(Playback_sessionBitrate(20000000, invalid), 20000000, "nothing picked: Settings default")
    t_eq(Playback_sessionBitrate(0, 4000000), 4000000, "picked 4 Mbit/s: kept")
    t_eq(Playback_sessionBitrate(8000000, 0), 0, "picked Automatic: kept over the default")
end sub
