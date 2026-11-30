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

' ---- A-11: a refused sign-in on any screen leads to one check
sub test_v182_tokenInRequest()
    t_ok(Api_tokenInRequest({ url: "http://s/Items", headers: { "Authorization": "MediaBrowser Client=""Cove"", Token=""abc""" } }), "MediaBrowser Token=")
    t_ok(Api_tokenInRequest({ url: "http://s/Items", headers: { "X-Emby-Token": "abc" } }), "X-Emby-Token")
    t_ok(Api_tokenInRequest({ url: "http://s/Videos/1/stream?api_key=abc", headers: {} }), "api_key in the URL")
    t_ok(not Api_tokenInRequest({ url: "http://s/Users/AuthenticateByName", headers: { "X-Emby-Authorization": "MediaBrowser Client=""Cove""" } }), "sign-in request: no token")
    t_ok(not Api_tokenInRequest({ url: "http://s/System/Info/Public" }), "no headers")
    t_ok(not Api_tokenInRequest(invalid), "no request")
end sub

sub test_v182_authCheckDue()
    t_ok(Api_authCheckDue("s/u", "", "", -1000, 100), "first refusal: check")
    t_ok(not Api_authCheckDue("s/u", "s/u", "s/u", 100, 101), "a check already running: none")
    t_ok(not Api_authCheckDue("s/u", "", "s/u", 100, 130), "checked 30 s ago: none")
    t_ok(Api_authCheckDue("s/u", "", "s/u", 100, 161), "checked over a minute ago: check")
    t_ok(Api_authCheckDue("s/v", "", "s/u", 100, 110), "another profile: check")
    t_ok(Api_authCheckDue("s/u", "", "s/u", 200, 100), "clock went back: check")
    t_ok(not Api_authCheckDue("", "", "", -1000, 100), "no owner")
end sub

' ---- A-12: a socket refused for its sign-in
sub test_v182_socketAuthRefused()
    t_ok(Api_socketAuthRefused(401, ""), "code 401")
    t_ok(Api_socketAuthRefused(403, ""), "code 403")
    t_ok(Api_socketAuthRefused(0, "HTTP/1.1 401 Unauthorized"), "reason 401")
    t_ok(Api_socketAuthRefused(invalid, "Forbidden"), "reason Forbidden")
    t_ok(Api_socketAuthRefused("", "handshake failed: 403"), "403 at the end")
    t_ok(not Api_socketAuthRefused(1006, "connection reset"), "a network close")
    t_ok(not Api_socketAuthRefused(0, "timeout after 14013 ms"), "digits inside a number")
    t_ok(not Api_socketAuthRefused(invalid, invalid), "nothing")
end sub

' ---- A-10 (decision 2a): a saved server at a new address
sub test_v182_addressMovePlan()
    t_eq(Servers_addressMovePlan("http://192.168.1.20:8096", "http://192.168.1.20:8096", true), "same", "same origin")
    t_eq(Servers_addressMovePlan("http://192.168.1.20:8096", "http://192.168.1.20:8096/", true), "same", "trailing slash")
    t_eq(Servers_addressMovePlan("https://emby.example.com", "http://192.168.1.20:8096", true), "ask", "LAN address of a domain server: ask")
    t_eq(Servers_addressMovePlan("http://nas:8096", "https://nas:8096", true), "ask", "http to https: ask too")
    t_eq(Servers_addressMovePlan("http://nas:8096", "http://nas2:8096", false), "move", "nobody signed in: just move")
end sub

sub test_v182_addressMoveResult()
    t_eq(Servers_addressMoveResult("abc", "abc", 200), "keep", "same server, token accepted")
    t_eq(Servers_addressMoveResult("abc", "", 200), "keep", "no ServerId in the answer: the probe's Id stands")
    t_eq(Servers_addressMoveResult("abc", "xyz", 200), "signout", "another server's Id")
    t_eq(Servers_addressMoveResult("abc", "abc", 401), "signout", "token refused")
    t_eq(Servers_addressMoveResult("abc", "", 403), "signout", "forbidden")
    t_eq(Servers_addressMoveResult("abc", "", -1), "unverified", "no answer: nothing changes")
    t_eq(Servers_addressMoveResult("abc", "", 500), "unverified", "server error")
    t_eq(Servers_addressMoveResult("abc", "", 404), "unverified", "not found")
end sub

sub test_v182_moveAddress_keeps_tokens()
    t_v182_clearRegistry()
    Util_writeText("servers", FormatJson([{ id: "abc", name: "My NAS", url: "http://nas:8096", type: "emby", version: "4.8", cur: "u1", users: [{ i: "u1", n: "Ann", t: "tok1", a: "" }, { i: "u2", n: "Bob", t: "tok2", a: "" }] }]))
    t_ok(Servers_moveAddress({ id: "abc", url: "https://nas.example.com", type: "emby", version: "4.9", name: "NAS (server)" }), "saved")
    s = Servers_find("abc")
    t_eq(s.url, "https://nas.example.com", "new address")
    t_eq(s.name, "My NAS", "the user's own name kept")
    t_eq(s.version, "4.9", "version updated")
    t_eq(s.token, "tok1", "active profile still signed in")
    t_eq(Servers_sessions(s).count(), 2, "both profiles still signed in")
    t_ok(not Servers_moveAddress({ id: "zzz", url: "http://x" }), "unknown server")
    t_v182_clearRegistry()
end sub
