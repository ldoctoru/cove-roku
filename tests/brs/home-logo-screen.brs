' Home's hero logo, run by tests/scripts/home-look.test.js (component HomeLogoTestScreen): the deployed
' HomeScreen showHero, paintButtons, placeRows, clockText, onHeroTimer, enterHero, enterRows, goTop, onItemFocused
' and focusedItem, and the logo's own subs (taken when the build has them), run in this component on a real UiHero
' (with its UiPills), so the logo Poster's loadStatus observer fires as on the device when Main sets the Poster's
' fields. The details above the rows (info) are built as HomeScreen.xml has them. Faked here: the page's other
' nodes (rows: a focusable Group standing for the RowList, its one row holding the banner titles' cards) and what
' those subs call for the backdrop, speech, the hint, the timer and a See All card.

sub init()
    if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get() })
    if not m.global.hasField("backdropStyle") then m.global.addFields({ backdropStyle: "dim" })
    ' (v1.23.0) the picture buffer's pool, as the page's touchPicBuffer finds it
    m.picPool = { touch: 0 }
    m.picFocus = invalid
    m.picPrev = invalid
    for each id in ["bdLayer", "rowsBg"]
        m.top.createChild("Group").id = id
    end for
    ' (the details of the focused card, as HomeScreen.xml: the 84 px title line, the meta line at 92, the overview)
    info = m.top.createChild("Group")
    info.id = "info"
    info.translation = [96, 136]
    for each l in [["title", 0, 84], ["meta", 92, 40], ["ov0", 146, 38], ["ov1", 184, 38], ["ov2", 222, 38]]
        lb = info.createChild("Label")
        lb.id = l[0]
        lb.translation = [0, l[1]]
        lb.height = l[2]
    end for
    m.backdropTimer = m.top.createChild("Timer")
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
    m.rowsX = HomeLook_homeRowsX()
    m.firstTileH = HomeLook_homeTile(true).h
    m.rowsTop = 400
    m.heroes = []
    m.heroIndex = 0
    m.heroLogo = invalid
    m.heroLogoKey = ""
    m.heroLogoShown = false
    m.heroLogoFit = invalid
    m.infoLogoOn = false
    m.btn = -1
    m.state = "loading"
    m.heroHeld = false
    m.spokenRow = -1
    m.focusedCalls = 0
end sub

' Interface: the banner titles ({ title, logo, overview, episode (optional) }), the first one shown and the hero
' given the remote (as onContent). The first row holds the same cards (Continue Watching), then the cards of
' m.extra (set by setupRow: other titles in the row, never in the banner)
function setup(cards as object) as object
    m.cards = cards
    m.heroes = t_hlgs_nodes(cards)
    t_hlgs_row()
    m.heroIndex = 0
    showHero(0)
    enterHero(false, true)
    return invalid
end function

' Interface: the same banner titles arrive again (a reload after + or playback, the banner's own titles after the
' rows', a banner refresh keeping the title on screen): the deployed applyHeroes with new nodes for the same titles
function reapply(x = invalid as dynamic) as object
    applyHeroes(t_hlgs_nodes(m.cards))
    t_hlgs_row()
    return invalid
end function

' Interface: setup with other titles after the banner's in the first row ({ title, logo, episode } each)
function setupRow(args as object) as object
    m.extra = args.extra
    return setup(args.cards)
end function

' The rows' content: one row with the banner titles' cards (the very nodes, as rowHeroes takes them), then the
' other titles' cards
sub t_hlgs_row()
    content = createObject("roSGNode", "ContentNode")
    row = content.createChild("ContentNode")
    for each h in m.heroes
        row.appendChild(h)
    end for
    extra = []
    if m.extra <> invalid then extra = m.extra
    for i = 0 to extra.count() - 1
        c = row.createChild("ContentNode")
        c.title = extra[i].title
        c.addFields({ itemId: "x" + i.toStr(), itemType: "Movie", heroMeta: "Movie  ·  2020", overview: "Another title.", backdrop: "", logo: Util_toText(extra[i].logo), resumeAt: 0.0, favorite: false, episode: Util_toText(extra[i].episode) })
    end for
    m.rows.content = content
end sub

' Interface: the focus moves to card i of the first row (the RowList's rowItemFocused observer)
function focusCard(i as integer) as object
    m.rows.rowItemFocused = [0, i]
    onItemFocused()
    return invalid
end function

' New ContentNodes for the banner titles (a reload's rows bring new nodes for the same items)
function t_hlgs_nodes(cards as object) as object
    out = []
    for i = 0 to cards.count() - 1
        c = createObject("roSGNode", "ContentNode")
        c.title = cards[i].title
        ov = "An overview."
        if cards[i].overview <> invalid then ov = cards[i].overview
        c.addFields({ itemId: "m" + i.toStr(), itemType: "Movie", heroMeta: "Movie  ·  Drama  ·  2016", overview: ov, backdrop: "", logo: Util_toText(cards[i].logo), resumeAt: 0.0, favorite: false, episode: Util_toText(cards[i].episode) })
        out.push(c)
    end for
    return out
