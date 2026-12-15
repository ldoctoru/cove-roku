' (review19 PR3 round 1) Home in tests/scripts/shell-pages.test.js (component ShellTestHome): the deployed
' HomeScreen onKeyEvent, onShellTop, onFocusChanged, enterHero, enterRows and (round 3) paintButtons run on this
' page, with the hero's real GlassButtons; faked here: the page's other nodes (rows: a focusable Group standing for
' the RowList on its first row, heroKeys, the timers) and what those handlers call for drawing, speech and timers.

sub init()
    if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get() })
    m.rows = m.top.createChild("Group")
    m.rows.id = "rows"
    m.rows.focusable = true
    m.rows.addFields({ rowItemFocused: [0, 0] })
    m.rows.addField("content", "node", false)
    buttons = m.top.createChild("Group")
    buttons.id = "buttons"
    play = buttons.createChild("GlassButton")
    play.id = "btnPlay"
    play.style = "accent"
    play.icon = "pkg:/images/ui/icon_play_28.png"
    play.text = "Play"
    play.minWidth = 220
    for each id in ["btnFav", "btnInfo"]
        b = buttons.createChild("GlassButton")
        b.id = id
        b.style = "circle"
        b.icon = "pkg:/images/ui/icon_plus_28.png"
    end for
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
    m.heroes = [{ title: "Hero", backdrop: "", favorite: false }]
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

' Interface: { state, focus: "rows" | "hero" | "page" | "" , used, lit }; lit: the hero buttons drawn focused (the
' GlassButton's own fill and icon as painted: solid white with dark content)
function probe(x = invalid as dynamic) as object
    f = ""
    if m.rows.hasFocus() then f = "rows"
    if m.top.findNode("heroKeys").hasFocus() then f = "hero"
    if m.top.hasFocus() then f = "page"
    lit = []
    for each id in ["btnPlay", "btnFav", "btnInfo"]
        ' (GlassButton.xml: body > base, iconImg, label; by position, the interpreter's findNode searching the
        ' whole tree finds the first button's base)
        body = m.top.findNode(id).getChild(0)
        if body.getChild(0).opacity = 1.0 and body.getChild(1).blendColor = m.global.theme.onFocus then lit.push(id)
    end for
    return { state: m.state, focus: f, used: m.used, lit: lit.join(","), playRest: m.top.findNode("btnPlay").getChild(0).getChild(0).opacity }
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
