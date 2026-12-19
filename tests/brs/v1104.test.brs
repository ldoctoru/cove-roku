' v1.10.4 SE-04 (deferred from v1.10.3): a failed save whose undo the registry refused never shows and is
' never saved later. Fault injection per operation (brs-mocks: writePlan / flushPlan / deletePlan), checking the
' original PIN, profiles, server and active selection at once, as last saved (the mock's "saved:" keys), after a
' later unrelated save that flushes, and after a restart.

function t_v1104_origJson() as string
    return FormatJson([{ id: "abc", name: "My NAS", url: "http://nas:8096", type: "emby", version: "4.8", cur: "u1", users: [{ i: "u1", n: "Ann", t: "tok1", a: "", p: "salthash" }, { i: "u2", n: "Bob", t: "tok2", a: "" }] }])
end function

sub t_v1104_mock(key as string, value as string)
    CreateObject("roRegistrySection", "__mockFail").write(key, value)
end sub

sub t_v1104_noPlans()
    for each op in ["write", "flush", "delete"]
        t_v1104_mock(op + "Plan", "")
    end for
    t_v1104_mock("writes", "0")
    t_v1104_mock("flushes", "0")
end sub

function t_v1104_saved(key as string) as string
    return CreateObject("roRegistrySection", "__mockFail").read("saved:Cove:" + key)
end function

function t_v1104_log() as string
    return CreateObject("roRegistrySection", "__mockFail").read("log")
end function

' Two profiles on "abc" (Ann active, with a PIN; Bob signed in), "abc" the active server, Ann's settings on
sub t_v1104_fresh()
    t_v1104_noPlans()
    t_v1104_mock("wipe", "1")
    Util_setUndoNotes({})
    Util_writeText("servers", t_v1104_origJson())
    Util_writeText("active", "abc")
    PrefScope_sync()
    t_v1104_mock("log", "")
end sub

' What the app shows: the account as before
sub t_v1104_shown(what as string)
    s = Servers_find("abc")
    t_ok(s <> invalid, what + ": the server is still saved")
    if s = invalid then return
    t_eq(Servers_pinOf(s, "u1"), "salthash", what + ": Ann's PIN kept")
    t_eq(Servers_pinOf(s, "u2"), "", what + ": no PIN for Bob")
    t_eq(Servers_profiles(s).count(), 2, what + ": both profiles kept")
    t_eq(Servers_sessions(s).count(), 2, what + ": both still signed in")
    t_eq(s.userId, "u1", what + ": Ann still the active profile")
    a = Servers_active()
    t_ok(a <> invalid, what + ": an active server")
    if a <> invalid then t_eq(Util_toText(a.id), "abc", what + ": still the active server")
    t_eq(Util_readText("active"), "abc", what + ": the active key reads abc")
    t_eq(PrefScope_current(), "u1", what + ": the settings still Ann's")
end sub

' What is saved: byte for byte as before
sub t_v1104_savedAsBefore(what as string)
    t_eq(t_v1104_saved("servers"), t_v1104_origJson(), what + ": saved servers unchanged")
    t_eq(t_v1104_saved("active"), "abc", what + ": saved active server unchanged")
    t_eq(t_v1104_saved("pscope"), "u1", what + ": saved profile settings unchanged")
end sub

function t_v1104_run(op as string) as boolean
    if op = "pinRemove" then return Servers_setUserField("abc", "u1", "p", "")
    if op = "pinSet" then return Servers_setUserField("abc", "u2", "p", "newhash")
    if op = "signOutOther" then return Servers_removeUser("abc", "u2")
    if op = "signOutActive" then return Servers_removeUser("abc", "u1")
    if op = "signOutLast" then return Servers_removeUser("abc", "u1", true)
    if op = "removeServer" then return Servers_remove("abc")
    if op = "switchAway" then return Servers_setActive("")
    return false
end function

' The registry writes each operation makes (removal and last sign-out: the active key and the list together)
function t_v1104_writes(op as string) as integer
    if op = "signOutLast" or op = "removeServer" then return 2
    return 1
end function

function t_v1104_ops() as object
    return ["pinRemove", "pinSet", "signOutOther", "signOutActive", "signOutLast", "removeServer", "switchAway"]
