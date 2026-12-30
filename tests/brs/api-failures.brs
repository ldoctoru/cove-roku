' (PLAYER-068) The deployed ApiTask work against a scripted server, run by tests/scripts/task-failures.test.js. The
' url names the answer ("http429", "body-html", "silent", "offline"); the test checks the requests made, in order.
sub Main()
    t_begin("api-failures")
    t_case("PLAYER-T-075 a progress report that times out is answered, not sent again")
    r = t_send("POST", "silent/Progress", { retryWaits: [2000, 5000] })
    t_eq(r.code, -1, "code")
    t_eq(r.timedOut, true, "timed out")
    t_eq(r.tag.kind, "fire", "its tag comes back")
    t_eq(m.waits, [], "no wait")

    t_case("PLAYER-T-075 a progress report without a connection: two more tries, then answered")
    r = t_send("POST", "offline/Progress", { retryWaits: [2000, 5000] })
    t_eq(r.code, -7, "code")
    t_eq(m.waits, [2000, 5000], "after its waits")

    t_case("PLAYER-T-072 HTTP 429: a report waits between its tries, another request isn't repeated")
    r = t_send("POST", "http429/Progress", { retryWaits: [2000, 5000] })
    t_eq(r.code, 429, "code")
    t_eq(m.waits, [2000, 5000], "after its waits")
    r = t_send("GET", "http429/Items", {})
    t_eq(r.code, 429, "code")
    t_eq(m.waits, [], "no retry")

    t_case("PLAYER-T-071 HTTP 404 on PlayedItems: the other route once")
    r = t_send("POST", "http404/PlayedItems", { fallbackUrl: "http://nas:8096/body-empty/UserPlayedItems" })
    t_eq(r.code, 200, "the other route's answer")
    r = t_send("POST", "http404/PlayedItems", { fallbackUrl: "http://nas:8096/http404/UserPlayedItems" })
    t_eq(r.code, 404, "both routes missing")

    t_case("PLAYER-T-073 HTTP 500 on PlayedItems: the other route isn't tried")
    r = t_send("POST", "http500/PlayedItems", { fallbackUrl: "http://nas:8096/body-empty/UserPlayedItems" })
    t_eq(r.code, 500, "code")

    t_case("PLAYER-T-076 PLAYER-T-077 200 with a broken body: no json, no crash")
    for each body in ["empty", "truncated", "html"]
        r = t_send("GET", "body-" + body, {})
        t_eq(r.code, 200, body + ": code")
        t_eq(r.json, invalid, body + ": no json")
    end for
    r = t_send("GET", "body-bare", {})
    t_eq(r.json, invalid, "a bare value: no json")
    t_eq(r.value, "ok", "a bare value: kept apart")
    t_end()
end sub

function t_send(method as string, path as string, extra as object) as object
    m.waits = []
    req = { method: method, url: "http://nas:8096/" + path + "?api_key=t0ken", headers: {}, body: "{}", delay: 0, timeout: 30, tag: { kind: "fire" } }
    req.append(extra)
    m.top = { request: req, discard: false, response: invalid }
    work()
    t_ok(m.top.response <> invalid, path + ": answered")
    return m.top.response
end function

sub t_wait(ms as integer)
    m.waits.push(ms)
end sub