end function

' Interface: the 9 s rotation fires
function rotate(x = invalid as dynamic) as object
    ' Simulate a timer tick while the bar has the remote.
    m.heroHeld = false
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
    m.firstTileH = HomeLook_homeTile(landscape).h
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

' Interface: other banner titles arrive (a reload whose banner no longer has the title on screen): new nodes, the
' rows' first row rebuilt from them
function replace(cards as object) as object
    m.cards = cards
    applyHeroes(t_hlgs_nodes(cards))
    t_hlgs_row()
    return invalid
end function

' Interface: a refresh empties the banner (no titles): the deployed applyHeroes with none, the rows as they were
' (their first row still holds the banner's previous titles' cards)
function emptyBanner(x = invalid as dynamic) as object
    applyHeroes([])
    return invalid
end function

' Interface: the logo drawn above the rows (a visible Poster with a URI among the details' children; invalid: none)
function infoLogoNode(x = invalid as dynamic) as object
    return t_hlgs_infoPoster()
end function

' Interface: Posters anywhere on this Home asking for uri (each one is a load of its own on the device)
function logoCount(uri as string) as integer
    return t_hlgs_count(m.top, uri)
end function

function t_hlgs_count(n as object, uri as string) as integer
    k = 0
    if n.subtype() = "Poster" and n.uri = uri then k = 1
    for i = 0 to n.getChildCount() - 1
        k = k + t_hlgs_count(n.getChild(i), uri)
    end for
    return k
end function

function t_hlgs_infoPoster() as object
    info = m.top.findNode("info")
    for i = 0 to info.getChildCount() - 1
        c = info.getChild(i)
        if c.subtype() = "Poster" and c.visible and c.uri <> "" then return c
    end for
    return invalid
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

' Interface: { state, focus, title, titleVisible, posters (Posters in the hero, and those with a URI above the rows), shown (the visible one: uri, w, h,
' x, y; invalid when none), metaY, heroX, heroY, heroH, rowsY, rowsTop, focusedCalls, titleFocused, btn, slide (its
' state), slideStarts, heroOpacity, cueH / cueY / cueVisible (the title's focus cue), info: the details above the
' rows { title, titleVisible, meta, metaY, ov0, logo (the visible logo: uri, w, h, x, y; invalid when none), x, y,
' opacity } }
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
    info = m.top.findNode("info")
    tl = m.top.findNode("title")
    ' (the logo above the rows: any Poster with a URI there is a load, counted with the hero's)
    for i = 0 to info.getChildCount() - 1
        c = info.getChild(i)
        if c.subtype() = "Poster" and c.uri <> "" then posters = posters + 1
    end for
    lg = t_hlgs_infoPoster()
    ilogo = invalid
    if lg <> invalid then ilogo = { uri: lg.uri, w: lg.width, h: lg.height, x: lg.translation[0], y: lg.translation[1], status: lg.loadStatus }
    mt = m.top.findNode("meta")
    pinfo = { title: tl.text, titleVisible: tl.visible and tl.text <> "", meta: mt.text, metaY: mt.translation[1], ov0: m.top.findNode("ov0").text, logo: ilogo, x: info.translation[0], y: info.translation[1], opacity: info.opacity }
    return { info: pinfo, state: m.state, focus: f, title: m.hero.title, titleVisible: title.visible and title.text <> "", posters: posters, shown: shown, metaY: m.hero.getChild(2).translation[1], heroX: m.heroGroup.translation[0], heroY: m.heroGroup.translation[1], heroH: m.hero.controlHeight, rowsY: m.rows.translation[1], rowsTop: m.rowsTop, focusedCalls: m.focusedCalls, titleFocused: m.hero.titleFocused, btn: m.btn, slide: m.slide.state, slideStarts: m.slideStarts, heroOpacity: m.heroGroup.opacity, cueH: cue.height, cueY: cue.translation[1], cueVisible: cue.visible }
end function

' ---- fakes for what the HomeScreen subs call
sub showBackdrop(url as dynamic)
end sub

sub speakHero(withTitle as boolean)
end sub

sub startHeroTimer()
end sub

' (onItemFocused is the deployed one: each pass over a focused title card reaches the hint check, counted here)
sub maybeShowHint()
    m.focusedCalls = m.focusedCalls + 1
end sub

sub focusSeeAll()
end sub

function focusedRowTitle() as string
    return "Continue Watching"
end function

sub onFakeSlideControl()
    c = m.slide.control
    if c = "start"
        m.slideStarts = m.slideStarts + 1
        m.slide.state = "running"
    else if c = "stop"
        m.slide.state = "stopped"
    end if
end sub