end function

function t_v1104_rep(item as string, n as integer) as string
    out = []
    for i = 1 to n
        out.push(item)
    end for
    return out.join(",")
end function

' Every way a save of n writes can fail: { name, w, f, d } plans
function t_v1104_faults(n as integer) as object
    out = []
    for k = 1 to n
        okBefore = t_v1104_rep("ok", k - 1)
        if okBefore <> "" then okBefore = okBefore + ","
        out.push({ name: "write " + k.toStr() + " refused", w: okBefore + "fail", f: "", d: "" })
        if k > 1 then out.push({ name: "write " + k.toStr() + " refused, its undo refused", w: okBefore + "fail," + t_v1104_rep("fail", k - 1), f: "", d: "" })
    end for
    out.push({ name: "flush refused", w: "", f: "fail", d: "" })
    out.push({ name: "flush and the undo's flush refused", w: "", f: "fail,fail", d: "" })
    out.push({ name: "flush refused, every undo refused", w: t_v1104_rep("ok", n) + "," + t_v1104_rep("fail", n), f: "fail", d: t_v1104_rep("fail", n) })
    if n = 2
        out.push({ name: "flush refused, the list's undo refused", w: "ok,ok,ok,fail", f: "fail", d: "" })
        out.push({ name: "flush refused, the active key's undo refused", w: "ok,ok,fail,ok", f: "fail", d: "" })
    end if
    return out
end function

sub t_v1104_refused(op as string, fault as object)
    t_v1104_fresh()
    t_v1104_mock("writePlan", fault.w)
    t_v1104_mock("flushPlan", fault.f)
    t_v1104_mock("deletePlan", fault.d)
    ok = t_v1104_run(op)
    t_v1104_noPlans()
    what = op + " (" + fault.name + ")"
    t_ok(not ok, what + ": reported not saved")
    t_v1104_shown(what + ", at once")
    t_v1104_savedAsBefore(what + ", at once")
    ' (an unrelated setting saved later: its flush must not save the refused change with it)
    t_ok(Util_writeText("probe", "1"), what + ": a later save goes through")
    t_eq(t_v1104_saved("probe"), "1", what + ": and is saved")
    t_v1104_shown(what + ", after a later save")
    t_v1104_savedAsBefore(what + ", after a later save")
    t_v1104_mock("restart", "1")
    Util_setUndoNotes({})
    t_v1104_shown(what + ", after a restart")
end sub

sub test_v1104_se04_each_fault_keeps_the_account()
    for each op in t_v1104_ops()
        for each fault in t_v1104_faults(t_v1104_writes(op))
            t_v1104_refused(op, fault)
        end for
    end for
    t_v1104_fresh()
end sub

' (control) each operation, saved: changed at once, as saved and after a restart
sub test_v1104_se04_saved_operations_change()
    for each op in t_v1104_ops()
        t_v1104_fresh()
        t_ok(t_v1104_run(op), op + ": saved")
        t_ok(t_v1104_saved("servers") <> t_v1104_origJson() or t_v1104_saved("active") <> "abc", op + ": the change is saved")
        s = Servers_find("abc")
        if op = "pinRemove" then t_eq(Servers_pinOf(s, "u1"), "", op + ": PIN gone")
        if op = "pinSet" then t_eq(Servers_pinOf(s, "u2"), "newhash", op + ": PIN set")
        if op = "signOutOther" then t_eq(Servers_profiles(s).count(), 1, op + ": one profile left")
        if op = "signOutActive" then t_eq(s.userId, "", op + ": no active profile")
        if op = "signOutLast" or op = "removeServer" or op = "switchAway" then t_eq(Servers_active(), invalid, op + ": no active server")
        if op = "signOutLast" or op = "removeServer" then t_eq(t_v1104_saved("active"), "", op + ": saved with no active server")
        if op = "removeServer" then t_eq(s, invalid, op + ": the server is gone")
        t_eq(t_v1104_log().instr("flush:fail"), -1, op + ": no failed flush")
    end for
    t_v1104_fresh()
end sub

