' (v1.10.3 SE-01) The address-move flow of the deployed MainScene, run by tests/scripts/address-move.test.js:
' addProbed, askAddressMove, onMoveButton, onMoveCheck, moveSignOut, probeStatus and request are taken from
' build/staging/components/MainScene.brs (request renamed t_realRequest); the scene around them is stubbed
' here. Every request goes through the real request() into a stand-in ApiTask, so the test reads what would
' be sent: the url, the headers and withToken.
' (v1.10.3 SE-01) Also the sign-in answers (signIn, onSignIn, signedIn, saveHeldSignIn, saveSignIn, the Quick
' Connect start / result, newSignInAttempt, signInCurrent): an answer from before a move, or from an earlier
' attempt, changes nothing.
' (v1.10.3 SE-01, round 5) Also the Quick Connect code / error / result observers (qcEventCurrent,
' showSignInItems): a late event from a task stopped with Back, or started from a closed sign-in screen, shows
' nothing on the sign-in screen opened again and leaves the Quick Connect running there alone.
' (v1.10.3 SE-04, round 5) Also signOut (run as t_realSignOut; runAct's acts keep the stub): the last
' profile's sign-out with one registry write or flush refused keeps the profile and the active server, sends
' no logout and shows no success. (v1.10.4) The profile's removal and the active server are one save; with the
' undo refused too, both still read and stay saved as before, also after a later save.
' (v1.10.3 SE-01, round 4) Also openSignIn, onPinResult, runAct and heldSignInDue: an answer sent from a sign-in
' screen closed with Back (sign-in opened again at the same address, nothing sent) changes nothing, and a parent
' PIN counts only for the exact sign-in held now, checked before it lifts the lock.
sub Main()
    t_begin("address-move")
    t_case("same_profile_reauthentication")
    t_auth_checks()
    t_case("confirm_sends_tokenless_identity_check")
    t_discovery_ports()
    t_move_confirm_matching_id()
    t_case("confirm_answer_without_id_is_rejected")
    t_move_confirm_answer_without_id()
    t_case("cancel_sends_nothing")
    t_move_cancel()
    t_case("refused_flush_keeps_old_address")
    t_move_save_fails("flushes")
    t_case("refused_write_keeps_old_address")
    t_move_save_fails("writes")
    t_case("plain_move_not_opened_when_not_saved")
    t_move_plain_save_fails()
    t_case("stale_signin_answer_after_move_ignored")
    t_signin_stale_after_move()
    t_case("superseded_signin_attempt_ignored")
    t_incomplete_auth()
    t_signin_superseded_attempt()
    t_case("held_signin_dropped_after_move")
    t_signin_held_after_move()
    t_case("stale_quick_connect_result_ignored")
    t_signin_quick_connect_after_move()
    t_case("removed_while_checking_not_readded")
    t_move_removed_while_checking()
    t_case("sessions_changed_while_checking")
    t_move_sessions_changed_while_checking()
    t_case("moved_elsewhere_while_checking")
    t_move_moved_elsewhere_while_checking()
    t_case("earlier_check_ignored")
    t_move_earlier_check_ignored()
    t_case("check_answered_on_another_screen_ignored")
    t_move_check_on_another_screen()
    t_case("refused_undo_keeps_old_address")
    t_move_undo_refused()
    t_case("signin_reopened_same_address_old_answer_ignored")
    t_signin_reopened_same_address()
    t_case("stale_pin_answer_leaves_lock_and_account")
    t_signin_stale_pin()
    t_case("matching_pin_answer_signs_in")
    t_signin_matching_pin()
    t_case("late_quick_connect_events_after_reopen_ignored")
    t_signin_qc_reopened()
    t_case("current_quick_connect_events_shown")
    t_signin_qc_current()
    t_case("last_profile_sign_out_saved")
    t_so_last_saved()
    t_case("last_profile_sign_out_single_refusal_keeps_all")
    t_so_last_refused()
    t_end()
end sub

' ---- the scene around the extracted subs
sub t_scene()
    m.top = { dialog: invalid }
    m.pending = []
    m.sent = []
    m.status = []
    m.opened = []
    m.probeGen = 7
    m.moveSeq = 0
    m.topId = "address"
    m.server = invalid
    ' (v1.10.5 SE-04) the sign-in page's server (openSignIn), apart from the one on Home; no Home in these cases
    m.signinServer = invalid
    m.homeReady = false
    m.moveAsk = invalid
    m.moveCheck = invalid
    m.signinStatus = []
    m.screens = { address: t_screen("address"), servers: t_screen("servers"), signin: t_screen("signin") }
    m.home = []
    m.guarded = []
    m.lock = invalid
    m.lockPass = false
    m.lockSrv = invalid
    m.heldAuth = invalid
    m.signinAttempt = 0
    m.signinScreen = invalid
    m.users = []
    m.quickConnect = false
    m.acts = []
    m.qcAttempt = invalid
    m.qcTask = invalid
    m.notices = []
    m.serverMsgs = []
end sub

sub request(method as string, server as object, path as string, withToken as boolean, body as string, tag as object)
    t_realRequest(method, server, path, withToken, body, tag)
    m.sent.push({ method: method, path: path, withToken: withToken, task: m.pending[m.pending.count() - 1].request })
end sub

sub closeDialog()
    m.top.dialog = invalid
end sub

function topIs(id as string) as boolean
    return m.topId = id
end function

sub setStatus(id as string, text as string)
    if id = "address" then m.status.push(text)
    if id = "signin" then m.signinStatus.push(text)
end sub

' (the screen on top: a stand-in node per screen id; a test replaces one to reopen that screen)
function top() as dynamic
    return m.screens[m.topId]
end function

function t_screen(id as string) as object
    s = CreateObject("roSGNode", "Screen")
    s.screenId = id
    return s
end function

sub showHome(server as object)
    m.home.push(server)
    ' (v1.10.6 the deployed showHome's lock statement: the lock follows the new Home)
    lockCommitted(server)
end sub

function lockServer() as dynamic
    return m.lockSrv
end function

' (as the real one: a PIN asked while the list is locked lifts the lock when given, act.unlock; the PIN's
' answer is handed to onPinResult by the test)
sub guardedAct(srv as dynamic, act as object)
    if lockServer() <> invalid then act.unlock = true
    m.guarded.push(act)
end sub

