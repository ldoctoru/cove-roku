' Playback report positions (PLAYER-018, PLAYER-020) and which reports are sent again (PLAYER-009)

sub test_reports_ticks()
    t_eq(Playback_ticks(0), 0&, "0")
    t_eq(Playback_ticks(-3), 0&, "never negative")
    t_eq(Playback_ticks(0.9), 9000000&, "0.9 s")
    t_eq(Playback_ticks(1), 10000000&, "1 s")
    t_eq(Playback_ticks(12.9), 129000000&, "12.9 s")
    t_eq(Playback_ticks(21600), 216000000000&, "6 h")
    t_eq(Playback_ticks(21599.9), 215999000000&, "just under 6 h")
end sub

sub test_reports_stop_position()
    t_eq(Playback_stopPositionSecs(true, 0, 1234, 0), 1234, "started, node at 0: the last position")
    t_eq(Playback_stopPositionSecs(true, 0, 0, 2400), 2400, "started, node at 0, nothing reported: the resume point")
    t_eq(Playback_stopPositionSecs(true, 0, 0, 0), 0, "a title from its beginning")
    t_eq(Playback_stopPositionSecs(true, 5.5, 1234, 2400), 5.5, "the node's own position wins")
end sub

sub test_reports_stop_position_known()
    t_eq(Playback_stopPositionSecs(true, 0, 0, 2400, true), 0, "taken to the start: 0 is real")
    t_eq(Playback_stopPositionSecs(false, 0, 0, 2400, true), 0, "also while a restart loads")
    t_eq(Playback_stopPositionSecs(true, 0, 300, 2400, true), 300, "played on since: the last position")
end sub

sub test_reports_undelivered()
    for each code in [-1, -5, -6, -7, -35, 429, 500, 502, 503]
        t_ok(Playback_reportUndelivered({ code: code }), code.toStr() + ": not taken, may go again")
    end for
    for each code in [200, 204, 302, 400, 401, 403, 404, 504, -28, -52, -55, -56]
        t_ok(not Playback_reportUndelivered({ code: code }), code.toStr() + ": not again")
    end for
    t_ok(not Playback_reportUndelivered({ code: -1, timedOut: true }), "no answer in time: the server may have it")
end sub
