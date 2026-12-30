' v1.8.5: playback leftovers (pure helpers)

' ---------------------------------------------------------------- R-4 stop report
sub test_r4_stopReportDue()
    t_eq(Playback_stopReportDue(true, false), true, "a session, no Stopped yet: due (also before the first frame)")
    t_eq(Playback_stopReportDue(true, true), false, "already reported: never twice (v1.8.2 P-3)")
    t_eq(Playback_stopReportDue(false, false), false, "no session was ever created: nothing to report")
    t_eq(Playback_stopReportDue(false, true), false, "no session, flag set: nothing")
end sub

' ---------------------------------------------------------------- R-6 internet start quality
sub t185_clearReg()
    sec = createObject("roRegistrySection", "Cove")
    for each k in sec.getKeyList()
        sec.delete(k)
    end for
    sec.flush()
end sub

sub test_r6_startQualityFrom()
    t_eq(Prefs_startQualityFrom("startQualityNet", "", ""), 20000000, "internet, nothing saved: 20 Mbit/s")
    t_eq(Prefs_startQualityFrom("startQualityHome", "", ""), 0, "home, nothing saved: Automatic")
    t_eq(Prefs_startQualityFrom("startQualityNet", "0", ""), 0, "internet Automatic saved by the user: kept")
    t_eq(Prefs_startQualityFrom("startQualityNet", "40000000", ""), 40000000, "internet 40 saved: kept")
    t_eq(Prefs_startQualityFrom("startQualityNet", "", "0"), 0, "the old single key (Automatic) still counts")
    t_eq(Prefs_startQualityFrom("startQualityNet", "", "6000000"), 6000000, "the old single key (6) still counts")
    t_eq(Prefs_startQualityFrom("startQualityHome", "10000000", ""), 10000000, "home value saved: kept")
end sub

sub test_r6_startQuality_registry()
    t185_clearReg()
    t_eq(Prefs_startQuality("https://emby.example.com"), 20000000, "remote server, fresh install: 20 Mbit/s")
    t_eq(Prefs_startQuality("http://192.168.1.10:8096"), 0, "LAN server, fresh install: Automatic")
    t_eq(Prefs_startQualityOf("startQualityNet"), 20000000, "the Settings row shows the effective default")
    ' changing the home row leaves the internet default as it is
    Prefs_setStartQuality("startQualityHome", "10000000")
    t_eq(Prefs_startQuality("https://emby.example.com"), 20000000, "home changed: internet still 20")
    t_eq(Prefs_startQuality("http://192.168.1.10:8096"), 10000000, "home changed: 10")
    Prefs_setStartQuality("startQualityNet", "0")
    t_eq(Prefs_startQuality("https://emby.example.com"), 0, "internet set to Automatic by hand: kept")
    t185_clearReg()
    sec = createObject("roRegistrySection", "Cove")
    sec.write("startQuality", "0")
    sec.flush()
    t_eq(Prefs_startQuality("https://emby.example.com"), 0, "an older saved single value (Automatic) is kept")
    t185_clearReg()
end sub

' ---------------------------------------------------------------- R-7 start audio by language
sub test_r7_startAudioPlan()
    t_eq(Playback_startAudioPlan(-1, 1, "direct", true, false), "default", "no track picked")
    t_eq(Playback_startAudioPlan(1, 1, "direct", true, false), "default", "the file's default")
    t_eq(Playback_startAudioPlan(2, 1, "direct", true, false), "inplace", "Direct Play file, Roku can switch: in place")
    t_eq(Playback_startAudioPlan(2, 1, "remux", true, false), "stream", "remux (MKV setting / remembered): the stream carries it")
    t_eq(Playback_startAudioPlan(2, 1, "convert", true, false), "stream", "conversion: the stream carries it")
    t_eq(Playback_startAudioPlan(2, 1, "direct", false, false), "stream", "no audioTrack field: stream")
    t_eq(Playback_startAudioPlan(2, 1, "direct", true, true), "stream", "quality cap below the file: the server encodes")
    t_eq(Playback_startAudioPlan(0, -1, "direct", true, false), "inplace", "no default flag on the file, track 0 picked")
    t_eq(Playback_startAudioPlan(2, 1, "direct", true, false, true), "stream", "more channels than Audio Output allows: the server mixes it")
end sub

sub test_r7_startAudioWhy()
    t_eq(Playback_startAudioWhy("remux", true, false), "request remux", "remux")
    t_eq(Playback_startAudioWhy("direct", false, false), "no in-place switch on this Roku", "no switch")
    t_eq(Playback_startAudioWhy("direct", true, true), "quality cap below the file", "cap")
    t_eq(Playback_startAudioWhy("direct", true, false, true), "more channels than Audio Output allows", "channel limit")
    t_eq(Playback_startAudioWhy("direct", true, false), "direct play request", "direct")
end sub

sub test_r7_requestMode_withoutTrack()
    ' the probe planStartAudio builds: without the other track an MP4 request stays direct (v1.8.2 R-1 untouched)
    probe = { audio: -1, sub: -1, burn: false, defaultAudio: 1, remux: false }
    t_eq(Playback_requestMode(false, probe), "direct", "MP4, no other track: direct")
    withTrack = { audio: 2, sub: -1, burn: false, defaultAudio: 1, remux: false }
    t_eq(Playback_requestMode(false, withTrack), "remux", "MP4 with the other track asked: remux (R-1 path)")
    t_eq(Playback_infoQuery({ userId: "u" }, false, withTrack).instr("EnableDirectStream=false&AllowVideoStreamCopy=true") >= 0, true, "R-1 flags still sent for a stream with the track")
    burnProbe = { audio: -1, sub: 3, burn: true, defaultAudio: 1, remux: false }
    t_eq(Playback_requestMode(false, burnProbe), "remux", "burned-in subtitle: not direct")
end sub

' ---------------------------------------------------------------- R-8 pause kept on a retry
sub test_r8_keepPauseOnRestart()
    t_eq(Playback_keepPauseOnRestart(true, "paused", false), true, "paused by the user, then an error: stays paused")
    t_eq(Playback_keepPauseOnRestart(true, "playing", false), false, "playing: plays")
    t_eq(Playback_keepPauseOnRestart(true, "paused", true), false, "paused by an open menu: the menu decides")
    t_eq(Playback_keepPauseOnRestart(false, "paused", false), false, "no first frame yet (watchdog retry): plays")
    t_eq(Playback_keepPauseOnRestart(true, "", false), false, "no state seen")
end sub
