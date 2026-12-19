' (review19 PR7 round 1) A player page for tests/brs/player-visit.brs (component PlayerVisitPage): the DEPLOYED
' PlayerScreen begin (the item field's onChange, as on the player), requestInfo, askIntros, get, onResponse,
' startWhenReady, takePreInfo, onIntrosAnswer and discardPending run here. ApiTask is a stand-in (fields only): a
' reply is delivered by setting its response field, so the real observer (onResponse) gets it, late, as on the
' device. Faked: resetState (the parts begin reads), the drawing, and onInfo (records which reply started the title).

sub init()
    m.top.server = { url: "https://jf.example.com", userId: "u1", token: "tk", type: "jellyfin" }
    m.watchdog = {}
    m.pending = []
    m.tasks = []
    m.calls = []
    m.visitGen = 0
    m.preInfoGen = -1
    m.preInfo = invalid
    m.infoAnswer = invalid
    m.waitUser = false
    m.waitIntros = false
    m.keepClock = false
    m.startClock = invalid
    m.ffClock = invalid
    m.sessionMaxBitrate = invalid
    m.closing = false
end sub

sub resetState()
    m.next = invalid
    m.epWaiting = invalid
    m.epPanelWanted = false
    m.pf = { rewind: 0 }
    m.opts = { audio: -1, sub: -1, maxBitrate: 0, sourceId: "" }
    m.closing = false
end sub
sub drawTitleMeta()
end sub
sub showLoading(pct as integer, note as string)
end sub
sub playerMark(stepName as string)
end sub
function tasksHolder() as dynamic
    return invalid
end function
sub onInfo(r as object)
    m.calls.push(Util_toText(r.json.Id) + "@" + Util_toText(r.json.Mark))
end sub

' A title starts (the item field set: begin runs from its onChange); the account's audio preference is answered at
' once, so only the item and intros replies are left; returns the new requests { kind, itemId, index }
function visit(item as object) as object
    m.top.item = item
    return newTasks()
end function

' Back during the intros / the last intro ended (playAfterIntro): the film itself
function toFilm(a as object) as object
    m.top.item = m.top.item.after
    return newTasks()
end function

function newTasks() as object
    out = []
    for each t in m.pending
        known = false
        for each k in m.tasks
            if k.isSameNode(t) then known = true
        end for
        if not known
            m.tasks.push(t)
            out.push({ kind: t.request.tag.kind, itemId: t.request.tag.itemId, index: m.tasks.count() - 1 })
        end if
    end for
    for each o in out
        if o.kind = "user" then answer({ index: o.index, code: 200, json: {} })
    end for
    return out
end function

' a = { index, code, json }: the server's reply to request index, now (late or not)
function answer(a as object) as object
    t = m.tasks[a.index]
    t.response = { code: a.code, json: a.json, tag: t.request.tag }
    return seen()
end function

' The titles started so far (onInfo: "id@mark", in order) and the item playing
function seen() as object
    return { candidate: Util_toText(Util_field(m.next, "Id")), waiting: m.epWaiting <> invalid, calls: Util_join(m.calls, ","), item: Util_toText(m.top.item.id) }
end function

' Back / a Home reset (close: closing, the downloads discarded)
sub leave()
    m.closing = true
    discardPending()
end sub

function askEpisodes(start as boolean) as object
    if start
        srv = m.top.server
        srv.maxRating = "PG"
        m.top.server = srv
        requestEpisodes("series", false)
    end if
    return newTasks()
end function

sub useQueue()
end sub

sub buildTools()
end sub
