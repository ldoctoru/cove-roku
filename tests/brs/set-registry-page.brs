' (review19 PR9) The Settings model page for tests/brs/set-registry.brs (component SetRegistry): every deployed
' SettingsPages function (each tab's and sub-list's rows) and the deployed SettingsScreen applyValue with the helpers
' it calls (guarded, runAct, labelOf, serverKey, ...) run on this page against the mocked registry, so the rows (ids,
' labels, values, choices, defaults) and what each choice / switch writes can be compared with the snapshot taken at
' df85a52 (tests/scripts/settings-registry.json). Faked here: draw (the page is not drawn), the PIN steps, the
' keyboard and the choice list (askPin, notice, askName, openPop, openRatingChoice), profileAction, profileChanged,
' removeServer and signOutProfile (none runs in a sweep: they are recorded).

sub init()
    if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get() })
    m.calls = []
    m.libs = []
    m.libsLoaded = true
    m.libError = ""
    m.menuLib = ""
    m.menuServer = ""
    m.menuProfile = ""
    m.bzStatus = ""
    m.v18Admin = true
    m.caps = { ac3: true, eac3: true, dts: true }
    m.version = "9.9.9"
    m.device = "Roku Test (0000X)  ·  Roku OS 15.0"
    m.tabList = settingsTabs()
    m.stack = [newEntry("general")]
    m.guardOk = false
end sub

sub draw()
end sub

sub askPin(q as object, act as dynamic)
    m.calls.push("askPin:" + Util_toText(q.goal))
end sub

sub notice(text as string)
    m.calls.push("notice")
end sub

sub askName(what as string, title as string, current as string)
    m.calls.push("askName:" + what)
end sub

sub openPop(r as object)
    m.calls.push("openPop:" + Util_toText(r.id))
end sub

sub openRatingChoice()
    m.calls.push("openRatingChoice")
end sub

sub profileAction(choiceId as string, userId as string)
    m.calls.push("profileAction:" + choiceId)
end sub

sub profileChanged(userId as string)
    m.calls.push("profileChanged")
end sub

sub removeServer(id as string)
    m.calls.push("removeServer")
end sub

sub signOutProfile(userId as string)
    m.calls.push("signOutProfile")
end sub

' The whole registry as { "section/key": value } (the mock's control section left out)
function sr_dump() as object
    out = {}
    reg = createObject("roRegistry")
    for each name in reg.getSectionList()
        if name <> "__mockFail"
            sec = createObject("roRegistrySection", name)
            for each k in sec.getKeyList()
                out[name + "/" + k] = sec.read(k)
            end for
        end if
    end for
    return out
end function

sub sr_restore(saved as object)
    reg = createObject("roRegistry")
    for each name in reg.getSectionList()
        if name <> "__mockFail" then reg.delete(name)
    end for
    for each path in saved
        at = Instr(1, path, "/")
        sec = createObject("roRegistrySection", path.left(at - 1))
        sec.write(path.mid(at), saved[path])
        sec.flush()
    end for
    m.global.theme = Theme_get()
end sub

' The keys whose value changed, was added or was removed: "section/key=before>after" sorted
function sr_diff(a as object, b as object) as string
    keys = {}
    for each k in a
        keys[k] = true
    end for
    for each k in b
        keys[k] = true
    end for
    out = []
    for each k in keys
        va = "<none>"
        vb = "<none>"
        if a.doesExist(k) then va = a[k]
        if b.doesExist(k) then vb = b[k]
        if va <> vb then out.push(k + "=" + va + ">" + vb)
    end for
    out.sort()
    return Util_join(out, " ; ")
end function

' Interface: the fixture (two servers, two profiles on the first, two libraries); the registry state every sweep
' starts from
function prime(a = invalid as dynamic) as object
    servers = [
        { id: "s1", name: "Home NAS", url: "http://10.0.0.2:8096", type: "jellyfin", version: "10.10.3", cur: "u1", users: [{ i: "u1", n: "Ann", t: "tok1", a: "", p: "" }, { i: "u2", n: "Bob", t: "tok2", a: "", p: "", r: "PG-13" }] },
        { id: "s2", name: "Remote Emby", url: "https://emby.example.com", type: "emby", version: "4.8", cur: "v1", users: [{ i: "v1", n: "Cleo", t: "tok3", a: "" }] }
    ]
    Util_writeAll([{ k: "active", v: "s1" }, { k: "servers", v: FormatJson(servers) }])
    PrefScope_sync()
    srv = Servers_find("s1")
    m.top.server = srv
    m.libs = [
        { id: "L1", title: "Movies", kind: "movies", collectionType: "movies" },
        { id: "L2", title: "Shows", kind: "tvshows", collectionType: "tvshows" }
    ]
    m.menuServer = "s2"
    m.menuProfile = "u2"
    m.baseline = sr_dump()
    return { userId: Util_toText(srv.userId), keys: m.baseline.count() }
