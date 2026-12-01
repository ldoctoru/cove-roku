' v1.8.5: playback leftovers (pure helpers)

' ---------------------------------------------------------------- R-4 stop report
sub test_r4_stopReportDue()
    t_eq(Playback_stopReportDue(true, false), true, "a session, no Stopped yet: due (also before the first frame)")
    t_eq(Playback_stopReportDue(true, true), false, "already reported: never twice (v1.8.2 P-3)")
    t_eq(Playback_stopReportDue(false, false), false, "no session was ever created: nothing to report")
    t_eq(Playback_stopReportDue(false, true), false, "no session, flag set: nothing")
end sub
