' (review19 PR5 rework) A library page for tests/brs/browse-shelves.brs (component ShelfSwitchLibrary) that leaves
' Recommended for Browse while the shelves are still loading. The deployed LibraryScreen shelf loading, the view
' switch (selectSeg, showView, focusContent), the shared status / error panel (showPanel, hidePanel,
' showShelvesPanel, onErrorChosen), the grid's page failure (onError), onShelfFocused and onFocusChanged run on this
' page. Faked here: the grid, the shelves (a Group with the RowList fields; a new content resets rowItemFocused as
' the RowList does), the panel (a focusable Group with the UiErrorPanel fields), the stand-in SeeAllTask, the grid's
' page request (reload: a Node whose error field the test sets, observed by the real onError) and the backdrop.

sub init()
    if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get() })
    m.grid = m.top.createChild("Group")
    m.grid.focusable = true
    m.grid.addFields({ itemFocused: 0 })
    m.grid.addField("content", "node", false)
    m.grid.content = createObject("roSGNode", "ContentNode")
    m.shelves = m.top.createChild("Group")
    m.shelves.focusable = true
    m.shelves.addFields({ rowItemSize: [], rowHeights: [] })
    m.shelves.addField("rowItemFocused", "array", true)
    m.shelves.addField("content", "node", false)
    m.shelves.observeField("content", "sws_rowListReset")
    m.shelves.observeField("rowItemFocused", "onShelfFocused")
    m.status = m.top.createChild("Label")
    m.status.visible = false
    info = m.top.createChild("Label")
    info.id = "info"
    m.skeleton = m.top.createChild("Node")
    m.skeleton.addFields({ active: false })
    m.errorPanel = m.top.createChild("Group")
    m.errorPanel.focusable = true
    m.errorPanel.visible = false
    m.errorPanel.addFields({ icon: "", message: "", detail: "", glyph: "", index: 0 })
    m.errorPanel.addField("buttons", "array", false)
    m.errorPanel.addField("chosen", "assocarray", true)
    m.errorPanel.observeField("chosen", "onErrorChosen")
    m.top.observeField("focusedChild", "onFocusChanged")
    m.view = "recommended"
    m.tab = "main"
    m.inSeg = false
    m.inBar = false
    m.menu = invalid
    m.filterPanel = invalid
    m.wasShown = false
    m.loading = false
    m.gen = 0
    m.refreshHold = invalid
    m.keepIndex = -1
    m.restoring = false
    m.shelfTasks = []
    m.shelfGen = 0
    m.shelfAnswers = []
    m.shelvesState = ""
    m.panelView = ""
    m.reloads = 0
    m.backdrops = []
end sub

' Interface: { lib } opens the Recommended view on that library (the shelves asked for)
function open(a as object) as object
    m.top.library = a.lib
    m.top.setFocus(true)
    loadShelves()
    return probe()
end function

' OK on a tab (a.id: "main" Browse, "recommended"), then Down into its content as the remote does
function pick(a as object) as object
    selectSeg(a.id)
    focusContent()
    return probe()
end function

' The answer to shelf task a.i: a.n titles, or an error
function deliver(a as object) as object
    t = m.shelfTasks[a.i]
    if a.error = true
        t.error = "Couldn't load the list."
    else
        holder = createObject("roSGNode", "ContentNode")
        for k = 1 to a.n
            c = holder.createChild("ContentNode")
            c.addFields({ itemId: "t" + Util_toText(a.i) + "_" + Util_toText(k), itemType: "Movie", landscape: false, backdrop: "http://x/bd" + Util_toText(a.i) + "_" + Util_toText(k) })
            c.title = "Title " + Util_toText(k)
        end for
        t.result = { nodes: holder, total: a.n, served: a.n, startIndex: 0, gen: t.gen, paged: true }
    end if
    return probe()
end function

' The grid's first page fails (the real onError observes the request's error)
function failPage(a as object) as object
    m.pageTask.error = a.message
    return probe()
end function

' OK on the panel's button a.id
function press(a as object) as object
    m.errorPanel.chosen = { id: a.id }
    return probe()
end function

function probe(x = invalid as dynamic) as object
    rows = []
    content = m.shelves.content
    if content <> invalid
        for i = 0 to content.getChildCount() - 1
            r = content.getChild(i)
            rows.push({ title: r.title, n: r.getChildCount() })
        end for
    end if
    ids = []
    if m.errorPanel.buttons <> invalid
        for each b in m.errorPanel.buttons
            ids.push(b.id)
        end for
    end if
    panel = ""
    if m.errorPanel.visible then panel = m.errorPanel.icon + ":" + m.errorPanel.message + ":" + ids.join(",")
    f = ""
    if m.top.hasFocus() then f = "page"
    if m.shelves.hasFocus() then f = "shelves"
    if m.grid.hasFocus() then f = "grid"
    if m.errorPanel.hasFocus() then f = "panel"
    return { rows: rows, tasks: m.shelfTasks.count(), panel: panel, panelView: m.panelView, state: m.shelvesState, focus: f, view: m.view, status: m.status.visible, shelvesShown: m.shelves.visible, gridShown: m.grid.visible, reloads: m.reloads, backdrops: m.backdrops.count() }
end function

' A RowList given new content puts its focus back on the first card (rowItemFocused set again)
sub sws_rowListReset()
    m.shelves.rowItemFocused = [0, 0]
end sub

' The grid's first page asked for (the deployed reload's presentation; loadPage's request a Node the test fails)
sub reload(restore = false as boolean)
    m.reloads = m.reloads + 1
    m.gen = m.gen + 1
    m.grid.content = createObject("roSGNode", "ContentNode")
    m.status.visible = false
    m.skeleton.active = m.view = "grid"
    if m.view = "grid" then hidePanel()
    m.loading = true
    m.pageTask = createObject("roSGNode", "Node")
    m.pageTask.addFields({ gen: m.gen, error: "" })
    m.pageTask.observeField("error", "onError")
end sub

function realCount() as integer
    return m.grid.content.getChildCount()
end function

sub queueCardBackdrop(c as object)
    m.backdrops.push(Util_toText(c.backdrop))
end sub

sub showEmpty(title as string, detail as string, buttons as object)
    m.errorPanel.detail = detail
    showPanel(title, "info", buttons)
end sub

sub drawBar()
end sub

sub paintRail()
end sub

sub removePlaceholders()
end sub

sub rememberPosition()
end sub

sub paintBarFocus()
end sub

sub paintSeg()
end sub

sub onFocused()
end sub

sub onRefresh()
end sub

sub loadPage(startIndex as integer, limit as integer)
end sub

sub enterBar()
end sub

function barIndexOf(id as string) as integer
    return -1
end function

sub openFilterPanel()
end sub

sub saveFilters()
end sub

function feed() as string
    return ""
end function

function overlayOpen() as boolean
    return false
end function
