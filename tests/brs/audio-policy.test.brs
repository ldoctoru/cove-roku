' AudioPolicy: one decision per session for every source, setting and server (docs/audio-management.md), the choice of a
' native stereo track, the fallback's steps and Playback Info's audio rows.

function au_caps(dts = false as boolean) as object
    return { eac3: true, ac3: true, dts: dts }
end function

function au_rules(channels as integer, processing = "auto" as string) as object
    return { channels: channels, processing: processing, codec: "auto", dts: false, nativeStereo: false, fallback: true, reported: "", attempt: 0, failed: "" }
end function

function au_track(codec as string, channels as dynamic, index = 1 as integer) as object
    return AudioPolicy_trackOf({ Type: "Audio", Index: index, Codec: codec, Channels: channels, Language: "eng" })
end function

function au_decide(rules as object, codec as string, channels as dynamic, jellyfin as boolean, dts = false as boolean) as object
    return AudioPolicy_decide({ rules: rules, track: au_track(codec, channels), caps: au_caps(dts), jellyfin: jellyfin, noCopy: false })
end function

' codec, channels, Audio Output → converted by Cove's own request?, expected codec, expected channels
sub test_matrix()
    rows = [
        ["aac", 2, 2, false, "aac", 2],
        ["aac", 6, 2, true, "aac", 2],
        ["ac3", 6, 2, true, "aac", 2],
        ["eac3", 6, 2, true, "aac", 2],
        ["eac3", 8, 2, true, "aac", 2],
        ["dts", 6, 2, true, "aac", 2],
        ["dts", 8, 2, true, "aac", 2],
        ["truehd", 8, 2, true, "aac", 2],
        ["flac", 6, 2, true, "aac", 2],
        ["pcm_s16le", 6, 2, true, "aac", 2],
        ["ac3", 6, 6, false, "ac3", 6],
        ["eac3", 8, 8, false, "eac3", 8],
        ["truehd", 8, 6, false, "eac3", 6],
        ["aac", 2, 8, false, "aac", 2],
        ["aac", 1, 2, false, "aac", 1]
    ]
    for each jellyfin in [true, false]
        for each r in rows
            d = au_decide(au_rules(r[2]), r[0], r[1], jellyfin)
            what = "jellyfin " + jellyfin.toStr() + ", " + r[0] + " " + r[1].toStr() + "ch, output " + r[2].toStr() + ": "
            t_eq(d.forced, r[3], what + "asked for by Cove")
            t_eq(d.targetCodec, r[4], what + "codec")
            t_eq(d.targetChannels, r[5], what + "channels")
            t_ok(d.targetChannels <= r[1], what + "never more than the source")
            t_eq(d.allowAudioStreamCopy, not r[3], what + "copy")
            t_eq(d.allowVideoStreamCopy, true, what + "the video may be copied")
            t_ok(d.reason <> "", what + "a reason")
        end for
    end for
end sub

sub test_unknown_facts_are_safe()
    for each jellyfin in [true, false]
        for each channels in [0, 2, 6, 8]
            for each stream in [invalid, {}, { Type: "Audio", Codec: "mystery" }, { Codec: invalid, Channels: "x", ChannelLayout: invalid }, "text"]
                d = AudioPolicy_decide({ rules: au_rules(channels), track: AudioPolicy_trackOf(stream), caps: {}, jellyfin: jellyfin, noCopy: false })
                t_eq([d.forced, d.allowAudioStreamCopy, d.targetChannels], [false, true, 0], "nothing forced, nothing invented")
                t_ok(d.targets.count() > 0 and d.targets[0] <> "", "a codec to convert to")
                t_ok(d.maxChannels.toInt() > 0, "a valid limit")
                t_ok(AudioPolicy_logLine(d).startsWith("Cove: audio policy track -1"), "it can be logged")
            end for
        end for
    end for
    t_eq(AudioPolicy_mustConvert(invalid, invalid), false, "no rules, no track")
    t_eq(AudioPolicy_forbidsCopy({}), false, "options of an older start")
    d = AudioPolicy_decide({ rules: invalid, track: invalid, caps: invalid, jellyfin: false, noCopy: false })
    t_eq([d.targets, d.maxChannels], [["aac"], "6"], "no facts at all")