sub askTextLater(purpose as string, title as string, message as string, text as string, secure as boolean)
end sub

' (openSignIn's screens: a new stand-in node each time, pushed on top)
function newMenu(id as string, title as string, line as string, items as object) as object
    m.menuLine = line
    return t_screen(id)
end function

sub push(sc as object)
    m.screens[sc.screenId] = sc
    m.topId = sc.screenId
end sub

sub showServers(status as string, homeBack = false as boolean)
    m.topId = "servers"
    if m.serverMsgs <> invalid then m.serverMsgs.push(status)
end sub

sub showNotice(title as string, text as string)
    m.notices.push(title + ": " + text)
end sub

sub afterSignOut(server as object, msg as string)
    m.serverMsgs.push("who: " + msg)
end sub

' (runAct's other acts: recorded, not run)
sub listPick(id as string)
    m.acts.push("listPick")
end sub

sub askRemove(serverId as string)
    m.acts.push("askRemove")
end sub

sub switchProfile(srv as object, userId as string)
    m.acts.push("switchProfile")
end sub

sub signOut()
    m.acts.push("signOut")
end sub

sub openServer(server as dynamic)
    m.opened.push(server)
end sub

sub onDialogClosed()
end sub

sub onResponse()
end sub

' ---- helpers
sub t_mv_clear()
    sec = CreateObject("roRegistrySection", "Cove")
    for each k in sec.getKeyList()
        sec.delete(k)
    end for
    ' (v1.10.4 SE-04: and the keys noted for this session)
    Util_setUndoNotes({})
end sub

sub t_mv_switch(key as string, isOn as boolean)
    v = "0"
    if isOn then v = "1"
    CreateObject("roRegistrySection", "__mockFail").write(key, v)
end sub

sub t_mv_saved(withTokens as boolean)
    t1 = ""
    t2 = ""
    if withTokens
        t1 = "tok1"
        t2 = "tok2"
    end if
    t_mv_clear()
    Util_writeText("servers", FormatJson([{ id: "abc", name: "My NAS", url: "http://nas:8096", type: "emby", version: "4.8", cur: "u1", users: [{ i: "u1", n: "Ann", t: t1, a: "", p: "salthash" }, { i: "u2", n: "Bob", t: t2, a: "" }] }]))
end sub

' The server as onProbe builds it: the saved record (its token on top) with the new address
function t_mv_probed() as object
    srv = Servers_find("abc")
    srv.url = "https://nas.example.com"
    srv.version = "4.9"
    return srv
end function

' Asks, then presses a button of the dialog (0 Cancel, 1 Use New Address)
sub t_mv_ask_and_press(button as integer)
    addProbed(t_mv_probed())
    d = m.top.dialog
    t_ok(d <> invalid, "the move is asked about first")
    t_eq(m.sent.count(), 0, "nothing sent before the answer")
    if d = invalid then return
    t_eq(d.buttons, ["Cancel", "Use New Address"], "the dialog's buttons")
    ' (outside a component the interpreter's observers don't fire: the press is handed to onMoveButton here,
    ' as its observer does; the JS test checks that askAddressMove wires the two)
    d.buttonSelected = button
    onMoveButton()
    t_ok(m.top.dialog = invalid, "the dialog closed")
end sub

sub t_mv_no_token_in(rq as object, what as string)
    text = FormatJson(rq.task)
    for each tok in ["tok1", "tok2"]
        t_eq(text.instr(tok), -1, what + ": no saved token " + tok + " in the url or headers")
    end for
    t_eq(text.instr("Token="), -1, what + ": no Token= field")
    t_ok(not rq.task.headers.doesExist("X-Emby-Token"), what + ": no X-Emby-Token")
end sub

sub t_mv_kept_original(what as string)
    s = Servers_find("abc")
    t_eq(s.url, "http://nas:8096", what + ": the saved address kept")
    t_eq(Servers_profiles(s).count(), 2, what + ": both profiles kept")
    t_eq(Servers_userOf(s, "u1").t, "tok1", what + ": Ann's sign-in kept")
    t_eq(Servers_userOf(s, "u2").t, "tok2", what + ": Bob's sign-in kept")
    t_eq(s.userId, "u1", what + ": the active profile kept")
    t_eq(Servers_pinOf(s, "u1"), "salthash", what + ": the PIN kept")
end sub

function t_mv_identity_check() as dynamic
    t_eq(m.sent.count(), 1, "one request: the identity check")
    if m.sent.count() <> 1 then return invalid
    rq = m.sent[0]
    t_eq(rq.method, "GET", "check: GET")
    t_eq(rq.path, "/System/Info/Public", "check: the public identity path")
    t_ok(not rq.withToken, "check: asked without a token")
    t_eq(rq.task.url, "https://nas.example.com/System/Info/Public", "check: at the new address")
    t_eq(Util_originOf(rq.task.url), "https://nas.example.com:443", "check: the new origin")
    t_eq(rq.task.tag.kind, "moveCheck", "check: tagged moveCheck")
    t_eq(rq.task.tag.serverId, "abc", "check: for the saved server")
    t_mv_no_token_in(rq, "check")
    return rq
end function

' ---- cases
sub t_move_confirm_matching_id()
    t_scene()
    t_mv_saved(true)
    m.server = Servers_find("abc")
    t_mv_ask_and_press(1)
    rq = t_mv_identity_check()
    if rq = invalid then return
    t_mv_kept_original("while checking")
    onMoveCheck({ code: 200, json: { Id: "abc", ServerName: "NAS" }, tag: rq.task.tag })
    logouts = []
    for i = 1 to m.sent.count() - 1
        logouts.push(m.sent[i])
    end for
    t_eq(logouts.count(), 2, "a logout for each old sign-in")
    toks = []
    for each lo in logouts
        t_eq(lo.method, "POST", "logout: POST")
        t_eq(lo.path, "/Sessions/Logout", "logout: the logout path")
        t_ok(lo.withToken, "logout: with the old token")
        t_eq(lo.task.url, "http://nas:8096/Sessions/Logout", "logout: only to the old address")
        t_eq(Util_originOf(lo.task.url), Util_originOf("http://nas:8096"), "logout: the old origin")
        text = FormatJson(lo.task.headers)
        if text.instr("tok1") >= 0 then toks.push("tok1")
        if text.instr("tok2") >= 0 then toks.push("tok2")
        t_eq(lo.task.url.instr("nas.example.com"), -1, "logout: never to the new address")
    end for
    toks.sort()
    t_eq(toks, ["tok1", "tok2"], "logouts carry the old tokens, one each")
    s = Servers_find("abc")
    t_eq(s.url, "https://nas.example.com", "saved at the new address")
    t_eq(Servers_sessions(s).count(), 0, "with no token")
    t_eq(s.token, "", "and no active token")
    t_eq(Servers_profiles(s).count(), 2, "both profiles stay to sign in again")
    text = Util_readText("servers")
    t_eq(text.instr("tok1"), -1, "old token 1 gone from storage")
    t_eq(text.instr("tok2"), -1, "old token 2 gone from storage")
    t_ok(m.server = invalid, "the server on Home is let go")
    t_eq(m.opened.count(), 1, "the moved server opened")
    if m.opened.count() = 1 then t_eq(m.opened[0].url, "https://nas.example.com", "at the new address")
