' (review19 PR5) A library page for tests/brs/ok-details.brs (component OkLibrary): the deployed LibraryScreen
' onSelected (the grid's itemSelected: OK on a Browse card), onShelfSelected and shelfCard (OK on a Recommended
' shelf card), playCard and onKeyEvent (the Play key) run on this page. Faked here: the grid and the shelves as
' focusable Groups with the MarkupGrid / RowList fields those handlers read, quickAction (the Play key's action;
' QuickPlay.cardAction needs a device roSGNode) and what onKeyEvent calls besides.

sub init()
    m.grid = m.top.createChild("Group")
    m.grid.focusable = true
    m.grid.addFields({ itemSelected: -1, itemFocused: 0 })
    m.grid.addField("content", "node", false)
    m.shelves = m.top.createChild("Group")
    m.shelves.focusable = true
    m.shelves.addFields({ rowItemSelected: [0, 0], rowItemFocused: [0, 0] })
    m.shelves.addField("content", "node", false)
    m.inBar = false
    m.inSeg = false
    m.menu = invalid
    m.filterPanel = invalid
    m.view = "grid"
    m.quickAsked = ""
    m.calls = []
end sub

function okl_node(f as object) as object
    c = createObject("roSGNode", "ContentNode")
    c.addFields({ itemId: "", itemType: "", collectionType: "", title: "", meta: "", heroMeta: "", chip: "", overview: "", backdrop: "", logo: "", progress: 0.0, landscape: false, favorite: false, played: false, unplayed: 0, timeLeft: "", resumeAt: 0.0, resumable: false, episode: "" })
    extra = {}
    for each k in f
        if c.hasField(k) then c.setField(k, f[k]) else extra[k] = f[k]
    end for
    if extra.count() > 0 then c.addFields(extra)
    return c
end function

' OK on grid card a.at of a.cards (AAs): the action sent (invalid: none)
function choose(a as object) as dynamic
    root = createObject("roSGNode", "ContentNode")
    for each f in a.cards
        root.appendChild(okl_node(f))
    end for
    m.grid.content = root
    m.view = "grid"
    m.grid.itemSelected = a.at
    m.grid.itemFocused = a.at
    m.top.action = {}
    onSelected()
    return ok_act()
end function

' OK on Recommended shelf card a.at ([row, card]) of a.rows ([[AAs]])
function shelf(a as object) as dynamic
    root = createObject("roSGNode", "ContentNode")
    for each r in a.rows
        row = root.createChild("ContentNode")
        for each f in r
            row.appendChild(okl_node(f))
        end for
    end for
    m.shelves.content = root
    m.shelvesState = "ready"
    m.view = "recommended"
    m.shelves.rowItemSelected = a.at
    m.shelves.rowItemFocused = a.at
    m.top.action = {}
    onShelfSelected()
    return ok_act()
end function

' A key on the grid (a.where "grid") or the shelves ("shelves") as last chosen: { used, action, asked }
function press(a as object) as object
    m.top.action = {}
    m.quickAsked = ""
    if a.where = "shelves"
        m.view = "recommended"
        m.shelves.setFocus(true)
    else
        m.view = "grid"
        m.grid.setFocus(true)
    end if
    used = onKeyEvent(a.key, true)
    return { used: used, action: ok_act(), asked: m.quickAsked, calls: m.calls }
end function

' The action the page sent since the reset ({}), or invalid
function ok_act() as dynamic
    a = m.top.action
    if not Util_isAA(a) or a.id = invalid then return invalid
    return a
end function

function quickAction(card as dynamic) as dynamic
    if card = invalid then return invalid
    m.quickAsked = card.itemId
    return { id: "quickplay", itemId: card.itemId, itemType: card.itemType, title: card.title }
end function

sub pageJump(forward as boolean)
    m.calls.push("pageJump")
end sub

sub enterBar()
    m.calls.push("enterBar")
end sub

sub enterSeg()
    m.calls.push("enterSeg")
end sub

sub leaveBar()
end sub

sub leaveSegDown()
end sub

sub moveBarFocus(i as integer)
end sub

sub useBar()
end sub

sub speakSeg()
end sub

sub selectSeg(id as string)
end sub

function hasSeg() as boolean
    return false
end function

function Api_headers(server as object, auth as boolean) as object
    return {}
end function

sub Toasts_notify(msg as string, icon as string)
    m.feedback = icon
end sub

function Toasts_failedText(msg as string) as string
    return msg
end function

function Toasts_quoted(msg as string) as string
    return msg
end function

function Toasts_watchedText(msg as string, state as boolean) as string
    return msg
end function

function Toasts_favoriteText(msg as string, state as boolean) as string
    return msg
end function

sub onRefresh()
    m.calls.push("refresh")
end sub

function menuStep(a as object) as object
    if a.start <> invalid
        m.top.server = {url:"base",userId:"u"}
        m.top.library = {id:"lib",collectionType:a.start}
        m.viewGen = 1
        m.gen = 1
        m.shelfGen = 1
        m.tab = "main"
        m.show = "all"
        m.favorites = false
        m.isAdmin = false
        m.feedback = ""
        m.top.action = {}
        if m.view = "grid" then m.grid.setFocus(true) else m.shelves.setFocus(true)
    end if
    if a.admin <> invalid
        m.adminKey = MissingArt_adminKey(m.top.server.url, m.top.server.userId)
        m.isAdmin = true
        cache = {}
        cache[m.adminKey] = a.admin
        if not m.global.hasField("adminCache") then m.global.addFields({adminCache:{}})
        m.global.adminCache = cache
    end if
    if a.move <> invalid then m.grid.itemFocused = a.move
    if a.filter <> invalid then m.show = a.filter
    if a.switch <> invalid then m.viewGen = m.viewGen + 1
    if a.server <> invalid then m.top.server = a.server
    if a.key <> invalid then onKeyEvent(a.key, true)
    if a.choice <> invalid then m.menu.chosen = {id:a.choice}
    if a.cancel <> invalid then m.menu.cancelled = true
    if a.code <> invalid and m.cardTask <> invalid then m.cardTask.response = {code:a.code,json:a.data}
    r = {calls:m.calls, feedback:m.feedback, action:m.top.action}
    if m.menu <> invalid
        r.title = m.menu.title
        r.rows = m.menu.options
        r.look = m.menu.look
    end if
    if m.cardTask <> invalid then r.url = m.cardTask.request.url
    c = playCard()
    if c <> invalid then r.focus = c.itemId
    return r
end function
