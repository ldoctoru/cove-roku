' (review19 PR5 rework) A library page for tests/brs/browse-shelves.brs (component ShelfSwitchLibrary) that moves
' between Recommended and Browse while the shelves or the grid are still loading. The deployed LibraryScreen shelf
' loading, the view switch (selectSeg, showView, focusContent), the shared status / error panel (showPanel,
' hidePanel, showShelvesPanel, onErrorChosen), the grid's pages and refresh (reload, onPage, onRefresh,
' refreshPage, onError, pageMore), the grid and shelf focus (onFocused, onShelfFocused, onFocusChanged) and the faint backdrop
' (queueBackdrop, queueCardBackdrop, onBackdropTimer) run on this page. Faked here: the grid (a Group with the
' MarkupGrid fields; a new content puts its focus back on the first card, jumpToItem moves it), the shelves (a
' Group with the RowList fields; a new content resets rowItemFocused as the RowList does), the panel (a focusable
' Group with the UiErrorPanel fields), the stand-in SeeAllTask, the grid's page request (loadPage: a Node whose
' result / error the test sets, observed by the real onPage / onError), the backdrop's rest timer (a Node: the test fires
' it) and its two posters (Nodes that never finish loading: the newest url is just pointed at).

sub init()
    if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get() })
    if not m.global.hasField("backdropStyle") then m.global.addFields({ backdropStyle: "dim" })
    m.grid = m.top.createChild("Group")
    m.grid.focusable = true
    m.grid.addField("itemFocused", "integer", true)
    m.grid.addField("jumpToItem", "integer", true)
    m.grid.addField("content", "node", false)
    m.grid.content = createObject("roSGNode", "ContentNode")
    m.grid.observeField("content", "sws_gridReset")
    m.grid.observeField("jumpToItem", "sws_gridJump")
    m.grid.observeField("itemFocused", "onFocused")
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
    m.posTimer = m.top.createChild("Node")
    m.posTimer.addFields({ control: "" })
    m.bdTimer = m.top.createChild("Node")
    m.bdTimer.addFields({ control: "", running: false })
    m.bdTimer.observeField("control", "sws_timer")
    m.bdFront = m.top.createChild("Node")
    m.bdFront.id = "bdA"
    m.bdBack = m.top.createChild("Node")
    m.bdBack.id = "bdB"
    for each p in [m.bdFront, m.bdBack]
        p.addFields({ uri: "", loadStatus: "", opacity: 0.0 })
    end for
    m.bdUrl = ""
    m.bdPending = ""
    m.backdropDirty = false
    m.bdStarts = 0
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
    m.total = 0
    m.nextStart = 0
    m.autoPaged = 0
    m.phCount = 0
    m.lastFocus = 0
    m.refreshHold = invalid
    m.refreshNext = 0
    m.refreshTotal = 0
    m.keepIndex = -1
    m.restoring = false
    m.shelfTasks = []
    m.oldTasks = []
    m.shelfGen = 0
    m.shelfAnswers = []
    m.shelvesState = ""
    m.panelView = ""
    m.reloads = 0
    m.pageRound = 0
    m.letters = 0
end sub

' Interface: { lib, style } opens the Recommended view on that library (the shelves asked for) with Settings →
' Backdrop Style style (default Dim)
function open(a as object) as object
    style = "dim"
    if a.style <> invalid then style = a.style
    m.global.backdropStyle = style
    m.top.server = { url: "http://x", userId: "u1", type: "emby" }
    m.top.library = a.lib
    m.top.setFocus(true)
    loadShelves()
    return probe()
end function

' OK on a tab (a.id: "main" Browse, "collections", "recommended"), then Down into its content as the remote does
function pick(a as object) as object
    selectSeg(a.id)
    focusContent()
    return probe()
end function

' The answer to shelf task a.i: a.n titles, or an error (old: a task of the load out when the page went stale)
function deliver(a as object) as object
    t = m.shelfTasks[a.i]
    if a.old = true then t = m.oldTasks[a.i]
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

' The answer to the grid's last page request: a.n titles of a.n (backdrops http://x/p<answer>_<index>)
function deliverPage(a as object) as object
    m.pageRound = m.pageRound + 1
    holder = createObject("roSGNode", "ContentNode")
    for k = 0 to a.n - 1
        c = holder.createChild("ContentNode")
        c.addFields({ itemId: "g" + Util_toText(k), itemType: "Movie", landscape: false, backdrop: "http://x/p" + Util_toText(m.pageRound) + "_" + Util_toText(k) })
        c.title = "Grid " + Util_toText(k)
    end for
    m.pageTask.result = { nodes: holder, total: a.n, served: a.n, startIndex: m.pageTask.startIndex, gen: m.pageTask.gen }
    return probe()
end function

' The grid's first page fails (the real onError observes the request's error)
function failPage(a as object) as object
    m.pageTask.error = a.message
    return probe()
end function

' The grid's focus moved to card a.i
function focusGrid(a as object) as object
    m.grid.jumpToItem = a.i
    return probe()
end function

' The shelves' focus moved to card a.card of row a.row
function focusShelf(a as object) as object
    m.shelves.rowItemFocused = [a.row, a.card]
    return probe()
end function

' The focus rested: the backdrop's timer fires (when it was started and not stopped since)
function rest(a as object) as object
    if m.bdTimer.running
        m.bdTimer.running = false
        onBackdropTimer()
    end if
    return probe()
end function

' Back on the page after a watched / favourite change (MainScene sets stale; the page gets the focus again)
function stale(a as object) as object
    m.oldTasks = m.shelfTasks
    m.top.stale = true
    m.top.setFocus(true)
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
    return { rows: rows, tasks: m.shelfTasks.count(), gen: m.shelfGen, panel: panel, panelView: m.panelView, state: m.shelvesState, focus: f, view: m.view, status: m.status.visible, shelvesShown: m.shelves.visible, gridShown: m.grid.visible, gridCards: m.grid.content.getChildCount(), gridFocus: m.grid.itemFocused, reloads: m.reloads, backdrops: m.bdStarts, pending: m.bdPending, timer: m.bdTimer.running, shown: m.bdUrl, letters: m.letters }
end function

' A MarkupGrid given new content puts its focus back on the first card; jumpToItem moves it
sub sws_gridReset()
    m.grid.itemFocused = 0
end sub

sub sws_gridJump()
    m.grid.itemFocused = m.grid.jumpToItem
end sub

' A RowList given new content puts its focus back on the first card (rowItemFocused set again)
sub sws_rowListReset()
    m.shelves.rowItemFocused = [0, 0]
end sub

' The backdrop's rest timer: started (counted) or stopped
sub sws_timer()
    if m.bdTimer.control = "start"
        m.bdTimer.running = true
        m.bdStarts = m.bdStarts + 1
    else if m.bdTimer.control = "stop"
        m.bdTimer.running = false
    end if
end sub

' A page request (the deployed loadPage's bookkeeping): a Node the test answers (deliverPage) or fails (failPage);
' a first page outside a refresh is the deployed reload's (counted)
sub loadPage(startIndex as integer, limit as integer)
    if startIndex = 0 and m.refreshHold = invalid then m.reloads = m.reloads + 1
    m.loading = true
    m.pageTask = createObject("roSGNode", "Node")
    m.pageTask.addFields({ gen: m.gen, startIndex: startIndex, error: "" })
    m.pageTask.addField("result", "assocarray", false)
    m.pageTask.observeField("result", "onPage")
    m.pageTask.observeField("error", "onError")
end sub

sub showLetter(index as integer)
    m.letters = m.letters + 1
end sub

sub hideLetter()
end sub

sub onBackdropLoaded()
end sub

sub showEmpty(title as string, detail as string, buttons as object)
    m.errorPanel.detail = detail
    showPanel(title, "info", buttons)
end sub

function restoredIndex(count as integer) as integer
    return m.keepIndex
end function

function kindNoun() as string
    return "movies"
end function

function userFiltered() as boolean
    return false
end function

sub updateInfo()
end sub

sub drawBar()
end sub

sub paintRail()
end sub

sub rememberPosition()
end sub

sub paintBarFocus()
end sub

sub paintSeg()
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