end sub

sub t_move_confirm_answer_without_id()
    t_scene()
    t_mv_saved(true)
    t_mv_ask_and_press(1)
    rq = t_mv_identity_check()
    if rq = invalid then return
    onMoveCheck({ code: 200, json: { ServerName: "NAS" }, tag: rq.task.tag })
    t_eq(m.sent.count(), 1, "rejected: no logout")
    t_eq(m.opened.count(), 0, "rejected: nothing opened")
    t_eq(m.status.peek(), "The server at https://nas.example.com:443 didn't answer as My NAS, so the saved address was kept.", "rejected: said so")
    t_mv_kept_original("rejected")
end sub

sub t_move_cancel()
    t_scene()
    t_mv_saved(true)
    before = Util_readText("servers")
    t_mv_ask_and_press(0)
    t_eq(m.sent.count(), 0, "cancel: no move check, no logout")
    t_eq(m.pending.count(), 0, "cancel: no task started")
    t_eq(m.opened.count(), 0, "cancel: nothing opened")
    t_ok(m.moveCheck = invalid, "cancel: no check waiting")
    t_eq(m.status.peek(), "Kept the saved address of My NAS.", "cancel: said so")
    t_eq(Util_readText("servers"), before, "cancel: storage unchanged")
    t_mv_kept_original("cancel")
end sub

sub t_move_save_fails(how as string)
    t_scene()
    t_mv_saved(true)
    before = Util_readText("servers")
    home = Servers_find("abc")
    m.server = home
    t_mv_ask_and_press(1)
    rq = t_mv_identity_check()
    if rq = invalid then return
    t_mv_switch(how, true)
    onMoveCheck({ code: 200, json: { Id: "abc" }, tag: rq.task.tag })
    t_mv_switch(how, false)
    t_eq(m.sent.count(), 1, how + ": no logout sent")
    t_eq(m.opened.count(), 0, how + ": nothing opened")
    t_eq(m.status.peek(), "Couldn't save the new address of My NAS. The saved address was kept.", how + ": the error shown")
    t_eq(Util_readText("servers"), before, how + ": storage unchanged")
    t_ok(m.server <> invalid, how + ": the server on Home kept")
    if m.server <> invalid then t_eq(m.server.token, "tok1", how + ": with its sign-in")
    t_mv_kept_original(how)
end sub

sub t_move_plain_save_fails()
    t_scene()
    t_mv_saved(false)
    t_mv_switch("flushes", true)
    srv = t_mv_probed()
    addProbed(srv)
    t_mv_switch("flushes", false)
    t_ok(m.top.dialog = invalid, "no sign-in to protect: not asked")
    t_eq(m.opened.count(), 0, "not opened when the save failed")
    t_eq(m.status.peek(), "Couldn't save the new address of My NAS. The saved address was kept.", "the error shown")
    t_eq(Servers_find("abc").url, "http://nas:8096", "the saved address kept")
    addProbed(t_mv_probed())
    t_eq(m.opened.count(), 1, "saved: opened")
    t_eq(Servers_find("abc").url, "https://nas.example.com", "saved: at the new address")
end sub

' ---- (v1.10.3 SE-01) sign-in answers bound to their attempt and to the origin it went to
function t_si_auth(token as string, userId as string) as object
    return { AccessToken: token, User: { Id: userId, Name: "Ann", PrimaryImageTag: "" } }
end function

' A password sign-in from the sign-in screen of the open server: the tag of the request sent
function t_si_send() as object
    m.topId = "signin"
    ' (the sign-in page is the open server's, as openSignIn leaves it)
    m.signinServer = m.server
    n = m.sent.count()
    signIn("Ann", "pw")
    t_eq(m.sent.count(), n + 1, "the sign-in request sent")
    rq = m.sent.peek()
    t_eq(rq.path, "/Users/AuthenticateByName", "sign-in: the password path")
    return rq.task.tag
end function

' The open server confirmed at https://nas.example.com meanwhile, then its sign-in screen there
sub t_si_move()
    m.topId = "address"
    m.sent = []
    t_mv_ask_and_press(1)
    rq = t_mv_identity_check()
    if rq = invalid then return
    onMoveCheck({ code: 200, json: { Id: "abc" }, tag: rq.task.tag })
    m.server = Servers_find("abc")
    m.signinServer = m.server
    t_eq(m.server.url, "https://nas.example.com", "moved meanwhile")
    m.topId = "signin"
end sub

' Nothing of a dropped answer shows: no Home, no token saved or on the open server, no status, nothing held
sub t_si_nothing_changed(before as string, statusCount as integer, what as string)
    t_eq(m.home.count(), 0, what + ": Home not opened")
    t_eq(Util_readText("servers"), before, what + ": storage unchanged")
    t_eq(Util_toText(m.server.token), "", what + ": no token on the open server")
    t_eq(m.server.url, "https://nas.example.com", what + ": the open server stays at the new address")
    t_eq(m.signinStatus.count(), statusCount, what + ": the sign-in screen unchanged")
    t_ok(m.heldAuth = invalid, what + ": nothing held for a PIN")
    t_eq(m.guarded.count(), 0, what + ": no PIN asked")
end sub

