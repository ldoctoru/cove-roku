' (review19 PR3 round 1) Home in tests/scripts/shell-pages.test.js (component ShellTestHome): the deployed
' HomeScreen onKeyEvent, onShellTop, onFocusChanged, enterHero, enterRows and (round 3) paintButtons run on this
' page, with the hero's real UiHero (review19 PR4; GlassButtons before); faked here: the page's other nodes (rows: a focusable Group standing for
' the RowList on its first row, heroKeys, the timers) and what those handlers call for drawing, speech and timers.

sub init()
    if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get() })
    m.rows = m.top.createChild("Group")
    m.rows.id = "rows"
    m.rows.addFields({ jumpToRowItem: [0,0] })
    m.rows.focusable = true
    m.rows.addFields({ rowItemFocused: [0, 0] })
    m.rows.addField("content", "node", false)
    ' (review19 PR4) the hero is the real UiHero (its UiPills: Resume / Play, +, info)
    m.heroGroup = m.top.createChild("Group")
    m.heroGroup.id = "hero"
    m.hero = m.heroGroup.createChild("UiHero")
    m.hero.id = "heroView"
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
    m.rowsX = 78
    m.spokenRow = -1
    m.hintBar = { show: false }
    m.wantHint = false
    m.used = []
    m.spoken = 0
    m.top.observeField("focusedChild", "onFocusChanged")
end sub

' Interface: the page on its first row (state "rows") or on the hero
function prime(args as object) as boolean
    m.state = args.state
    if args.column <> invalid
        m.rows.rowItemFocused = [0, args.column]
        m.rows.jumpToRowItem = [0, args.column]
    end if
    if args.card = true
        m.top.server = { userId: "test" }
        root = createObject("roSGNode", "ContentNode")
        card = root.createChild("ContentNode").createChild("ContentNode")
        card.addFields({ itemType: "Series", favorite: false, played: false, resumeAt: 0, episode: "" })
        card.title = "Iron Orchard"
        m.rows.content = root
        m.marquee = true
    end if
    ' (noHero: Home without a banner, its rows alone)
    if args.noHero = true then m.heroes = []
    if m.state = "hero"
        m.top.findNode("heroKeys").setFocus(true)
    else
        m.rows.setFocus(true)
    end if
    return true
end function

' Interface: { state, focus: "rows" | "hero" | "page" | "" , used, spoken (speakHero calls), lit, playRest }; lit: the hero buttons drawn
' focused (each UiPill's fill as painted: the pure white focus capsule), named btnPlay / btnFav / btnInfo, and
' "title" for the banner title's cue (review19 PR4: the hero's default focus stop);
' playRest: the Resume / Play pill's fill as painted
function probe(x = invalid as dynamic) as object
    f = ""
    if m.rows.hasFocus() then f = "rows"
    if m.top.findNode("heroKeys").hasFocus() then f = "hero"
    if m.top.hasFocus() then f = "page"
    lit = []
    names = ["btnPlay", "btnFav", "btnInfo"]
    focusFill = UiKit_pillPaint(true, false, true, "small").fill
    ' (UiHero > eyebrow, title, meta, overview, buttons; UiPill > body > fill: by position, the interpreter's
    ' findNode searching the whole tree)
    pills = m.hero.getChild(4)
    ' (review19 PR4) the banner title's own focus stop: its cue (UiHero's last child) as painted
    if m.hero.getChild(m.hero.getChildCount() - 1).visible then lit.push("title")
    for i = 0 to pills.getChildCount() - 1
        if pills.getChild(i).getChild(0).getChild(0).uri = focusFill then lit.push(names[i])
    end for
    return { held: m.heroHeld, jump: m.rows.jumpToRowItem, state: m.state, picker: m.picker, marquee: m.marquee, focus: f, used: m.used, spoken: m.spoken, lit: lit.join(","), playRest: pills.getChild(0).getChild(0).getChild(0).uri }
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

' (counted: the hero is said once when it is reached)
sub speakHero(withTitle as boolean)
    m.spoken = m.spoken + 1
end sub

sub goTop(animate as boolean)
end sub

sub animateTo(rowsY as dynamic, heroOp as dynamic, infoOp as dynamic, bdOp as dynamic, bgOp as dynamic)
end sub

sub showBackdrop(url as dynamic)
end sub

sub showHero(index as integer)
    m.used.push("banner " + index.toStr())
end sub

sub restoreFocus()
    m.rows.setFocus(true)
end sub

sub useButton()
    m.used.push("hero button " + m.btn.toStr())
end sub

sub pageRow(forward as boolean)
end sub

sub queueBannerArt(it as object)
end sub
