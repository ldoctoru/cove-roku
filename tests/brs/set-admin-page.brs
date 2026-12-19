' (review19 PR9) Manage Server for tests/brs/set-admin.brs (component SetAdmin): EVERY deployed ServerAdminScreen sub
' runs here in the deployed XML's interface and children (the real AdminList), with the stand-in ApiTask
' (tests/brs/find-task.brs). The test answers each request when it chooses, by the order the page sent it (sa_all
' keeps every task the page started; the page prunes its own list).

sub sa_seen()
    if m.saAll = invalid then m.saAll = []
    for each t in m.running
        known = false
        for each x in m.saAll
            if x.isSameNode(t) then known = true
        end for
        if not known then m.saAll.push(t)
    end for
end sub

' Interface: after Main set the server (its info, sessions, tasks and hints asked for)
function opened(a = invalid as dynamic) as object
    sa_seen()
    return sa_probe()
end function

' Interface: everything asked for again (the server back after a restart: onPing's loadAll)
function reload(a = invalid as dynamic) as object
    loadAll()
    sa_seen()
    return sa_probe()
end function

' Interface: { n, code, json } the n-th request answers (with its own tag, as ApiTask does)
function answer(a as object) as object
    sa_seen()
    t = m.saAll[a.n]
    if t = invalid then return { missing: true }
    t.response = { code: a.code, json: a.json, error: "", tag: t.request.tag }
    sa_seen()
    return sa_probe()
end function

' Interface: the page leaves the stack (MainScene.detachScreen: released)
function release(a = invalid as dynamic) as object
    if m.top.hasField("released") then m.top.released = true
    return sa_probe()
end function

function sa_probe(a = invalid as dynamic) as object
    kinds = []
    for each t in m.saAll
        kinds.push(Util_toText(t.request.tag.kind))
    end for
    rows = []
    for each r in m.list.rows
        rows.push(Util_toText(r.label))
    end for
    return { name: m.nameLabel.text, info: m.infoLabel.text, note: m.noteLabel.text, kinds: Util_join(kinds, ","), rows: Util_join(rows, " / "), streams: m.streams, denied: m.denied = true }
end function