sub t_signin_stale_after_move()
    t_scene()
    t_mv_saved(true)
    m.server = Servers_find("abc")
    tag = t_si_send()
    t_eq(Util_toText(Util_field(tag.attempt, "origin")), Util_originOf("http://nas:8096"), "the attempt carries the origin it went to")
    t_si_move()
    before = Util_readText("servers")
    statusCount = m.signinStatus.count()
    onSignIn({ code: 200, json: t_si_auth("stale", "u1"), tag: tag })
    t_si_nothing_changed(before, statusCount, "a token from the old address")
    t_eq(Util_readText("servers").instr("stale"), -1, "the old address's token never saved")
    onSignIn({ code: 401, tag: tag })
    t_si_nothing_changed(before, statusCount, "a refusal from the old address")
    ' (a sign-in at the new address works as before)
    tag2 = t_si_send()
    t_eq(Util_toText(Util_field(tag2.attempt, "origin")), Util_originOf("https://nas.example.com"), "the new attempt: the new origin")
    onSignIn({ code: 200, json: t_si_auth("fresh", "u1"), tag: tag2 })
    t_eq(m.home.count(), 1, "fresh sign-in: Home opened")
    s = Servers_find("abc")
    t_eq(s.token, "fresh", "fresh sign-in: saved")
    t_eq(s.url, "https://nas.example.com", "fresh sign-in: at the new address")
    t_eq(Servers_sessions(s).count(), 1, "fresh sign-in: one profile signed in")
end sub

sub t_signin_superseded_attempt()
    t_scene()
    t_mv_saved(false)
    m.server = Servers_find("abc")
    first = t_si_send()
    second = t_si_send()
    before = Util_readText("servers")
    statusCount = m.signinStatus.count()
    onSignIn({ code: 200, json: t_si_auth("first", "u1"), tag: first })
    t_eq(m.home.count(), 0, "an earlier attempt's answer: Home not opened")
    t_eq(Util_readText("servers"), before, "an earlier attempt's answer: nothing saved")
    t_eq(m.signinStatus.count(), statusCount, "an earlier attempt's answer: no status")
    onSignIn({ code: 200, json: t_si_auth("second", "u1"), tag: second })
    t_eq(m.home.count(), 1, "the latest attempt: Home opened")
    t_eq(Servers_find("abc").token, "second", "the latest attempt's token saved")
end sub

sub t_signin_held_after_move()
    t_scene()
    t_mv_saved(true)
    ' (a limited profile is active: signing in as someone else waits for a parent PIN)
    m.server = Servers_find("abc")
    m.lock = { serverId: "abc", userId: "u2" }
    m.lockSrv = m.server
    tag = t_si_send()
    onSignIn({ code: 200, json: t_si_auth("held", "u1"), tag: tag })
    t_ok(m.heldAuth <> invalid, "held for a parent PIN")
    t_eq(m.guarded.count(), 1, "the PIN asked")
    t_eq(m.home.count(), 0, "not signed in yet")
    m.guarded = []
    t_si_move()
    before = Util_readText("servers")
    statusCount = m.signinStatus.count()
    ' (the parent PIN given after the move)
    saveHeldSignIn()
    t_si_nothing_changed(before, statusCount, "a held sign-in from the old address")
    t_eq(Util_readText("servers").instr("held"), -1, "the held token never saved")
    ' (held and given without a move: saved as before)
    tag2 = t_si_send()
    onSignIn({ code: 200, json: t_si_auth("held2", "u1"), tag: tag2 })
    t_ok(m.heldAuth <> invalid, "held again at the new address")
    saveHeldSignIn()
    t_eq(m.home.count(), 1, "PIN given: Home opened")
    t_eq(Servers_find("abc").token, "held2", "PIN given: saved")
end sub

sub t_signin_quick_connect_after_move()
    t_scene()
    t_mv_saved(true)
    m.server = Servers_find("abc")
    m.signinServer = m.server
    m.topId = "signin"
    startQuickConnect()
    t_ok(m.qcTask <> invalid, "Quick Connect started")
    if m.qcTask = invalid then return
    task = m.qcTask
    t_si_move()
    m.qcTask = task
    before = Util_readText("servers")
    statusCount = m.signinStatus.count()
    task.result = t_si_auth("stale", "u1")
    onQcResult(t_qc_ev(task, task.result))
    t_si_nothing_changed(before, statusCount, "a Quick Connect result from the old address")
    t_ok(m.qcTask = invalid, "the old Quick Connect stopped")
    ' (Quick Connect at the new address works as before)
    startQuickConnect()
    m.qcTask.result = t_si_auth("fresh", "u1")
    onQcResult(t_qc_ev(m.qcTask, m.qcTask.result))
    t_eq(m.home.count(), 1, "Quick Connect at the new address: Home opened")
    t_eq(Servers_find("abc").token, "fresh", "Quick Connect at the new address: saved")
end sub

' ---- (v1.10.3 SE-01) the move check's answer: its own flow only, against the saved record as it is then
' (nothing sent after the identity check, nothing opened)
sub t_mv_nothing_moved(what as string)
    t_eq(m.sent.count(), 1, what + ": no logout sent")
    t_eq(m.opened.count(), 0, what + ": nothing opened")
end sub

sub t_move_removed_while_checking()
    t_scene()
    t_mv_saved(true)
    t_mv_ask_and_press(1)
    rq = t_mv_identity_check()
    if rq = invalid then return
    t_ok(Servers_remove("abc"), "removed while the check runs")
    onMoveCheck({ code: 200, json: { Id: "abc" }, tag: rq.task.tag })
    t_ok(Servers_find("abc") = invalid, "the removed server is not saved again")
    t_eq(Util_readText("servers"), "[]", "storage keeps the removal")
    t_mv_nothing_moved("removed")
end sub

sub t_move_sessions_changed_while_checking()
    t_scene()
    t_mv_saved(true)
    t_mv_ask_and_press(1)
    rq = t_mv_identity_check()
    if rq = invalid then return
    ' (meanwhile Bob signs out and Ann signs in again: a new token)
    t_ok(Servers_removeUser("abc", "u2"), "Bob signed out meanwhile")
    t_ok(Servers_setUserField("abc", "u1", "t", "tok1b"), "Ann's new sign-in meanwhile")
    onMoveCheck({ code: 200, json: { Id: "abc" }, tag: rq.task.tag })
    t_eq(m.sent.count(), 2, "one logout: the one sign-in saved now")
    if m.sent.count() = 2
        lo = m.sent[1]
        t_eq(lo.path, "/Sessions/Logout", "logout: the logout path")
        t_eq(lo.task.url, "http://nas:8096/Sessions/Logout", "logout: to the old address")
        text = FormatJson(lo.task.headers)
        t_ok(text.instr("tok1b") >= 0, "logout: Ann's current token")
        t_eq(text.instr("tok2"), -1, "logout: not Bob's token from before")
    end if
    s = Servers_find("abc")
    t_eq(s.url, "https://nas.example.com", "moved")
    t_eq(Servers_profiles(s).count(), 1, "Bob not saved again")
    t_eq(Servers_sessions(s).count(), 0, "no token at the new address")
    t_eq(m.opened.count(), 1, "the moved server opened")