' Removal and the active server are one save: one flush, the active key first
sub test_v1104_se04_removal_and_active_saved_together()
    t_v1104_fresh()
    t_ok(Servers_remove("abc"), "removed")
    t_eq(t_v1104_log().left(39), "write:active:ok write:servers:ok flush:", "the active key and the list written, then one flush")
    t_v1104_fresh()
    t_ok(Servers_removeUser("abc", "u1", true), "the last profile signed out")
    t_eq(t_v1104_log().left(39), "write:active:ok write:servers:ok flush:", "the same for the last sign-out")
    t_v1104_fresh()
    Util_writeText("active", "")
    t_v1104_mock("log", "")
    t_ok(Servers_removeUser("abc", "u1", true), "no active server to let go")
    t_eq(t_v1104_log().instr("write:active"), -1, "the active key isn't written")
    t_v1104_fresh()
end sub

' saveAll: a failed save syncs and flushes nothing more (the profile settings would follow the pending list)
sub test_v1104_se04_failed_save_skips_preference_sync()
    t_v1104_fresh()
    t_v1104_mock("writePlan", "ok,fail")
    t_v1104_mock("flushPlan", "fail")
    t_ok(not Servers_removeUser("abc", "u1"), "sign-out of the active profile: not saved")
    t_v1104_noPlans()
    t_eq(t_v1104_log(), "write:servers:ok flush:fail write:servers:fail", "nothing written or flushed after the refused undo")
    t_eq(PrefScope_current(), "u1", "the settings stay Ann's")
    t_v1104_fresh()
    t_v1104_mock("writePlan", "ok,fail")
    t_v1104_mock("flushPlan", "fail")
    t_ok(not Servers_setActive(""), "switching away: not saved")
    t_v1104_noPlans()
    t_eq(t_v1104_log(), "write:active:ok flush:fail write:active:fail", "no sync after the refused undo")
    t_eq(PrefScope_current(), "u1", "the settings stay Ann's")
    t_v1104_fresh()
end sub

' While the undo is still refused, no later save (nor any other flush) goes out with the pending change
sub test_v1104_se04_later_saves_refused_while_undo_refused()
    t_v1104_fresh()
    t_v1104_mock("writePlan", "ok,fail")
    t_v1104_mock("flushPlan", "fail")
    t_ok(not Servers_setUserField("abc", "u1", "p", ""), "PIN removal: not saved")
    t_v1104_noPlans()
    ' (settings changed in memory without a flush, flushed below outside writeText)
    sec = CreateObject("roRegistrySection", "Cove")
    sec.write("subLang@u9", "fr")
    sec.write("probe2", "x")
    t_v1104_mock("writePlan", "fail,fail,fail")
    t_v1104_mock("log", "")
    t_ok(not Util_writeText("probe", "1"), "a later save while the undo is still refused: not saved")
    t_eq(t_v1104_log(), "write:servers:fail", "only the undo tried, nothing written or flushed")
    t_eq(t_v1104_saved("probe"), "<none>", "the later setting isn't saved")
    t_eq(PrefScope_forgetProfile("u9"), 1, "a profile's setting deleted")
    Util_deletePref("probe2")
    t_eq(t_v1104_log().instr("flush:"), -1, "no flush while the undo is refused")
    t_v1104_noPlans()
    t_v1104_shown("undo still refused")
    t_v1104_savedAsBefore("undo still refused")
    t_ok(Util_writeText("probe", "1"), "the registry works again: saved")
    t_v1104_shown("undo done")
    t_v1104_savedAsBefore("undo done")
    t_eq(Util_undoNotes().count(), 0, "nothing noted any more")
    t_v1104_fresh()
end sub

' A new key whose save failed and whose delete was refused reads as not there
sub test_v1104_se04_new_key_refused_delete_not_shown()
    t_v1104_fresh()
    t_v1104_mock("flushPlan", "fail")
    t_v1104_mock("deletePlan", "fail")
    t_ok(not Util_writeText("fresh", "x"), "not saved")
    t_v1104_noPlans()
    t_eq(Util_readText("fresh"), "", "nothing reads back")
    t_ok(Util_writeText("probe", "1"), "a later save")
    t_eq(t_v1104_saved("fresh"), "<none>", "the new key wasn't saved with it")
    t_ok(not CreateObject("roRegistrySection", "Cove").exists("fresh"), "and is gone from memory")
    t_v1104_fresh()
