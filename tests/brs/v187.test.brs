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

' ---------------------------------------------------------------- JF-1 forced subtitles follow the audio language
function v187_iceAge() as object
    return { sourceId: "s", audio: [
        { index: 4, label: "Catalan", language: "cat", isDefault: true },
        { index: 10, label: "English", language: "eng", isDefault: false }
    ], subs: [
        { index: 0, label: "English", language: "eng", isText: true, forced: false, external: true },
        { index: 30, label: "Danish Forced", language: "dan", isText: true, forced: true, external: false },
        { index: 31, label: "German Forced", language: "deu", isText: true, forced: true, external: false }
    ] }
end function

sub test_jf1_iceAgeCatalan()
    t = v187_iceAge()
    t_eq(Tracks_defaultSub(t, "", "cat"), -1, "cat audio + deu/dan forced: none")
    st = Tracks_startSub(t, "", "", "", "", "cat")
    t_eq(st.index, -1, "startSub: off")
    t_eq(st.from, "off", "from off")
    t_eq(Tracks_audioLangOf(t, 4), "cat", "audio language by index")
    t_eq(Tracks_audioLangOf(t, 99), "", "unknown index: no language")
end sub

sub test_jf1_englishForced()
    t = v187_iceAge()
    t.subs.push({ index: 40, label: "English Forced", language: "eng", isText: true, forced: true, external: false })
    t_eq(Tracks_defaultSub(t, "", "eng"), 40, "eng audio + eng forced: eng forced")
    t_eq(Tracks_defaultSub(t, "", "en"), 40, "2-letter audio code matches eng forced")
    t_eq(Tracks_startSub(t, "", "", "", "", "eng").from, "forced", "startSub from forced")
    t_eq(Tracks_defaultSub(t, "", "cat"), -1, "cat audio: the eng forced track stays off")
end sub

sub test_jf1_undForcedKept()
    t = v187_iceAge()
    t.subs.push({ index: 41, label: "Forced", language: "und", isText: true, forced: true, external: false })
    t_eq(Tracks_defaultSub(t, "", "cat"), 41, "und forced: kept")
    t.subs.push({ index: 42, label: "Forced", language: "", isText: true, forced: true, external: true })
    t_eq(Tracks_defaultSub(t, "", "cat"), 42, "no-language forced (external first): kept")
    t_eq(Tracks_defaultSub(v187_iceAge(), "", ""), 30, "audio language unknown: any forced, as before")
    t_eq(Tracks_forcedFits("ger", "deu"), true, "ger / deu: same language")
    t_eq(Tracks_forcedFits("dan", "cat"), false, "dan / cat")
end sub

' ---------------------------------------------------------------- JA-2 / JF-4 Home Next Up without started episodes
sub test_ja2_nextUpForHome()
    t_eq(HomeLayout_nextUpQuery(true, false, "", true), "&enableResumable=false", "Jellyfin Home: no resumable")
    t_eq(HomeLayout_nextUpQuery(true, true, "", true), "&enableRewatching=true&enableResumable=false", "with rewatch")
    t_eq(HomeLayout_nextUpQuery(true, true, ""), "&enableRewatching=true", "series page / quick play: unchanged")
    t_eq(HomeLayout_nextUpQuery(false, true, "", true), "", "Emby: nothing")
    rq = SeeAll_request({ kind: "nextup" }, { uid: "u", isJellyfin: true, rewatch: false, cutoff: "", fields: "Fields=X" })
    t_ok(rq.path.instr("&enableResumable=false") >= 0, "See All Next Up: no resumable")
    rq = SeeAll_request({ kind: "nextup" }, { uid: "u", isJellyfin: false, rewatch: false, cutoff: "", fields: "Fields=X" })
    t_eq(rq.path.instr("enableResumable"), -1, "See All on Emby: unchanged")
end sub

