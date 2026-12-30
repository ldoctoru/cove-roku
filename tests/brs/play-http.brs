' (PLAYER-011) A film start the server refuses, run by tests/scripts/http-failures.test.js: work is taken from
' build/staging/components/tasks/PlayTask.brs with the deployed Api.execute; the test's roUrlTransfer answers a url
' with "http<code>" in it with that code.
sub Main()
    t_begin("play-http")
    seen = {}
    for each code in [403, 404, 429, 500, 502, 503]
        t_case("http_" + code.toStr())
        t_ph_run(code)
        t_eq(m.top.errorKind, "http", "a failed request")
        t_ok(m.top.error.instr("(" + code.toStr() + ")") > 0, "the code is shown: " + m.top.error)
        t_ok(m.top.error.instr("answered with error") < 0, "not the general text: " + m.top.error)
        t_ok(not seen.doesExist(m.top.error), "a text of its own")
        seen[m.top.error] = true
        t_ok(m.global.authRefused.code = invalid, "no sign-in check")
    end for
    t_case("http_401_still_checks_the_sign_in")
    t_ph_run(401)
    t_eq(m.top.error, "The server couldn't prepare this video. The server refused the sign-in (401).", "the sign-in text")
    t_eq(m.global.authRefused.code, 401, "the sign-in is checked")
    t_case("other_403_still_checks_the_sign_in")
    m.global.authRefused = {}
    Api_execute({ method: "GET", url: "http://nas:8096/Items/http403/Similar", headers: Api_headers(m.top.server, true), tag: { kind: "items" } })
    t_eq(m.global.authRefused.code, 403, "another request's 403 is checked as before")
    t_end()
end sub

sub t_ph_run(code as integer)
    m.global = CreateObject("roSGNode", "Node")
    m.global.addFields({ authRefused: {} })
    m.top = { server: { id: "s1", url: "http://nas:8096", type: "jellyfin", token: "tok", userId: "u1" }, itemId: "http" + code.toStr(), options: invalid, forceTranscode: false, stream: invalid, errorKind: "", error: "" }
    work()
end sub
