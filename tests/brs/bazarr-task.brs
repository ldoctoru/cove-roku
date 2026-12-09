' (v1.11) Bazarr requests, run by tests/scripts/v111-bazarr.test.js on the deployed
' build/staging/components/tasks/BazarrTask.brs (runOp and the sign-in flow). httpSend (the one network call) is
' replaced here: it answers from m.answers in order and records every request in m.sent. No network.
sub Main()
    t_begin("bazarr-task")
    t_case("sign_in_then_api_with_key")
    t_bz_sign_in()
    t_case("held_key_reused")
    t_bz_held_key()
    t_case("refused_key_fetched_again_once")
    t_bz_refetch_once()
    t_case("wrong_password")
    t_bz_wrong_password()
    t_case("page_without_key")
    t_bz_page_without_key()
    t_case("fresh_key_refused_no_loop")
    t_bz_fresh_refused()
    t_case("timeout_and_no_network")
    t_bz_timeout()
    t_case("not_set_up")
    t_bz_not_set_up()
    t_end()
end sub

function httpSend(req as object) as object
    m.sent.push(req)
    if m.answers.count() = 0 then return { code: -1, json: invalid, text: "", error: "no answer", timedOut: false }
    a = m.answers.shift()
    r = { code: a.code, json: a.json, text: Util_toText(a.text), error: "", timedOut: a.timedOut = true }
    return r
end function

function bzt_key() as string
    return "0123456789abcdef0123456789abcdef"
end function

function bzt_cfg() as object
    return { url: "https://bz.example.com/bazarr", user: "liviu", pass: "s3cret!" }
end function

function bzt_page(key as string) as object
    q = chr(34)
    body = "{" + q + "baseUrl" + q + ": " + q + "/bazarr" + q + "}"
    if key <> "" then body = "{" + q + "apiKey" + q + ": " + q + key + q + ", " + q + "baseUrl" + q + ": " + q + "/bazarr" + q + "}"
    return { code: 200, text: "<html><script>window.Bazarr = JSON.parse(" + chr(96) + body + chr(96) + ");</script></html>" }
end function

sub bzt_reset(answers as object)
    m.sent = []
    m.answers = answers
    m.bazarrKey = {}
end sub

sub t_bz_sign_in()
    bzt_reset([bzt_page(bzt_key()), { code: 200, json: [{ name: "English", code2: "en", code3: "eng", enabled: true }] }])
    r = runOp({ op: "test", cfg: bzt_cfg() })
    t_ok(r.ok = true, "connected")
    t_eq(r.text, "Connected", "the row's text")
    t_eq(m.sent.count(), 2, "the page, then the call")
    t_eq(m.sent[0].url, "https://bz.example.com/bazarr/", "the page under the path prefix")
    t_eq(m.sent[0].headers["Authorization"], "Basic bGl2aXU6czNjcmV0IQ==", "the page with Basic")
    t_ok(m.sent[0].headers["X-API-KEY"] = invalid, "no key yet")
    t_ok(m.sent[0].keepText = true, "the page as text")
    t_eq(m.sent[1].url, "https://bz.example.com/bazarr/api/system/languages", "then /api/system/languages")
    t_eq(m.sent[1].headers["X-API-KEY"], bzt_key(), "with the key from the page")
    t_eq(m.sent[1].headers["Authorization"], "Basic bGl2aXU6czNjcmV0IQ==", "and Basic")
    t_eq(m.sent[1].timeout, 20000, "20 s")
    t_eq(m.bazarrKey.key, bzt_key(), "the key held in memory")
end sub

sub t_bz_held_key()
    bzt_reset([{ code: 200, json: [] }])
    m.bazarrKey = { owner: "https://bz.example.com/bazarr|liviu", key: bzt_key() }
    r = runOp({ op: "test", cfg: bzt_cfg() })
    t_ok(r.ok = true, "connected")
    t_eq(m.sent.count(), 1, "no sign-in with a held key")
    m.sent = []
    m.answers = [bzt_page("ffffffffffffffffffffffffffffffff"), { code: 200, json: [] }]
    other = bzt_cfg()
    other.user = "someone"
    runOp({ op: "test", cfg: other })
    t_eq(m.sent.count(), 2, "another user signs in for itself")
    t_eq(m.sent[1].headers["X-API-KEY"], "ffffffffffffffffffffffffffffffff", "with its own key")
