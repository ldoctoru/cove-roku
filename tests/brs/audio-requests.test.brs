' What Cove asks each server for (PlaybackInfo query and body, stream URL) for every audio setting: explicit stereo,
' surround limits, Auto, the fallback's steps. The answers are tests/fixtures/playbackinfo-<server>.json.

function ar_caps() as object
    return { hevc: true, hevc4k: true, hevc10: true, hdr10: true, hlg: true, dolbyVision: false, eac3: true, ac3: true, dts: false, fourK: true }
end function

function ar_srv(kind as string) as object
    return { url: "http://srv:8096", userId: "u1", type: kind, token: "" }
end function

function ar_info(kind as string) as object
    return ParseJson(ReadAsciiFile("pkg:/fixtures/playbackinfo-" + kind + ".json"))
end function

function ar_opts(audio = -1 as integer) as object
    return { audio: audio, sub: -1, burn: false, maxBitrate: 0, defaultAudio: 1, sourceId: "source-1", devMaxW: 3840 }
end function

sub ar_clear()
    sec = createObject("roRegistrySection", "Cove")
    for each k in sec.getKeyList()
        sec.delete(k)
    end for
    sec.flush()
end sub

' The defects of the v1.24.3 audit: with Audio Output on Stereo, a multichannel track asked for as a stream (MKV
' files, another track) still allowed the server to copy it
sub test_stereo_limit_forbids_a_multichannel_copy()
    for each kind in ["jellyfin", "emby"]
        ar_clear()
        Util_writeText("audioChannels", "2")
        for each index in [-1, 2, 4]
            o = ar_opts(index)
            o.remux = true
            ar_ask(o, kind)
            q = Playback_infoQuery(ar_srv(kind), false, o)
            what = kind + " track " + index.toStr() + ": "
            t_ok(q.instr("AllowAudioStreamCopy=false") > 0, what + "no copy: " + q)
            t_ok(q.instr("AllowAudioStreamCopy=true") < 0, what + "not both")
            t_ok(q.instr("AllowVideoStreamCopy=true") > 0, what + "the video may be copied")
            s = Playback_streamFrom(ar_srv(kind), "item-1", ar_info(kind), false, o)
            t_eq(Playback_urlParam(s.url, "AllowAudioStreamCopy"), "false", what + "not in the stream URL either")
            t_eq(Playback_urlParam(s.url, "AllowVideoStreamCopy"), "", what + "video copy left alone")
        end for
    end for
end sub

' What the player adds before a request (the rules of the start and the track's facts)
sub ar_ask(o as object, kind as string)
    index = o.audio
    if index < 0 then index = o.defaultAudio
    o.audioRules = Prefs_audioRules()
    o.audioTrack = AudioPolicy_trackOf(Playback_audioStreamOf(ar_info(kind).MediaSources[0], index))
end sub

' The request PlayTask makes: { q (query), body, url, s (the stream) }
function ar_run(kind as string, channels as string, index = -1 as integer, extra = {} as object) as object
    ar_clear()
    Util_writeText("audioChannels", channels)
    for each k in extra
        if k = "processing" then Util_writeText("stereoProcessing", extra[k])
    end for
    o = ar_opts(index)
    if extra.remux <> false then o.remux = true
    if extra.sub_ <> invalid
        o.sub = extra.sub_
        o.burn = true
    end if
    ar_ask(o, kind)
    if extra.attempt <> invalid
        o.audioRules.attempt = extra.attempt
        o.audioRules.failed = "truehd"
        o.noAudioCopy = true
    end if
    if extra.blind = true then o.audioTrack = AudioPolicy_trackOf(invalid)
    force = extra.force = true
    o = Playback_audioPlan(o, ar_caps(), kind = "jellyfin")
    info = ar_info(kind)
    if extra.direct = true then info.MediaSources[0].SupportsDirectPlay = true
    if extra.url <> invalid then info.MediaSources[0].TranscodingUrl = extra.url
    s = Playback_streamFrom(ar_srv(kind), "item-1", info, force, o)
    r = { q: Playback_infoQuery(ar_srv(kind), force, o), body: ParseJson(Playback_infoBody(ar_caps(), o, kind = "jellyfin")), s: s, url: "", o: o }
    if s <> invalid then r.url = s.url
    return r
end function

function ar_param(r as object, name as string) as string
    return Playback_urlParam(r.url, name)
end function

