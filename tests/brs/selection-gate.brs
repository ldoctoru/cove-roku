' (v1.10.5 SE-04) The profile / server selection of the deployed MainScene, run by
' tests/scripts/v1105-components.test.js: switchProfile, saveSignIn, onValidate and homeSaved are taken from
' build/staging/components/MainScene.brs; the scene around them is stubbed here. showHome is the stub below with
' the deployed showHome's first statement (the gate; the test checks the deployed showHome starts with it).
' Each registry write / flush / undo is refused in turn (brs-mocks writePlan / flushPlan / deletePlan): the
' previous profile and server stay selected (Servers.active, the active key, the saved keys, PrefScope, MainScene's
' server), nothing opens for the new one and the "Couldn't save" note shows, at once, after a later save that
' flushes and after a restart. Controls: nothing refused, the switch goes through.
sub Main()
    t_begin("selection-gate")
    t_case("profile_switch_same_server_refused")
    t_sg_each_fault("switchSame")
    t_case("profile_switch_other_server_refused")
    t_sg_each_fault("switchOther")
    t_case("server_selection_refused")
    t_sg_each_fault("openServer")
    t_case("sign_in_refused")
    t_sg_each_fault("signIn")
    t_case("controls_saved")
    t_sg_controls()
    t_case("other_server_profile_and_active_one_save")
    t_sg_one_save()
    t_case("sign_in_refused_then_back_keeps_home_owner")
    t_sg_each_back("servers")
    t_case("sign_in_refused_from_settings_then_back_keeps_home_owner")
    t_sg_each_back("settings")
    t_case("sign_in_refused_then_retry_saves")
    t_sg_retry()
    t_end()
end sub

' ---- the scene around the extracted subs
sub t_sg_scene()
    m.top = { toast: invalid, dialog: invalid }
    m.global = invalid
    m.homeReady = true
    m.validating = invalid
    m.toastOnHome = invalid
    m.lock = invalid
    m.topId = "profiles"
    m.home = []
    m.validated = []
    m.signIns = []
    m.notices = []
    m.serverLists = 0
    m.server = Servers_find("abc")
    m.signinServer = invalid
    m.signinAttempt = 0
    m.signinScreen = invalid
    m.heldAuth = invalid
    m.users = []
    m.quickConnect = false
    m.themeDirty = false
    m.navPrint = ""
    m.homeStale = false
    m.stack = []
    m.screenSeq = 0
    m.requests = []
    m.acts = []
    m.whoFor = []
    m.screens = { removeChild: t_sg_removeChild }
end sub

sub showHome(server as object)
    ' (the deployed showHome's first statement)
    if not homeSaved(server) then return
    m.home.push(server)
    m.server = server
end sub

sub validate(server as object, homeFirst = false as boolean)
    m.validated.push(server)
end sub


sub showNotice(title as string, text as string)
    m.notices.push(title + ": " + text)
end sub

sub showServers(status as string, asPush = false as boolean)
    m.serverLists = m.serverLists + 1
    m.topId = "servers"
end sub

sub backToHome()
end sub

function topIs(id as string) as boolean
    t = top()
    return t <> invalid and t.screenId = id
end function

' (the screen stack, once a case builds one: the deployed openSignIn pushes on it, the deployed pop takes from it)
function top() as dynamic
    if m.stack.count() > 0 then return m.stack.peek()
    return { screenId: m.topId, uid: -1 }
end function

function isTopScreen(node as dynamic) as boolean
    t = top()
    return t <> invalid and node <> invalid and t.uid = node.uid
end function

function t_sg_screen(id as string) as object
    m.screenSeq = m.screenSeq + 1
    return { screenId: id, uid: m.screenSeq, visible: false, focused: false, setFocus: t_sg_setFocus }
end function

sub t_sg_setFocus(on as boolean)
    m.focused = on
end sub

sub t_sg_removeChild(s as object)
end sub

function newMenu(id as string, title as string, subtitle as string, items as object) as object
    s = t_sg_screen(id)
    s.items = items
    s.status = ""
    return s
end function

sub push(s as object)
    if Util_toText(s.screenId) = "signin" then m.signIns.push(s)
    m.stack.push(s)
end sub

sub request(method as string, server as object, path as string, auth as boolean, body as string, tag as object)
    m.requests.push({ server: server, path: path, tag: tag })
end sub