end sub

sub t_move_moved_elsewhere_while_checking()
    t_scene()
    t_mv_saved(true)
    t_mv_ask_and_press(1)
    rq = t_mv_identity_check()
    if rq = invalid then return
    ' (meanwhile saved at a third address)
    t_ok(Servers_upsert(Servers_movedRecord({ id: "abc", name: "My NAS", url: "http://nas2:8096", type: "emby", version: "4.8" })), "saved elsewhere meanwhile")
    before = Util_readText("servers")
    onMoveCheck({ code: 200, json: { Id: "abc" }, tag: rq.task.tag })
    t_eq(Util_readText("servers"), before, "storage unchanged")
    t_eq(Servers_find("abc").url, "http://nas2:8096", "the address saved meanwhile kept")
    t_mv_nothing_moved("moved elsewhere")
    t_eq(m.status.peek(), "Kept the saved address of My NAS.", "moved elsewhere: said so")
end sub

sub t_move_earlier_check_ignored()
    t_scene()
    t_mv_saved(true)
    t_mv_ask_and_press(1)
    first = t_mv_identity_check()
    if first = invalid then return
    ' (the same server found again and confirmed again: a second check)
    m.sent = []
    t_mv_ask_and_press(1)
    second = t_mv_identity_check()
    if second = invalid then return
    onMoveCheck({ code: 200, json: { Id: "abc" }, tag: first.task.tag })
    t_mv_nothing_moved("the earlier check's answer")
    t_mv_kept_original("the earlier check's answer")
    t_ok(m.moveCheck <> invalid, "the latest check still waits")
    onMoveCheck({ code: 200, json: { Id: "abc" }, tag: second.task.tag })
    t_eq(Servers_find("abc").url, "https://nas.example.com", "the latest check's answer moves it")
    t_eq(m.opened.count(), 1, "and opens it")
end sub

sub t_move_check_on_another_screen()
    t_scene()
    t_mv_saved(true)
    t_mv_ask_and_press(1)
    rq = t_mv_identity_check()
    if rq = invalid then return
    ' (Back, then Add a server opened again: another address screen)
    m.screens.address = t_screen("address")
    onMoveCheck({ code: 200, json: { Id: "abc" }, tag: rq.task.tag })
    t_mv_nothing_moved("another screen")
    t_mv_kept_original("another screen")
end sub

' (v1.10.3 SE-04) the new address written, its flush refused and the undo refused too: the message doesn't
' claim the old address was kept (the new one reads back)
sub t_move_undo_refused()
    t_scene()
    t_mv_saved(true)
    t_mv_ask_and_press(1)
    rq = t_mv_identity_check()
    if rq = invalid then return
    fail = CreateObject("roRegistrySection", "__mockFail")
    fail.write("writePlan", "ok,fail")
    fail.write("flushPlan", "fail")
    onMoveCheck({ code: 200, json: { Id: "abc" }, tag: rq.task.tag })
    fail.write("writePlan", "")
    fail.write("flushPlan", "")
    t_mv_nothing_moved("undo refused")
    ' (v1.10.4 SE-04) the old address is what reads back and what stays saved, also after a later save
    t_eq(Servers_find("abc").url, "http://nas:8096", "undo refused: the old address reads back")
    t_eq(m.status.peek(), "Couldn't save the new address of My NAS. The saved address was kept.", "undo refused: the old address truly kept")
    t_ok(Util_writeText("probe", "1"), "undo refused: a later save goes through")
    saved = fail.read("saved:Cove:servers")
    t_ok(saved.instr("http://nas:8096") >= 0 and saved.instr("nas.example.com") < 0, "undo refused: the old address saved, not the new one")
    t_eq(Servers_find("abc").url, "http://nas:8096", "undo refused: the old address after the later save")
end sub

' ---- (v1.10.3 SE-01, round 4) the sign-in screen an answer was sent from; the parent PIN of a held sign-in
' The sign-in screen opened from the server list, as Settings / the list does
sub t_si_open()
    m.topId = "servers"
    openSignIn(m.server, "")
    t_eq(m.topId, "signin", "sign-in opened")
end sub

' Back from the sign-in screen, then sign-in opened again for the same server at the same address
sub t_si_back_and_reopen()
    old = m.screens.signin
    m.topId = "servers"
    t_si_open()
    t_ok(not m.screens.signin.isSameNode(old), "another sign-in screen")
    t_eq(m.server.url, "http://nas:8096", "the same address")
end sub

' Nothing of a dropped answer shows (no move involved): no Home, storage and the open server as they were
sub t_si_untouched(before as string, statusCount as integer, what as string)
    t_eq(m.home.count(), 0, what + ": Home not opened")
    t_eq(Util_readText("servers"), before, what + ": storage unchanged")
    t_eq(Util_toText(m.server.token), "", what + ": no token on the open server")
    t_eq(Util_toText(m.server.userId), "u1", what + ": the open server's profile unchanged")
    t_eq(m.signinStatus.count(), statusCount, what + ": the sign-in screen unchanged")
end sub

function t_pin_event(ok as boolean, act as object) as object
    return { d: { ok: ok, tag: act }, getData: t_pin_data }
end function

function t_pin_data() as object
    return m.d
end function

' The open server with no token and a limited profile (Bob) holding the server list: a sign-in as Ann waits
' for a parent PIN
sub t_si_locked()
    t_scene()
    t_mv_saved(false)
    m.server = Servers_find("abc")
    m.lock = { serverId: "abc", userId: "u2" }
    m.lockSrv = m.server
    t_si_open()
end sub

