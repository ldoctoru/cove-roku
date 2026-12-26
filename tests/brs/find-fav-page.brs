' (review19 PR8) A Favorites page for tests/brs/find-fav.brs (component FindFavorites): the deployed FavoritesScreen
' loading, its answers, the tabs (the real UiSegTabs), the grid's tab, the focus and key handlers, onSelected, Try
' Again and (when deployed) onReleased run on this page with the stand-in ItemsTask (tests/brs/find-task.brs: the
' test answers each list when it chooses). Faked here: the grid (a focusable Group with the MarkupGrid fields: a new
' content puts its focus on the first card, jumpToItem moves it), the tabs' focus holder (a focusable Group), the
' labels and the error panel (a focusable Group with the ErrorPanel fields).

sub init()
    m.grid = m.top.createChild("Group")
    m.grid.focusable = true
    m.grid.visible = false
    m.grid.addFields({ itemSize: [0, 0], numColumns: 0 })
    m.grid.addField("itemFocused", "integer", true)
    m.grid.addField("itemSelected", "integer", true)
    m.grid.addField("jumpToItem", "integer", true)
    m.grid.addField("content", "node", false)
    m.grid.observeField("content", "ff_gridReset")
    m.grid.observeField("jumpToItem", "ff_gridJump")
    m.grid.observeField("itemSelected", "onSelected")
    m.seg = m.top.createChild("UiSegTabs")
    m.segKeys = m.top.createChild("Group")
    m.segKeys.focusable = true
    m.status = m.top.createChild("Label")
    m.status.text = "Loading..."
    m.hint = m.top.createChild("Label")
    m.skeleton = m.top.createChild("Group")
    m.skeleton.addFields({ active: false })
    m.hint.visible = false
    m.info = m.top.createChild("Label")
    m.errorPanel = m.top.createChild("Group")
    m.errorPanel.focusable = true
    m.errorPanel.visible = false
    m.errorPanel.addFields({ message: "", index: 0 })
    m.errorPanel.addField("chosen", "assocarray", true)
    m.errorPanel.observeField("chosen", "onErrorChosen")
    ' (FavoritesScreen.init's state)
    m.gen = 0
    m.lists = {}
    m.waiting = 0
    m.pending = []
    m.answered = {}
    m.loadError = invalid
    m.released = false
    m.tabs = [{ id: "movies", label: "Movies" }, { id: "series", label: "Series" }, { id: "episodes", label: "Episodes" }, { id: "people", label: "People" }, { id: "collections", label: "Collections" }]
    m.tab = 0
    m.tabChosen = false
    m.groups = invalid
    m.inSeg = false
    m.parked = false
    m.loadedOnce = false
    m.keep = invalid
    m.speakRow = -1
    m.barStand = invalid
    m.allTasks = []
    labels = []
    for each t in m.tabs
        labels.push(t.label)
    end for
    m.seg.items = labels
    m.top.observeField("focusedChild", "onFocusChanged")
end sub

' The Play key's action (FavoritesScreen.quickAction is QuickPlay.cardAction, whose node type check needs a device
' roSGNode): the same rule, QuickPlay.playKind, on the test's ContentNode
function quickAction(card as dynamic) as dynamic
    if card = invalid or QuickPlay_playKind(card.itemType) = "" then return invalid
    return { id: "quickplay", itemId: card.itemId, itemType: card.itemType, title: card.title }
end function

sub ff_gridReset()
    m.grid.itemFocused = 0
end sub

sub ff_gridJump()
    m.grid.itemFocused = m.grid.jumpToItem
end sub

function ff_node(f as object) as object
    c = createObject("roSGNode", "ContentNode")
    c.addFields({ itemId: "", itemType: "", collectionType: "", kind: "", landscape: false, progress: 0.0, played: false })
    c.title = Util_toText(f.title)
    c.itemId = Util_toText(f.id)
    c.itemType = Util_toText(f.type)
    if f.type = "Person" then c.kind = "person"
    return c
end function

function ff_task(a as object) as dynamic
    for each t in m.allTasks
        if t.gen = a.run and t.listKey = a.key then return t
    end for
    return invalid
end function

' Interface: the page shown with its server: the favourites asked for
function open(a = invalid as dynamic) as object
    m.allTasks = []
    m.top.server = { url: "http://nas:8096", userId: "u1", type: "emby" }
    m.top.setFocus(true)
    loadFavorites()
    ff_collect()
    return probe()
end function

' (the tasks started so far, kept here: the page's own list may forget answered ones)
sub ff_collect()
    if m.allTasks = invalid then m.allTasks = []
    for each t in m.pending
        known = false
        for each k in m.allTasks
            if k.isSameNode(t) then known = true
        end for
        if not known then m.allTasks.push(t)
    end for