' ---------------------------------------------------------------- JP-4 7.1 audio copied in Jellyfin streams
sub test_jp4_transcodeChannels()
    t_eq(Playback_transcodeChannels(0, "eac3", true), "8", "Auto, Jellyfin, E-AC3 first: 8")
    t_eq(Playback_transcodeChannels(0, "aac", true), "6", "Auto, AAC first: 6")
    t_eq(Playback_transcodeChannels(0, "ac3", true), "6", "Auto, AC3 first: 6")
    t_eq(Playback_transcodeChannels(0, "eac3", false), "6", "Emby: 6 as before")
    t_eq(Playback_transcodeChannels(2, "aac", true), "2", "Maximum channels 2 wins")
    t_eq(Playback_transcodeChannels(6, "eac3", true), "6", "Maximum channels 6 wins")
end sub

sub test_jp4_profile()
    caps = { hevc: true, hevc4k: true, hevc10: true, hdr10: true, hlg: true, dolbyVision: false, eac3: true, ac3: true, fourK: true }
    p = Playback_profile(caps, 120000000, true)
    t_eq(p["TranscodingProfiles"][0]["MaxAudioChannels"], "8", "Jellyfin profile on Auto with E-AC3")
    t_eq(p["TranscodingProfiles"][0]["AudioCodec"], "eac3,ac3,aac", "E-AC3 first")
    p = Playback_profile(caps, 120000000, false)
    t_eq(p["TranscodingProfiles"][0]["MaxAudioChannels"], "6", "Emby profile unchanged")
    caps.eac3 = false
    p = Playback_profile(caps, 120000000, true)
    t_eq(p["TranscodingProfiles"][0]["MaxAudioChannels"], "6", "no E-AC3 on this Roku: 6")
end sub

' ---------------------------------------------------------------- JP-2 Jellyfin main playlist for a copied HEVC
sub test_jp2_mainPlaylistUrl()
    u = "http://x/videos/abc/master.m3u8?DeviceId=d&VideoCodec=hevc,h264&MaxWidth=3840&ApiKey=k"
    t_eq(Playback_mainPlaylistUrl(u, "hevc"), "http://x/videos/abc/main.m3u8?DeviceId=d&VideoCodec=hevc,h264&MaxWidth=3840&ApiKey=k", "copied HEVC: main.m3u8, query kept")
    t_eq(Playback_mainPlaylistUrl(u, "h264"), u, "H.264 source: unchanged")
    enc = "http://x/videos/abc/master.m3u8?VideoCodec=hevc&allowVideoStreamCopy=false"
    t_eq(Playback_mainPlaylistUrl(enc, "hevc"), enc, "an encode: unchanged")
    t_eq(Playback_mainPlaylistUrl("http://x/Videos/abc/stream?static=true", "hevc"), "http://x/Videos/abc/stream?static=true", "no master playlist: unchanged")
    t_eq(Playback_mainPlaylistUrl("http://x/Videos/abc/Master.m3u8?a=/master.m3u8", "HEVC"), "http://x/Videos/abc/main.m3u8?a=/master.m3u8", "case-insensitive, path only")
end sub

sub test_jp2_streamFromJellyfin()
    info = { PlaySessionId: "ps", MediaSources: [{ Id: "s1", Container: "mkv", SupportsDirectPlay: false, TranscodingUrl: "/videos/abc/master.m3u8?MediaSourceId=s1&VideoCodec=hevc&AudioCodec=eac3&MaxWidth=1920&ApiKey=k", MediaStreams: [{ Type: "Video", Codec: "hevc" }, { Type: "Audio", Index: 1, Codec: "eac3" }] }] }
    opts = { audio: -1, sub: -1, burn: false, maxBitrate: 0, defaultAudio: 1, sourceId: "s1", remux: true, devMaxW: 3840 }
    s = Playback_streamFrom({ url: "http://x", token: "k", type: "jellyfin", userId: "u" }, "abc", info, false, opts)
    t_ok(s.url.instr("/videos/abc/main.m3u8?") >= 0, "Jellyfin copy: main playlist")
    s = Playback_streamFrom({ url: "http://x", token: "k", type: "emby", userId: "u" }, "abc", info, false, opts)
    t_ok(s.url.instr("/master.m3u8?") >= 0, "Emby: master playlist as before")
    s = Playback_streamFrom({ url: "http://x", token: "k", type: "jellyfin", userId: "u" }, "abc", info, true, opts)
    t_ok(s.url.instr("/master.m3u8?") >= 0, "forced conversion: master playlist")
end sub

