' (PLAYER-009) The deployed ApiTask work with its requests faked: how often a playback report is sent. Run by
' tests/scripts/player-reporting.test.js.
sub Main()
    t_begin("report-task")
    t_case("sent again until accepted, then never again")
    t_send([-7, 503, 204, 204], [1, 1], "POST,POST,POST,", 204)
    t_send([204, 204], [1, 1], "POST,", 204)
    t_send([-1, 204, 204], [1, 1], "POST,POST,", 204)
    t_case("at most two retries, then the one follow-up")
    t_send([-6, -6, -6, 204, 204], [1, 1], "POST,POST,POST,DELETE,", -6)
    t_case("not again after a refusal or when the server may have taken it")
    t_send([401, 204], [1, 1], "POST,DELETE,", 401)
    t_send([404, 204], [1, 1], "POST,DELETE,", 404)
    t_send([-56, 204], [1, 1], "POST,DELETE,", -56)
    t_send(["timeout", 204], [1, 1], "POST,DELETE,", -1)
    t_case("not again once nobody wants it (discard), also set while it waits")
    t_send([-7, 204], [1, 1], "POST,DELETE,", -7, 1)
    t_send([-7, -7, 204], [1, 1], "POST,POST,DELETE,", -7, 2)
    t_case("other requests are sent once")
    t_send([-7, 204], invalid, "POST,DELETE,", -7)
    t_end()
end sub

' codes: the answers in order; discardAt: the send during which the player drops the report
sub t_send(codes as object, waits as dynamic, sent as string, code as integer, discardAt = 0 as integer)
    m.codes = codes
    m.sent = ""
    m.n = 0
    m.discardAt = discardAt
    req = { method: "POST", url: "http://nas/x", body: "{}", delay: 0, onFail: { method: "DELETE", url: "http://nas/e" } }
    if waits <> invalid then req.retryWaits = waits
    m.top = { request: req, discard: false, response: invalid }
    work()
    what = FormatJson(codes)
    t_eq(m.sent, sent, what + ": requests")
    t_eq(m.top.response.code, code, what + ": answer")
end sub

function timedExecute(req as object) as object
    m.sent = m.sent + req.method + ","
    code = m.codes[m.n]
    m.n = m.n + 1
    if m.n = m.discardAt then m.top.discard = true
    if type(code) = "roString" or type(code) = "String" then return { code: -1, timedOut: true }
    return { code: code }
end function
function readCached(req as object) as object
    return {}
end function
sub saveCached(req as object, r as object)
end sub