end sub

' Interface: { run, key ("items" / "people"), items } the list answers
function deliver(a as object) as object
    t = ff_task(a)
    if t = invalid then return { missing: true }
    holder = createObject("roSGNode", "ContentNode")
    for each f in a.items
        holder.appendChild(ff_node(f))
    end for
    t.result = { nodes: holder, gen: t.gen }
    ff_collect()
    return probe()
end function

function fail(a as object) as object
    t = ff_task(a)
    if t = invalid then return { missing: true }
    t.error = "Couldn't load the list. HTTP 500"
    ff_collect()
    return probe()
end function

function focusGrid(a as object) as object
    m.inSeg = false
    m.grid.setFocus(true)
    m.grid.itemFocused = a.i
    return probe()
end function

' Interface: { key } pressed where the focus is (the grid passes it up unhandled, as a MarkupGrid on its first row
' does with Up)
function press(a as object) as object
    m.top.action = {}
    used = onKeyEvent(a.key, true)
    ff_collect()
    return { used: used, action: ff_act(), p: probe() }
end function

function choose(a as object) as dynamic
    m.top.action = {}
    m.grid.itemSelected = a.i
    return ff_act()
end function

function ff_act() as dynamic
    act = m.top.action
    if not Util_isAA(act) or act.id = invalid then return { id: "", itemId: "", itemType: "" }
    return act
end function

function retry(a = invalid as dynamic) as object
    m.errorPanel.chosen = { id: "retry" }
    ff_collect()
    return probe()
end function

' Interface: back on the page after a favourite changed elsewhere (MainScene sets stale, the page gets the focus)
function backStale(a = invalid as dynamic) as object
    m.top.stale = true
    m.segKeys.setFocus(true)
    m.top.setFocus(true)
    ff_collect()
    return probe()
end function

' Interface: the top bar took the focus (Up / Back from the page), then Down gave it back
function barAndBack(a = invalid as dynamic) as object
    if m.barStand = invalid
        m.barStand = createObject("roSGNode", "Group")
        m.barStand.focusable = true
    end if
    m.barStand.setFocus(true)
    mid = probe()
    m.top.setFocus(true)
    return { mid: mid, p: probe() }
end function

function release(a = invalid as dynamic) as object
    m.top.released = true
    return probe()
end function

function probe(a = invalid as dynamic) as object
    cards = []
    c = m.grid.content
    if c <> invalid
        for i = 0 to c.getChildCount() - 1
            cards.push(c.getChild(i).title)
        end for
    end if
    f = "none"
    if m.grid.hasFocus() then f = "grid"
    if m.segKeys.hasFocus() then f = "seg"
    if m.errorPanel.hasFocus() then f = "panel"
    if m.top.hasFocus() then f = "page"
    items = m.seg.items
    if items = invalid then items = []
    sz = m.grid.itemSize
    return { requests: m.pending.count(), tabs: Util_join(items, ","), tab: m.seg.index, cursor: m.seg.cursorIndex, segLit: m.seg.focused, cards: Util_join(cards, "|"), size: Util_toText(sz[0]) + "x" + Util_toText(sz[1]), columns: m.grid.numColumns, gridShown: m.grid.visible, gridAt: m.grid.translation, skeleton: m.skeleton.active, focus: f, at: m.grid.itemFocused, status: m.status.text, statusShown: m.status.visible, hint: m.hint.visible, info: m.info.text, panel: m.errorPanel.visible, panelText: m.errorPanel.message, gen: m.gen, waiting: m.waiting }
end function