end sub

' ---- (SE-04, round 2) a Task saving while the render thread is between the two writes of an account save

' A Task's view of the owner (MainScene.coveStore): the call waits until the render thread is free, so it is
' only recorded here and run by the test once the save on the render thread is over
function t_v1104_taskOwner() as object
    return {
        calls: []
        callFunc: function(name as string, req as object) as dynamic
            m.calls.push({ name: name, req: req })
            return invalid
        end function
    }
end function

' (called by brs-mocks right after the active key is written) NoticesTask saving its checkpoint, then the list's
' write planned as m.t_v1104_after
sub t_v1104_taskSaves()
    m.coveStore = m.t_v1104_owner
    Util_writeText("newMedia", "[" + Chr(34) + "task" + Chr(34) + "]")
    Util_flushSection(CreateObject("roRegistrySection", "Cove"))
    m.coveStore = invalid
    t_v1104_mock("writePlan", m.t_v1104_after)
end sub

sub test_v1104_se04_task_flush_inside_account_save()
    task = "[" + Chr(34) + "task" + Chr(34) + "]"
    for each refused in [true, false]
        what = "list refused"
        if not refused then what = "control"
        t_v1104_fresh()
        m.t_v1104_owner = t_v1104_taskOwner()
        m.t_v1104_after = ""
        if refused then m.t_v1104_after = "fail"
        t_v1104_mock("interleave", "active:t_v1104_taskSaves")
        ok = Servers_remove("abc")
        t_v1104_noPlans()
        calls = m.t_v1104_owner.calls
        t_eq(calls.count(), 2, what + ": the Task's save and flush went to the owner")
        t_eq(t_v1104_saved("newMedia"), "<none>", what + ": nothing of the Task saved inside the account save")
        if refused
            t_ok(not ok, what + ": reported not saved")
            t_v1104_shown(what + ", at once")
            t_v1104_savedAsBefore(what + ", at once")
        else
            t_ok(ok, what + ": saved")
            t_eq(t_v1104_saved("active"), "", what + ": saved with no active server")
        end if
        ' (the render thread is free: the Task's calls run now, in order)
        for each c in calls
            t_eq(c.name, "coveStore", what + ": the owner's function")
            t_ok(Util_storeRun(c.req), what + ": the Task's " + Util_toText(c.req.op) + " goes through")
        end for
        t_eq(t_v1104_saved("newMedia"), task, what + ": the Task's checkpoint saved")
        if refused
            t_v1104_shown(what + ", after the Task's save")
            t_v1104_savedAsBefore(what + ", after the Task's save")
            t_ok(Util_writeText("probe", "1"), what + ": a later save goes through")
            t_v1104_savedAsBefore(what + ", after a later save")
        end if
        t_v1104_mock("restart", "1")
        Util_setUndoNotes({})
        if refused
            t_v1104_shown(what + ", after a restart")
        else
            t_eq(Servers_active(), invalid, what + ": no active server after a restart")
            t_eq(Servers_find("abc"), invalid, what + ": the server gone after a restart")
        end if
        t_eq(Util_readText("newMedia"), task, what + ": the checkpoint kept after a restart")
    end for
    m.t_v1104_owner = invalid
    t_v1104_fresh()
end sub

' ---- (SE-04, round 3) a Task reading while the render thread is between the two writes of an account save