' A password sign-in held for a parent PIN: the PIN's act
function t_si_held(token as string) as dynamic
    m.guarded = []
    tag = t_si_send()
    onSignIn({ code: 200, json: t_si_auth(token, "u1"), tag: tag })
    t_ok(m.heldAuth <> invalid, token + ": held for a parent PIN")
    t_eq(m.guarded.count(), 1, token + ": the PIN asked")
    if m.guarded.count() <> 1 then return invalid
    act = m.guarded[0]
    t_eq(act.do, "heldSignIn", token + ": the held sign-in's act")
    t_eq(act.attempt, tag.attempt.id, token + ": names its attempt")
    return act
end function

sub t_si_lock_kept(what as string)
    t_ok(m.lock <> invalid, what + ": the lock kept")
    if m.lock <> invalid then t_eq(m.lock.userId, "u2", what + ": the limited profile still holds it")
end sub

sub t_signin_reopened_same_address()
    t_scene()
    t_mv_saved(false)
    m.server = Servers_find("abc")
    t_si_open()
    tag = t_si_send()
    ' (Back: no answer counts on the server list either)
    m.topId = "servers"
    before = Util_readText("servers")
    statusCount = m.signinStatus.count()
    onSignIn({ code: 200, json: t_si_auth("early", "u1"), tag: tag })
    t_si_untouched(before, statusCount, "an answer after Back")
    t_si_back_and_reopen()
    statusCount = m.signinStatus.count()
    onSignIn({ code: 200, json: t_si_auth("stale", "u2"), tag: tag })
    t_si_untouched(before, statusCount, "an answer to the closed screen's attempt")
    t_eq(Util_readText("servers").instr("stale"), -1, "the closed screen's token never saved")
    onSignIn({ code: 401, tag: tag })
    t_si_untouched(before, statusCount, "a refusal to the closed screen's attempt")
    rejected = t_si_send()
    onSignIn({ code: 401, tag: rejected })
    t_eq(m.signinStatus.peek(), "Wrong username or password.", "wrong password is recoverable")
    offline = t_si_send()
    onSignIn({ code: -1, error: "private transport details", tag: offline })
    t_eq(m.signinStatus.peek(), "Sign-in failed. No connection to the server.", "offline never echoes raw transport details")
    t_eq(Util_readText("servers"), before, "neither failure changes the saved server")
    ' (a sign-in sent from the screen opened again works as before)
    tag2 = t_si_send()
    onSignIn({ code: 200, json: t_si_auth("fresh", "u1"), tag: tag2 })
    t_eq(m.home.count(), 1, "the reopened screen's sign-in: Home opened")
    t_eq(Servers_find("abc").token, "fresh", "the reopened screen's sign-in: saved")
end sub

sub t_signin_stale_pin()
    t_si_locked()
    first = t_si_held("held1")
    second = t_si_held("held2")
    if first = invalid or second = invalid then return
    before = Util_readText("servers")
    statusCount = m.signinStatus.count()
    ' (the PIN asked for the first hold answers after the second sign-in replaced it)
    onPinResult(t_pin_event(true, first))
    t_si_lock_kept("a PIN for an earlier hold")
    t_si_untouched(before, statusCount, "a PIN for an earlier hold")
    t_ok(m.heldAuth <> invalid, "a PIN for an earlier hold: the current hold kept")
    if m.heldAuth <> invalid then t_eq(m.heldAuth.auth.AccessToken, "held2", "the current hold is the second")
    t_eq(m.acts.count(), 0, "a PIN for an earlier hold: nothing else run")
    ' (a refused PIN: nothing either)
    onPinResult(t_pin_event(false, second))
    t_si_lock_kept("a refused PIN")
    t_si_untouched(before, statusCount, "a refused PIN")
    ' (Back and sign-in opened again, nothing sent: the PIN for the hold of the closed screen)
    t_si_back_and_reopen()
    statusCount = m.signinStatus.count()
    onPinResult(t_pin_event(true, second))
    t_si_lock_kept("a PIN for a closed screen's hold")
    t_si_untouched(before, statusCount, "a PIN for a closed screen's hold")
    t_eq(Util_readText("servers").instr("held"), -1, "no held token saved")
    t_ok(m.heldAuth = invalid, "the closed screen's hold dropped")
end sub

sub t_signin_matching_pin()
    t_si_locked()
    act = t_si_held("held3")
    if act = invalid then return
    onPinResult(t_pin_event(true, act))
    t_ok(m.lock = invalid, "the PIN for the held sign-in lifts the lock")
    t_ok(m.lockPass = false, "the PIN's pass ends with the new Home")
    t_ok(m.heldAuth = invalid, "the hold consumed")
    t_eq(m.home.count(), 1, "the PIN for the held sign-in: Home opened")
    s = Servers_find("abc")
    t_eq(s.token, "held3", "the held sign-in saved")
    t_eq(s.userId, "u1", "as Ann")
    ' (the same PIN answer again: nothing more)
    onPinResult(t_pin_event(true, act))
    t_eq(m.home.count(), 1, "the PIN answer again: nothing more")
end sub

' ---- (v1.10.3 SE-01, round 5) Quick Connect events: only from the running task, for the current attempt on
' the sign-in screen it was started from
' A Quick Connect task's field event as its observer gets it: the emitting task and the field's new value
function t_qc_ev(task as object, value as dynamic) as object
    return { n: task, d: value, getRoSGNode: t_qc_node, getData: t_pin_data }
end function

function t_qc_node() as object
    return m.n
end function

' Quick Connect started on the open sign-in screen: the task (its code already set, as a late event reads it)
function t_qc_start(code as string) as dynamic
    startQuickConnect()
    t_ok(m.qcTask <> invalid, "Quick Connect started")
    if m.qcTask <> invalid then m.qcTask.code = code
    return m.qcTask
end function

' The sign-in screen shows nothing of a dropped event: no code, the same status and menu, nothing saved or opened
sub t_qc_untouched(sc as object, status as string, items as integer, before as string, what as string)
    t_eq(Util_toText(sc.code), "", what + ": no code shown")
    t_eq(Util_toText(sc.status), status, what + ": the status unchanged (no error text)")
    t_eq(sc.items.count(), items, what + ": the menu unchanged")
    t_eq(m.home.count(), 0, what + ": Home not opened")
    t_eq(Util_readText("servers"), before, what + ": storage unchanged")
    t_eq(Util_toText(m.server.token), "", what + ": no token on the open server")
end sub

