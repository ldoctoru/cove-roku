' v1.8.7 Jellyfin fixes (review 11): pure helpers

' ---------------------------------------------------------------- JP-1 MediaSourceId on every PlaybackInfo
sub test_jp1_requestSourceId()
    info = { MediaSources: [{ Id: "aaaa1111bbbb" }, { Id: "cccc2222" }] }
    t_eq(Playback_requestSourceId("cccc2222", info), "cccc2222", "a chosen version wins")
    t_eq(Playback_requestSourceId("", info), "aaaa1111bbbb", "none chosen: the first MediaSources Id")
    t_eq(Playback_requestSourceId("", { MediaSources: [] }), "", "no sources: none")
    t_eq(Playback_requestSourceId("", invalid), "", "no item JSON: none")
end sub

sub test_jp1_infoQuerySendsSource()
    srv = { url: "http://x", userId: "u1", type: "jellyfin" }
    opts = Playback_options(srv)
    opts.sourceId = Playback_requestSourceId("", { MediaSources: [{ Id: "src1" }] })
    opts.audio = 4
    opts.defaultAudio = 3
    q = Playback_infoQuery(srv, false, opts)
    t_ok(q.instr("&MediaSourceId=src1") >= 0, "MediaSourceId sent for a single-version title")
    t_ok(q.instr("&AudioStreamIndex=4") >= 0, "the chosen audio track")
    emby = { url: "http://x", userId: "u1", type: "emby" }
    t_ok(Playback_infoQuery(emby, false, opts).instr("&MediaSourceId=src1") >= 0, "Emby: the same parameter")
end sub

sub test_jp1_playbackInfoLine()
    t_eq(Playback_playbackInfoLine({ sourceId: "0123456789abcdef", audio: 4, sub: 9 }), "Cove: playbackinfo source 01234567 audio 4 sub 9", "line with id8")
    t_eq(Playback_playbackInfoLine({ sourceId: "", audio: -1, sub: -1 }), "Cove: playbackinfo source none audio -1 sub -1", "no source")
end sub