end function

' A row as the snapshot keeps it: kind|id|label|value|cur|on|dim|target|options (id=label, swatch)
function sr_row(r as object) as string
    opts = []
    if type(r.options) = "roArray"
        for each o in r.options
            s = Util_toText(o.id) + "=" + Util_toText(o.label)
            if o.swatch <> invalid then s = s + "#" + Util_toText(o.swatch)
            opts.push(s)
        end for
    end if
    on = ""
    if r.on <> invalid then on = Util_toText(r.on)
    text = Util_toText(r.label)
    if r.kind = "head" or r.kind = "note" then text = Util_toText(r.text)
    cols = ""
    if type(r.cols) = "roArray"
        parts = []
        for each c in r.cols
            parts.push(Util_toText(c))
        end for
        cols = Util_join(parts, ",")
    end if
    return Util_join([Util_toText(r.kind), Util_toText(r.id), text, Util_toText(r.value), Util_toText(r.cur), on, Util_toText(Util_flag(r, "dim")), Util_toText(r.target), Util_join(opts, ","), Util_toText(r.sub), cols], "|")
end function

' The interpreter's FormatJson leaves quotes and backslashes unescaped: the snapshot keeps them as ' and <bs>
function sr_safe(s as string) as string
    return s.replace(chr(92), "<bs>").replace(chr(34), "'")
end function

function sr_entry(pid as string, order as boolean) as object
    e = newEntry(pid)
    e.order = order
    return e
end function

function sr_rowsOf(pid as string, order as boolean) as object
    tabId = pid
    if pid.left(4) = "home" then tabId = "home"
    if pid.left(8) = "navPlace" then tabId = "general"
    if pid = "libOrder" then tabId = "libraries"
    if pid.left(4) = "srv:" or pid = "bazarr" then tabId = "connect"
    if pid.left(5) = "prof:" then tabId = "profiles"
    m.stack = [newEntry(tabId)]
    if tabId <> pid then m.stack.push(sr_entry(pid, order))
    return pageRows(m.stack.peek())
end function

' Interface: { pid, order } the page's rows as snapshot lines, and its title
function page(a as object) as object
    rows = sr_rowsOf(a.pid, a.order = true)
    out = []
    for each r in rows
        out.push(sr_safe(sr_row(r)))
    end for
    return { title: sr_safe(pageTitle(m.stack.peek())), rows: out }
end function

' Interface: { pid, order } every choice value and both switch states of the page applied, each from the fixture
' state: [ "id=value -> registry diff ; themeChanged ; action ; calls" ]
function sweep(a as object) as object
    rows = sr_rowsOf(a.pid, a.order = true)
    applies = []
    for each r in rows
        ' (Set All Libraries confirms with a toast, which needs the scene: its row and choices are in the page lines)
        if r.kind = "choice" and Util_toText(r.id) = "libSetAll"
        else if r.kind = "choice" and type(r.options) = "roArray"
            for each o in r.options
                applies.push({ id: Util_toText(r.id), value: Util_toText(o.id) })
            end for
        else if r.kind = "switch"
            applies.push({ id: Util_toText(r.id), value: "on" })
            applies.push({ id: Util_toText(r.id), value: "off" })
        end if
    end for
    out = []
    stack = m.stack
    for each ap in applies
        sr_restore(m.baseline)
        m.stack = stack
        m.calls = []
        m.top.themeChanged = false
        m.top.action = {}
        applyValue(ap.id, ap.value)
        act = m.top.action
        actId = ""
        if Util_isAA(act) and act.id <> invalid then actId = Util_toText(act.id)
        out.push(sr_safe(ap.id + "=" + ap.value + " -> " + sr_diff(m.baseline, sr_dump()) + " ; theme " + Util_toText(m.top.themeChanged) + " ; action " + actId + " ; " + Util_join(m.calls, ",")))
    end for
    sr_restore(m.baseline)
    return out
end function

' Interface: the tabs [id|label|icon]
function tabs(a = invalid as dynamic) as object
    out = []
    for each tb in settingsTabs()
        out.push(tb.id + "|" + tb.label + "|" + tb.icon)
    end for
    return out
end function