sub test_stereo_request()
    for each kind in ["jellyfin", "emby"]
        for each index in [-1, 2, 4]
            r = ar_run(kind, "2", index)
            what = kind + " track " + index.toStr() + ": "
            want = index
            if index < 0 then want = 1
            t_eq(r.body["MaxAudioChannels"], 2, what + "the request's own limit")
            t_eq(r.body["AllowAudioStreamCopy"], false, what + "body: no copy")
            t_eq(r.body["DeviceProfile"]["TranscodingProfiles"][0]["MaxAudioChannels"], "2", what + "the stream profile's limit")
            t_eq(r.body["DeviceProfile"]["TranscodingProfiles"][0]["AudioCodec"].split(",")[0], "aac", what + "AAC first")
            t_ok(r.q.instr("AudioStreamIndex=" + want.toStr() + "&") > 0, what + "the track is named: " + r.q)
            t_ok(r.q.instr("AllowVideoStreamCopy=true") > 0 and r.q.instr("AllowVideoStreamCopy=false") < 0, what + "video copy asked for")
            for each p in [["AudioStreamIndex", want.toStr()], ["AudioChannels", "2"], ["MaxAudioChannels", "2"], ["AudioBitrate", "256000"], ["AudioSampleRate", "48000"], ["AllowAudioStreamCopy", "false"], ["AllowVideoStreamCopy", ""], ["VideoCodec", "hevc,h264"], ["MaxWidth", "3840"], ["VideoBitrate", "119360000"]]
                t_eq(ar_param(r, p[0]), p[1], what + p[0])
            end for
            ' (each parameter once: a repeated one reaches the server as "2,6")
            t_eq(LCase(r.url).split("maxaudiochannels=").count(), 2 + ar_one(kind = "jellyfin"), what + "no repeated limit")
        end for
    end for
    t_eq(ar_param(ar_run("jellyfin", "2"), "TranscodingMaxAudioChannels"), "2", "Jellyfin's own parameter")
    t_eq(ar_param(ar_run("emby", "2"), "TranscodingMaxAudioChannels"), "", "not documented for Emby: not added")
    t_eq(ar_param(ar_run("emby", "2", -1, { url: "/videos/i/master.m3u8?TranscodingMaxAudioChannels=6" }), "TranscodingMaxAudioChannels"), "2", "but corrected when Emby wrote it")
    t_eq([ar_run("jellyfin", "2").s.negotiatedChannels, ar_run("emby", "2").s.negotiatedChannels], [8, 6], "what the server had written is kept apart")
    t_eq(ar_run("emby", "2", -1, { url: "/videos/i/master.m3u8?a=b" }).s.negotiatedChannels, 0, "not said")
end sub

sub test_stereo_wins_over_direct_play()
    for each kind in ["jellyfin", "emby"]
        r = ar_run(kind, "2", -1, { remux: false, direct: true })
        t_eq(r.s.method <> "DirectPlay", true, kind + ": a 7.1 file isn't played as it is")
        t_ok(r.q.instr("EnableDirectPlay=false") > 0, kind + ": and isn't asked for")
        ' the item's details said nothing about the track, the answer does
        r = ar_run(kind, "2", -1, { remux: false, direct: true, blind: true })
        t_ok(r.q.instr("EnableDirectPlay=false") < 0, kind + ": unknown track: asked as before")
        t_ok(r.s.method <> "DirectPlay", kind + ": the answer's facts count")
        r = ar_run(kind, "auto", -1, { remux: false, direct: true })
        t_eq(r.s.method, "DirectPlay", kind + ": Auto plays the file")
        r = ar_run(kind, "2", -1, { remux: false, direct: true, processing: "device" })
        t_eq(r.s.method, "DirectPlay", kind + ": so does Prefer Device")
    end for
end sub

' A stereo track of its own needs nothing: copied as before
sub test_native_stereo_track_is_copied()
    for each kind in ["jellyfin", "emby"]
        r = ar_run(kind, "2", 3)
        t_ok(r.q.instr("AllowAudioStreamCopy=true") > 0, kind + ": copy")
        for each p in ["AllowAudioStreamCopy", "AudioChannels", "AudioSampleRate"]
            t_eq(ar_param(r, p), "", kind + ": " + p + " not set")
        end for
        t_eq(r.body["MaxAudioChannels"], 2, kind + ": the limit still goes along")
    end for
end sub