end sub

sub t_bz_refetch_once()
    bzt_reset([{ code: 401, json: invalid }, bzt_page("ffffffffffffffffffffffffffffffff"), { code: 200, json: [] }])
    m.bazarrKey = { owner: "https://bz.example.com/bazarr|liviu", key: bzt_key() }
    r = runOp({ op: "test", cfg: bzt_cfg() })
    t_ok(r.ok = true, "connected after a new sign-in")
    t_eq(m.sent.count(), 3, "call, page, call again")
    t_eq(m.sent[2].headers["X-API-KEY"], "ffffffffffffffffffffffffffffffff", "with the new key")
    bzt_reset([{ code: 401, json: invalid }, bzt_page(bzt_key()), { code: 401, json: invalid }])
    m.bazarrKey = { owner: "https://bz.example.com/bazarr|liviu", key: "eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee" }
    r = runOp({ op: "test", cfg: bzt_cfg() })
    t_ok(r.ok = false, "refused again")
    t_eq(m.sent.count(), 3, "only once")
    t_eq(r.error, "Bazarr login failed: check the user name and password.", "said as a login failure")
end sub

sub t_bz_wrong_password()
    bzt_reset([{ code: 401, json: invalid, text: "Unauthorized" }])
    r = runOp({ op: "test", cfg: bzt_cfg() })
    t_ok(r.ok = false, "failed")
    t_ok(r.loginFailed = true, "a login failure")
    t_eq(r.error, "Bazarr login failed: check the user name and password.", "the message")
    t_eq(m.sent.count(), 1, "no /api call")
    t_eq(m.bazarrKey, {}, "no key held")
end sub

sub t_bz_page_without_key()
    bzt_reset([bzt_page("")])
    r = runOp({ op: "test", cfg: bzt_cfg() })
    t_ok(r.ok = false, "failed")
    t_ok(Left(r.error, 19) = "Bazarr login failed", "Bazarr login failed: " + r.error)
    t_eq(m.sent.count(), 1, "no /api call without a key")
end sub

sub t_bz_fresh_refused()
    bzt_reset([bzt_page(bzt_key()), { code: 403, json: invalid }])
    r = runOp({ op: "test", cfg: bzt_cfg() })
    t_ok(r.ok = false, "failed")
    t_eq(m.sent.count(), 2, "a fresh key isn't fetched again")
    t_eq(r.error, "Bazarr login failed: check the user name and password.", "the message")
end sub

sub t_bz_timeout()
    bzt_reset([{ code: -1, json: invalid, timedOut: true }])
    r = runOp({ op: "test", cfg: bzt_cfg() })
    t_eq(r.error, "Bazarr didn't answer in time.", "timeout")
    bzt_reset([{ code: -1, json: invalid }])
    r = runOp({ op: "test", cfg: bzt_cfg() })
    t_eq(r.error, "Can't reach Bazarr. Check the address and the network.", "no network")
    bzt_reset([bzt_page(bzt_key()), { code: 200, json: { data: [] } }])
    r = runOp({ op: "test", cfg: bzt_cfg() })
    t_eq(r.error, "That address answered, but not as Bazarr.", "not Bazarr's answer")
end sub

sub t_bz_not_set_up()
    bzt_reset([])
    r = runOp({ op: "test", cfg: { url: "", user: "", pass: "" } })
    t_eq(r.error, "Bazarr isn't set up.", "nothing set up")
    r = runOp(invalid)
    t_eq(r.error, "Bazarr isn't set up.", "no request")
    t_eq(m.sent.count(), 0, "nothing sent")
end sub
