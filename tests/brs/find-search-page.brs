' (review19 PR8) A Search page for tests/brs/find-search.brs (component FindSearch): the deployed SearchScreen
' search, runSearch, onResult / onError, showResults, the focus and key handlers, onSelected, the error panel's
' Retry and (when deployed) onReleased run on this page with the stand-in ItemsTask (tests/brs/find-task.brs: the
' test answers each query when it chooses). Faked here: the keyboard (a focusable Group with its text), the results
' RowList (a focusable Group with the RowList fields: a new content puts its focus on the first card, jumpToRowItem
' moves it), the error panel (a focusable Group with the ErrorPanel fields) and the debounce Timer (a Node).

sub init()
    m.clearKeys = m.top.createChild("Group")
    m.clearKeys.focusable = true
    m.actions = m.clearKeys.createChild("Group")
    m.expanded = false
    m.actionIndex = 0
    m.clearQuery = { focused: false }
    m.keyboard = m.top.createChild("Group")
    m.keyboard.focusable = true
    m.keyboard.addFields({ text: "" })
    m.grid = m.top.createChild("Group")
    m.grid.focusable = true
    m.grid.addFields({ rowItemSize: [], rowHeights: [], itemSize:[1180,510] })
    m.grid.addField("rowItemFocused", "array", true)
    m.grid.addField("rowItemSelected", "array", true)
    m.grid.addField("jumpToRowItem", "array", true)
    m.grid.addField("content", "node", false)
    m.grid.rowItemFocused = [0, 0]
    m.grid.observeField("content", "fs_gridReset")
    m.grid.observeField("jumpToRowItem", "fs_gridJump")
    m.grid.observeField("rowItemSelected", "onSelected")
    m.status = m.top.createChild("Label")
    m.emptyTitle = m.top.createChild("Label")
    m.emptyLine = m.top.createChild("Label")
    m.errorPanel = m.top.createChild("Group")
    m.errorPanel.focusable = true
    m.errorPanel.visible = false
    m.errorPanel.addFields({ message: "", index: 0 })
    m.errorPanel.addField("chosen", "assocarray", true)
    m.errorPanel.observeField("chosen", "onErrorChosen")
    m.debounce = m.top.createChild("Node")
    m.debounce.addFields({ control: "" })
    ' (SearchScreen.init's state)
    m.recalled = true
    m.found = {}
    m.taskList = []
    m.waiting = 0
    m.gen = 0
    m.failed = 0
    m.failedKeys = []
    m.lastError = ""
    m.dimmed = false
    m.shownTerm = ""
    m.inGrid = false
    m.inPanel = false
    m.keepFocus = invalid
    m.shownKeys = []
    m.shownGen = -1
    m.speakRow = -1
    m.released = false
    m.runTasks = []
    m.answered = {}
    m.typedTerm = ""
    m.runTerm = ""
    m.top.observeField("focusedChild", "onFocusChanged")
end sub

' The Play key's action (SearchScreen.quickAction is QuickPlay.cardAction, whose node type check needs a device
' roSGNode): the same rule, QuickPlay.playKind, on the test's ContentNode
function quickAction(card as dynamic) as dynamic
    if card = invalid or QuickPlay_playKind(card.itemType) = "" then return invalid
    return { id: "quickplay", itemId: card.itemId, itemType: card.itemType, title: card.title }
end function

' (RowList) a new content: the focus on its first card
sub fs_gridReset()
    m.grid.rowItemFocused = [0, 0]
end sub

sub fs_gridJump()
    m.grid.rowItemFocused = m.grid.jumpToRowItem
end sub

function fs_node(f as object) as object
    c = createObject("roSGNode", "ContentNode")
    c.addFields({ itemId: "", itemType: "", collectionType: "", kind: "", landscape: false, progress: 0.0, played: false })
    c.title = Util_toText(f.title)
    c.itemId = Util_toText(f.id)
    c.itemType = Util_toText(f.type)
    if f.type = "Person" then c.kind = "person"
    if f.type = "Episode" then c.landscape = true
    return c
end function

' The task of run (gen) a.run for query a.key ("titles", "episodes", "collections", "people"), invalid when none
function fs_task(a as object) as dynamic
    for each t in m.taskList
        if t.gen = a.run and t.rowKey = a.key then return t
    end for
    return invalid
end function

' Interface: { text } typed and the debounce fired (SearchScreen's search)
function typed(a as object) as object
    m.keyboard.text = a.text
    onText()
    m.debounce.control = "fired"
    search()
    return probe()
end function

' Interface: { text } typed, the debounce not fired yet
function typing(a as object) as object
    m.keyboard.text = a.text
    onText()
    return probe()
end function