sub setStatus(id as string, text as string)
    if topIs(id) then top().status = text
end sub

function lockServer() as dynamic
    return invalid
end function

sub detachScreen(s as dynamic)
end sub

sub liveAfterSettings()
end sub

sub syncSideNav()
end sub

' (where the Home actions under test go: they name the server they act for)
sub guardedAct(srv as dynamic, act as object)
    m.acts.push({ server: srv, act: act })
end sub

sub showWho(server as object, status as string, asPush as boolean)
    m.whoFor.push(server)
end sub

function homeOwnerKey(s as dynamic) as string
    if s = invalid then return ""
    return Util_toText(s.id) + "|" + Util_toText(s.userId)
end function

sub openDeepLink(link as object)
end sub

' ---- registry helpers (brs-mocks)
sub t_sg_mock(key as string, value as string)
    CreateObject("roRegistrySection", "__mockFail").write(key, value)
end sub

sub t_sg_noPlans()
    for each op in ["write", "flush", "delete"]
        t_sg_mock(op + "Plan", "")
    end for
    t_sg_mock("writes", "0")
    t_sg_mock("flushes", "0")
end sub

function t_sg_saved(key as string) as string
    return CreateObject("roRegistrySection", "__mockFail").read("saved:Cove:" + key)
end function

function t_sg_log() as string
    return CreateObject("roRegistrySection", "__mockFail").read("log")
end function

' "abc" (Ann u1 active, Bob u2) is the active server; "xyz" (Cara v1 last used, Dan v2) is saved too
function t_sg_origJson() as string
    abc = { id: "abc", name: "My NAS", url: "http://nas:8096", type: "emby", version: "4.8", cur: "u1", users: [{ i: "u1", n: "Ann", t: "tok1", a: "" }, { i: "u2", n: "Bob", t: "tok2", a: "" }] }
    xyz = { id: "xyz", name: "Office", url: "http://office:8096", type: "jellyfin", version: "10.9", cur: "v1", users: [{ i: "v1", n: "Cara", t: "tokv1", a: "" }, { i: "v2", n: "Dan", t: "tokv2", a: "" }] }
    return FormatJson([abc, xyz])
end function

sub t_sg_fresh()
    t_sg_noPlans()
    t_sg_mock("wipe", "1")
    Util_setUndoNotes({})
    Util_writeText("servers", t_sg_origJson())
    Util_writeText("active", "abc")
    PrefScope_sync()
    ' (the account details the sign-in answers hold, already cached: Account.remember writes nothing, so the
    ' planned faults land on the selection's own save)
    Account_remember({ id: "xyz", userId: "v1" }, { Id: "v1", Name: "Cara" })
    Account_remember({ id: "xyz", userId: "v3" }, { Id: "v3", Name: "Eve" })
    t_sg_mock("log", "")
    t_sg_scene()
end sub

' ---- the operations, as the user makes them
sub t_sg_run(op as string)
    if op = "switchSame"
        switchProfile(Servers_find("abc"), "u2")
    else if op = "switchOther"
        switchProfile(Servers_find("xyz"), "v2")
    else if op = "openServer"
        ' (picked on the server list: "Connecting..." replaced the stack, the sign-in check answers 200)
        m.homeReady = false
        m.topId = "connecting"
        m.server = Servers_find("xyz")
        onValidate({ code: 200, json: { Id: "v1", Name: "Cara" }, tag: { kind: "validate", serverId: "xyz", userId: "v1" } })
    else if op = "signIn"
        ' (a new profile signs in on xyz from the start: no Home, the deployed openSignIn opens the page)
        t_sg_noHome()
        openSignIn(Servers_find("xyz"), "")
        t_sg_signInAs("Eve", "v3", "tokv3")
    end if
end sub

' The registry writes each operation makes (another server: the active key and the list together)
function t_sg_writes(op as string) as integer
    if op = "switchOther" or op = "signIn" then return 2
    return 1
end function

function t_sg_rep(item as string, n as integer) as string
    out = []
    for i = 1 to n
        out.push(item)
    end for
    return out.join(",")
end function