end sub

sub test_channels_from_the_layout()
    for each c in [["7.1", 8], ["5.1(side)", 6], ["5.1", 6], ["stereo", 2], ["mono", 1], ["2.1", 3], ["", 0], ["weird", 0]]
        t_eq(AudioPolicy_trackOf({ Codec: "ac3", ChannelLayout: c[0] }).channels, c[1], "layout " + c[0])
    end for
    t_eq(AudioPolicy_trackOf({ Channels: 2, ChannelLayout: "5.1" }).channels, 2, "Channels wins")
    d = AudioPolicy_decide({ rules: au_rules(2), track: AudioPolicy_trackOf({ Codec: "ac3", ChannelLayout: "5.1(side)" }), caps: au_caps(), jellyfin: true, noCopy: false })
    t_eq(d.forced, true, "a missing channel count, a known layout")
end sub

' Auto: today's behaviour, whatever the Roku reports
sub test_auto_never_forces()
    for each reported in ["", "Stereo", "5.1 surround", "something new"]
        for each processing in ["auto", "device"]
            for each jellyfin in [true, false]
                rules = au_rules(0, processing)
                rules.reported = reported
                for each a in [["eac3", 6], ["eac3", 8], ["ac3", 6], ["truehd", 8], ["dts", 6], ["aac", 2]]
                    d = au_decide(rules, a[0], a[1], jellyfin)
                    t_eq([d.forced, d.outputChannels, d.allowAudioStreamCopy], [false, 0, true], "reported " + reported + ", " + a[0])
                    t_eq(d.targets, ["eac3", "ac3", "aac"], "the order as before")
                    want = "6"
                    if jellyfin then want = "8"
                    t_eq(d.maxChannels, want, "Jellyfin copies E-AC3 7.1, Emby stays at 6")
                end for
            end for
        end for
    end for
    t_eq(au_decide(au_rules(0), "eac3", 8, true).targetChannels, 8, "E-AC3 7.1 kept")
end sub

sub test_stereo_processing()
    ' Prefer Server: stereo with Audio Output on Auto too; a surround limit is not made stereo
    t_eq(au_decide(au_rules(0, "server"), "eac3", 6, true).forced, true, "Auto + Prefer Server")
    t_eq(au_decide(au_rules(6, "server"), "eac3", 6, true).forced, false, "5.1 + Prefer Server")
    t_eq(AudioPolicy_limitOf(au_rules(6, "server")), 6, "its limit stays")
    ' Prefer Device: a playable track goes to the Roku as it is; one it can't play becomes stereo at once
    for each jellyfin in [true, false]
        d = au_decide(au_rules(2, "device"), "eac3", 6, jellyfin)
        t_eq([d.forced, d.outputChannels, d.processingMode, d.targetChannels], [false, 0, "device", 6], "the original track")
        d = au_decide(au_rules(2, "device"), "truehd", 8, jellyfin)
        t_eq([d.forced, d.maxChannels, d.targetCodec, d.targetChannels, d.processingMode], [false, "2", "aac", 2, "server"], "TrueHD: stereo from the server")
    end for
end sub

sub test_dts_passthrough()
    rules = au_rules(0)
    t_eq(au_decide(rules, "dts", 6, true, true).requiresAudioConversion, true, "off: converted")
    rules.dts = true
    t_eq(au_decide(rules, "dts", 6, true, true).requiresAudioConversion, false, "on, a receiver takes it: kept")
    t_eq(au_decide(rules, "dts", 6, true, false).requiresAudioConversion, true, "on, no receiver: converted")
    rules.channels = 2
    t_eq(au_decide(rules, "dts", 6, true, true).forced, true, "Stereo 2.0 wins over the passthrough")
end sub