' Interface: { text } in the keyboard, its change not handled yet (the text event still queued behind a query's
' answer)
function setText(a as object) as object
    m.keyboard.text = a.text
    return probe()
end function

' Interface: the debounce fires
function fire(a = invalid as dynamic) as object
    search()
    return probe()
end function

' Interface: { run, key, items: [{ id, type, title }] } the query answers (again, when a.twice)
function deliver(a as object) as object
    t = fs_task(a)
    if t = invalid then return { missing: true }
    holder = createObject("roSGNode", "ContentNode")
    for each f in a.items
        holder.appendChild(fs_node(f))
    end for
    t.result = { nodes: holder, gen: t.gen }
    return probe()
end function

' Interface: { run, key } the query fails
function fail(a as object) as object
    t = fs_task(a)
    if t = invalid then return { missing: true }
    t.error = "Couldn't load the list. HTTP 500"
    return probe()
end function

' Interface: the results get the remote on card a.at ([row, col])
function focusResults(a as object) as object
    m.inGrid = true
    m.grid.setFocus(true)
    m.grid.rowItemFocused = a.at
    return probe()
end function

' Interface: the keyboard gets the remote
function focusKeyboard(a = invalid as dynamic) as object
    m.inGrid = false
    m.keyboard.setFocus(true)
    return probe()
end function

' Interface: { key } pressed where the focus is: { used, action, probe }
function press(a as object) as object
    m.top.action = {}
    used = onKeyEvent(a.key, true)
    return { used: used, action: fs_act(), p: probe() }
end function

' Interface: OK on card a.at
function choose(a as object) as dynamic
    m.top.action = {}
    m.grid.rowItemSelected = a.at
    return fs_act()
end function

function fs_act() as dynamic
    act = m.top.action
    if not Util_isAA(act) or act.id = invalid then return { id: "", itemId: "", itemType: "" }
    return act
end function

' Interface: Try Again on the error panel
function retry(a = invalid as dynamic) as object
    m.errorPanel.chosen = { id: "retry" }
    return probe()
end function

' Interface: back on the page after playback or a change (MainScene sets stale, the page gets the focus again)
function backStale(a = invalid as dynamic) as object
    m.keyboard.setFocus(true)
    m.top.stale = true
    m.top.setFocus(true)
    return probe()
end function

' Interface: the page leaves the stack (MainScene.detachScreen: released)
function release(a = invalid as dynamic) as object
    m.top.released = true
    return probe()
end function

function probe(a = invalid as dynamic) as object
    rows = []
    sizes = []
    heights = []
    c = m.grid.content
    if c <> invalid
        for i = 0 to c.getChildCount() - 1
            r = c.getChild(i)
            names = []
            for j = 0 to r.getChildCount() - 1
                names.push(r.getChild(j).title)
            end for
            rows.push(r.title + ":" + Util_join(names, "|"))
        end for
    end if
    rs = m.grid.rowItemSize
    if rs <> invalid
        for each s in rs
            sizes.push(Util_toText(s[0]) + "x" + Util_toText(s[1]))
        end for
    end if
    rh = m.grid.rowHeights
    if rh <> invalid
        for each h in rh
            heights.push(Util_toText(h))
        end for
    end if
    f = "none"
    if m.clearKeys.hasFocus() then f = "actions"
    if m.keyboard.hasFocus() then f = "keyboard"
    if m.grid.hasFocus() then f = "grid"
    if m.errorPanel.hasFocus() then f = "panel"
    if m.top.hasFocus() then f = "page"
    tasks = 0
    for each t in m.taskList
        if t.gen = m.gen then tasks = tasks + 1
    end for
    stopped = 0
    if a <> invalid and a.run <> invalid
        for each task in m.taskList
            if task.gen = a.run and task.control = "stop" then stopped = stopped + 1
        end for
    end if
    if a <> invalid and a.reopen = true
        m.recalled = false
        onServer()
    end if
    memo = Items_recallTerm(m.global.searchMemo, Items_searchKey(m.top.server))
    return { expanded:m.expanded, actionIndex:m.actionIndex, choices:m.actions.getChildCount(), stopped: stopped, memo: memo, term: m.keyboard.text, obsolete: m.doesExist("task"), rows: Util_join(rows, " / "), sizes: Util_join(sizes, ","), heights: Util_join(heights, ","), focus: f, at: m.grid.rowItemFocused, status: m.status.text, statusShown: m.status.visible, emptyTitle: m.emptyTitle.text, emptyLine: m.emptyLine.text, listAt: m.grid.translation, listSize: m.grid.itemSize, panel: m.errorPanel.visible, panelText: m.errorPanel.message, opacity: m.grid.opacity, shown: m.grid.visible, dimmed: m.dimmed, gen: m.gen, tasks: tasks, waiting: m.waiting, debounce: m.debounce.control }
end function
