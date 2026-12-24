' (review19 PR6) A person page for tests/brs/details-look.brs (component PersonCuePage) whose focus really moves: its
' focusedChild observer runs the deployed PersonScreen onFocusChanged as on the device, with the deployed onKeyEvent,
' the heart (drawFav: a real UiPill), enterHead, leaveHead and focusedCard. Faked: the load and the favourite request.

sub init()
    if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get() })
    fav = m.top.createChild("UiPill")
    fav.id = "favBtn"
    fav.size = "small"
    keys = m.top.createChild("Group")
    keys.id = "headKeys"
    keys.focusable = true
    m.rows = m.top.createChild("Group")
    m.rows.focusable = true
    m.rows.addFields({ rowItemFocused: [0, 0] })
    m.rows.addField("content", "node", false)
    m.errorPanel = m.top.createChild("Group")
    m.errorPanel.visible = false
    for each id in ["bio0", "bio1", "bio2", "bio3"]
        l = m.top.createChild("Label")
        l.id = id
        l.font = Theme_monoFont("regular", 24)
    end for
    hl = m.top.createChild("Poster")
    hl.id = "bioFocus"
    more = m.top.createChild("Label")
    more.id = "bioMore"
    more.font = Theme_monoFont("bold", 22)
    meas = m.top.createChild("Label")
    meas.id = "bioMeasure"
    meas.font = Theme_monoFont("regular", 24)
    m.inBio = false
    m.bioMore = false
    m.bioFull = ""
    m.bioLit = false
    m.textPanel = invalid
    m.inHead = false
    m.favKnown = true
    m.isFav = false
    m.headAuto = false
    m.spokeName = false
    m.speakRow = -1
    m.log = []
    m.top.observeField("focusedChild", "onFocusChanged")
end sub

' The filmography arrived: one row with one card (the page's focus then starts there)
function addRows(a as dynamic) as object
    c = createObject("roSGNode", "ContentNode")
    row = c.createChild("ContentNode")
    row.createChild("ContentNode")
    m.rows.content = c
    return {}
end function

function press(a as object) as object
    m.log = []
    used = onKeyEvent(a.key, true)
    out = heart(invalid)
    out.used = used
    return out
end function

' The heart drawn focused, the page's stop on it (inHead), the rows with the remote
function heart(a as dynamic) as object
    return { lit: m.top.findNode("favBtn").focused, inHead: m.inHead, rows: m.rows.hasFocus(), log: Util_join(m.log, ","), inBio: m.inBio, bioLit: m.top.findNode("bioFocus").visible, more: m.bioMore, moreVisible: m.top.findNode("bioMore").visible, moreX: m.top.findNode("bioMore").translation[0], panel: m.textPanel <> invalid }
end function

' (v1.22.0) The person's biography arrives (the deployed drawBio): MORE after a cut one
function bio(a as object) as object
    if a.fav <> invalid then m.favKnown = a.fav
    m.top.person = { id: "p", name: "Pat" }
    drawBio(a.text)
    return heart(invalid)
end function

' The biography's panel: its heading and text, and whether it has the remote; a.close: it closes (Back)
function bioPanel(a as dynamic) as object
    out = { open: m.textPanel <> invalid, heading: "", text: "", focus: false }
    if m.textPanel <> invalid
        out.heading = m.textPanel.heading
        out.text = m.textPanel.text
        out.focus = m.textPanel.hasFocus()
        if a.close = true then m.textPanel.closed = true
    end if
    return out
end function

sub load()
    m.log.push("load")
end sub

sub sendRequest(method as string, path as string, tag as object)
    task = createObject("roSGNode", "Group")
    task.addFields({tag: tag, response: {}})
    task.observeField("response", "onResponse")
    m.pending.push(task)
end sub

sub deliver(task as object, code as integer, json as dynamic)
    task.response = {tag: task.tag, code: code, json: json}
end sub

function personReply(a as object) as object
    m.top.person = {id:"p", name:"Pat"}
    m.top.server = {userId:"u"}
    for each id in ["photoInitial","born"]
        label = m.top.createChild("Label")
        label.id = id
    end for
    m.top.findNode("photoInitial").text = "P"
    photo = m.top.createChild("Poster")
    photo.id = "photo"
    m.pending = []
    m.favBusy = false
    m.favKnown = false
    m.gen = 0
    m.top.setFocus(true)
    clean = true
    for i = 1 to a.loads
        m.gen = i
        sendRequest("GET", "", {kind:"person", gen:i-1})
        old = m.pending.peek()
        if a.stress
            toggleFavourite()
            fav = m.pending.peek()
        end if
        sendRequest("GET", "", {kind:"person", gen:i})
        current = m.pending.peek()
        if a.stress
            if a.back then m.top.released = true
            deliver(fav, 404, invalid)
            fallback = m.pending.peek()
            clean = clean and fallback.tag.newRoute and m.pending.count() = 3
            code = 204
            if i mod 2 = 0 then code = 500
            deliver(fallback, code, invalid)
            clean = clean and not m.favBusy and m.pending.count() = 2
        end if
        record = {Id:"p", Overview:"Bio", UserData:{IsFavorite:true}}
        if a.tags <> invalid then record.ImageTags = a.tags
        deliver(current, 200, record)
        ' A second field change must not reach the retired observer.
        deliver(current, 200, {Id:"p", Overview:"Duplicate"})
        deliver(old, 200, {Id:"p", Overview:"Old"})
        if a.stress
            sendRequest("GET", "", {kind:"person", gen:i})
            deliver(m.pending.peek(), 500, invalid)
        end if
        clean = clean and m.pending.count() = 0
    end for
    initial = m.top.findNode("photoInitial")
    return {clean:clean, pending:m.pending.count(), initial:initial.visible and initial.text = "P", photo:photo.uri, bio:m.top.findNode("bio0").text, fav:m.isFav, lit:heart(invalid).lit}
end function

function credits(a as object) as object
    m.status = {visible:false}
    m.skeleton = {active:true}
    m.rows.addFields({rowItemSelected:[0,1], jumpToRowItem:[0,0]})
    m.top.person = {id:"p1",name:"Person"}
    m.waiting = 0
    m.titlesFailed = 1
    m.failedRows = {shows:true}
    m.fullRows = {movies:true}
    c = createObject("roSGNode", "ContentNode")
    card = c.createChild("ContentNode")
    card.addFields({itemId:"m1"})
    m.lists = {movies:[card]}
    buildRows()
    root = m.rows.content
    out = {count:root.getChildCount(), label:root.getChild(0).title, more:"", retry:""}
    if root.getChild(0).getChildCount() > 1
        onSelected()
        out.more = m.top.action.id
    end if
    if out.count > 1 then out.retry = root.getChild(1).getChild(0).title
    return out
end function

' The interpreter has no SceneGraph getScene for toast delivery.
sub Toasts_notify(message as string, icon as string)
end sub

function Toasts_favoriteText(person as string, favorite as boolean) as string
    return person
end function

function Toasts_failedText(action as string) as string
    return action
end function
