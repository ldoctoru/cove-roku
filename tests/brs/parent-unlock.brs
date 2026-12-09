' (v1.10.6) A parent PIN given on a limited profile's Home unlocks one action, not the server list for good. Run by
' tests/scripts/v1106-components.test.js: runAct, chooseProfile, switchProfile, openSignIn, pop, lockServer,
' lockCommitted, noteLock, profileLimited, guardedAct, pickerGuard, onWhoChosen, onPinResult and onSettingsAction are
' taken from build/staging/components/MainScene.brs; the scene around them is stubbed here. showHome is the stub
' below with the deployed showHome's lock statement (the test checks the deployed showHome calls lockCommitted).
' Ann (limited, on Home) locks the server list. Picking Bob (no limit, no PIN, his sign-in gone) after a parent PIN,
' Add profile, Switch Server and Settings' Switch Server / Add profile, then Back to Ann's Home: the lock is Ann's
' as before. Committed (a new Home), the lock follows the new Home.
sub Main()
    t_begin("parent-unlock")
    t_case("pin_unlocked_switch_cancelled_keeps_lock")
    t_pu_switchCancelled()
    t_case("pin_unlocked_add_profile_cancelled_keeps_lock")
    t_pu_addProfileCancelled()
    t_case("pin_unlocked_server_list_cancelled_keeps_lock")
    t_pu_serversCancelled()
    t_case("settings_unlocked_actions_cancelled_keep_lock")
    t_pu_settingsCancelled()
    t_case("pin_unlocked_switch_committed_moves_lock")
    t_pu_switchCommitted()
    t_end()
end sub

' ---- the scene around the extracted subs
sub t_pu_scene()
    m.top = { toast: invalid, dialog: invalid }
    m.global = invalid
    m.homeReady = true
    m.toastOnHome = invalid
    m.lock = invalid
    m.lockPass = false
    m.server = Servers_find("abc")
    m.signinServer = invalid
    m.signinAttempt = 0
    m.signinScreen = invalid
    m.users = []
    m.quickConnect = false
    m.themeDirty = false
    m.navPrint = ""
    m.homeStale = false
    m.screenSeq = 0
    m.pins = []
    m.home = []
    m.requests = []
    m.screens = { removeChild: t_pu_removeChild }
    m.pinFlow = { focusBack: invalid, request: invalid }
    m.puHome = t_pu_screen("home")
    m.stack = [m.puHome]
    ' (Ann's Home: the deployed lockCommitted, as showHome runs it)
    lockCommitted(m.server)
end sub

sub showHome(server as object)
    ' (the deployed showHome's lock statement)
    m.home.push(server)
    m.server = server
    lockCommitted(server)
    m.stack = [t_pu_screen("home")]
end sub

sub validate(server as object, homeFirst = false as boolean)
end sub

sub showNotice(title as string, text as string)
end sub

sub showServers(status as string, asPush = false as boolean)
    push(t_pu_screen("servers"))
end sub

sub showWho(server as object, status as string, asPush as boolean)
    push(t_pu_screen("profiles"))
end sub

sub backToHome()
    while m.stack.count() > 1 and not topIs("home")
        pop()
    end while
end sub

function topIs(id as string) as boolean
    t = top()
    return t <> invalid and t.screenId = id
end function

function top() as dynamic
    if m.stack.count() = 0 then return invalid
    return m.stack.peek()
end function

function t_pu_screen(id as string) as object
    m.screenSeq = m.screenSeq + 1
    return { screenId: id, uid: m.screenSeq, visible: false, focused: false, setFocus: t_pu_setFocus }
end function

sub t_pu_setFocus(on as boolean)
    m.focused = on
end sub

sub t_pu_removeChild(s as object)
end sub

function newMenu(id as string, title as string, subtitle as string, items as object) as object
    s = t_pu_screen(id)
    s.items = items
    s.status = ""
    return s
end function

sub push(s as object)
    m.stack.push(s)
end sub

sub request(method as string, server as object, path as string, auth as boolean, body as string, tag as object)
    m.requests.push(path)
end sub

' (PinFlow: the request is recorded; the case answers it with onPinResult)
sub askPin(q as object, act as object)
    q.tag = act
    m.pins.push(q)
end sub

sub detachScreen(s as dynamic)
end sub

sub liveAfterSettings()
end sub

sub syncSideNav()
end sub

function homeOwnerKey(s as dynamic) as string
    if s = invalid then return ""
    return Util_toText(s.id) + "|" + Util_toText(s.userId)
end function

' ---- the account: Ann (u1, limited to PG, on Home), Bob (u2, no limit, no PIN, his sign-in gone), Pat (u3, the
' parent: no limit, a PIN) on "abc"; "xyz" (Cara) saved too
function t_pu_json() as string
    abc = { id: "abc", name: "My NAS", url: "http://nas:8096", type: "emby", version: "4.8", cur: "u1", users: [{ i: "u1", n: "Ann", t: "tok1", a: "", r: "PG" }, { i: "u2", n: "Bob", t: "", a: "" }, { i: "u3", n: "Pat", t: "tok3", a: "", p: "parenthash" }] }
    xyz = { id: "xyz", name: "Office", url: "http://office:8096", type: "jellyfin", version: "10.9", cur: "v1", users: [{ i: "v1", n: "Cara", t: "tokv1", a: "" }] }
    return FormatJson([abc, xyz])
end function

sub t_pu_fresh()
    CreateObject("roRegistrySection", "__mockFail").write("wipe", "1")
    Util_setUndoNotes({})
    Util_writeText("servers", t_pu_json())
    Util_writeText("active", "abc")
    PrefScope_sync()
    t_pu_scene()
end sub

