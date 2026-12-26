' (review19 PR4 round 1) Home's load, run by tests/scripts/home-look.test.js (component HomeLoadTestScreen): the
' deployed HomeScreen load, onContent, onError, showError, hideError, onErrorChosen, sizeRows, placeRows, the hero
' list (buildHeroes, rowHeroes, applyHeroes) and enterHero / enterRows / goTop run in this component with the real
' ErrorPanel; load creates the stand-in HomeTask (home-load-task.brs) whose answers Main sets. Faked here: the
' page's other nodes (rows: a focusable Group standing for the RowList with its fields; the hero: a Group with
' UiHero's controlHeight) and what those subs call for drawing, speech, the menu and timers.

sub init()
    if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get() })
    if not m.global.hasField("backdropStyle") then m.global.addFields({ backdropStyle: "dim" })
    if not m.global.hasField("startupDone") then m.global.addFields({ startupDone: false })
    for each id in ["bdLayer", "rowsBg", "info"]
        m.top.createChild("Group").id = id
    end for
    m.heroGroup = m.top.createChild("Group")
    m.heroGroup.id = "hero"
    m.heroGroup.visible = false
    m.hero = m.heroGroup.createChild("Group")
    m.hero.addFields({ controlHeight: 442 })
    m.rows = m.top.createChild("Group")
    m.rows.id = "rows"
    m.rows.focusable = true
    m.rows.visible = false
    m.rows.addFields({ rowItemFocused: [0, 0], rowHeights: [], rowItemSize: [], rowLabelOffset: [], jumpToRowItem: [] })
    m.rows.addField("content", "node", false)
    heroKeys = m.top.createChild("Group")
    heroKeys.id = "heroKeys"
    heroKeys.focusable = true
    m.status = m.top.createChild("Label")
    m.status.id = "status"
    m.errorPanel = m.top.createChild("ErrorPanel")
    m.errorPanel.id = "errorPanel"
    m.errorPanel.visible = false
    m.errorPanel.observeField("chosen", "onErrorChosen")
    m.backdropTimer = m.top.createChild("Timer")
    m.watchdog = m.top.createChild("Timer")
    m.heroTimer = m.top.createChild("Timer")
    m.sessionsTimer = m.top.createChild("Timer")
    m.bannerTick = m.top.createChild("Timer")
    ' (as HomeScreen.init)
    m.firstRowClock = createObject("roTimespan")
    m.coveRing = []
    if not m.global.hasField("launchAt") then m.global.addFields({ launchAt: Clock_stampNow() })
    m.readySent = false
    m.partialShown = false
    m.rowsX = HomeLook_homeRowsX()
    m.firstTileH = 0
    m.rowsTop = 400
    ' (the slide Animation, idle)
    m.slide = { state: "stopped" }
    m.task = invalid
    m.liveRowsTask = invalid
    m.heroes = []
    m.heroIndex = 0
    m.btn = -1
    m.state = "loading"
    m.bannerPref = { source: "rows", minutes: 0 }
    m.bannerNodes = []
    m.bannerRound = 0
    m.picker = invalid
    m.heroHeld = false
    m.spokenRow = -1
    m.actions = []
    m.top.observeField("action", "onAction")
end sub

sub onAction()
    m.actions.push(Util_toText(m.top.action.id))
end sub

' Interface: the HomeTask load() started last
function currentTask(x = invalid as dynamic) as object
    return m.task
end function

' Interface: { state, focus: "rows" | "hero" | "error" | "page" | "", rowsVisible, rowsFocusable, statusVisible,
' errorVisible, icon, message, rowCount, rowHeights, emptyRows, focusedCard, actions }; focusedCard: the title of
' the card the rows' focus is on ("" when none)
function probe(x = invalid as dynamic) as object
    f = ""
    if m.rows.hasFocus() then f = "rows"
    if m.top.findNode("heroKeys").hasFocus() then f = "hero"
    if m.errorPanel.isInFocusChain() then f = "error"
    if m.top.hasFocus() then f = "page"
    n = 0
    empty = 0
    c = m.rows.content
    if c <> invalid
        n = c.getChildCount()
        for i = 0 to n - 1
            if c.getChild(i).getChildCount() = 0 then empty = empty + 1
        end for
    end if
    card = ""
    it = focusedItem()
    if it <> invalid then card = Util_toText(it.title)
    marks = 0
    retry = false
    for each msg in m.coveRing
        if instr(1, msg, "Cove: first usable row ms=") > 0
            marks = marks + 1
            retry = instr(1, msg, "retry=true") > 0
        end if
    end for
    return { marks: marks, retried: retry, rotating: m.heroTimer.control = "start" and not m.heroHeld, btn: m.btn, jump: m.rows.jumpToRowItem, state: m.state, focus: f, rowsVisible: m.rows.visible, rowsFocusable: m.rows.visible and m.rows.focusable, statusVisible: m.status.visible, errorVisible: m.errorPanel.visible, icon: m.errorPanel.icon, message: m.errorPanel.message, rowCount: n, rowHeights: m.rows.rowHeights.count(), emptyRows: empty, focusedCard: card, actions: m.actions.join(","), heroVisible: m.heroGroup.visible }
end function

' ---- fakes for what the HomeScreen subs call
sub buildNav()
end sub

sub loadSessions()
end sub

sub startBannerTick()
end sub

sub showHero(i as integer)
    placeRows()
end sub

' (an emptied banner retires its logo: covered on a real UiHero by home-logo-reuse.brs)
sub showHeroLogo(uri as string, key = "" as string)
end sub

sub paintButtons()
end sub

sub speakHero(withTitle as boolean)
end sub

sub onFocusChanged()
end sub

sub startHeroTimer()
    m.heroTimer.control = "start"
end sub

sub showBackdrop(url as dynamic)
end sub

sub onItemFocused()
end sub

sub animateTo(rowsY as dynamic, heroOp as dynamic, infoOp as dynamic, bdOp as dynamic, bgOp as dynamic)
end sub

sub carryBecauseRows(old as dynamic, content as object)
end sub
