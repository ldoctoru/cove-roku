' v1.10.6 SE-04: a failed save whose undo the registry refused no longer refuses every later save for the
' session. A later save that writes the noted key itself replaces the unsaved change (nothing to undo first), and
' once it is saved the note goes. Any other noted key is still put back first, so storage never saves the
' unsaved change. The full registry is modelled with brs-mocks "writeMax": a value longer than n is refused (the
' undo puts back a longer value), a smaller one is taken.

function t_v1106_origJson() as string
    return FormatJson([{ id: "abc", name: "My NAS", url: "http://nas:8096", type: "emby", version: "4.8", cur: "u1", users: [{ i: "u1", n: "Ann", t: "tok1", a: "", p: "salthash" }, { i: "u2", n: "Bob", t: "tok2", a: "" }] }])
end function

sub t_v1106_mock(key as string, value as string)
    CreateObject("roRegistrySection", "__mockFail").write(key, value)
end sub

sub t_v1106_noPlans()
    for each op in ["write", "flush", "delete"]
        t_v1106_mock(op + "Plan", "")
    end for
    t_v1106_mock("writes", "0")
    t_v1106_mock("flushes", "0")
    t_v1106_mock("writeMax", "")
end sub

function t_v1106_saved(key as string) as string
    return CreateObject("roRegistrySection", "__mockFail").read("saved:Cove:" + key)
end function

function t_v1106_log() as string
    return CreateObject("roRegistrySection", "__mockFail").read("log")
end function

' Ann (active, with a PIN) and Bob on "abc", "abc" the active server
sub t_v1106_fresh()
    t_v1106_noPlans()
    t_v1106_mock("wipe", "1")
    Util_setUndoNotes({})
    Util_writeText("servers", t_v1106_origJson())
    Util_writeText("active", "abc")
    PrefScope_sync()
    t_v1106_mock("log", "")
end sub

' The PIN removal's flush fails and its undo (the longer list, with the PIN) is refused by the full registry:
' the list is noted with its saved value
sub t_v1106_pinRemovalUndoRefused()
    t_v1106_fresh()
    removed = ParseJson(t_v1106_origJson())
    removed[0].users[0].delete("p")
    t_v1106_mock("writeMax", FormatJson(removed).len().toStr())
    t_v1106_mock("flushPlan", "fail")
    t_ok(not Servers_setUserField("abc", "u1", "p", ""), "PIN removal: not saved")
    t_ok(Util_undoNotes().doesExist("servers"), "the list's refused undo is noted")
    t_eq(t_v1106_saved("servers"), t_v1106_origJson(), "the PIN removal isn't saved")
end sub

' The account as shown and as saved, the same: Ann active with her PIN on the active server "abc"
sub t_v1106_annOnAbc(what as string, profiles as integer)
    s = Servers_find("abc")
    t_ok(s <> invalid, what + ": the server is saved")
    if s = invalid then return
    t_eq(Servers_pinOf(s, "u1"), "salthash", what + ": Ann's PIN kept")
    t_eq(Servers_profiles(s).count(), profiles, what + ": profiles shown")
    t_eq(s.userId, "u1", what + ": Ann the active profile")
    a = Servers_active()
    t_ok(a <> invalid, what + ": an active server")
    if a <> invalid then t_eq(Util_toText(a.id), "abc", what + ": abc the active server")
    t_eq(PrefScope_current(), "u1", what + ": the settings Ann's")
    t_eq(t_v1106_saved("active"), "abc", what + ": saved active server abc")
    js = ParseJson(t_v1106_saved("servers"))
    t_ok(type(js) = "roArray" and js.count() = 1, what + ": one saved server")
    if type(js) <> "roArray" or js.count() <> 1 then return
    t_eq(Util_toText(js[0].cur), "u1", what + ": saved profile Ann")
    t_eq(js[0].users.count(), profiles, what + ": saved profiles")
    t_eq(Util_toText(js[0].users[0].p), "salthash", what + ": saved PIN Ann's")
end sub

