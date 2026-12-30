' H.264 level cap in the Jellyfin device profile, HLS only (source/Playback.bs h264HlsLevelProfile)

function hl_caps() as object
    return { hevc: true, hevc4k: true, hevc10: true, hdr10: true, hlg: true, dolbyVision: false, eac3: true, ac3: true, fourK: true }
end function

' Every CodecProfiles entry of this type and codec ("" = none named)
function hl_profiles(p as object, kind as string, codec as string) as object
    out = []
    for each cp in p["CodecProfiles"]
        c = ""
        if cp["Codec"] <> invalid then c = cp["Codec"]
        if cp["Type"] = kind and c = codec then out.push(cp)
    end for
    return out
end function

' The VideoLevel limit the server applies to this codec in this container, read as Jellyfin 10.10+ does
' (CodecProfile.ContainsAnyCodec: "hls" stands for its SubContainer only while an HLS stream is built); 0 = none
function hl_levelLimit(p as object, codec as string, container as string, hls as boolean) as integer
    for each cp in hl_profiles(p, "Video", codec)
        c = ""
        if cp["Container"] <> invalid then c = cp["Container"]
        if hls and c = "hls"
            c = ""
            if cp["SubContainer"] <> invalid then c = cp["SubContainer"]
        end if
        if c = "" or c = container
            for each cond in cp["Conditions"]
                if cond["Property"] = "VideoLevel" and cond["Condition"] = "LessThanEqual" then return cond["Value"].toInt()
            end for
        end if
    end for
    return 0
end function

sub test_jellyfin_hls_level()
    p = Playback_profile(hl_caps(), 120000000, true)
    tp = p["TranscodingProfiles"][0]
    t_eq(tp["Protocol"], "hls", "the stream profile is HLS")
    t_eq(hl_levelLimit(p, "h264", tp["Container"], true), 42, "Jellyfin: H.264 in HLS at most level 4.2")
    ' the names as they reach the server
    j = ParseJson(Playback_infoBody(hl_caps(), { audio: -1, sub: -1, burn: false, maxBitrate: 0, defaultAudio: -1, sourceId: "" }, true))
    t_eq(hl_levelLimit(j["DeviceProfile"], "h264", "ts", true), 42, "Jellyfin: the limit is in the PlaybackInfo body")
end sub

sub test_level_unknown_is_copied()
    p = Playback_profile(hl_caps(), 120000000, true)
    n = 0
    for each cp in hl_profiles(p, "Video", "h264")
        for each cond in cp["Conditions"]
            if cond["Property"] = "VideoLevel"
                n = n + 1
                t_eq(cond["IsRequired"], false, "a source without a level isn't converted for it")
            end if
        end for
    end for
    t_eq(n, 1, "one level condition")
end sub

sub test_direct_play_unchanged()
    p = Playback_profile(hl_caps(), 120000000, true)
    for each c in ["mkv", "mp4", "m4v", "mov", "ts"]
        t_eq(hl_levelLimit(p, "h264", c, false), 0, "Direct Play of " + c + ": no level limit")
    end for
    t_eq(formatJson(p["DirectPlayProfiles"]), formatJson(Playback_profile(hl_caps(), 120000000, false)["DirectPlayProfiles"]), "the same DirectPlayProfiles as Emby")
    d = p["DirectPlayProfiles"]
    t_eq(d.count(), 1, "one direct play profile")
    t_eq(d[0]["Container"], "mkv,mp4,m4v,mov,ts", "direct play containers")
    t_eq(d[0]["VideoCodec"], "h264,hevc", "direct play video codecs")
    t_eq(d[0]["AudioCodec"], "aac,mp3,flac,eac3,ac3", "direct play audio codecs")
end sub

sub test_emby_unchanged()
    p = Playback_profile(hl_caps(), 120000000, false)
    h = hl_profiles(p, "Video", "h264")
    t_eq(h.count(), 1, "Emby: one H.264 profile")
    t_eq(h[0]["Container"], invalid, "Emby: for every container")
    t_eq(h[0]["Conditions"].count(), 2, "Emby: two conditions")
    t_eq(h[0]["Conditions"][0]["Property"], "Width", "Emby: width")
    t_eq(h[0]["Conditions"][1]["Property"], "VideoBitDepth", "Emby: bit depth")
    t_eq(FormatJson(p).instr("VideoLevel"), -1, "Emby: no VideoLevel anywhere")
end sub

sub test_other_codec_profiles_unchanged()
    p = Playback_profile(hl_caps(), 120000000, true)
    all = hl_profiles(p, "Video", "h264")[0]
    t_eq(all["Container"], invalid, "Jellyfin: the width / bit depth profile still counts everywhere")
    t_eq(all["Conditions"].count(), 2, "Jellyfin: with its two conditions")
    h = hl_profiles(p, "Video", "hevc")
    t_eq(h.count(), 1, "one HEVC profile")
    t_eq(formatJson(h[0]["Conditions"]), formatJson(DeviceCaps_hevcConditions(hl_caps(), true)), "HEVC conditions from DeviceCaps")
    t_eq(hl_levelLimit(p, "hevc", "ts", true), 0, "HEVC: no level limit")
    t_eq(hl_profiles(p, "VideoAudio", "").count(), 0, "no audio profile on Auto")
    Util_writeText("audioChannels", "6")
    a = hl_profiles(Playback_profile(hl_caps(), 120000000, true), "VideoAudio", "")
    t_eq(a.count(), 1, "Maximum channels: one audio profile")
    t_eq(a[0]["Conditions"].count(), 1, "with one condition")
    t_eq(a[0]["Conditions"][0]["Property"], "AudioChannels", "on the channels")
end sub

sub test_startFacts_level()
    src = {
        Container: "mkv", Bitrate: 30000000,
        MediaStreams: [
            { Type: "Video", Codec: "h264", Width: 1920, Height: 1080, Level: 50, VideoRangeType: "SDR", RealFrameRate: 24 },
            { Type: "Audio", Codec: "ac3", Channels: 6, Index: 1, IsDefault: true }
        ]
    }
    t_eq(Playback_startFacts(src, "hls", "Transcode", -1, 0), "mkv Transcode (hls) h264 level 50 1920x1080 SDR 24 fps 30 Mbit/s audio ac3 6ch tracks a1 s0 resume 0 s", "the source level")
    src.MediaStreams[0].Level = 0
    t_ok(Playback_startFacts(src, "hls", "Transcode", -1, 0).instr("level") < 0, "unknown level: not printed")
    src.MediaStreams[0].delete("Level")
    t_ok(Playback_startFacts(src, "hls", "Transcode", -1, 0).instr("level") < 0, "no level: not printed")
end sub
