' AAC profiles the Roku can't decode (Main, ...): the device profile, the stream URL, the converted retry after an
' AAC decoder error and the start log line (source/Playback.bs, DeviceCaps.aacProfiles)

function ap_caps() as object
    return { hevc: true, hevc4k: true, hevc10: true, hdr10: true, hlg: true, dolbyVision: false, eac3: true, ac3: true, fourK: true }
end function

function ap_srv(kind as string) as object
    return { url: "http://srv:8096", userId: "u1", type: kind, token: "" }
end function

function ap_opts() as object
    return { audio: -1, sub: -1, burn: false, maxBitrate: 0, defaultAudio: 1, sourceId: "" }
end function

' A PlaybackInfo answer: an MPEG-TS film the server offers as a stream that may copy AAC; profile "" = not known
function ap_info(codec as string, profile as string) as object
    aud = { Type: "Audio", Codec: codec, Channels: 2, Index: 1, IsDefault: true }
    if profile <> "" then aud.Profile = profile
    return {
        PlaySessionId: "ps1",
        MediaSources: [{
            Id: "ms1", Container: "ts", SupportsDirectPlay: false, SupportsTranscoding: true,
            TranscodingUrl: "/videos/i1/master.m3u8?MediaSourceId=ms1&VideoCodec=h264&AudioCodec=eac3,ac3,aac&TranscodeReasons=AudioProfileNotSupported",
            MediaStreams: [{ Type: "Video", Codec: "h264", Width: 1920, Height: 1080, Level: 41, Index: 0 }, aud]
        }]
    }
end function

function ap_url(kind as string, codec as string, profile as string, force = false as boolean, opts = invalid as dynamic) as string
    if opts = invalid then opts = ap_opts()
    s = Playback_streamFrom(ap_srv(kind), "i1", ap_info(codec, profile), force, opts)
    if s = invalid then return ""
    return s.url
end function

sub test_profile_condition_per_server()
    for each jellyfin in [true, false]
        name = "Emby"
        if jellyfin then name = "Jellyfin"
        ' (as it reaches the server)
        dp = ParseJson(Playback_infoBody(ap_caps(), ap_opts(), jellyfin))["DeviceProfile"]
        found = []
        for each cp in dp["CodecProfiles"]
            if cp["Type"] = "VideoAudio" and cp["Codec"] <> invalid and cp["Codec"] = "aac" then found.push(cp)
        end for
        t_eq(found.count(), 1, name + ": one AAC profile")
        if found.count() = 1
            t_eq(found[0]["Container"], invalid, name + ": in every container")
            t_eq(found[0]["Conditions"].count(), 1, name + ": one condition")
            c = found[0]["Conditions"][0]
            t_eq(c["Property"], "AudioProfile", name + ": property")
            t_eq(c["Condition"], "EqualsAny", name + ": condition")
            t_eq(c["Value"], "LC|HE-AAC|HE-AACv2", name + ": ffprobe's profile names")
            t_eq(c["IsRequired"], false, name + ": an unknown profile still plays")
        end if
        t_eq(dp["DirectPlayProfiles"][0]["AudioCodec"], "aac,mp3,flac,eac3,ac3", name + ": direct play codecs unchanged")
        t_eq(dp["TranscodingProfiles"][0]["AudioCodec"], "eac3,ac3,aac", name + ": stream codecs unchanged")
    end for
end sub

' Jellyfin's HLS job copies AAC whatever its profile: the URL has to forbid it, the video is still copied
sub test_stream_of_aac_main_converts_audio_only()
    for each kind in ["jellyfin", "emby"]
        for each p in ["Main", "main", "LTP", "SSR"]
            u = ap_url(kind, "aac", p)
            t_eq(Playback_urlParam(u, "AllowAudioStreamCopy"), "false", kind + " AAC " + p + ": audio converted")
            t_eq(Playback_urlParam(u, "AllowVideoStreamCopy"), "", kind + " AAC " + p + ": video may be copied")
        end for
    end for
end sub