' (called by brs-mocks right after the active key is written) a Task looking up the active server, then the
' list's write planned as m.t_v1104_after. Its read waits for the render thread (recorded by the stand-in
' owner); a read that doesn't wait (no call recorded) is what it saw then.
sub t_v1104_taskReads()
    m.coveStore = m.t_v1104_owner
    m.t_v1104_direct = Servers_active()
    m.coveStore = invalid
    t_v1104_mock("writePlan", m.t_v1104_after)
end sub

sub test_v1104_se04_task_read_inside_account_save()
    for each refused in [true, false]
        what = "list refused"
        if not refused then what = "control"
        t_v1104_fresh()
        m.t_v1104_owner = t_v1104_taskOwner()
        m.t_v1104_after = ""
        if refused then m.t_v1104_after = "fail"
        t_v1104_mock("interleave", "active:t_v1104_taskReads")
        ok = Servers_remove("abc")
        t_v1104_noPlans()
        t_eq(ok, not refused, what + ": the removal's result")
        calls = m.t_v1104_owner.calls
        t_eq(calls.count(), 1, what + ": the Task's read went to the owner, as one operation")
        seen = m.t_v1104_direct
        if calls.count() = 1
            ' (the render thread is free: the read is answered now)
            snap = Util_storeRun(calls[0].req)
            t_ok(Util_isAA(snap), what + ": the owner answers the read")
            if not Util_isAA(snap) then snap = {}
            t_eq(Util_toText(snap.active), t_v1104_saved("active"), what + ": the active key it read is the saved one")
            t_eq(Util_toText(snap.servers), t_v1104_saved("servers"), what + ": the list it read is the saved one")
            seen = Servers_activeOf(snap)
        end if
        if refused
            t_ok(seen <> invalid, what + ": the Task sees the previous active server")
            if seen <> invalid then t_eq(Util_toText(seen.id), "abc", what + ": abc, as saved")
            t_v1104_shown(what + ", at once")
            t_v1104_savedAsBefore(what + ", at once")
        else
            t_eq(seen, invalid, what + ": the Task sees no active server, as saved")
        end if
    end for
    m.t_v1104_owner = invalid
    t_v1104_fresh()
end sub

' The owner's side of a read: last saved values, a personal setting from the active profile's own key
sub test_v1104_se04_store_read()
    t_v1104_fresh()
    t_ok(Util_writeText("subLang", "ro"), "Ann's subtitle language saved")
    t_v1104_mock("writePlan", "ok,fail")
    t_v1104_mock("flushPlan", "fail")
    t_ok(not Servers_removeUser("abc", "u2"), "Bob's sign-out: not saved, its undo refused")
    t_v1104_noPlans()
    snap = Util_storeRun({ op: "read", keys: ["active", "servers", "subLang", "nothing"] })
    t_ok(Util_isAA(snap), "a snapshot")
    if not Util_isAA(snap) then return
    t_eq(snap.active, "abc", "the active key")
    t_eq(snap.servers, t_v1104_origJson(), "the list as saved, not the refused change in memory")
    t_eq(snap.subLang, "ro", "Ann's own subtitle language")
    t_eq(snap.nothing, "", "a key never saved")
    t_eq(Util_storeRun({ op: "read" }).count(), 0, "no keys")
    a = Servers_activeOf(snap)
    t_ok(a <> invalid, "the snapshot's active server")
    if a <> invalid then t_eq(Servers_profiles(a).count(), 2, "with both profiles")
    t_eq(Account_activeKey(), "abc:u1", "the active profile's key")
    t_v1104_fresh()
end sub

' The owner's side: a handed-over save or flush runs as on the render thread; anything else is refused
sub test_v1104_se04_store_run()
    t_v1104_fresh()
    t_eq(Util_storeOwner(), invalid, "no owner on the owner's own thread")
    t_ok(Util_storeRun({ op: "write", pairs: [{ k: "probe", v: "2" }] }), "a save")
    t_eq(t_v1104_saved("probe"), "2", "saved")
    CreateObject("roRegistrySection", "Cove").write("probe", "3")
    t_ok(Util_storeRun({ op: "flush" }), "a flush")
    t_eq(t_v1104_saved("probe"), "3", "flushed")
    t_ok(not Util_storeRun(invalid), "no request")
    t_ok(not Util_storeRun({ op: "write" }), "no pairs")
    t_v1104_fresh()
end sub

' Account-derived reads use the list as last saved, not a refused change still in memory
sub test_v1104_se04_profile_count_as_saved()
    t_v1104_fresh()
    t_eq(Prefs_profileCount(), 2, "two profiles")
    t_v1104_mock("writePlan", "ok,fail")
    t_v1104_mock("flushPlan", "fail")
    t_ok(not Servers_removeUser("abc", "u2"), "Bob's sign-out: not saved, its undo refused")
    t_v1104_noPlans()
    t_ok(CreateObject("roRegistrySection", "Cove").read("servers") <> t_v1104_origJson(), "(the refused change is in memory)")
    t_eq(Prefs_profileCount(), 2, "still two profiles counted")
    t_eq(Prefs_seriesLangsCap(), 20, "the list caps for two profiles")
    t_v1104_fresh()
end sub

' (AP-6) the next page while nothing is shown, the server has more and the cap isn't reached
sub test_v1104_ap6_keep_looking()
    t_eq(LibGrid_autoPageMax(), 3, "3 pages in a row")
    t_ok(LibGrid_keepLooking(0, 36, 36, 100, 0), "all hidden, more on the server")
    t_ok(LibGrid_keepLooking(0, 96, 132, 1000, 2), "third in a row")
    t_ok(not LibGrid_keepLooking(0, 96, 228, 1000, 3), "cap reached")
    t_ok(not LibGrid_keepLooking(1, 36, 36, 100, 0), "something shown: the usual paging")
    t_ok(not LibGrid_keepLooking(0, 0, 0, 0, 0), "an empty library")
    t_ok(not LibGrid_keepLooking(0, 14, 50, 50, 0), "the server total reached")
    t_ok(not LibGrid_keepLooking(0, 0, 100, 100, 0), "an empty page (served 0)")
end sub

' ---- (UX-1) Library refresh: the requests that reload up to the focused card

' The Limits a refresh asks for, the server serving every request fully (total titles, none hidden)
function t_ux1_plan(index as integer, total as integer) as object
    asks = []
    limit = LibGrid_refreshFirst(index)
    start = 0
    collected = 0
    while limit > 0 and asks.count() < 50
        asks.push(limit)
        n = limit
        if start + n > total then n = total - start
        collected = collected + n
        start = start + n
        if n = 0 then start = total
        limit = LibGrid_refreshNext(index, collected, start, total)
    end while
    return asks
end function

sub test_v1104_ux1_refresh_requests()
    t_eq(LibGrid_refreshCap(), 1956, "36 + 20 x 96")
    t_eq(LibGrid_cardsToShow(-1), 0, "no card")
    t_eq(LibGrid_cardsToShow(1500), 1518, "card 1500's row and two more (6 across)")
    t_eq(LibGrid_refreshFirst(1500), 420, "card 1500: the first request at most restoreCap (was one of 1560)")
    t_eq(LibGrid_refreshFirst(10), 36, "near the top: the first page")
    t_eq(LibGrid_refreshFirst(0), 36, "the first card")
    t_eq(LibGrid_refreshFirst(-1), 36, "no focus")
    far = t_ux1_plan(1500, 2000)
    t_eq(far.count(), 13, "card 1500: 13 requests")
    t_eq(far[0], 420, "first 420")
    ok = true
    for i = 1 to far.count() - 1
        if far[i] <> 96 then ok = false
    end for
    t_ok(ok, "then 96 each")
    t_eq(t_ux1_plan(10, 2000).count(), 1, "near the top: one request")
    t_eq(t_ux1_plan(300, 2000).count(), 1, "within restoreCap: one request")
    capped = t_ux1_plan(5000, 9000)
    sum = 0
    for each n in capped
        sum = sum + n
    end for
    t_eq(sum, 1956, "a far card: at most refreshCap cards")
    t_eq(capped.count(), 17, "in 17 requests")
    t_eq(t_ux1_plan(1500, 500).count(), 2, "the end of a smaller library stops it")
    t_eq(LibGrid_refreshNext(1500, 1519, 1519, 2000), 0, "the focused card's screen in: done")
    t_eq(LibGrid_refreshNext(1500, 100, 1500, 2000), 96, "titles hidden by the limit: keep going by shown cards")
    t_eq(LibGrid_refreshNext(5000, 1900, 1900, 9000), 56, "the last request cut at the cap")
    t_eq(LibGrid_refreshNext(5000, 1956, 1956, 9000), 0, "the cap reached")
    t_eq(LibGrid_refreshNext(500, 300, 300, 300), 0, "the server total reached")
    t_eq(LibGrid_restoreLimit(1500, LibGrid_restoreCap()), 420, "the restore path unchanged")
    t_eq(LibGrid_restoreLimit(100, 1000), 132, "restoreLimit unchanged")
end sub

' ---- (UX-3) the Home hero's buttons

sub test_v1104_ux3_hero_use()
    t_eq(QuickPlay_heroUse(0, "Series"), "quick", "Play on a series: as the Play key (was open)")
    t_eq(QuickPlay_heroUse(0, "Season"), "quick", "a season: its first unwatched")
    t_eq(QuickPlay_heroUse(0, "BoxSet"), "quick", "a collection: its first unwatched film")
    t_eq(QuickPlay_heroUse(0, "Movie"), "play", "a film: itself")
    t_eq(QuickPlay_heroUse(0, "Episode"), "play", "an episode: itself")
    t_eq(QuickPlay_heroUse(0, "Video"), "play", "a video: itself")
    t_eq(QuickPlay_heroUse(0, "Folder"), "open", "nothing to play: its page")
    t_eq(QuickPlay_heroUse(0, ""), "open", "no type: its page")
    t_eq(QuickPlay_heroUse(1, "Series"), "favorite", "Favorite")
    t_eq(QuickPlay_heroUse(1, "Movie"), "favorite", "Favorite on a film")
    t_eq(QuickPlay_heroUse(2, "Series"), "open", "More Information on a series")
    t_eq(QuickPlay_heroUse(2, "Movie"), "open", "More Information on a film")
end sub

' ---- (UX-4) Search: the last term for the session

sub test_v1104_ux4_search_term()
    srv = { url: "http://nas:8096", userId: "u1" }
    k = Items_searchKey(srv)
    t_eq(k, "http://nas:8096|u1", "server and user")
    t_eq(Items_searchKey(invalid), "", "no server")
    t_eq(Items_searchKey({ url: "http://nas:8096" }), "", "no user")
    memo = Items_rememberTerm(k, "  dune ")
    t_eq(memo.term, "dune", "trimmed")
    t_eq(Items_recallTerm(memo, k), "dune", "the same server and profile")
    t_eq(Items_recallTerm(memo, Items_searchKey({ url: "http://nas:8096", userId: "kid" })), "", "another profile: empty")
    t_eq(Items_recallTerm(memo, Items_searchKey({ url: "http://other:8096", userId: "u1" })), "", "another server: empty")
    t_eq(Items_recallTerm(memo, ""), "", "no key")
    t_eq(Items_recallTerm(invalid, k), "", "nothing kept")
    t_eq(Items_recallTerm({}, k), "", "an empty memo")
    t_eq(Items_recallTerm(Items_rememberTerm(k, ""), k), "", "an emptied box is remembered empty")
end sub

' ---- (AP-8) Notices: ties at the mark's second, and paging back to the mark

function t_ap8_ep(id as string, created as string) as object
    return { Id: id, Type: "Episode", Name: "Ep " + id, SeriesId: "s" + id, SeriesName: "Show " + id, ParentIndexNumber: 1, IndexNumber: 1, DateCreated: created, UserData: {} }
end function

function t_ap8_ids(list as object) as string
    out = []
    for each it in list
        out.push(it.Id)
    end for
    return out.join(",")
end function

' 7 titles at the same second: each announced once, none again on the next check (6 prefixes used to fit)
sub test_v1104_ap8_seven_at_one_second()
    old = { k: "k", n: "2026-12-01T09:00:00", s: ["old"], u: [], c: 1000, v: 2 }
    burst = []
    for i = 1 to 7
        burst.push(t_ap8_ep("e" + i.toStr(), "2026-12-01T10:00:00.5000000Z"))
    end for
    d = Live_freshItems(old, burst, "k", 2000)
    t_eq(d.fresh.count(), 7, "all 7 announced")
    t_eq(d.entry.n, "2026-12-01T10:00:00", "mark at their second")
    t_eq(d.entry.s.count(), 7, "all 7 ids kept at the mark")
    again = Live_freshItems(d.entry, burst, "k", 2100)
    t_eq(again.fresh.count(), 0, "none announced twice")
    ' an 8th arrives later at the very same second: announced, the 7 not again
    late = []
    late.append(burst)
    late.push(t_ap8_ep("e8", "2026-12-01T10:00:00Z"))
    third = Live_freshItems(again.entry, late, "k", 2200)
    t_eq(t_ap8_ids(third.fresh), "e8", "only the late one")
    t_eq(third.entry.s.count(), 8, "8 ids at the mark")
end sub

' Two ids with the same first 8 characters at the mark's second: the second one is not hidden
sub test_v1104_ap8_same_prefix_ids()
    a = t_ap8_ep("abcdefgh-1111", "2026-12-01T10:00:00Z")
    b = t_ap8_ep("abcdefgh-2222", "2026-12-01T10:00:00Z")
    d = Live_freshItems({ k: "k", n: "2026-12-01T09:00:00", s: [], u: [], c: 1000, v: 2 }, [a], "k", 2000)
    t_eq(t_ap8_ids(d.fresh), "abcdefgh-1111", "a announced")
    d2 = Live_freshItems(d.entry, [b, a], "k", 2100)
    t_eq(t_ap8_ids(d2.fresh), "abcdefgh-2222", "b announced too (a prefix match used to hide it)")
    ' an entry saved by v1.10.3 (8-character prefixes, no v) still matches by prefix
    legacy = { k: "k", n: "2026-12-01T10:00:00", s: ["abcdefgh"], u: [], c: 1000 }
    t_eq(Live_freshItems(legacy, [a], "k", 2000).fresh.count(), 0, "an older entry's prefix still matches")
    up = Live_freshItems(legacy, [a], "k", 2000)
    t_eq(up.entry.v, 2, "and the entry is saved in the new form")
    t_eq(up.entry.s, ["abcdefgh-1111"], "with the full id of what was at the mark")
end sub

' More titles at one second than the mark keeps: all of that second counts as seen ("*")
sub test_v1104_ap8_tie_overflow()
    many = []
    for i = 1 to Live_noticeTieMax() + 2
        many.push(t_ap8_ep("e" + i.toStr(), "2026-12-01T10:00:00Z"))
    end for
    d = Live_freshItems({ k: "k", n: "2026-12-01T09:00:00", s: [], u: [], c: 1000, v: 2 }, many, "k", 2000)
    t_eq(d.fresh.count(), 12, "all 12 announced")
    t_eq(d.entry.s, ["*"], "the whole second marked seen")
    t_eq(Live_freshItems(d.entry, many, "k", 2100).fresh.count(), 0, "none announced twice")
    newer = []
    newer.append(many)
    newer.unshift(t_ap8_ep("n1", "2026-12-01T10:00:01Z"))
    t_eq(t_ap8_ids(Live_freshItems(d.entry, newer, "k", 2200).fresh), "n1", "a newer second still announced")
end sub

sub test_v1104_ap8_need_older_page()
    page = []
    for i = 1 to 40
        page.push(t_ap8_ep("e" + i.toStr(), "2026-12-01T10:00:" + Right("0" + (59 - i).toStr(), 2) + "Z"))
    end for
    t_ok(Live_needOlderPage(page, "2026-12-01T09:00:00", 40), "a full page, all newer than the mark: the next one")
    t_ok(Live_needOlderPage(page, "2026-12-01T10:00:19", 40), "the oldest exactly at the mark: the next one (ties)")
    t_ok(not Live_needOlderPage(page, "2026-12-01T10:00:20", 40), "the oldest older than the mark: done")
    t_ok(not Live_needOlderPage(page, "", 40), "a baseline: one page")
    page.pop()
    t_ok(not Live_needOlderPage(page, "2026-12-01T09:00:00", 40), "a short page: the end of the list")
    t_eq(Live_noticePagesMax(), 5, "5 pages at most")
    t_eq(Live_noticeMarkOf({ n: "x", c: 1000 }, 1000 + 3 * 86400), "x", "3 days: still the mark")
    t_eq(Live_noticeMarkOf({ n: "x", c: 1000 }, 1001 + 3 * 86400), "", "more: a baseline")
end sub