sub test_preferred_codec()
    rules = au_rules(2)
    rules.codec = "ac3"
    t_eq(au_decide(rules, "eac3", 6, true).targets, ["ac3", "aac"], "the chosen codec, without the source's")
    t_eq(au_decide(rules, "ac3", 6, true).targets, ["aac", "eac3"], "the source's own codec can't be a copy")
    rules.codec = "bogus"
    t_eq(au_decide(rules, "dts", 6, true).targets, ["aac", "eac3", "ac3"], "an unknown codec is ignored")
end sub

' ---------------------------------------------------------------- settings

sub test_saved_settings()
    sec = createObject("roRegistrySection", "Cove")
    for each c in [["", 0], ["auto", 0], ["2", 2], ["6", 6], ["8", 8], ["4", 0], ["stereo", 0], ["-1", 0]]
        sec.write("audioChannels", c[0])
        t_eq(Prefs_audioRules().channels, c[1], "audioChannels " + c[0])
    end for
    for each c in [["", "auto"], ["auto", "auto"], ["device", "device"], ["server", "server"], ["cloud", "auto"]]
        sec.write("stereoProcessing", c[0])
        t_eq(Prefs_audioRules().processing, c[1], "stereoProcessing " + c[0])
    end for
    t_eq([Prefs_audioRules().nativeStereo, Prefs_audioRules().fallback], [false, true], "defaults")
    sec.write("audioFallback", "off")
    sec.write("nativeStereo", "on")
    t_eq([Prefs_audioRules().nativeStereo, Prefs_audioRules().fallback], [true, false], "set")
    t_eq(PrefScope_isPersonal("nativeStereo"), true, "native stereo: per profile")
    for each k in ["audioChannels", "stereoProcessing", "audioFallback", "dtsPassthrough"]
        t_eq(PrefScope_isPersonal(k), false, k + ": this Roku")
    end for
    ' (the interpreter's Roku has an answer of its own)
    t_ok(DeviceCaps_audioRules().reported = DeviceCaps_audioOutput(), "the Roku's report comes along")
end sub

' ---------------------------------------------------------------- the native stereo track

function au_film(list as object) as object
    streams = []
    for each a in list
        streams.push({ Type: "Audio", Index: a[0], Codec: a[1], Channels: a[2], Language: a[3], Title: a[4], DisplayTitle: a[4], IsDefault: streams.count() = 0 })
    end for
    return Tracks_fromItem({ MediaSources: [{ Id: "s", MediaStreams: streams }] })
end function

function au_brief() as object
    return au_film([[1, "truehd", 8, "eng", ""], [2, "eac3", 6, "eng", ""], [3, "aac", 2, "eng", ""], [4, "ac3", 6, "rum", ""], [5, "aac", 2, "eng", "Commentary"]])
end function

