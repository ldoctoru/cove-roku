' (review19 PR9) The Settings page for tests/brs/set-async.brs and set-look.brs (component SetScreen): EVERY deployed
' SettingsScreen and SettingsPages sub runs here (init, draw, the keys, the tabs and sub-lists, the async handlers),
' in the deployed SettingsScreen.xml children, with stand-ins for the tasks (ApiTask, MissingArtTask, BazarrTask:
' tests/brs/find-task.brs), PinFlow and DiagnosticsScreen (tests/brs/set-standin.brs). The test answers each request
' when it chooses, by the order the page asked for it (st_seen keeps every task the page started, so a late answer
' of a replaced one can be delivered). m.global.theme comes from the SetGlobal helper made first.

' Every task the page has started, by kind, in order (the page keeps only its current one)
sub st_seen()
    if m.stSeen = invalid then m.stSeen = { views: [], admin: [], bazarr: [] }
    st_add("views", m.libTask)
    st_add("admin", m.v18AdminTask)
    st_add("bazarr", m.bzTask)
end sub

sub st_add(kind as string, t as dynamic)
    if t = invalid then return
    for each x in m.stSeen[kind]
        if x.isSameNode(t) then return
    end for
    m.stSeen[kind].push(t)
end sub

' Interface: { bazarr } Bazarr set up (before the server is given: Main sets the page's server field, as MainScene
' does, which asks for the libraries and the admin check)
function prime(a as object) as object
    if a.bazarr = true then Bazarr_saveConfig({ url: "https://bazarr.example.com", user: "ann", pass: "secret" })
    m.top.setFocus(true)
    return {}
end function

' Interface: after Main set the server (again: a profile change asks for the libraries again)
function open(a = invalid as dynamic) as object
    st_seen()
    return probe()
end function

' Interface: { n, code, libs: [[id, title, type]] } the n-th libraries request answers
function answerViews(a as object) as object
    st_seen()
    t = m.stSeen.views[a.n]
    if t = invalid then return { missing: true }
    items = []
    if type(a.libs) = "roArray"
        for each l in a.libs
            items.push({ Id: l[0], Name: l[1], CollectionType: l[2] })
        end for
    end if
    r = { code: a.code, json: invalid, error: "", tag: { kind: "views" } }
    if a.code = 200 then r.json = { Items: items }
    t.response = r
    st_seen()
    return probe()
end function

' Interface: { n, admin } the n-th admin check answers
function answerAdmin(a as object) as object
    st_seen()
    t = m.stSeen.admin[a.n]
    if t = invalid then return { missing: true }
    t.result = { code: 200, isAdmin: a.admin = true }
    st_seen()
    return probe()
end function

' Interface: { n, ok, error } the n-th Bazarr test answers
function answerBazarr(a as object) as object
    st_seen()
    t = m.stSeen.bazarr[a.n]
    if t = invalid then return { missing: true }
    t.response = { ok: a.ok = true, error: Util_toText(a.error) }
    st_seen()
    return probe()
end function

' Interface: { tab, push } the tab chosen on the tab row (and a sub-list opened in it), the focus in its rows
function go(a as object) as object
    for i = 0 to m.tabList.count() - 1
        if m.tabList[i].id = a.tab then selectTab(i)
    end for
    if m.zone = "overview"
        onKeyEvent("OK", true)
    else
        enterContent()
    end if
    if Util_toText(a.push) <> "" then pushPage(a.push)
    st_seen()
    return probe()
end function

' Interface: { key } the focus put on the row with this key (SetRows.keyOf), the page drawn again
function focusKey(a as object) as object
    m.zone = "content"
    m.stack.peek().key = a.key
    draw()
    return probe()
end function

' Interface: { key } a remote key pressed (onKeyEvent, as the focus chain gives it to the page)
function press(a as object) as object
    m.top.action = {}
    used = onKeyEvent(a.key, true)
    st_seen()
    p = probe()
    p.used = used
    return p
end function

' Interface: { ok, tag } the PIN steps end (PinFlow's result)
function pinDone(a as object) as object
    m.top.action = {}
    m.pinFlow.result = { ok: a.ok = true, tag: a.tag }
    return probe()
end function

' Interface: the page leaves the stack (MainScene.detachScreen on a Home reset: released)
function release(a = invalid as dynamic) as object
    if m.top.hasField("released") then m.top.released = true
    return probe()
end function