' Every way a save of n writes can fail (the write, the flush, the flush and its undo: the rollback)
function t_sg_faults(n as integer) as object
    out = []
    for k = 1 to n
        okBefore = t_sg_rep("ok", k - 1)
        if okBefore <> "" then okBefore = okBefore + ","
        out.push({ name: "write " + k.toStr() + " refused", w: okBefore + "fail", f: "", d: "" })
        if k > 1 then out.push({ name: "write " + k.toStr() + " refused, its undo refused", w: okBefore + "fail," + t_sg_rep("fail", k - 1), f: "", d: "" })
    end for
    out.push({ name: "flush refused", w: "", f: "fail", d: "" })
    out.push({ name: "flush and the undo's flush refused", w: "", f: "fail,fail", d: "" })
    out.push({ name: "flush refused, every undo refused", w: t_sg_rep("ok", n) + "," + t_sg_rep("fail", n), f: "fail", d: t_sg_rep("fail", n) })
    if n = 2
        out.push({ name: "flush refused, the second key's undo refused", w: "ok,ok,ok,fail", f: "fail", d: "" })
        out.push({ name: "flush refused, the first key's undo refused", w: "ok,ok,fail,ok", f: "fail", d: "" })
    end if
    return out
end function

' The previous selection: Ann on abc, as shown, read, saved and in the preferences
sub t_sg_previous(what as string)
    a = Servers_active()
    t_ok(a <> invalid, what + ": an active server")
    if a = invalid then return
    t_eq(Util_toText(a.id), "abc", what + ": abc still the active server")
    t_eq(Util_toText(a.userId), "u1", what + ": Ann still the active profile")
    t_eq(Util_readText("active"), "abc", what + ": the active key reads abc")
    t_eq(PrefScope_current(), "u1", what + ": the settings still Ann's")
    x = Servers_find("xyz")
    t_eq(Util_toText(x.userId), "v1", what + ": xyz's last profile still Cara")
    t_eq(Servers_profiles(x).count(), 2, what + ": no profile added on xyz")
    t_eq(t_sg_saved("servers"), t_sg_origJson(), what + ": saved servers unchanged")
    t_eq(t_sg_saved("active"), "abc", what + ": saved active server unchanged")
end sub

sub t_sg_refused(op as string, fault as object)
    t_sg_fresh()
    t_sg_mock("writePlan", fault.w)
    t_sg_mock("flushPlan", fault.f)
    t_sg_mock("deletePlan", fault.d)
    t_sg_run(op)
    t_sg_noPlans()
    what = op + " (" + fault.name + ")"
    ' (nothing opens for the new selection)
    t_eq(m.home.count(), 0, what + ": no Home")
    t_eq(m.validated.count(), 0, what + ": the new profile isn't opened")
    if op <> "signIn" then t_eq(m.signIns.count(), 0, what + ": no sign-in page for it")
    t_eq(m.toastOnHome, invalid, what + ": no Switched-to toast waiting")
    t_eq(m.notices.count(), 1, what + ": one note")
    if m.notices.count() = 1 then t_ok(m.notices[0].instr(Servers_saveFailedNote()) > 0, what + ": the Couldn't save note: " + m.notices[0])
    t_ok(m.server <> invalid, what + ": MainScene keeps a server")
    if op = "signIn"
        ' (the sign-in page stays on xyz; the token of the sign-in that wasn't saved isn't kept anywhere)
        pending = Util_field(m, "signinServer")
        t_ok(Util_isAA(pending), what + ": the sign-in page keeps its server")
        if not Util_isAA(pending) then pending = {}
        t_eq(Util_toText(pending.id), "xyz", what + ": the sign-in page's server")
        t_eq(Util_toText(pending.token), "tokv1", what + ": not the new sign-in's token")
        t_eq(Util_toText(m.server.token), "tokv1", what + ": MainScene's server hasn't the new sign-in's token")
        t_ok(topIs("signin"), what + ": still on the sign-in page")
    else
        t_eq(homeOwnerKey(m.server), "abc|u1", what + ": MainScene's server is the previous selection")
    end if
    if op = "openServer" then t_eq(m.serverLists, 1, what + ": back on the server list")
    t_sg_previous(what + ", at once")
    ' (an unrelated setting saved later: its flush must not save the refused selection with it)
    t_ok(Util_writeText("probe", "1"), what + ": a later save goes through")
    t_eq(t_sg_saved("probe"), "1", what + ": and is saved")
    t_sg_previous(what + ", after a later save")
    t_sg_mock("restart", "1")
    Util_setUndoNotes({})
    t_sg_previous(what + ", after a restart")
end sub