' The parent PIN asked once, with unlock, then given (PinFlow answers ok)
sub t_pu_givePin(what as string)
    t_eq(m.pins.count(), 1, what + ": a parent PIN asked")
    if m.pins.count() <> 1 then return
    q = m.pins[0]
    t_eq(Util_toText(q.goal), "parent", what + ": the parent PIN")
    t_ok(Util_flag(q.tag, "unlock"), what + ": for an unlock")
    onPinResult({ data: { ok: true, tag: q.tag }, getData: t_pu_evData })
end sub

function t_pu_evData() as object
    return m.data
end function

function t_pu_evNode() as object
    return m.node
end function

' Ann's lock as before: the server list asks for a parent PIN again
sub t_pu_annLocked(what as string)
    ls = lockServer()
    t_ok(ls <> invalid, what + ": the server list is locked")
    if ls <> invalid then t_eq(Util_toText(ls.id), "abc", what + ": by abc")
    t_ok(Util_isAA(m.lock) and Util_toText(m.lock.userId) = "u1", what + ": Ann's lock")
    t_eq(homeOwnerKey(m.server), "abc|u1", what + ": Home is Ann's")
end sub

' While the unlocked action's pages are open, they don't ask the PIN again
sub t_pu_passOpen(what as string)
    t_eq(lockServer(), invalid, what + ": the action's pages are open (no second PIN)")
end sub

sub t_pu_backHome(what as string)
    for i = 1 to 4
        if topIs("home") then exit for
        pop()
    end for
    t_ok(topIs("home") and m.puHome.focused, what + ": back on Ann's Home")
end sub

' Who's watching? over Ann's Home, Bob picked: a parent PIN, then his sign-in page; Back, Back
sub t_pu_switchCancelled()
    t_pu_fresh()
    t_pu_annLocked("before")
    push(t_pu_screen("profiles"))
    chooseProfile(Servers_find("abc"), "u2")
    t_pu_givePin("Bob picked")
    t_ok(topIs("signin"), "Bob's sign-in page opens")
    t_eq(homeOwnerKey(m.signinServer), "abc|u2", "for Bob")
    t_pu_passOpen("on Bob's sign-in page")
    pop()
    t_ok(topIs("profiles"), "Back to Who's watching?")
    pop()
    t_ok(topIs("home"), "Back to Home")
    t_pu_annLocked("Bob's sign-in cancelled")
    ' (from the server list again: Switch Server asks the PIN again)
    m.pins = []
    guardedAct(invalid, { do: "servers" })
    t_eq(m.pins.count(), 1, "Switch Server after Back: the parent PIN asked again")
end sub

' Who's watching?'s Add profile: a parent PIN, then the sign-in page; Back, Back
sub t_pu_addProfileCancelled()
    t_pu_fresh()
    w = t_pu_screen("profiles")
    w.server = Servers_find("abc")
    push(w)
    onWhoChosen({ data: { id: "add" }, node: w, getData: t_pu_evData, getRoSGNode: t_pu_evNode })
    t_pu_givePin("Add profile")
    t_ok(topIs("signin"), "the sign-in page opens")
    t_pu_passOpen("on the sign-in page")
    t_pu_backHome("Add profile cancelled")
    t_pu_annLocked("Add profile cancelled")
end sub

' Home's Switch Server (Ann is limited): a parent PIN, the server list; Back
sub t_pu_serversCancelled()
    t_pu_fresh()
    guardedAct(m.server, { do: "servers" })
    t_pu_givePin("Switch Server")
    t_ok(topIs("servers"), "the server list opens")
    t_pu_passOpen("on the server list")
    pop()
    t_pu_annLocked("the server list left")
    ' (Who's watching?'s Servers: the same)
    m.pins = []
    w = t_pu_screen("profiles")
    w.server = Servers_find("abc")
    push(w)
    onWhoChosen({ data: { id: "servers" }, node: w, getData: t_pu_evData, getRoSGNode: t_pu_evNode })
    t_pu_givePin("Who's watching? Servers")
    t_ok(topIs("servers"), "the server list opens from Who's watching?")
    t_pu_passOpen("on that server list")
    t_pu_backHome("that server list left")
    t_pu_annLocked("that server list left")
end sub

' Settings (it asked the parent PIN itself): Switch Server, then Add profile; Back to Settings, Back to Home
sub t_pu_settingsCancelled()
    for each id in ["switch", "addProfile"]
        t_pu_fresh()
        push(t_pu_screen("settings"))
        onSettingsAction({ data: { id: id }, getData: t_pu_evData })
        if id = "switch" then t_ok(topIs("servers"), id + ": the server list opens")
        if id = "addProfile" then t_ok(topIs("signin"), id + ": the sign-in page opens")
        t_pu_passOpen("Settings " + id)
        pop()
        t_ok(topIs("settings"), id + ": Back to Settings")
        t_pu_passOpen("Settings " + id + ", Settings still open")
        pop()
        t_ok(topIs("home"), id + ": Back to Home")
        t_pu_annLocked("Settings " + id + " cancelled")
    end for
end sub

' Committed: Bob's Home (no limit) opens, the lock goes; Ann's again, it comes back
sub t_pu_switchCommitted()
    t_pu_fresh()
    push(t_pu_screen("profiles"))
    chooseProfile(Servers_find("abc"), "u2")
    t_pu_givePin("Bob picked")
    t_ok(topIs("signin"), "Bob's sign-in page opens")
    ' (his sign-in saved: saveSignIn shows his Home)
    showHome(Servers_asUser(Servers_find("abc"), "u2"))
    t_eq(lockServer(), invalid, "Bob's Home: the server list is open")
    t_eq(m.lock, invalid, "no lock")
    showHome(Servers_asUser(Servers_find("abc"), "u1"))
    t_ok(lockServer() <> invalid, "Ann's Home again: locked")
end sub