sub t_signin_qc_reopened()
    t_scene()
    t_mv_saved(false)
    m.server = Servers_find("abc")
    t_si_open()
    old = t_qc_start("OLD123")
    if old = invalid then return
    before = Util_readText("servers")
    ' (Back stops it, as onKeyEvent does, and sign-in opens again at the same address)
    stopQuickConnect()
    t_si_back_and_reopen()
    sc = top()
    status = Util_toText(sc.status)
    items = sc.items.count()
    onQcCode(t_qc_ev(old, "OLD123"))
    t_qc_untouched(sc, status, items, before, "a late code, nothing running")
    onQcError(t_qc_ev(old, "Quick Connect isn't available (old)"))
    t_qc_untouched(sc, status, items, before, "a late error, nothing running")
    ' (Quick Connect started on the reopened screen: the old task's late events neither show nor stop it)
    cur = t_qc_start("")
    if cur = invalid then return
    status = Util_toText(sc.status)
    items = sc.items.count()
    onQcCode(t_qc_ev(old, "OLD123"))
    t_qc_untouched(sc, status, items, before, "a late code during the new Quick Connect")
    onQcError(t_qc_ev(old, "Quick Connect isn't available (old)"))
    t_qc_untouched(sc, status, items, before, "a late error during the new Quick Connect")
    onQcResult(t_qc_ev(old, t_si_auth("stale", "u1")))
    t_qc_untouched(sc, status, items, before, "a late sign-in during the new Quick Connect")
    t_ok(m.qcTask <> invalid and m.qcTask.isSameNode(cur), "the new Quick Connect keeps running")
    ' (sign-in opened again while the old task still runs, Back not having stopped it: its events show nothing
    ' and it is stopped)
    stopQuickConnect()
    t_si_open()
    lingering = t_qc_start("LEFT99")
    if lingering = invalid then return
    t_si_back_and_reopen()
    sc = top()
    status = Util_toText(sc.status)
    items = sc.items.count()
    onQcCode(t_qc_ev(lingering, "LEFT99"))
    t_qc_untouched(sc, status, items, before, "a code from a task left running")
    t_ok(m.qcTask = invalid, "the task left running is stopped")
    m.qcTask = lingering
    onQcError(t_qc_ev(lingering, "Quick Connect isn't available (left)"))
    t_qc_untouched(sc, status, items, before, "an error from a task left running")
    t_ok(m.qcTask = invalid, "the task left running is stopped (error)")
end sub

sub t_signin_qc_current()
    t_scene()
    t_mv_saved(false)
    m.server = Servers_find("abc")
    t_si_open()
    sc = top()
    dispatchResponse({ code: 200, value: true, tag: { kind: "qcEnabled", serverId: "abc" } })
    cur = t_qc_start("")
    if cur = invalid then return
    onQcCode(t_qc_ev(cur, "ABC123"))
    dispatchResponse({ code: 200, json: [{ Name: "Late" }], tag: { kind: "users", serverId: "abc" } })
    t_eq(sc.items[0].id, "cancelqc", "delayed users leave Cancel available")
    t_eq(Util_toText(sc.code), "ABC123", "the current code shown")
    t_ok(Util_toText(sc.status).instr("Quick Connect") >= 0, "the current code's instructions shown")
    t_ok(m.qcTask <> invalid and m.qcTask.isSameNode(cur), "still running after the code")
    onQcError(t_qc_ev(cur, "The code expired."))
    t_eq(Util_toText(sc.status), "The code expired.", "the current error shown")
    t_eq(Util_toText(sc.code), "", "the code cleared after the error")
    t_ok(sc.items.count() >= 1, "the sign-in menu back after the error")
    t_eq(sc.items[0].label, "Late", "cached public users restored")
    t_ok(m.qcTask = invalid, "stopped after the error")
    cur = t_qc_start("")
    if cur = invalid then return
    onQcResult(t_qc_ev(cur, t_si_auth("fresh", "u1")))
    t_eq(m.home.count(), 1, "the current sign-in: Home opened")
    t_eq(Servers_find("abc").token, "fresh", "the current sign-in: saved")
end sub

' ---- (v1.10.3 SE-04, round 5) the last profile's sign-out: the profile's removal and the active server's
' change saved together, logout and the message only after both
sub t_so_saved()
    t_mv_clear()
    Util_writeText("servers", FormatJson([{ id: "abc", name: "My NAS", url: "http://nas:8096", type: "emby", version: "4.8", cur: "u1", users: [{ i: "u1", n: "Ann", t: "tok1", a: "" }, { i: "u2", n: "Bob", t: "", a: "" }] }]))
    Util_writeText("active", "abc")
    m.server = Servers_find("abc")
    m.topId = "settings"
    t_so_clearLog()
end sub

sub t_so_plan(op as string, outcomes as string)
    CreateObject("roRegistrySection", "__mockFail").write(op + "Plan", outcomes)
end sub

function t_so_log() as string
    return CreateObject("roRegistrySection", "__mockFail").read("log")
end function

sub t_so_clearLog()
    CreateObject("roRegistrySection", "__mockFail").write("log", "")
end sub

sub t_so_last_saved()
    t_scene()
    t_so_saved()
    t_realSignOut()
    s = Servers_find("abc")
    t_ok(s <> invalid, "the server stays saved")
    if s = invalid then return
    t_eq(Servers_sessions(s).count(), 0, "nobody signed in there")
    t_eq(s.users.count(), 1, "Ann's profile removed, Bob's kept")
    t_eq(Util_readText("active"), "", "the active server cleared")
    t_eq(m.sent.count(), 1, "one logout sent")
    if m.sent.count() = 1 then t_eq(m.sent[0].path, "/Sessions/Logout", "the logout")
    t_eq(m.notices.count(), 0, "no failure shown")
    t_eq(m.serverMsgs.count(), 1, "the server list opened with the message")
    if m.serverMsgs.count() = 1 then t_eq(m.serverMsgs[0], "Ann signed out of My NAS.", "the success message")
    t_eq(t_so_log(), "write:active:ok write:servers:ok flush:ok", "the active server let go and the profile removed in one save")
end sub