' Auto, 5.1 and 7.1 with the new settings at their defaults: the request and the stream URL of v1.24.3
sub test_defaults_unchanged()
    for each kind in ["jellyfin", "emby"]
        for each channels in ["", "auto", "6", "8", "bogus"]
            for each index in [-1, 2, 3, 4]
                what = kind + " '" + channels + "' track " + index.toStr() + ": "
                r = ar_run(kind, channels, index)
                audioPart = ""
                if index >= 0 then audioPart = "&AudioStreamIndex=" + index.toStr()
                t_eq(r.q, "UserId=u1&IsPlayback=true&AutoOpenLiveStream=true&MaxStreamingBitrate=120000000" + audioPart + "&MediaSourceId=source-1&SubtitleStreamIndex=-1&EnableDirectPlay=false&EnableDirectStream=false&AllowVideoStreamCopy=true&AllowAudioStreamCopy=true", what + "query")
                t_eq(r.body.count(), 2, what + "body: the profile and the subtitle only")
                most = "6"
                if kind = "jellyfin" and channels <> "6" then most = "8"
                if channels = "8" then most = "8"
                tp = r.body["DeviceProfile"]["TranscodingProfiles"][0]
                t_eq([tp["AudioCodec"], tp["MaxAudioChannels"]], ["eac3,ac3,aac", most], what + "stream profile")
                for each p in ["AllowAudioStreamCopy", "AudioChannels", "AudioSampleRate"]
                    t_eq(ar_param(r, p), "", what + p + " not set")
                end for
                t_eq(ar_param(r, "AudioBitrate"), "640000", what + "the server's own bitrate")
            end for
        end for
    end for
end sub

sub test_prefer_server_on_auto()
    for each kind in ["jellyfin", "emby"]
        r = ar_run(kind, "auto", -1, { processing: "server" })
        t_eq([ar_param(r, "AudioChannels"), ar_param(r, "AllowAudioStreamCopy"), r.body["MaxAudioChannels"]], ["2", "false", 2], kind)
        r = ar_run(kind, "6", 2, { processing: "server" })
        t_eq([ar_param(r, "AudioChannels"), ar_param(r, "AllowAudioStreamCopy")], ["", ""], kind + ": a 5.1 limit stays a limit")
    end for
end sub

' The converted retry, a burned-in subtitle: the video as before, the audio still stereo
sub test_stereo_with_a_video_conversion()
    for each kind in ["jellyfin", "emby"]
        r = ar_run(kind, "2", 2, { force: true })
        t_ok(r.q.instr("AllowVideoStreamCopy=false&AllowAudioStreamCopy=false") > 0, kind + ": " + r.q)
        t_eq([ar_param(r, "AudioChannels"), ar_param(r, "MaxWidth")], ["2", "1920"], kind + ": converted retry")
        r = ar_run(kind, "2", 2, { sub_: 7 })
        t_eq([ar_param(r, "AudioChannels"), ar_param(r, "SubtitleMethod"), ar_param(r, "SubtitleStreamIndex")], ["2", "Encode", "7"], kind + ": the subtitle stays")
        t_eq(r.q.split("AllowVideoStreamCopy=").count() <= 2, true, kind + ": no flag twice")
    end for
end sub

sub test_fallback_requests()
    for each kind in ["jellyfin", "emby"]
        r = ar_run(kind, "auto", 1, { attempt: 1 })
        t_eq([ar_param(r, "AllowAudioStreamCopy"), ar_param(r, "AudioChannels")], ["false", ""], kind + " step 1: another codec, its channels kept")
        t_eq(r.body["DeviceProfile"]["TranscodingProfiles"][0]["MaxAudioChannels"], "6", kind + " step 1: at most 5.1")
        t_eq(r.body["MaxAudioChannels"], invalid, kind + " step 1: no limit of its own")
        r = ar_run(kind, "auto", 1, { attempt: 2 })
        t_eq([ar_param(r, "AllowAudioStreamCopy"), ar_param(r, "AudioChannels"), r.body["DeviceProfile"]["TranscodingProfiles"][0]["AudioCodec"]], ["false", "2", "aac"], kind + " step 2: AAC stereo")
        t_eq(ar_param(r, "AllowVideoStreamCopy"), "", kind + " step 2: the video still copied")
        t_eq(r.q.split("AllowAudioStreamCopy=").count(), 2, kind + ": the flag once")
    end for
end sub

' Jellyfin's copied HEVC still uses the main playlist (HDR), with the stereo parameters
sub test_hdr_copy_is_kept()
    r = ar_run("jellyfin", "2")
    t_ok(r.url.instr("/main.m3u8?") > 0, "main playlist")
    t_eq(r.s.sourceVideoCodec, "hevc", "HEVC")
end sub

' Nothing secret in the audio lines, whatever a server puts into a track
sub test_log_has_no_secrets()
    ar_clear()
    o = ar_opts()
    ar_ask(o, "jellyfin")
    o.audioTrack = AudioPolicy_trackOf({ Index: 1, Codec: "aac", Channels: 2, Title: "http://srv/x?api_key=s3cret", DisplayTitle: "s3cret", Path: "/m/s3cret" })
    d = Playback_audioPlan(o, ar_caps(), true).audioPolicy
    t_ok(AudioPolicy_logLine(d).instr("s3cret") < 0 and AudioPolicy_logLine(d).instr("http") < 0, "log line")
end sub

function ar_one(yes as boolean) as integer
    if yes then return 1
    return 0
end function
