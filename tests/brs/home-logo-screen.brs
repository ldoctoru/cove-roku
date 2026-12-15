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
    ' (the slide Animation and its interpolators: the interpreter has no Animation playback, so a Group stands
    ' for each; control "start" / "stop" set its state as on the device, and slideAt / slideEnd step it)
    m.slide = m.top.createChild("Group")
    m.slide.id = "slide"
    m.slide.addField("control", "string", false)
    m.slide.addField("state", "string", false)
    m.slide.state = "stopped"
    m.slide.observeFieldScoped("control", "onFakeSlideControl")
    m.slideStarts = 0
    for each id in ["rowsMove", "heroFadeI", "infoFadeI", "bdDimI", "rowsBgI"]
        ip = m.top.createChild("Group")
        ip.id = id
        ip.addField("keyValue", "array", false)
    end for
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

' Interface: the banner titles ({ title, logo, overview (optional) }), the first one shown and the hero given the
' remote (as onContent)
function setup(cards as object) as object
    m.heroes = []
    for i = 0 to cards.count() - 1
        c = createObject("roSGNode", "ContentNode")
        c.title = cards[i].title
        ov = "An overview."
        if cards[i].overview <> invalid then ov = cards[i].overview
        c.addFields({ itemId: "m" + i.toStr(), itemType: "Movie", heroMeta: "Movie  ·  Drama  ·  2016", overview: ov, backdrop: "", logo: Util_toText(cards[i].logo), resumeAt: 0.0, favorite: false })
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

' Interface: Up from the rows with the slide animated (left running: see slideAt / slideEnd)
function upAnimated(x = invalid as dynamic) as object
    enterHero(true, true)
    return invalid
end function

' Interface: the first row's tiles (true: landscape, false: posters), the rows placed again (as sizeRows)
function rowTiles(landscape as boolean) as object
    m.firstTileH = HomeLook_tileSize(landscape).h
    placeRows()
    return invalid
end function

' Interface: the running slide at fraction f of its keys (linear: the easing doesn't change where it ends)
function slideAt(f as float) as object
    if m.slide.state <> "running" then return invalid
    kv = m.top.findNode("rowsMove").keyValue
    m.rows.translation = [kv[0][0] + (kv[1][0] - kv[0][0]) * f, kv[0][1] + (kv[1][1] - kv[0][1]) * f]
    for each pair in [["heroFadeI", "hero"], ["infoFadeI", "info"], ["bdDimI", "bdLayer"], ["rowsBgI", "rowsBg"]]
        kv = m.top.findNode(pair[0]).keyValue
        m.top.findNode(pair[1]).opacity = kv[0] + (kv[1] - kv[0]) * f
    end for
    return invalid
end function

' Interface: the running slide reaches its end (its last key values written, then stopped)
function slideEnd(x = invalid as dynamic) as object
    if m.slide.state <> "running" then return invalid
    slideAt(1.0)
    m.slide.state = "stopped"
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
' x, y; invalid when none), metaY, heroX, heroY, heroH, rowsY, rowsTop, focusedCalls, titleFocused, btn, slide (its
' state), slideStarts, heroOpacity, cueH / cueY / cueVisible (the title's focus cue) }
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
    cue = m.hero.getChild(6)
    return { state: m.state, focus: f, title: m.hero.title, titleVisible: title.visible and title.text <> "", posters: posters, shown: shown, metaY: m.hero.getChild(2).translation[1], heroX: m.heroGroup.translation[0], heroY: m.heroGroup.translation[1], heroH: m.hero.controlHeight, rowsY: m.rows.translation[1], rowsTop: m.rowsTop, focusedCalls: m.focusedCalls, titleFocused: m.hero.titleFocused, btn: m.btn, slide: m.slide.state, slideStarts: m.slideStarts, heroOpacity: m.heroGroup.opacity, cueH: cue.height, cueY: cue.translation[1], cueVisible: cue.visible }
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

sub onFakeSlideControl()
    c = m.slide.control
    if c = "start"
        m.slideStarts = m.slideStarts + 1
        m.slide.state = "running"
    else if c = "stop"
        m.slide.state = "stopped"
    end if
end sub
