' (review19 PR3 round 1) Home in tests/scripts/shell-pages.test.js (component ShellTestHome): the deployed
' HomeScreen onKeyEvent, onShellTop, onFocusChanged, enterHero and enterRows run on this page; faked here: the
' page's nodes (rows: a focusable Group standing for the RowList on its first row, heroKeys, the timers) and what
' those handlers call for drawing, speech and timers.

sub init()
    m.rows = m.top.createChild("Group")
    m.rows.id = "rows"
    m.rows.focusable = true
    m.rows.addFields({ rowItemFocused: [0, 0] })
    m.rows.addField("content", "node", false)
    heroKeys = m.top.createChild("Group")
    heroKeys.id = "heroKeys"
    heroKeys.focusable = true
    m.errorPanel = m.top.createChild("Group")
    m.errorPanel.id = "errorPanel"
    m.errorPanel.visible = false
    m.heroTimer = m.top.createChild("Timer")
    m.sessionsTimer = m.top.createChild("Timer")
    m.backdropTimer = m.top.createChild("Timer")
    m.bannerTick = m.top.createChild("Timer")
    m.state = "rows"
    m.heroes = [{ title: "Hero", backdrop: "" }]
    m.heroIndex = 0
    m.btn = 0
    m.picker = invalid
    m.timersPaused = false
    m.heroHeld = false
    m.heroLift = 0
    m.rowsX = 78
    m.spokenRow = -1
    m.wantHint = false
    m.used = []
    m.top.observeField("focusedChild", "onFocusChanged")
end sub

' Interface: the page on its first row (state "rows") or on the hero
function prime(args as object) as boolean
    m.state = args.state
    if m.state = "hero"
        m.top.findNode("heroKeys").setFocus(true)
    else
        m.rows.setFocus(true)
    end if
    return true
end function

' Interface: { state, focus: "rows" | "hero" | "page" | "" , used }
function probe(x = invalid as dynamic) as object
    f = ""
    if m.rows.hasFocus() then f = "rows"
    if m.top.findNode("heroKeys").hasFocus() then f = "hero"
    if m.top.hasFocus() then f = "page"
    return { state: m.state, focus: f, used: m.used }
end function

sub holdHero()
end sub

sub startHeroTimer()
end sub

sub stopSessionsPush()
end sub

sub loadSessions()
end sub

sub startBannerTick()
end sub

sub onItemFocused()
end sub

sub paintButtons()
end sub

sub speakHero(withTitle as boolean)
end sub

sub goTop(animate as boolean)
end sub

sub animateTo(rowsY as dynamic, heroOp as dynamic, infoOp as dynamic, bdOp as dynamic, bgOp as dynamic)
end sub

sub showBackdrop(url as dynamic)
end sub

sub showHero(index as integer)
end sub

sub useButton()
    m.used.push("hero button " + m.btn.toStr())
end sub

sub pageRow(forward as boolean)
end sub
