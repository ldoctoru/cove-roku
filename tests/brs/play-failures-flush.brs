' (PLAYER-068, PLAYER-T-006) Whether the deployed PlayTask work sends its last log lines after a failed start, run by
' tests/scripts/task-failures.test.js.
sub Main()
    t_begin("play-failures-flush")
    for each answer in ["body-empty", "http500"]
        t_case("PLAYER-T-006 " + answer)
        m.flushed = 0
        m.top = { server: { url: "http://nas:8096", type: "emby", token: "t0ken", userId: "u1" }, itemId: answer, options: invalid, forceTranscode: false, stream: invalid, errorKind: "", error: "" }
        work()
        t_eq(m.flushed, 1, "Log.flush called")
    end for
    t_end()
end sub

sub t_flush()
    m.flushed = m.flushed + 1
end sub