sub t_sg_each_fault(op as string)
    for each fault in t_sg_faults(t_sg_writes(op))
        t_sg_refused(op, fault)
    end for
end sub

sub t_sg_restart()
    t_sg_mock("restart", "1")
    Util_setUndoNotes({})
end sub

' Nothing refused: each selection goes through, at once and after a restart
sub t_sg_controls()
    t_sg_fresh()
    t_sg_run("switchSame")
    t_eq(m.notices.count(), 0, "same server: no note")
    t_eq(m.validated.count(), 1, "same server: Bob's sign-in checked")
    if m.validated.count() = 1 then t_eq(homeOwnerKey(m.validated[0]), "abc|u2", "same server: as Bob")
    t_ok(m.toastOnHome <> invalid, "same server: the Switched-to toast waits for Home")
    t_sg_restart()
    t_eq(homeOwnerKey(Servers_active()), "abc|u2", "same server: Bob after a restart")
    t_eq(PrefScope_current(), "u2", "same server: Bob's settings")

    t_sg_fresh()
    t_sg_run("switchOther")
    t_eq(m.notices.count(), 0, "other server: no note")
    t_eq(m.validated.count(), 1, "other server: Dan's sign-in checked")
    if m.validated.count() = 1 then t_eq(homeOwnerKey(m.validated[0]), "xyz|v2", "other server: as Dan")
    t_sg_restart()
    t_eq(homeOwnerKey(Servers_active()), "xyz|v2", "other server: xyz and Dan after a restart")

    t_sg_fresh()
    t_sg_run("openServer")
    t_eq(m.notices.count(), 0, "server picked: no note")
    t_eq(m.home.count(), 1, "server picked: its Home opens")
    t_eq(homeOwnerKey(m.server), "xyz|v1", "server picked: MainScene on xyz")
    t_eq(t_sg_saved("active"), "xyz", "server picked: saved as the active one")
    t_sg_restart()
    t_eq(homeOwnerKey(Servers_active()), "xyz|v1", "server picked: xyz after a restart")

    t_sg_fresh()
    t_sg_run("signIn")
    t_eq(m.notices.count(), 0, "signed in: no note")
    t_eq(m.home.count(), 1, "signed in: Home opens")
    t_eq(homeOwnerKey(m.server), "xyz|v3", "signed in: MainScene on the new profile")
    t_eq(Util_toText(m.server.token), "tokv3", "signed in: with its token")
    t_sg_restart()
    a = Servers_active()
    t_eq(homeOwnerKey(a), "xyz|v3", "signed in: xyz and Eve after a restart")
    if a <> invalid then t_eq(Util_toText(a.token), "tokv3", "signed in: her token saved")
    t_sg_fresh()
end sub

' The profile and the active server change together: one save (both keys written, one flush)
sub t_sg_one_save()
    t_sg_fresh()
    t_sg_run("switchOther")
    t_eq(t_sg_log().left(39), "write:active:ok write:servers:ok flush:", "another server's profile: both keys, then one flush")
    t_sg_fresh()
    t_sg_run("signIn")
    t_eq(t_sg_log().left(39), "write:active:ok write:servers:ok flush:", "a sign-in on another server: both keys, then one flush")
    t_sg_fresh()
    t_sg_run("switchSame")
    t_eq(t_sg_log().instr("write:active"), -1, "the same server: the active key isn't written")
    t_sg_fresh()
end sub

' ---- (v1.10.5 SE-04 round 2) a refused sign-in save, then Back to the Home under it
sub t_sg_noHome()
    ' (the first sign-in: the stack starts at the server list, nothing is on Home)
    m.homeReady = false
    m.server = invalid
    m.stack = [t_sg_screen("servers")]
end sub

' The sign-in sent as the user, then its answer (200 with a token): the deployed signIn → onSignIn → signedIn →
' saveSignIn, with the attempt the request was tagged with
sub t_sg_signInAs(name as string, uid as string, token as string)
    signIn(name, "pw")
    t_ok(m.requests.count() > 0, "the sign-in was sent")
    if m.requests.count() = 0 then return
    rq = m.requests.peek()
    t_eq(Util_toText(rq.tag.kind), "signin", "the last request is the sign-in")
    t_eq(Util_toText(rq.server.id), "xyz", "the sign-in goes to the sign-in page's server")
    onSignIn({ code: 200, json: { AccessToken: token, User: { Id: uid, Name: name } }, tag: rq.tag })
