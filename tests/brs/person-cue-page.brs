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
    return { lit: m.top.findNode("favBtn").focused, inHead: m.inHead, rows: m.rows.hasFocus(), log: Util_join(m.log, ",") }
end function

sub load()
    m.log.push("load")
end sub

sub toggleFavourite()
    m.log.push("fav")
end sub
