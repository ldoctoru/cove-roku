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
