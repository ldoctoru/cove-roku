' (v1.23.0 D) The DEPLOYED HomeTask.homeSections, run by tests/scripts/v1230-performance.test.js: a definitive
' "no such route" is asked once per session, anything transient is asked again, and a changed server, user or
' version asks again.
sub Main()
    t_begin("home-sections-gate")
    t_hs_setup()
    t_case("two_loads_after_a_404_make_one_probe")
    m.answers = [404, 404]
    t_hs_load()
    t_hs_load()
    t_eq(m.calls, 1, "one probe for two loads")
    t_eq(m.last, invalid, "the legacy layout is used (no sections)")
    t_case("a_transient_failure_is_probed_again")
    t_hs_setup()
    for each code in [0, -1, 401, 403, 500, 503]
        m.calls = 0
        m.answers = [code, code]
        t_hs_load()
        t_hs_load()
        t_eq(m.calls, 2, "code " + code.toStr() + " is asked again")
    end for
    t_case("a_200_is_never_remembered")
    t_hs_setup()
    m.answers = [200, 200]
    t_hs_load()
    t_hs_load()
    t_eq(m.calls, 2, "a 200 is asked again")
    t_eq(m.last.ids[0], "resume", "and its rows are used")
    t_case("a_transient_failure_after_a_404_does_not_forget_it_for_the_same_user")
    t_hs_setup()
    m.answers = [404]
    t_hs_load()
    m.answers = [404]
    t_hs_load()
    t_eq(m.calls, 1, "still one probe")
    t_case("a_changed_user_server_or_version_probes_again")
    t_hs_setup()
    m.answers = [404, 404, 404, 404]
    t_hs_load()
    m.srv = { id: "srv1", userId: "u2", version: "4.10.0.4", url: "http://x" }
    t_hs_load()
    t_eq(m.calls, 2, "another user")
    m.srv = { id: "srv2", userId: "u2", version: "4.10.0.4", url: "http://x" }
    t_hs_load()
    t_eq(m.calls, 3, "another server")
    m.srv = { id: "srv2", userId: "u2", version: "4.11.0.0", url: "http://x" }
    t_hs_load()
    t_eq(m.calls, 4, "another version")
    t_end()
end sub

sub t_hs_setup()
    m.global = createObject("roSGNode", "Node")
    m.srv = { id: "srv1", userId: "u1", version: "4.10.0.4", url: "http://x" }
    m.calls = 0
    m.answers = []
    m.last = invalid
end sub

sub t_hs_load()
    m.last = homeSections("u1", [])
end sub

function timedGet(path as string, timeoutMs = 20000 as integer) as object
    m.calls = m.calls + 1
    code = 404
    if m.answers.count() > 0
        code = m.answers.shift()
    end if
    r = { code: code, json: invalid }
    if code = 200 then r.json = [{ SectionType: "resume", Id: "s1" }]
    return r
end function
