sub test_v200_playbackInfoDto()
    srv = { userId: "u1" }
    caps = { hevc: true, fourK: true, eac3: true, ac3: true }
    opts = { audio: -1, sub: 8, burn: false, defaultAudio: 3, sourceId: "", maxBitrate: 8000000 }
    body = parseJson(Playback_infoBody(srv, caps, false, opts))
    t_eq(body.UserId, "u1", "user in DTO")
    t_eq(body.MaxStreamingBitrate, 8000000, "numeric quality cap")
    t_eq(body.AutoOpenLiveStream, true, "typed live flag")
    t_eq(body.SubtitleStreamIndex, -1, "app-drawn subtitle stays out of playback")
    t_eq(body.AudioStreamIndex, invalid, "default audio omitted")
    t_eq(body.MediaSourceId, invalid, "unspecified version omitted")
    t_eq(body.EnableDirectPlay, invalid, "direct play uses server default")
    t_eq(body.EnableDirectStream, invalid, "direct stream uses server default")

    opts.sourceId = Playback_requestSourceId("", { MediaSources: [{ Id: "src1" }] })
    opts.audio = 4
    body = parseJson(Playback_infoBody(srv, caps, false, opts))
    t_eq(body.MediaSourceId, "src1", "version sent with selected tracks")
    t_eq(body.AudioStreamIndex, 4, "numeric audio index")
    t_eq(body.EnableDirectPlay, false, "alternate audio needs server stream")
    t_eq(body.EnableDirectStream, false, "alternate audio uses HLS")
    t_eq(body.AllowVideoStreamCopy, true, "compatible video copied")
    t_eq(body.AllowAudioStreamCopy, true, "compatible audio copied")

    body = parseJson(Playback_infoBody(srv, caps, true, opts))
    t_eq(body.EnableDirectPlay, false, "conversion disables direct play")
    t_eq(body.EnableDirectStream, false, "conversion disables direct stream")
    t_eq(body.AllowVideoStreamCopy, false, "conversion wins over remux")

    opts.remux = true
    opts.burn = true
    body = parseJson(Playback_infoBody(srv, caps, false, opts))
    t_eq(body.SubtitleStreamIndex, 8, "burn target sent")
    t_eq(body.EnableDirectPlay, false, "burn disables direct play")
    t_eq(body.AllowVideoStreamCopy, invalid, "remux copy flag omitted for burn")
    t_eq(body.EnableDirectStream, invalid, "remux stream flag omitted for burn")

    opts.burn = false
    opts.audio = 3
    body = parseJson(Playback_infoBody(srv, caps, false, opts))
    t_eq(body.EnableDirectPlay, false, "explicit remux disables direct play")
    t_eq(body.EnableDirectStream, false, "explicit remux uses HLS")
    t_eq(body.AllowVideoStreamCopy, true, "explicit remux permits video copy")
end sub

sub test_v200_mainPlaylistUrl()
    t_eq(Playback_mainPlaylistUrl("http://x/Videos/id/Master.m3u8?VideoCodec=h264&x=/master.m3u8#frag"), "http://x/Videos/id/main.m3u8?VideoCodec=h264&x=/master.m3u8#frag", "only the playlist filename changes")
    t_eq(Playback_mainPlaylistUrl("/videos/id/master.m3u8#frag?x=1"), "/videos/id/main.m3u8#frag?x=1", "fragment without a query")
    t_eq(Playback_mainPlaylistUrl("/videos/id/master.m3u8/other"), "/videos/id/master.m3u8/other", "playlist name must end the path")
    t_eq(Playback_mainPlaylistUrl("/Videos/id/stream?static=true&x=/master.m3u8"), "/Videos/id/stream?static=true&x=/master.m3u8", "direct stream unchanged")
end sub

sub test_v200_plannedVideoWidth()
    opts = { devMaxW: 3840, burn: false, sub: -1 }
    caps = { hevc: true, hevc4k: true }
    profile = Playback_profile(caps, 8000000)
    t_eq(profile.TranscodingProfiles[0].VideoCodec, "hevc,h264", "HEVC preferred with fallback")
    caps.hevc = false
    profile = Playback_profile(caps, 8000000)
    t_eq(profile.TranscodingProfiles[0].VideoCodec, "h264", "AVC only without HEVC decoding")
    t_eq(Playback_plannedVideoWidth("/x?VideoCodec=hevc%2Ch264", "vp9", true, opts), "3840", "HEVC conversion can use device width")
    t_eq(Playback_plannedVideoWidth("/x?VideoCodec=h264", "hevc", true, opts), "1920", "server AVC fallback capped")
    t_eq(Playback_plannedVideoWidth("/x?VideoCodec=hevc&MaxWidth=1920", "hevc", false, opts), "3840", "4K HEVC copy stays 4K")
    opts.devMaxW = 1920
    t_eq(Playback_plannedVideoWidth("/x?VideoCodec=hevc", "h264", true, opts), "1920", "1080p Roku caps HEVC too")