sub test_native_stereo_track()
    t = au_brief()
    t_eq(Tracks_preferStereo(t, { index: 1, from: "file" }, invalid).index, 3, "English: its stereo track")
    t_eq(Tracks_preferStereo(t, Tracks_startAudioPick(t, "rum", invalid, false), invalid).index, 4, "Romanian has none: stays Romanian, never English")
    t_eq(Tracks_preferStereo(t, Tracks_startAudioPick(t, "eng", invalid, false), invalid), { index: 3, from: "series", stereo: true }, "the series' language")
    ' remembered by the server for this title
    t.userAudio = 2
    t_eq(Tracks_preferStereo(t, Tracks_startAudioPick(t, "", invalid, true), invalid).index, 2, "remembered track kept")
    t.userAudio = -1
    t.serverAudio = 2
    t_eq(Tracks_preferStereo(t, Tracks_startAudioPick(t, "", { rememberAudio: true }, true), { rememberAudio: true }).index, 2, "Remember audio selections: kept")
    t_eq(Tracks_preferStereo(t, Tracks_startAudioPick(t, "", { originalLang: true }, true), { originalLang: true }).index, 3, "the original language: its stereo track")
    ' what is no native stereo track
    t = au_film([[1, "eac3", 6, "eng", ""], [2, "aac", 2, "eng", "Audio Description"], [3, "aac", 2, "eng", "Isolated Score"], [4, "aac", 2, "eng", "Director's Commentary"], [5, "aac", 2, "", ""], [6, "aac", 0, "eng", ""], [7, "aac", 2, "eng", "Music and Effects"]])
    t_eq(Tracks_preferStereo(t, { index: 1, from: "file" }, invalid).index, 1, "commentary, description, music, unknown language or channels: not taken")
    ' the language of the pick isn't known: no guess
    t = au_film([[1, "eac3", 6, "und", ""], [2, "aac", 2, "eng", ""]])
    t_eq(Tracks_preferStereo(t, { index: 1, from: "file" }, invalid).index, 1, "unknown language: kept")
    t_eq(Tracks_preferStereo(t, { index: -1, from: "file" }, invalid).index, -1, "no track")
    ' several: the region, then a codec the Roku plays
    t = au_film([[1, "eac3", 6, "pt-BR", ""], [2, "aac", 2, "pt-PT", ""], [3, "opus", 2, "pt-BR", ""], [4, "aac", 2, "pt-BR", ""]])
    t_eq(Tracks_preferStereo(t, { index: 1, from: "file" }, invalid).index, 4, "same region, playable codec")
    ' (names of the same language)
    t = au_film([[1, "ac3", 6, "ro", ""], [2, "aac", 2, "rum", ""]])
    t_eq(Tracks_preferStereo(t, { index: 1, from: "file" }, invalid).index, 2, "ro = rum")
end sub

sub test_when_native_stereo_applies()
    for each c in [[0, "auto", "Stereo", true], [0, "auto", "5.1 surround", false], [0, "auto", "", false], [2, "auto", "5.1 surround", true], [2, "device", "", true], [0, "server", "5.1 surround", true], [6, "auto", "Stereo", false], [8, "server", "Stereo", false]]
        rules = au_rules(c[0], c[1])
        rules.reported = c[2]
        t_eq(AudioPolicy_prefersStereoTrack(rules), false, "off by default")
        rules.nativeStereo = true
        t_eq(AudioPolicy_prefersStereoTrack(rules), c[3], "output " + c[0].toStr() + " " + c[1] + " reported " + c[2])
    end for
end sub

' ---------------------------------------------------------------- the fallback's steps

sub test_fallback_steps()
    rules = au_rules(0)
    d = au_decide(rules, "eac3", 6, true)
    t_eq(AudioPolicy_nextAttempt(rules, d, false), 1, "first: another codec")
    t_eq(AudioPolicy_playedCodec(d, false), "eac3", "the file's codec failed")
    ' the server's own conversion of a TrueHD track failed: not that codec again
    d = au_decide(rules, "truehd", 8, true)
    t_eq(AudioPolicy_playedCodec(d, true), "eac3", "the conversion's codec failed")
    rules.attempt = 1
    rules.failed = "eac3"
    d = au_decide(rules, "truehd", 8, true)
    t_eq([d.targets, d.maxChannels, d.forced], [["ac3", "aac"], "6", true], "step 1")
    rules.failed = "ac3"
    t_eq(au_decide(rules, "ac3", 6, true).targets, ["aac"], "no Dolby after AC3")
    rules.failed = "aac"
    t_eq(au_decide(rules, "aac", 6, true).targets, ["eac3", "ac3"], "a surround codec after AAC")
    t_eq(AudioPolicy_nextAttempt(rules, au_decide(rules, "aac", 6, true), true), 2, "then AAC stereo")
    rules.failed = "ac3"
    t_eq(AudioPolicy_nextAttempt(rules, au_decide(rules, "ac3", 2, true), true), 0, "step 1 was AAC stereo already")
    rules.attempt = 2
    d = au_decide(rules, "aac", 6, false)
    t_eq([d.targets, d.maxChannels, d.outputChannels, d.targetChannels], [["aac"], "2", 2, 2], "step 2")
    t_eq(AudioPolicy_nextAttempt(rules, d, true), 0, "no third step")
    rules.attempt = 0
    rules.fallback = false
    t_eq(AudioPolicy_nextAttempt(rules, d, false), 0, "off")
    t_eq(AudioPolicy_nextAttempt(invalid, invalid, false), 0, "no rules")