sub test_other_streams_unchanged()
    for each kind in ["jellyfin", "emby"]
        for each force in [false, true]
            for each a in [["aac", "LC"], ["aac", "HE-AAC"], ["aac", "HE-AACv2"], ["aac", ""], ["ac3", ""], ["dts", "Main"]]
                t_eq(Playback_urlParam(ap_url(kind, a[0], a[1], force), "AllowAudioStreamCopy"), "", kind + " " + a[0] + " " + a[1] + ": no flag")
            end for
        end for
        t_eq(Playback_infoQuery(ap_srv(kind), true, ap_opts()).instr("AllowAudioStreamCopy"), -1, kind + ": an ordinary converted retry may copy the audio")
        t_eq(Playback_infoBody(ap_caps(), ap_opts(), kind = "jellyfin").instr("AllowAudioStreamCopy"), -1, kind + ": not in the body")
    end for
end sub

' the profile of the track that plays counts, not another one's
sub test_chosen_track_counts()
    info = ap_info("aac", "Main")
    info.MediaSources[0].MediaStreams.push({ Type: "Audio", Codec: "aac", Profile: "LC", Channels: 2, Index: 2 })
    o = ap_opts()
    o.audio = 2
    s = Playback_streamFrom(ap_srv("jellyfin"), "i1", info, false, o)
    t_eq(Playback_urlParam(s.url, "AllowAudioStreamCopy"), "", "the LC track is copied")
    s = Playback_streamFrom(ap_srv("jellyfin"), "i1", info, false, ap_opts())
    t_eq(Playback_urlParam(s.url, "AllowAudioStreamCopy"), "false", "the default Main track isn't")
end sub

' After an AAC decoder error (noAudioCopy) the retry forbids the audio copy, whatever profile the server knows
sub test_retry_without_audio_copy()
    o = ap_opts()
    o.noAudioCopy = true
    for each kind in ["jellyfin", "emby"]
        q = Playback_infoQuery(ap_srv(kind), true, o)
        t_ok(q.instr("AllowAudioStreamCopy=false") > 0, kind + ": PlaybackInfo query")
        t_ok(q.instr("AllowVideoStreamCopy=false") > 0, kind + ": the video is still converted too")
        t_eq(ParseJson(Playback_infoBody(ap_caps(), o, kind = "jellyfin"))["AllowAudioStreamCopy"], false, kind + ": PlaybackInfo body")
        t_eq(Playback_urlParam(ap_url(kind, "aac", "", true, o), "AllowAudioStreamCopy"), "false", kind + ": stream URL")
        ' (the remux asked for when the conversion gave no stream)
        o.remux = true
        q = Playback_infoQuery(ap_srv(kind), false, o)
        t_eq(q.split("AllowAudioStreamCopy=").count() - 1, 1, kind + " remux: the flag once")
        t_ok(q.instr("AllowAudioStreamCopy=false") > 0, kind + " remux: audio converted")
        t_ok(q.instr("AllowVideoStreamCopy=true") > 0, kind + " remux: video copied")
        o.remux = false
    end for
end sub

sub test_startFacts_audio_profile()
    src = ap_info("aac", "LC").MediaSources[0]
    t_ok(Playback_startFacts(src, "ts", "DirectPlay", -1, 0).instr(" audio aac profile LC 2ch ") > 0, "the audio profile")
    src = ap_info("aac", "").MediaSources[0]
    t_ok(Playback_startFacts(src, "ts", "DirectPlay", -1, 0).instr(" audio aac 2ch ") > 0, "no profile: not printed")
end sub

' (last: calls the new function)
sub test_audio_decode_error_text()
    t_eq(Playback_audioDecodeError("malformed data decoder:pump:Unsupported AAC stream"), true, "the Roku's text")
    t_eq(Playback_audioDecodeError("UNSUPPORTED AAC"), true, "any case")
    t_eq(Playback_audioDecodeError("audio decoder failed"), true, "an audio decoder error")
    for each s in ["", "malformed data", "decoder:pump:Unsupported video stream", "http://srv/master.m3u8?AudioCodec=aac timed out", "invalid or corrupt playlist"]
        t_eq(Playback_audioDecodeError(s), false, "not audio: " + s)
    end for
end sub
