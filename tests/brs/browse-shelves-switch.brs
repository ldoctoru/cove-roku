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
' it) and its two posters (Nodes that finish loading only when the test says so: loaded). (regressions) The real
' onBackdropLoaded (its crossfade a counted Node), onShelfSelected, playCard and onKeyEvent run here too.

sub init()
    if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get() })
    if not m.global.hasField("backdropStyle") then m.global.addFields({ backdropStyle: "dim" })
    ' (v1.23.0) the picture buffer's pool, as the page's touchPicBuffer finds it
    m.picPool = { touch: 0 }
    m.picFocus = -1
    m.picPrev = -1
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
    m.status.addFields({ busy: false })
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
    m.bdTimer = newBackdropTimer()
    ' (as LibraryScreen.init observes its bdTimer)
    m.bdTimer.observeField("fire", "onBackdropTimer")
    m.bdFront = m.top.createChild("Node")
    m.bdFront.id = "bdA"
    m.bdBack = m.top.createChild("Node")
    m.bdBack.id = "bdB"
    for each p in [m.bdFront, m.bdBack]
        p.addFields({ uri: "", loadStatus: "", opacity: 0.0 })
    end for
    ' (regressions) the crossfade the real onBackdropLoaded starts: its starts counted in m.global (findNode can
    ' answer another page's bdFade in the interpreter, so a per-page count could miss one)
    if not m.global.hasField("bdFades") then m.global.addFields({ bdFades: 0 })
    fade = m.top.createChild("Node")
    fade.id = "bdFade"
    fade.addFields({ control: "" })
    fade.observeField("control", "sws_fade")
    for each id in ["bdIn", "bdOut"]
        n = m.top.createChild("Node")
        n.id = id
        n.addFields({ fieldToInterp: "", keyValue: [] })
    end for
    m.shelves.addField("rowItemSelected", "array", true)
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
    ' (round 4) LibraryScreen.init's view generation and what the backdrop's wait, its picture and the panel were
    ' started in
    m.viewGen = 0
    m.panelViewGen = 0
    m.bdPendingGen = 0
    m.bdLoadGen = 0
    ' (round 4) the rest timer of the page at each tab switch, for its late fire (fireOld)
    m.switchTimers = []
    ' (round 4) the grid request abandoned at a switch (abandonViewWork), asked again by resumeGridWork
    m.gridResume = ""
    m.gridResumeRestore = false
    m.dropped = []
    m.task = invalid
end sub

' (round 4) The rest timer (LibraryScreen.xml's bdTimer, then the seam the deployed renewBackdropTimer asks for a
' new one): a Node whose fire the test sets (rest, fireOld)
function newBackdropTimer() as object
    t = m.top.createChild("Node")
    t.addFields({ control: "", running: false })
    t.addField("fire", "boolean", true)
    t.observeField("control", "sws_timer")
    return t
end function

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
    m.switchTimers.push(m.bdTimer)
    ' (round 4) the shelf requests out at the switch (a switch away drops them: their late answers reach these)
    if m.shelfTasks.count() > 0 then m.dropped = m.shelfTasks
    selectSeg(a.id)
    focusContent()
    return probe()
end function

' The answer to shelf task a.i: a.n titles, or an error (old: a task of the load out when the page went stale)
function deliver(a as object) as object
    t = m.shelfTasks[a.i]
    if a.old = true then t = m.oldTasks[a.i]
    ' (round 4) a request dropped at a tab switch: its late answer (unheard, builds nothing)
    if t = invalid then t = m.dropped[a.i]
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
    bare = -1
    if a.bare <> invalid then bare = a.bare
    for k = 0 to a.n - 1
        c = holder.createChild("ContentNode")
        bd = "http://x/p" + Util_toText(m.pageRound) + "_" + Util_toText(k)
        ' (a.bare: the card with no backdrop art)
        if k = bare then bd = ""
        c.addFields({ itemId: "g" + Util_toText(k), itemType: "Movie", landscape: false, backdrop: bd })
        c.title = "Grid " + Util_toText(k)
    end for
    m.pageTask.result = { nodes: holder, total: a.n, served: a.n, startIndex: m.pageTask.startIndex, gen: m.pageTask.gen, viewGen: m.pageTask.viewGen }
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

