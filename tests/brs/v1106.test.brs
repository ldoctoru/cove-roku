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

' ---- (v1.10.6 AP-8) more than 10 titles at the mark's second: kept by their tails (last 8 characters), so one
' added later at that very second is announced; more than 30 there: ["*"] as before (known limit)

function t_v1106_long(tag as string, i as integer) as string
    return String(24, "f") + tag + Right("0000000" + i.toStr(), 7)
end function

function t_v1106_ep(id as string, created as string) as object
    return { Id: id, Type: "Episode", Name: "Ep " + id, SeriesId: "s" + id, SeriesName: "Show " + id, ParentIndexNumber: 1, IndexNumber: 1, DateCreated: created, UserData: {} }
end function

' n titles at 10:00:00 tagged tag (0 .. n-1), then the old one at 09:00:00
function t_v1106_tied(tag as string, n as integer) as object
    out = []
    for i = n - 1 to 0 step -1
        out.push(t_v1106_ep(t_v1106_long(tag, i), "2026-12-01T10:00:00Z"))
    end for
    out.push(t_v1106_ep("old1", "2026-12-01T09:00:00Z"))
    return out
end function

function t_v1106_markEntry() as object
    return Live_freshItems(invalid, [t_v1106_ep("old1", "2026-12-01T09:00:00Z")], "k", 1000).entry
end function

sub test_v1106_ap8_mark_second_over_10_kept_by_tail()
    e0 = t_v1106_markEntry()
    d = Live_freshItems(e0, t_v1106_tied("m", 25), "k", 1060)
    t_eq(d.fresh.count(), 25, "the 25 at one second announced")
    e1 = d.entry
    t_eq(e1.n, "2026-12-01T10:00:00", "the mark at that second")
    t_eq(FormatJson(e1.s), "[""*""]", "an older Cove reads all of that second as seen")
    t_eq(Live_listOrEmpty(e1.st).count(), 25, "their 25 tails kept")
    full10 = []
    for i = 0 to 9
        full10.push(t_v1106_long("m", i))
    end for
    t_ok(FormatJson(e1.st).len() <= FormatJson(full10).len(), "no more room than 10 full ids")
    ' (one more title added later at that very second)
    later = t_v1106_tied("m", 26)
    d = Live_freshItems(e1, later, "k", 1120)
    t_eq(d.fresh.count(), 1, "the title added later at the mark's second is announced")
    if d.fresh.count() = 1 then t_eq(Util_toText(d.fresh[0].Id), t_v1106_long("m", 25), "it is the new one")
    t_eq(Live_listOrEmpty(d.entry.st).count(), 26, "26 tails kept")
    d = Live_freshItems(d.entry, later, "k", 1180)
    t_eq(d.fresh.count(), 0, "the next check: nothing again")
    ' (an unfinished catch-up keeps the mark's tails)
    inc = Live_freshItems(e1, later, "k", 1240, { complete: false, tail: [], next: 200 })
    t_eq(FormatJson(inc.entry.st), FormatJson(e1.st), "an unfinished check keeps the mark's tails")
    t_ok(Live_entryChanged(e1, { k: "k", n: e1.n, s: e1.s, u: e1.u, c: e1.c, v: 2 }), "dropping the tails is a change to save")
end sub

sub test_v1106_ap8_mark_second_over_30_known_limit()
    e0 = t_v1106_markEntry()
    d = Live_freshItems(e0, t_v1106_tied("x", 31), "k", 1060)
    t_eq(d.fresh.count(), 31, "the 31 announced")
    t_eq(FormatJson(d.entry.s), "[""*""]", "more than 30: the wildcard")
    t_eq(Live_listOrEmpty(d.entry.st).count(), 0, "no tails")
    d = Live_freshItems(d.entry, t_v1106_tied("x", 32), "k", 1120)
    t_eq(d.fresh.count(), 0, "(known limit) a later title at that second is not announced")
end sub

' 10 or fewer at the mark's second: full ids as before, no tails
sub test_v1106_ap8_mark_second_up_to_10_full_ids()
    d = Live_freshItems(t_v1106_markEntry(), t_v1106_tied("f", 10), "k", 1060)
    t_eq(Live_listOrEmpty(d.entry.s).count(), 10, "10 full ids")
    t_eq(d.entry.st, invalid, "no tails")
    d = Live_freshItems(d.entry, t_v1106_tied("f", 11), "k", 1120)
    t_eq(d.fresh.count(), 1, "the 11th announced")
    t_eq(FormatJson(d.entry.s), "[""*""]", "11: the wildcard")
    t_eq(Live_listOrEmpty(d.entry.st).count(), 11, "with 11 tails")
end sub
