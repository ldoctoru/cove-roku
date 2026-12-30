' (PLAYER-011) The reason shown when the server refuses to start a film

sub test_describePlayFailure()
    t_eq(Api_describePlayFailure({ code: 403, error: "" }), "This profile isn't allowed to play it (403).", "403")
    t_eq(Api_describePlayFailure({ code: 404, error: "" }), "The video wasn't found on the server (404).", "404")
    t_eq(Api_describePlayFailure({ code: 429, error: "" }), "The server is getting too many requests (429). Try again in a moment.", "429")
    t_eq(Api_describePlayFailure({ code: 500, error: "" }), "The server ran into a problem (500).", "500")
    t_eq(Api_describePlayFailure({ code: 502, error: "" }), "The server can't be reached right now (502). Try again in a moment.", "502")
    t_eq(Api_describePlayFailure({ code: 503, error: "" }), "The server is busy or starting up (503). Try again in a moment.", "503")
    t_eq(Api_describePlayFailure({ code: 504, error: "" }), "The server can't be reached right now (504). Try again in a moment.", "504")
end sub

' Everything else, and every other page, keeps the general texts
sub test_describeFailure_unchanged()
    for each res in [{ code: 401, error: "" }, { code: 400, error: "" }, { code: -1, error: "" }, { code: -28, error: "Timed out" }]
        t_eq(Api_describePlayFailure(res), Api_describeFailure(res), "general text for " + res.code.toStr())
    end for
    t_eq(Api_describeFailure({ code: 403, error: "" }), "The server answered with error 403.", "other pages: 403")
    t_eq(Api_describeFailure({ code: 503, error: "" }), "The server answered with error 503.", "other pages: 503")
end sub