end sub

' ---------------------------------------------------------------- Playback Info and the log

function au_rows(d as object, method as string, ti as dynamic, negotiated = 0 as integer) as object
    out = {}
    for each r in AudioPolicy_infoRows({ policy: d, method: method, negotiated: negotiated }, ti)
        out[r.k] = r.v
    end for
    return out
end function

sub test_info_rows()
    rules = au_rules(2)
    rules.reported = "Stereo"
    d = au_decide(rules, "truehd", 8, true)
    r = au_rows(d, "Transcode", invalid)
    t_eq(r["Audio requested"], "Stereo 2.0 · convert to AAC 2.0", "requested")
    t_eq(r["Audio delivered"], "Unknown (not reported)", "the request is never shown as what arrives")
    t_eq(r["Processing"], "Audio: unknown · Video: unknown", "nor as what the server does")
    t_eq(r["Audio device"], "Reported Output: Stereo · Physical Speakers: Unknown", "device")
    t_eq(r["Audio reason"], "Stereo output: the server mixes 7.1 down", "reason")
    ' Jellyfin's and Emby's TranscodingInfo
    r = au_rows(d, "Transcode", { AudioCodec: "aac", AudioChannels: 2, IsVideoDirect: true, IsAudioDirect: false }, 2)
    t_eq([r["Audio delivered"], r["Processing"]], ["AAC · 2.0", "Audio: server conversion · Video: copy"], "Jellyfin")
    t_eq(r["Audio requested"], "Stereo 2.0 · convert to AAC 2.0 · server's limit 2.0", "the server's own limit")
    r = au_rows(d, "Transcode", { AudioCodec: "ac3", AudioChannels: 6, AudioBitrate: 640000, IsVideoDirect: false, IsAudioDirect: true })
    t_eq([r["Audio delivered"], r["Processing"]], ["Dolby Digital · 5.1 · 640 kbps", "Audio: copy · Video: transcode"], "Emby: a copy against the request shows as it is")
    t_eq(au_rows(d, "Transcode", { Bitrate: 1 })["Audio delivered"], "Unknown (not reported)", "an answer without audio facts")
    rules = au_rules(0, "device")
    r = au_rows(au_decide(rules, "eac3", 6, false), "DirectPlay", invalid)
    t_eq([r["Audio requested"], r["Audio delivered"], r["Processing"]], ["Auto · Prefer Device · keep Dolby Digital+ 5.1", "The original track (direct play)", "Audio: direct · Video: direct"], "Direct Play")
    t_eq(r["Audio device"], "Reported Output: Unknown · Physical Speakers: Unknown", "no report")
    t_eq(AudioPolicy_sourceExtras(AudioPolicy_trackOf({ SampleRate: 44100, BitRate: 192000 })), " · 44.1 kHz · 192 kbps", "source")
    t_eq(AudioPolicy_sourceExtras(AudioPolicy_trackOf(invalid)), "", "nothing known")
end sub

' Another track switched in place: the session's rules, that track's facts
sub test_for_another_track()
    d = au_decide(au_rules(2), "aac", 2, true)
    other = AudioPolicy_forTrack(d, au_track("ac3", 6, 4))
    t_eq([other.selectedAudioStreamIndex, other.sourceChannels, other.forced], [4, 6, true], "decided again")
end sub

sub test_log_line()
    rules = au_rules(2)
    rules.reported = "Stereo"
    t_eq(AudioPolicy_logLine(au_decide(rules, "truehd", 8, true)), "Cove: audio policy track 1 truehd 8ch eng -> aac 2ch (output stereo, processing auto, reported Stereo, attempt 0, copy no): Stereo output: the server mixes 7.1 down", "one line")
end sub
