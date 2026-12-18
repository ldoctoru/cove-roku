' (review19 PR9) Settings taken off the stack by a Roku Home reset (MainScene.detachScreen sets released), run by
' tests/scripts/settings-look.test.js on every deployed SettingsScreen / SettingsPages sub (set-screen-page.brs):
' the PIN steps are told to retire, Diagnostics opened from it is released too, and every answer still out (the
' libraries, the admin check, the Bazarr test) or a PIN result already on its way changes nothing and asks for no
' action, notice or page.
sub Main()
    t_begin("set-release")
    g = createObject("roSGNode", "SetGlobal")
    t_ok(g <> invalid, "the theme is set")
    p = createObject("roSGNode", "SetScreen")
    ' (a server and profile of its own: the session's admin cache, m.global.adminCache, may hold another test's)
    srv = { id: "s9", name: "Attic NAS", url: "http://10.0.0.9:8096", userId: "u9", userName: "Dee", type: "jellyfin", token: "tok9" }
    t_case("home_reset_drops_every_answer_and_action")
    p.callFunc("prime", { bazarr: true })
    p.server = srv
    r = p.callFunc("open", {})
    t_eq(r.views, 1, "the libraries asked for")
    t_eq(r.admins, 1, "the admin check asked for")
    r = p.callFunc("go", { tab: "connect", push: "bazarr" })
    r = p.callFunc("focusKey", { key: "button|bzTest" })
    r = p.callFunc("press", { key: "OK" })
    t_eq(r.bzStatus, "Testing...", "a test out")
    r = p.callFunc("openDiag", {})
    before = r.labels
    r = p.callFunc("release", {})
    t_ok(r.retired, "the PIN steps retired")
    t_ok(r.diagReleased, "Diagnostics released with it")
    r = p.callFunc("answerViews", { n: 0, code: 200, libs: [["L1", "Movies", "movies"]] })
    t_eq(r.libs, 0, "the libraries' late answer: nothing")
    r = p.callFunc("answerAdmin", { n: 0, admin: true })
    t_eq(r.admin, false, "the admin check's late answer: nothing")
    r = p.callFunc("answerBazarr", { n: 0, ok: false, error: "Bazarr refused the sign-in." })
    t_eq(r.notices, 0, "the Bazarr test's late failure: no notice")
    t_ok(r.bzStatus <> "Failed", "and no status")
    t_eq(r.labels, before, "nothing drawn again")
    r = p.callFunc("pinDone", { ok: true, tag: { do: "signout" } })
    t_eq(r.action, "", "a PIN result after the reset runs nothing (no sign-out)")
    r = p.callFunc("pinDone", { ok: true, tag: { do: "addServer" } })
    t_eq(r.action, "", "nor opens the server list")
    t_end()
end sub
