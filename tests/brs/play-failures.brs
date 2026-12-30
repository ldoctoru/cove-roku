' (PLAYER-068) The deployed PlayTask work against a scripted server, run by tests/scripts/task-failures.test.js. The
' item id names the answer ("http503", "body-html", "silent", "offline").
sub Main()
    t_begin("play-failures")
    texts = { "401": "refused the sign-in", "404": "wasn't found", "429": "too many requests", "500": "ran into a problem", "503": "busy or starting up" }
    ids = { "401": "070", "404": "071", "429": "072", "500": "073", "503": "074" }
    for each code in ["401", "404", "429", "500", "503"]
        t_case("PLAYER-T-" + ids[code] + " HTTP " + code + " with an HTML body")
        t_run("http" + code)
        t_failed("http", texts[code])
        t_ok(m.top.error.instr("(" + code + ")") > 0, "the code is shown")
    end for
    t_case("PLAYER-T-006 200 with an empty body")
    t_run("body-empty")
    t_failed("nostream", "no way to play")
    t_case("PLAYER-T-070 HTTP 401 once the server's sign-in form is known: asked once")
    t_run("http401")
    t_failed("http", "refused the sign-in")
    t_case("PLAYER-T-076 200 with truncated JSON")
    t_run("body-truncated")
    t_failed("nostream", "no way to play")
    t_case("PLAYER-T-077 200 with a proxy's HTML page, or a bare value")
    t_run("body-html")
    t_failed("nostream", "no way to play")
    t_run("body-bare")
    t_failed("nostream", "no way to play")
    t_case("PLAYER-T-076 valid JSON without a media source")
    t_run("body-nosources")
    t_failed("nostream", "no way to play")
    t_case("PLAYER-068 no answer in time")
    t_run("silent")
    t_failed("http", "didn't answer in time")
    t_case("PLAYER-068 no connection")
    t_run("offline")
    t_failed("http", "Failed to connect")
    t_end()
end sub

sub t_run(answer as string)
    m.global = CreateObject("roSGNode", "Node")
    m.global.addFields({ authRefused: {} })
    server = { id: "s1", url: "http://nas:8096", type: "emby", token: "t0ken", userId: "u1" }
    m.top = { server: server, itemId: answer, options: invalid, forceTranscode: false, stream: invalid, errorKind: "", error: "" }
    work()
end sub

sub t_failed(kind as string, text as string)
    t_eq(m.top.stream, invalid, "no stream")
    t_eq(m.top.errorKind, kind, "the kind of error")
    t_ok(m.top.error.instr(text) >= 0, "a readable reason: " + m.top.error)
    t_ok(m.top.error.instr("<html") < 0 and m.top.error.instr("t0ken") < 0, "nothing raw in it")
end sub

sub t_flush()
end sub
