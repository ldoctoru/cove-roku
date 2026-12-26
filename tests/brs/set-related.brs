sub Main()
    t_begin("set-related")
    g = createObject("roSGNode", "SetGlobal")
    t_ok(g <> invalid, "theme ready")
    srv = { id: "s", userId: "u" }
    t_case("activity_same_item_replaced")
    p = createObject("roSGNode", "SetActivity")
    p.server = srv
    p.item = { id: "x", title: "First" }
    r = p.callFunc("captureActivity", { keep: true })
    t_ok(r.pending, "first load")
    p.item = { id: "x", title: "Second" }
    r = p.callFunc("captureActivity", {})
    t_ok(r.pending, "late error cannot consume current request")
    t_eq(r.label, "Loading...", "late error not drawn")
    t_case("notice_read_after_new_list")
    n = createObject("roSGNode", "SetNotices")
    n.server = srv
    r = n.callFunc("noticeProbe", { mark: true })
    t_eq(r.busy, true, "a spinner until the list answers")
    old = n.ask.gen
    r = n.callFunc("noticeProbe", { reload: true })
    n.answer = { op: "list", gen: n.ask.gen, serverId: "s", userId: "u", error: "offline" }
    n.answer = { op: "readOne", gen: old, serverId: "s", userId: "u", unread: 2 }
    n.answer = { op: "list", gen: old, serverId: "s", userId: "u", error: "obsolete" }
    r = n.callFunc("noticeProbe", {})
    t_eq(r.count, 7, "old mark cannot change count")
    t_ok(r.status.instr("offline") >= 0, "current failure kept")
    t_eq(r.busy, false, "and no spinner over it")
    r = n.callFunc("noticeProbe", { mark: true })
    n.answer = { op: "readOne", gen: n.ask.gen, serverId: "s", userId: "u", unread: 1 }
    t_eq(n.callFunc("noticeProbe", {}).count, 1, "current mark accepted")
    t_end()
end sub