' The recovery: Bob signs out (a smaller list, which the full registry takes); the list is saved without his
' profile and with Ann's PIN as last saved, the note goes, and later saves work again
sub test_v1106_se04_later_save_of_the_noted_key_recovers()
    t_v1106_pinRemovalUndoRefused()
    t_v1106_mock("log", "")
    t_ok(not Util_writeText("probe", "1"), "an unrelated save while the undo is refused: still not saved")
    t_eq(t_v1106_log(), "write:servers:fail", "only the undo tried")
    t_v1106_annOnAbc("before the recovery", 2)
    t_v1106_mock("log", "")
    t_ok(Servers_removeUser("abc", "u2"), "Bob's sign-out (smaller than the noted change): saved")
    t_eq(t_v1106_log().instr("flush:ok"), t_v1106_log().len() - 8, "flushed once, last")
    t_eq(Util_undoNotes().count(), 0, "nothing noted any more")
    t_v1106_annOnAbc("after Bob's sign-out", 1)
    t_ok(Util_writeText("probe", "1"), "an unrelated save: saved again")
    t_eq(t_v1106_saved("probe"), "1", "and in storage")
    t_v1106_annOnAbc("after a later save", 1)
    t_v1106_mock("restart", "1")
    Util_setUndoNotes({})
    t_v1106_annOnAbc("after a restart", 1)
    t_v1106_fresh()
end sub

' The recovery save's own flush fails and its undo is refused too: the note keeps the value last saved (with
' the PIN, both profiles), not the unsaved PIN removal nor the unsaved sign-out; a later working registry puts
' that back
sub test_v1106_se04_recovery_save_refused_keeps_saved_value()
    t_v1106_pinRemovalUndoRefused()
    t_v1106_mock("flushPlan", "fail")
    t_ok(not Servers_removeUser("abc", "u2"), "Bob's sign-out: flush refused, not saved")
    notes = Util_undoNotes()
    t_ok(notes.doesExist("servers"), "the list still noted")
    if notes.doesExist("servers") then t_eq(Util_toText(notes.servers.v), t_v1106_origJson(), "noted as last saved")
    t_v1106_annOnAbc("after the refused sign-out", 2)
    t_v1106_noPlans()
    t_ok(Util_writeText("probe", "1"), "the registry works again: saved")
    t_eq(t_v1106_saved("servers"), t_v1106_origJson(), "the list saved as before")
    t_eq(Util_undoNotes().count(), 0, "nothing noted")
    t_v1106_annOnAbc("after the registry works again", 2)
    t_v1106_fresh()
end sub

' The recovery save's flush fails but its undo is taken: memory is the saved value again, the note goes
sub test_v1106_se04_recovery_save_undone_clears_note()
    t_v1106_pinRemovalUndoRefused()
    t_v1106_mock("writeMax", "")
    t_v1106_mock("flushPlan", "fail")
    t_ok(not Servers_removeUser("abc", "u2"), "Bob's sign-out: flush refused, not saved")
    t_eq(Util_undoNotes().count(), 0, "the list put back: nothing noted")
    t_eq(CreateObject("roRegistrySection", "Cove").read("servers"), t_v1106_origJson(), "memory holds the saved list")
    t_v1106_annOnAbc("after the undone sign-out", 2)
    t_v1106_fresh()
end sub

' Home and storage on the same account: a refused switch away (the active key noted) is never saved by a later
' save of the list alone
sub test_v1106_se04_other_noted_key_still_put_back_first()
    t_v1106_fresh()
    t_v1106_mock("writePlan", "ok,fail")
    t_v1106_mock("flushPlan", "fail")
    t_ok(not Servers_setActive(""), "switch away: not saved")
    t_ok(Util_undoNotes().doesExist("active"), "the active key noted")
    t_v1106_mock("writePlan", "fail")
    t_v1106_mock("log", "")
    t_ok(not Servers_removeUser("abc", "u2"), "Bob's sign-out while the active key can't be put back: not saved")
    t_eq(t_v1106_log(), "write:active:fail", "only the active key's undo tried, nothing flushed")
    t_v1106_annOnAbc("the switch away never saved", 2)
    t_v1106_fresh()
end sub