' The focus rested: the backdrop's timer fires (when it was started and not stopped since), heard as the real
' Timer's fire is (the page's observer gets the event of that node)
function rest(a as object) as object
    if m.bdTimer.running
        m.bdTimer.running = false
        m.bdTimer.fire = true
    end if
    return probe()
end function

' (round 4) A late fire of the rest timers the page had at each tab switch (a fire already queued when the tab
' changed): only a timer still heard can act on it
function fireOld(a as object) as object
    for each t in m.switchTimers
        t.running = false
        t.fire = true
    end for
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

' (regressions) The poster pointed at a.uri finishes loading (its loadStatus "ready", observed by the real
' onBackdropLoaded when the page still waits for it)
function loaded(a as object) as object
    for each p in [m.bdFront, m.bdBack]
        if p.uri = a.uri then p.loadStatus = "ready"
    end for
    return probe()
end function

' (regressions) OK on the shelves (taken only while they have the remote, as the RowList's itemSelected) and the
' Play key on the page (the real onKeyEvent): { okId, playId } the item each opened / played ("" none)
function keys(a as object) as object
    m.top.action = {}
    if m.shelves.isInFocusChain()
        m.shelves.rowItemSelected = m.shelves.rowItemFocused
        onShelfSelected()
    end if
    okId = ""
    act = m.top.action
    if Util_isAA(act) and act.itemId <> invalid then okId = act.itemId
    m.quickAsked = ""
    onKeyEvent("play", true)
    return { okId: okId, playId: m.quickAsked }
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
    return { rows: rows, tasks: m.shelfTasks.count(), gen: m.shelfGen, panel: panel, panelView: m.panelView, state: m.shelvesState, focus: f, view: m.view, status: m.status.visible, busy: m.status.busy, shelvesShown: m.shelves.visible, gridShown: m.grid.visible, gridCards: m.grid.content.getChildCount(), gridFocus: m.grid.itemFocused, reloads: m.reloads, backdrops: m.bdStarts, pending: m.bdPending, timer: m.bdTimer.running, shown: m.bdUrl, letters: m.letters, fades: m.global.bdFades, posters: m.bdFront.uri + " " + m.bdBack.uri }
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

' A backdrop rest timer (ev: its control's event): started (counted) or stopped
sub sws_timer(ev as object)
    t = ev.getRoSGNode()
    if t.control = "start"
        t.running = true
        m.bdStarts = m.bdStarts + 1
    else if t.control = "stop"
        t.running = false
    end if
end sub

' A page request (the deployed loadPage's bookkeeping): a Node the test answers (deliverPage) or fails (failPage);
' a first page outside a refresh is the deployed reload's (counted)
sub loadPage(startIndex as integer, limit as integer)
    if startIndex = 0 and m.refreshHold = invalid then m.reloads = m.reloads + 1
    m.loading = true
    m.pageTask = createObject("roSGNode", "Node")
    ' (round 4) the view generation it was asked for in (echoed in its result; onError reads the task), and the
    ' request kept as m.task so a tab switch's abandonViewWork stops it
    m.pageTask.addFields({ gen: m.gen, viewGen: m.viewGen, startIndex: startIndex, error: "", control: "" })
    m.pageTask.addField("result", "assocarray", false)
    m.pageTask.observeField("result", "onPage")
    m.pageTask.observeField("error", "onError")
    m.task = m.pageTask
end sub

sub showLetter(index as integer)
    m.letters = m.letters + 1
end sub

sub hideLetter()
end sub

' (regressions) a crossfade started (onBackdropLoaded's bdFade)
sub sws_fade(ev as object)
    if ev.getData() = "start" then m.global.bdFades = m.global.bdFades + 1
end sub

' (regressions) the Play key's action (QuickPlay.cardAction needs a device roSGNode, as in ok-library.brs) and
' what else onKeyEvent calls
function quickAction(card as dynamic) as dynamic
    if card = invalid then return invalid
    m.quickAsked = card.itemId
    return { id: "quickplay", itemId: card.itemId }
end function

sub enterSeg()
end sub

sub leaveSegDown()
end sub

sub leaveBar()
end sub

sub moveBarFocus(i as integer)
end sub

sub useBar()
end sub

sub speakSeg()
end sub

sub pageJump(forward as boolean)
end sub

function hasSeg() as boolean
    return false
end function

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
    m.infoTouched = true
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

function race(a as object) as object
    if a.more = true
        ' Four filtered pages exhaust the automatic allowance. Keep Looking
        ' starts another batch, with its second request still outstanding.
        for each served in [36, 96, 96, 96, 96]
            if m.errorPanel.visible then press({ id: "more" })
            m.pageTask.result = { nodes: createObject("roSGNode", "ContentNode"), total: 600, served: served, startIndex: m.pageTask.startIndex, gen: m.pageTask.gen, viewGen: m.pageTask.viewGen }
        end for
        pick({ id: "recommended" })
        pick({ id: "main" })
        return { offset: m.pageTask.startIndex, pages: m.autoPaged }
    end if
    startShuffle()
    t = m.shuffleTask
    if a.away
        pick({ id: "recommended" })
        ' Simulate completions queued before unobserve.
        t.observeField("error", "onShuffleError")
        t.observeField("result", "onShuffle")
    end if
    m.infoTouched = false
    if a.fail
        t.error = "late"
    else
        t.result = { queue: [{ Id: "movie", Name: "Title" }] }
    end if
    return { touched: m.infoTouched, played: Util_toText(m.top.action.id) = "play" }
end function

sub Toasts_notify(message as string, icon as string)
    m.infoTouched = true
end sub
