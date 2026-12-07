' v1.10.3 "Resume point and sign-in safety" (review 18): PL-1 + JX-6, PL-2, SE-01, SE-04

function t_v1103_session() as object
    return { itemId: "i1", mediaSourceId: "ms1", playSessionId: "ps1", method: "DirectPlay" }
end function

' ---- PL-1: Back before the first frame keeps the resume point
sub test_v1103_pl1_back_before_first_frame_keeps_resume()
    ' resumed at 40:00 (Rewind on resume would start at 39:50): the Video node still reads 0
    at = Playback_stopPositionSecs(false, 0, 0, 2400)
    t_eq(at, 2400, "loading: the title's own resume point, not 0 and not the rewound start")
    body = ParseJson(Playback_reportBody(t_v1103_session(), at, false))
    t_eq(body.PositionTicks, 24000000000&, "Stopped carries 40:00 in ticks")
    t_eq(body.Failed, invalid, "Back while loading is not a failure")
end sub

sub test_v1103_pl1_not_started_after_restart_uses_last_position()
    ' a restart mid-film (audio switch at 30:00), Back while the new stream loads
    t_eq(Playback_stopPositionSecs(false, 0, 1800, 2400), 1800, "the last reported position wins over the title's start")
    t_eq(Playback_stopPositionSecs(false, 0, 0, 0), 0, "a title from the start stays at 0")
end sub

sub test_v1103_pl1_failed_start_reports_failed()
    t_ok(Playback_stopFailed(false, true), "error panel before the first frame: failed")
    t_ok(not Playback_stopFailed(false, false), "Back while loading: not failed")
    t_ok(not Playback_stopFailed(true, true), "a session that played: not failed")
    at = Playback_stopPositionSecs(false, 0, 0, 2400)
    body = ParseJson(Playback_reportBody(t_v1103_session(), at, false, -1, -1, Playback_stopFailed(false, true)))
    t_eq(body.Failed, true, "Failed: true in the Stopped body")
    t_eq(body.PositionTicks, 24000000000&, "with the original start position")
end sub

sub test_v1103_pl1_normal_stop_unchanged()
    t_eq(Playback_stopPositionSecs(true, 1234.5, 1200, 2400), 1234.5, "playing: the Video node's position")
    t_eq(Playback_stopPositionSecs(true, 0, 1200, 2400), 0, "playing at 0: unchanged (report() keeps the last position)")
    text = Playback_reportBody(t_v1103_session(), 1234.5, false, 2, 3)
    t_eq(text.instr("Failed"), -1, "no Failed key on a normal stop")
    body = ParseJson(text)
    t_eq(body.PositionTicks, 12340000000&, "position in ticks")
    t_eq(body.AudioStreamIndex, 2, "audio index kept")
    t_eq(body.SubtitleStreamIndex, 3, "subtitle index kept")
end sub