' The active server's change (1st write) or the profile's removal (2nd) refused, their one flush refused, and
' with it the undo refused (each or both)
sub t_so_last_refused()
    cases = [{ w: "fail", f: "", what: "the active server's write refused" }, { w: "ok,fail", f: "", what: "the removal's write refused" }, { w: "ok,fail,fail", f: "", what: "the removal's write and the active server's undo refused" }, { w: "", f: "fail", what: "the flush refused" }, { w: "ok,ok,fail,fail", f: "fail", what: "the flush and both undos refused" }, { w: "ok,ok,ok,fail", f: "fail", what: "the flush and the removal's undo refused" }]
    for each c in cases
        t_scene()
        t_so_saved()
        before = Util_readText("servers")
        t_so_plan("write", c.w)
        t_so_plan("flush", c.f)
        t_realSignOut()
        t_so_plan("write", "")
        t_so_plan("flush", "")
        t_eq(Util_readText("servers"), before, c.what + ": the profile kept as it was")
        s = Servers_find("abc")
        t_ok(s <> invalid and Servers_sessions(s).count() = 1, c.what + ": Ann still signed in")
        t_eq(Util_readText("active"), "abc", c.what + ": still the active server")
        t_eq(m.sent.count(), 0, c.what + ": no logout sent")
        t_eq(m.serverMsgs.count(), 0, c.what + ": no success shown")
        t_eq(m.notices.count(), 1, c.what + ": the failure shown")
        if m.notices.count() = 1 then t_eq(m.notices[0], "Couldn't Sign Out: Couldn't save the change. Try again.", c.what + ": the failure message")
        t_eq(m.server.token, "tok1", c.what + ": the open server unchanged")
        ' (v1.10.4) a later save doesn't save the refused change with it
        t_ok(Util_writeText("probe", "1"), c.what + ": a later save goes through")
        fail = CreateObject("roRegistrySection", "__mockFail")
        t_eq(fail.read("saved:Cove:servers"), before, c.what + ": after a later save: the profile saved as it was")
        t_eq(fail.read("saved:Cove:active"), "abc", c.what + ": after a later save: still saved as the active server")
        t_eq(Util_readText("active"), "abc", c.what + ": after a later save: still the active server")
    end for
end sub

sub authSignIn(source as string)
    m.topId = "signin"
end sub

sub t_auth_checks()
    for each op in ["write", "flush"]
        t_scene()
        t_mv_saved(true)
        m.server = Servers_find("abc")
        m.topId = "home"
        t_so_plan(op, "fail,fail")
        if op = "write"
            authConfirmed("test")
        else
            m.topId = "connecting"
            onValidate({code:401, tag:{generation:Util_toNumber(m.authGeneration), serverId:"abc", userId:"u1"}})
        end if
        t_ok(topIs("signin") and m.server.token = "", "refused session closed")
        t_ok(Servers_userOf(m.server, "u1").t = "", "profile copy cleared")
        t_ok(Servers_find("abc").token = "", "refused session unavailable after persistence failure")
        t_so_plan(op, "")
        t_ok(Util_writeText("probe", "1"), "next save recovers")
        createObject("roRegistrySection", "__mockFail").write("restart", "1")
        t_ok(Servers_find("abc").token = "", "clear survived restart")
    end for
    for each launch in [true, false]
        for each code in [401, 403]
            t_scene()
            t_mv_saved(true)
            m.server = Servers_find("abc")
            m.homeReady = true
            m.topId = "home"
            m.authPendingKey = ""
            m.authLastKey = ""
            m.authLastAt = -1000
            m.validating = invalid
            if launch
                validate(m.server, true)
            else
                authExpired("abc", "u1", "test", false)
            end if
            old = m.sent.peek().task.tag
            tag = t_si_send()
            onSignIn({ code: 200, json: t_si_auth("renewed", "u1"), tag: tag })
            m.topId = "home"
            if launch
                onValidate({ tag: old, code: code })
            else
                onAuthExpiredCheck({ tag: old, code: code })
            end if
            t_ok(m.server.token = "renewed" and Servers_find("abc").token = "renewed" and topIs("home"), "stale refusal ignored " + old.kind + code.toStr())
            if topIs("home")
                authExpired("abc", "u1", "current", false)
                current = m.sent.peek().task.tag
                t_eq(current.kind, "authExpired", "fresh check sent")
                onAuthExpiredCheck({ tag: current, code: code })
                t_ok(topIs("signin") and Servers_find("abc").token = "", "current refusal expires session")
            end if
        end for
    end for
end sub

sub t_incomplete_auth()
    for each quick in [false, true]
        for each reply in [{ User: { Id: "u1" } }, t_si_auth("", "u1"), { AccessToken: "partial" }, { AccessToken: "partial", User: {} }, t_si_auth("partial", " ")]
            t_scene()
            t_mv_saved(true)
            m.server = Servers_find("abc")
            before = Util_readText("servers")
            if quick
                t_si_open()
                task = t_qc_start("")
                onQcResult(t_qc_ev(task, reply))
                t_ok(m.qcTask = invalid and top().items[0].id = "manual", "failed approval restores sign-in choices")
            else
                tag = t_si_send()
                onSignIn({ code: 200, json: reply, tag: tag })
            end if
            t_ok(m.home.count() = 0 and Util_readText("servers") = before and m.heldAuth = invalid, "incomplete sign-in rejected before saving or PIN")
        end for
    end for
end sub

sub startProbe(candidates as object, name as string)
    m.candidates = candidates
end sub

sub t_discovery_ports()
    t_scene()
    m.found = [{ id: "one", name: "NAS", address: "https://nas:8096/a" }, { id: "two", name: "NAS", address: "https://nas:8920/b" }]
    items = foundItems("manual")
    t_ok(items[0].label <> items[1].label and items[0].label.instr("nas:8096") >= 0 and items[1].label.instr("nas:8920") >= 0, "discovery distinguishes explicit ports")
    for i = 0 to 1
        pickFound(i)
        t_eq(m.candidates[0], m.found[i].address, "selection keeps full endpoint")
    end for
    m.found[0].address = "https://omit:omit@[fd00::1]:8096/omit?omit#omit"
    label = foundItems("manual")[0].label
    t_ok(label.instr("[fd00::1]:8096") >= 0 and label.instr("omit") < 0, "IPv6 label hides private URL parts")
    m.server = { id: "one", name: "NAS", type: "emby", url: "https://nas:8920/omit" }
    t_si_open()
    t_ok(m.menuLine.instr("nas:8920") >= 0 and m.menuLine.instr("omit") < 0, "sign-in identifies the chosen port")
end sub