' ---------------------------------------------------------------- JP-5 VideoRangeType allow-list (Jellyfin)
sub test_jp5_rangeAllowList()
    caps = { hevc: true, hevc4k: true, hevc10: true, hdr10: true, hlg: false, dolbyVision: false }
    conds = DeviceCaps_hevcConditions(caps, true)
    t_eq(conds.count(), 1, "one condition")
    t_eq(conds[0].Condition, "EqualsAny", "EqualsAny")
    t_eq(conds[0].Property, "VideoRangeType", "on VideoRangeType")
    t_eq(conds[0].Value, "SDR|DOVIWithSDR|HDR10|HDR10Plus|DOVIWithHDR10|DOVIWithHDR10Plus|DOVIWithEL|DOVIWithELHDR10Plus", "HDR10 TV: the HDR10 family, no HLG / DOVI / DOVIInvalid")
    caps.hdr10 = false
    caps.hlg = true
    t_eq(DeviceCaps_hevcConditions(caps, true)[0].Value, "SDR|DOVIWithSDR|HLG|DOVIWithHLG", "HLG only")
    t_eq(DeviceCaps_hevcConditions(caps, false).count(), 0, "Emby: no range condition")
    t_eq(DeviceCaps_badRangeTypes({ hdr10: false, hlg: false, dolbyVision: false }).count(), 7, "Emby keeps badRangeTypes")
end sub

' ---------------------------------------------------------------- JA-1 no TotalRecordCount on lists that never read it
sub test_ja1_withNoCount()
    t_eq(Items_withNoCount("/Users/u/Items?Recursive=true"), "/Users/u/Items?Recursive=true&EnableTotalRecordCount=false", "appended")
    t_eq(Items_withNoCount("/Users/u/Views"), "/Users/u/Views", "no query (libraries): unchanged")
    t_eq(Items_withNoCount("/Items?a=1&EnableTotalRecordCount=false"), "/Items?a=1&EnableTotalRecordCount=false", "never twice")
    t_eq(Items_withNoCount(""), "", "no fallback stays empty")
end sub

' ---------------------------------------------------------------- JA-4 Upcoming in the first Home round on Jellyfin
sub test_ja4_upcomingLate()
    t_eq(HomeLayout_upcomingLate(true), false, "Jellyfin: with the other rows")
    t_eq(HomeLayout_upcomingLate(false), true, "Emby: late, as before")
end sub

' ---------------------------------------------------------------- JA-10 Quick Connect waits 10 minutes
sub test_ja10_quickConnectPolls()
    t_eq(Api_quickConnectPolls(3), 200, "every 3 s for 10 minutes")
    t_eq(Api_quickConnectPolls(0), 0, "no interval: none")
end sub

' ---------------------------------------------------------------- JP-8 no redundant DELETEs after a Jellyfin Stopped
sub test_jp8_encodingDeletes()
    t_eq(Playback_encodingDeletes(true, "DirectPlay", true), "none", "Direct Play: nothing to end")
    t_eq(Playback_encodingDeletes(true, "Transcode", true), "onStopFail", "Jellyfin after Stopped: one DELETE only if Stopped fails")
    t_eq(Playback_encodingDeletes(true, "DirectStream", false), "deletes", "Jellyfin without a Stopped (intro, superseded): DELETEs")
    t_eq(Playback_encodingDeletes(false, "Transcode", true), "deletes", "Emby: DELETEs as before")
end sub

' ---------------------------------------------------------------- decision 1a: one first-frame line per start
sub test_1a_firstFrameLine()
    t_eq(Playback_startModeOf("DirectPlay", false), "direct", "the file itself")
    t_eq(Playback_startModeOf("DirectStream", true), "mkv-stream", "stream from the MKV setting")
    t_eq(Playback_startModeOf("Transcode", false), "stream", "any other stream")
    t_eq(Playback_firstFrameLine("mkv-stream", "DirectStream", "hls", true, 1834), "Cove: player start mode=mkv-stream method=DirectStream format=hls mkv-setting=on first frame 1834 ms", "line")
    t_eq(Playback_firstFrameLine("direct", "DirectPlay", "mkv", false, 7800), "Cove: player start mode=direct method=DirectPlay format=mkv mkv-setting=off first frame 7800 ms", "setting off")
end sub
