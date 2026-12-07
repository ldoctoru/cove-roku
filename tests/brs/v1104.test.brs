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