' Interface: Settings → About → Diagnostics opened (the stand-in page)
function openDiag(a = invalid as dynamic) as object
    openDiagnostics()
    return probe()
end function

' Interface: { at } (a row key; "" = the focused row) the page as drawn: the tabs, that row's nodes, the choice list
function look(a = invalid as dynamic) as object
    tabs = []
    for each u in m.tabNodes
        st = "rest"
        if u.focused then st = "focus"
        if u.selected then st = "sel"
        tabs.push({ text: u.text, state: st, x: u.translation[0], w: u.controlWidth, sub: u.subtype() })
    end for
    want = ""
    at = -1
    if a <> invalid and a.at <> invalid then want = a.at
    if want = "" and focusedRow() <> invalid
        want = SetRows_keyOf(focusedRow())
        at = m.focusables[m.focus]
    end if
    row = invalid
    for i = 0 to m.rows.count() - 1
        hit = SetRows_keyOf(m.rows[i]) = want
        if at >= 0 then hit = i = at
        if hit and row = invalid and m.nodes[i].bg <> invalid
            n = m.nodes[i]
            row = { kind: m.rows[i].kind, fill: n.bg.blendColor, fillUri: n.bg.uri, h: n.bg.height, w: n.bg.width, text: n.lab.text, textColor: n.lab.color,
                font: n.lab.font.uri, size: n.lab.font.size, labX: n.lab.translation[0], labW: n.lab.width, chevron: n.chev <> invalid, value: "", valColor: "", valX: 0, valW: 0,
                toggle: n.sw <> invalid, on: false, onLight: false, swX: 0, subs: n.subs.count() }
            if n.chev <> invalid then row.chevColor = n.chev.blendColor
            if n.val <> invalid
                row.value = n.val.text
                row.valColor = n.val.color
                row.valX = n.val.translation[0]
                row.valW = n.val.width
            end if
            if n.sw <> invalid
                row.on = n.sw.on
                row.onLight = n.sw.onLight
                row.swX = n.sw.translation[0]
                row.swSub = n.sw.subtype()
            end if
        end if
    end for
    pop = { visible: m.popLayer.visible }
    if m.pop <> invalid
        opts = []
        for each o in m.pop.opts
            s = o.label
            if o.checked then s = s + "*"
            opts.push(s)
        end for
        pop.uri = m.popPanel.uri
        pop.blend = m.popPanel.blendColor
        pop.title = m.popTitle.text
        pop.opts = Util_join(opts, ",")
        pop.focus = m.pop.opts[m.pop.focus].label
    end if
    return { tabs: tabs, row: row, pop: pop, zone: m.zone, page: m.stack.peek().id, focusKey: want, line: m.lineRect.color, bg: m.bgRect.color }
end function

' Interface: { key } a registry value as saved (Cove section)
function saved(a as object) as string
    return Util_readText(a.key)
end function

function probe(a = invalid as dynamic) as object
    keys = []
    for each i in m.focusables
        keys.push(SetRows_keyOf(m.rows[i]))
    end for
    fk = ""
    r = focusedRow()
    if r <> invalid then fk = SetRows_keyOf(r)
    act = m.top.action
    actId = ""
    if Util_isAA(act) and act.id <> invalid then actId = Util_toText(act.id)
    diagReleased = false
    if m.diag <> invalid then diagReleased = m.diag.released = true
    labels = []
    for each row in m.rows
        if row.kind = "note" then labels.push(Util_toText(row.text)) else labels.push(Util_toText(row.label))
    end for
    overviewColor = ""
    if m.overview.visible then overviewColor = m.overview.getChild(0).color
    help = ""
    for each row in m.rows
        if row.kind = "keys" then help = help + Util_toText(row.sub)
    end for
    return { help: help, controls: m.list.getChildCount(), overviewColor: overviewColor, tab: m.tabList[m.tab].id, zone: m.zone, page: m.stack.peek().id, depth: m.stack.count(), focusKey: fk, keys: Util_join(keys, ","),
        labels: Util_join(labels, " / "), bzStatus: m.bzStatus, libsLoaded: m.libsLoaded = true, libError: m.libError, libs: m.libs.count(),
        notices: m.pinFlow.notices, pins: m.pinFlow.asks, retired: m.pinFlow.retired, action: actId, admin: m.v18Admin = true,
        views: m.stSeen.views.count(), admins: m.stSeen.admin.count(), bzTasks: m.stSeen.bazarr.count(), diagReleased: diagReleased, keysFocus: m.keys.hasFocus() }
end function
