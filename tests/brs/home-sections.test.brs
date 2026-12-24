' (v1.23.0) Which HomeSections answers mean "this server will never have the route" (remembered for the session)
' and when the memory is dropped.
sub test_sections_gone_codes()
    t_ok(HomeLayout_sectionsGone(404), "404: the route is not there")
    t_ok(HomeLayout_sectionsGone(405), "405")
    t_ok(not HomeLayout_sectionsGone(501), "501 is a 5xx: never kept")
    t_ok(not HomeLayout_sectionsGone(200), "200 is an answer")
    t_ok(not HomeLayout_sectionsGone(401), "401: a sign-in problem, not the route")
    t_ok(not HomeLayout_sectionsGone(403), "403")
    t_ok(not HomeLayout_sectionsGone(500), "500")
    t_ok(not HomeLayout_sectionsGone(503), "503")
    t_ok(not HomeLayout_sectionsGone(0), "no answer (timeout)")
    t_ok(not HomeLayout_sectionsGone(-1), "network error")
end sub

sub test_sections_key()
    k = HomeLayout_sectionsKey({ id: "srv1", userId: "u1", version: "4.10.0.4" })
    t_eq(k, "srv1|u1|4.10.0.4", "server, user and version")
    t_ok(k <> HomeLayout_sectionsKey({ id: "srv1", userId: "u2", version: "4.10.0.4" }), "another user")
    t_ok(k <> HomeLayout_sectionsKey({ id: "srv2", userId: "u1", version: "4.10.0.4" }), "another server")
    t_ok(k <> HomeLayout_sectionsKey({ id: "srv1", userId: "u1", version: "4.11.0.0" }), "another version")
    t_eq(HomeLayout_sectionsKey({ id: "", userId: "u1", version: "4.10.0.4" }), "", "no server id: nothing is remembered")
    t_eq(HomeLayout_sectionsKey(invalid), "", "no server")
end sub

sub test_sections_memory()
    k = "srv1|u1|4.10.0.4"
    t_ok(not HomeLayout_sectionsRemembered("", k), "nothing yet")
    t_ok(HomeLayout_sectionsRemembered(k, k), "same server, user and version")
    t_ok(not HomeLayout_sectionsRemembered(k, "srv1|u2|4.10.0.4"), "another user")
    t_ok(not HomeLayout_sectionsRemembered("", ""), "an empty key never matches")
    t_eq(HomeLayout_sectionsMemory("", k, 404), k, "a 404 is remembered")
    t_eq(HomeLayout_sectionsMemory("", k, 503), "", "a 503 is not")
    t_eq(HomeLayout_sectionsMemory("", k, 0), "", "a timeout is not")
    t_eq(HomeLayout_sectionsMemory(k, "srv1|u2|4.10.0.4", 200), "", "another user answered: the old memory is dropped")
    t_eq(HomeLayout_sectionsMemory(k, "srv1|u2|4.10.0.4", 404), "srv1|u2|4.10.0.4", "and the new 404 replaces it")
    t_eq(HomeLayout_sectionsMemory(k, "", 404), "", "no key: nothing remembered")
end sub
