' v1.8.2 CORE (review 9): pure helpers for sign-out, sign-in and server-address decisions

' ---- A-1: Sign Out of the only parent is refused, as Remove PIN is
sub test_v182_signOutBlocked()
    srv = { users: [{ i: "dad", p: "x" }, { i: "kid", r: "PG" }, { i: "mom" }] }
    t_ok(Servers_signOutBlocked(srv, "dad"), "the only parent with a limited profile: refused")
    t_ok(not Servers_signOutBlocked(srv, "kid"), "the limited profile: allowed")
    t_ok(not Servers_signOutBlocked(srv, "mom"), "a profile without a PIN: allowed")
    two = { users: [{ i: "dad", p: "x" }, { i: "mom", p: "y" }, { i: "kid", r: "PG" }] }
    t_ok(not Servers_signOutBlocked(two, "dad"), "two parents: allowed")
    free = { users: [{ i: "dad", p: "x" }, { i: "mom" }] }
    t_ok(not Servers_signOutBlocked(free, "dad"), "no limits: allowed")
    t_ok(not Servers_signOutBlocked(invalid, "dad"), "no server")
    t_ok(not Servers_signOutBlocked(srv, ""), "no profile")
    t_ok(Servers_lastParentNote().instr("only parent PIN") >= 0, "the Remove PIN notice")
end sub

' ---- A-7: writeText reports whether the value was saved
sub t_v182_clearRegistry()
    sec = CreateObject("roRegistrySection", "Cove")
    for each k in sec.getKeyList()
        sec.delete(k)
    end for
end sub

sub test_v182_writeText_result()
    t_v182_clearRegistry()
    t_ok(Util_writeText("v182probe", "yes"), "a normal write: saved")
    t_eq(Util_readText("v182probe"), "yes", "read back")
    t_v182_clearRegistry()
end sub