end sub

sub test_v200_subtitleEncoding()
    bytes = createObject("roByteArray")
    bytes.fromAsciiString("ă ș ț î â Ă Ș Ț Î Â 😀")
    t_ok(Subs_isUtf8(bytes), "valid UTF-8 including non-BMP")
    t_eq(bytes.toAsciiString(), "ă ș ț î â Ă Ș Ț Î Â 😀", "valid UTF-8 kept")
    bytes.fromHexString("E320BA20FE20EE20E220C320AA20DE20CE20C2")
    t_ok(not Subs_isUtf8(bytes), "legacy Romanian bytes are not UTF-8")
    t_eq(Subs_decode1250(bytes), "ă ș ț î â Ă Ș Ț Î Â", "legacy Romanian with comma-below")
    for each hex in ["C080", "E08080", "EDA080", "F0808080", "F4908080", "E282", "80"]
        bytes.fromHexString(hex)
        t_ok(not Subs_isUtf8(bytes), "reject malformed UTF-8: " + hex)
    end for
end sub

sub test_v200_forcedOnlyDefault()
    item = { UserData: { SubtitleStreamIndex: 4 }, MediaSources: [{ DefaultSubtitleStreamIndex: 4, MediaStreams: [
        { Type: "Subtitle", Codec: "srt", Index: 4, IsExternal: true, Language: "eng" },
        { Type: "Subtitle", Codec: "srt", Index: 5, IsForced: true, Language: "eng" }
    ] }] }
    tracks = Tracks_fromItem(item)
    t_eq(Tracks_serverSubOf(tracks), -1, "compatibility helper no longer reads remembered indexes")
    t_eq(Tracks_startSub(tracks, "", "", "", "", "eng", false, 4).index, 5, "Default mode selects matching forced subtitle")
    t_eq(Tracks_startSub(tracks, "", "", "", "", "spa").index, -1, "Default mode ignores external and mismatched forced tracks")
end sub

sub test_v200_downloaderStatus()
    t_eq(Subs_downloaderStatus({ SubtitleFetchers: [] }), "no", "server confirmed no subtitle downloader")
    t_eq(Subs_downloaderStatus({ SubtitleFetchers: [{ Name: "Example" }] }), "yes", "provider exists even when search is empty")
    t_eq(Subs_downloaderStatus({}), "", "missing options leave provider status unknown")
end sub

sub test_v200_seriesDelay()
    previous = Subs_delaySeries({ Type: "Episode", SeriesId: "a" })
    t_eq(Subs_seriesDelay(previous, Subs_delaySeries({ Type: "Episode", SeriesId: "a" }), -750), -750, "same series keeps signed delay")
    t_eq(Subs_seriesDelay(previous, Subs_delaySeries({ Type: "Episode", SeriesId: "b" }), 750), 0, "another series resets delay")
    t_eq(Subs_seriesDelay(previous, Subs_delaySeries({ Type: "Movie", SeriesId: "a" }), 750), 0, "movie resets delay")
    t_eq(Subs_seriesDelay("", Subs_delaySeries(invalid), 750), 0, "unknown titles do not share delay")
end sub

sub test_v200_warmSubtitleKey()
    tracks = { sourceId: "ver", subs: [
        { index: 1, isText: true, external: false, language: "eng", label: "English" },
        { index: 2, isText: true, external: true },
        { index: 3, isText: false, external: false }
    ] }
    t_eq(SubtitleCache_warmKey("item", tracks, 1), SubtitleCache_cacheKey("item", "ver", tracks, 1), "warm-up and playback use the same cache key")
    t_ok(SubtitleCache_warmKey("item", tracks, 1) <> "", "embedded text track warms")
    t_eq(SubtitleCache_warmKey("item", tracks, 2), "", "skip external")
    t_eq(SubtitleCache_warmKey("item", tracks, 3), "", "skip image tracks")
    t_eq(SubtitleCache_warmKey("item", tracks, -1), "", "skip off")
end sub
