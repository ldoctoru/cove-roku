' Home's hero logo, run by tests/scripts/home-look.test.js (component HomeLogoTestScreen): the deployed
' HomeScreen showHero, paintButtons, placeRows, clockText, onHeroTimer, enterHero, enterRows and goTop, and the
' logo's own subs (taken when the build has them), run in this component on a real UiHero (with its UiPills), so
' the logo Poster's loadStatus observer fires as on the device when Main sets the Poster's fields. Faked here: the
' page's other nodes (rows: a focusable Group standing for the RowList) and what those subs call for the backdrop,
' speech, the timer and the focused card.

sub init()
    if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get() })
    if not m.global.hasField("backdropStyle") then m.global.addFields({ backdropStyle: "dim" })
    for each id in ["bdLayer", "rowsBg", "info"]
        m.top.createChild("Group").id = id
    end for
    m.heroGroup = m.top.createChild("Group")
    m.heroGroup.id = "hero"
    m.hero = m.heroGroup.createChild("UiHero")
    m.hero.id = "heroView"
    m.rows = m.top.createChild("Group")
    m.rows.id = "rows"
    m.rows.focusable = true
    m.rows.addFields({ rowItemFocused: [0, 0], jumpToRowItem: [] })
    m.rows.addField("content", "node", false)
    heroKeys = m.top.createChild("Group")
    heroKeys.id = "heroKeys"
    heroKeys.focusable = true
    m.heroTimer = m.top.createChild("Timer")
    ' (as HomeScreen.init)
    m.rowsX = HomeLook_rowsX()
    m.firstTileH = HomeLook_tileSize(true).h
    m.rowsTop = 400
    m.heroes = []
    m.heroIndex = 0
    m.heroLogo = invalid
    m.heroLogoShown = false
    m.btn = -1
    m.state = "loading"
    m.heroHeld = false
    m.spokenRow = -1
    m.focusedCalls = 0
end sub

' Interface: the banner titles ({ title, logo }), the first one shown and the hero given the remote (as onContent)
function setup(cards as object) as object
    m.heroes = []
    for i = 0 to cards.count() - 1
        c = createObject("roSGNode", "ContentNode")
        c.title = cards[i].title
        c.addFields({ itemId: "m" + i.toStr(), itemType: "Movie", heroMeta: "Movie  ·  Drama  ·  2016", overview: "An overview.", backdrop: "", logo: Util_toText(cards[i].logo), resumeAt: 0.0, favorite: false })
        m.heroes.push(c)
    end for
    m.heroIndex = 0
    showHero(0)
    enterHero(false, true)
    return invalid
end function

' Interface: the 9 s rotation fires
function rotate(x = invalid as dynamic) as object
    onHeroTimer()
    return invalid
end function

' Interface: Down into the rows / back up to the hero (row return)
function toRows(x = invalid as dynamic) as object
    enterRows(false, true)
    return invalid
end function

function toHero(x = invalid as dynamic) as object
    enterHero(false, true)
    return invalid
end function

' Interface: the UiHero node (Main finds the logo Posters among its children)
function heroNode(x = invalid as dynamic) as object
    return m.hero
end function

' Interface: a loadStatus event for node delivered to the deployed logo callback (an event queued before its load
' was retired, as the device can deliver it)
function deliver(node as object, status as string) as object
    ev = { node: node, status: status }
    ev.getRoSGNode = function() as object
        return m.node
    end function
    ev.getData = function() as dynamic
        return m.status
    end function
    ev.getField = function() as string
        return "loadStatus"
    end function
    onHeroLogoStatus(ev)
    return invalid
end function

' Interface: { state, focus, title, titleVisible, posters (Posters in the hero), shown (the visible one: uri, w, h,
' x, y; invalid when none), metaY, heroX, heroY, heroH, rowsY, rowsTop, focusedCalls }
function probe(x = invalid as dynamic) as object
    f = ""
    if m.rows.hasFocus() then f = "rows"
    if m.top.findNode("heroKeys").hasFocus() then f = "hero"
    posters = 0
    shown = invalid
    for i = 0 to m.hero.getChildCount() - 1
        c = m.hero.getChild(i)
        if c.subtype() = "Poster"
            posters = posters + 1
            if c.visible then shown = { uri: c.uri, w: c.width, h: c.height, x: c.translation[0], y: c.translation[1] }
        end if
    end for
    title = m.hero.getChild(1)
    return { state: m.state, focus: f, title: m.hero.title, titleVisible: title.visible and title.text <> "", posters: posters, shown: shown, metaY: m.hero.getChild(2).translation[1], heroX: m.heroGroup.translation[0], heroY: m.heroGroup.translation[1], heroH: m.hero.controlHeight, rowsY: m.rows.translation[1], rowsTop: m.rowsTop, focusedCalls: m.focusedCalls }
end function

' ---- fakes for what the HomeScreen subs call
sub showBackdrop(url as dynamic)
end sub

sub speakHero(withTitle as boolean)
end sub

sub startHeroTimer()
end sub

sub onItemFocused()
    m.focusedCalls = m.focusedCalls + 1
end sub

sub animateTo(rowsY as dynamic, heroOp as dynamic, infoOp as dynamic, bdOp as dynamic, bgOp as dynamic)
end sub