end sub

' Ann on abc is on Home (committed), under the server list (Settings → Switch Server) or Settings (Connect);
' a new profile's sign-in on xyz is refused (each fault); Back to Home; Home's actions: abc and Ann.
sub t_sg_back_refused(via as string, fault as object)
    t_sg_fresh()
    m.homeReady = true
    m.server = Servers_find("abc")
    home = t_sg_screen("home")
    m.stack = [home, t_sg_screen(via)]
    if via = "settings" then m.themeDirty = true
    openSignIn(Servers_find("xyz"), "")
    what = via + " (" + fault.name + ")"
    t_ok(topIs("signin"), what + ": the sign-in page is on top")
    t_sg_mock("writePlan", fault.w)
    t_sg_mock("flushPlan", fault.f)
    t_sg_mock("deletePlan", fault.d)
    t_sg_signInAs("Eve", "v3", "tokv3")
    t_sg_noPlans()
    t_eq(m.notices.count(), 1, what + ": the Couldn't save note")
    t_eq(m.home.count(), 0, what + ": no Home for the refused sign-in")
    t_eq(homeOwnerKey(m.server), "abc|u1", what + ": while the sign-in is open, Home is still Ann's on abc")
    ' (Back from the sign-in page, then Back from the list / Settings: the deployed pop)
    pop()
    pop()
    if via = "settings"
        ' (Settings closed with a change: Home rebuilt for the server on Home, the committed one)
        t_eq(m.home.count(), 1, what + ": Home rebuilt when Settings closes")
        if m.home.count() = 1 then t_eq(homeOwnerKey(m.home[0]), "abc|u1", what + ": the rebuilt Home is Ann's on abc")
        t_sg_previous(what + ", after Settings closed")
        return
    end if
    t_ok(topIs("home") and home.focused, what + ": back on the previous Home")
    ' (the real Home action dispatch: Switch Server, Sign Out and the profile entry name their server)
    for each id in ["switch", "signout", "profile"]
        onHomeAction({ data: { id: id }, node: home, getData: t_sg_evData, getRoSGNode: t_sg_evNode })
    end for
    t_eq(m.acts.count(), 2, what + ": Switch Server and Sign Out dispatched")
    for each a in m.acts
        t_eq(homeOwnerKey(a.server), "abc|u1", what + ": Home's " + Util_toText(a.act.do) + " acts for Ann on abc")
        if a.server <> invalid then t_eq(Util_toText(a.server.token), "tok1", what + ": with Ann's token")
    end for
    t_eq(m.whoFor.count(), 1, what + ": Who's watching? opened")
    if m.whoFor.count() = 1 then t_eq(Util_toText(m.whoFor[0].id), "abc", what + ": for abc")
    t_sg_previous(what + ", after Back")
end sub

function t_sg_evData() as object
    return m.data
end function

function t_sg_evNode() as object
    return m.node
end function

sub t_sg_each_back(via as string)
    for each fault in t_sg_faults(2)
        t_sg_back_refused(via, fault)
    end for
end sub

' Refused once, then tried again on the same page with the registry saving: Eve's Home on xyz opens
sub t_sg_retry()
    t_sg_fresh()
    m.homeReady = true
    m.server = Servers_find("abc")
    m.stack = [t_sg_screen("home"), t_sg_screen("servers")]
    openSignIn(Servers_find("xyz"), "")
    t_sg_mock("flushPlan", "fail")
    t_sg_signInAs("Eve", "v3", "tokv3")
    t_sg_noPlans()
    t_eq(m.home.count(), 0, "retry: the refused try opens nothing")
    t_eq(homeOwnerKey(m.server), "abc|u1", "retry: Ann's Home is still the owner")
    t_sg_signInAs("Eve", "v3", "tokv3")
    t_eq(m.home.count(), 1, "retry: the second try opens Home")
    if m.home.count() = 1 then t_eq(homeOwnerKey(m.home[0]), "xyz|v3", "retry: Eve's Home on xyz")
    t_eq(homeOwnerKey(m.server), "xyz|v3", "retry: MainScene on Eve's profile")
    t_sg_restart()
    t_eq(homeOwnerKey(Servers_active()), "xyz|v3", "retry: xyz and Eve after a restart")
    t_sg_fresh()
end sub
