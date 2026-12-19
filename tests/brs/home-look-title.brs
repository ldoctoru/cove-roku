' (review19 PR4 followthrough) The hero's banner title is a focus stop of its own, run by
' tests/scripts/home-look.test.js: the deployed HomeScreen enterHero, onKeyEvent, useButton and paintButtons on a
' real UiHero node (its real UiPills). Reaching the hero lands on the TITLE (m.btn -1): one cue on the title, no
' pill lit; OK there opens the details page (never plays); Right steps to the explicit Play / Resume pill, then +,
' then info; Left from Play comes back to the title. The Play key still plays from the title; Up and Back go on to
' the top bar (MainScene).
sub Main()
    t_begin("home-look-title")
    t_case("default_hero_focus_is_the_title_with_one_cue")
    t_hlt_default()
    t_case("ok_on_the_title_opens_details_never_plays")
    t_hlt_ok_title()
    t_case("left_right_path_title_play_plus_info")
    t_hlt_path()
    t_case("explicit_buttons_keep_their_actions")
    t_hlt_explicit()
    t_case("play_key_on_the_title_plays")
    t_hlt_play_key()
    t_case("up_and_back_go_to_the_top_bar")
    t_hlt_up_back()
    t_case("no_cue_without_the_remote")
    t_hlt_no_remote()
    t_case("browse_keeps_the_current_banner")
    t_hlt_browse()
    t_end()
end sub

function t_hlt_card(f as object) as object
    c = createObject("roSGNode", "ContentNode")
    c.addFields({ itemId: "", itemType: "Movie", collectionType: "", title: "", heroMeta: "", overview: "", backdrop: "", resumeAt: 0.0, favorite: false, episode: "" })
    for each k in f
        c.setField(k, f[k])
    end for
    return c
end function

sub t_hlt_page(cards as object)
    m.hero = createObject("roSGNode", "UiHero")
    m.hero.title = "Heat"
    m.rows = createObject("roSGNode", "Group")
    m.rows.addFields({ rowItemFocused: [0, 0], visible: true })
    m.rows.addField("content", "node", false)
    m.heroes = cards
    m.heroIndex = 0
    m.btn = 2
    m.state = "rows"
    m.wantHint = false
    m.hintBar = { show: false }
    m.shown = []
    m.toggled = ""
    m.quickAsked = invalid
    keys = { on: true, isInFocusChain: function() as boolean
        return m.on
    end function, setFocus: function(on as boolean) as boolean
        m.on = on
        return true
    end function }
    m.top = { action: invalid, inShell: true, server: {}, keys: keys, findNode: function(id as string) as object
        return m.keys
    end function }
end sub

' (the hero's pills, by position: UiHero > eyebrow, title, meta, overview, buttons, dots)
function t_hlt_pill(i as integer) as object
    return m.hero.getChild(4).getChild(i)
end function

' How many focus cues the hero draws: the title cue plus each lit pill
function t_hlt_cues() as integer
    n = 0
    if m.hero.titleFocused then n = n + 1
    for i = 0 to 2
        if t_hlt_pill(i).focused then n = n + 1
    end for
    return n
end function

function t_hlt_movie() as object
    return t_hlt_card({ itemId: "m6", itemType: "Movie", title: "Heat", resumeAt: 2472.0 })
end function

sub t_hlt_default()
    t_hlt_page([t_hlt_movie()])
    enterHero(false, true)
    t_eq(m.btn, -1, "the hero reached: the title has the focus (was the Play pill)")
    t_ok(m.hero.titleFocused, "the title drawn focused")
    t_eq(m.hero.focusIndex, -1, "no pill lit")
    t_eq(t_hlt_cues(), 1, "one focus cue on the hero")
    cue = m.hero.findNode("titleCue")
    t_ok(cue <> invalid and cue.visible, "the title's cue shown")
    t_ok(cue.width > 0 and cue.width <= 900, "the cue within the hero's text column (" + Util_toText(cue.width) + ")")
end sub

sub t_hlt_ok_title()
    t_hlt_page([t_hlt_movie()])
    enterHero(false, true)
    t_ok(onKeyEvent("OK", true), "OK on the title used")
    a = m.top.action
    t_ok(Util_isAA(a), "an action")
    if not Util_isAA(a) then return
    t_eq(a.id, "open", "the details page, never playback")
    t_eq(a.itemId, "m6", "of the banner title")
    ' an episode and a series too
    ep = t_hlt_card({ itemId: "e8", itemType: "Episode", title: "Station", episode: "S1:E1", resumeAt: 600.0 })
    t_hlt_page([ep])
    enterHero(false, true)
    onKeyEvent("OK", true)
    t_eq(m.top.action.id, "open", "an episode with a resume point: its details page")
    sr = t_hlt_card({ itemId: "s1", itemType: "Series", title: "Severance" })
    t_hlt_page([sr])
    enterHero(false, true)
    onKeyEvent("OK", true)
    t_eq(m.top.action.id, "open", "a series: its page (not its next episode)")
    t_eq(m.quickAsked, invalid, "no play lookup")
end sub

sub t_hlt_path()
    t_hlt_page([t_hlt_movie(), t_hlt_card({ itemId: "m7", title: "Ronin" })])
    enterHero(false, true)
    onKeyEvent("right", true)
    t_eq(m.btn, 0, "Right from the title: the Play / Resume pill")
    t_ok(not m.hero.titleFocused, "the title's cue gone")
    t_eq(m.hero.focusIndex, 0, "the pill lit")
    t_eq(t_hlt_cues(), 1, "still one cue")
    onKeyEvent("right", true)
    t_eq(m.btn, 1, "then +")
    onKeyEvent("right", true)
    t_eq(m.btn, 2, "then info")
    t_eq(t_hlt_cues(), 1, "one cue on info")
    onKeyEvent("left", true)
    onKeyEvent("left", true)
    t_eq(m.btn, 0, "back to Play")
    onKeyEvent("left", true)
    t_eq(m.btn, -1, "Left from Play: the title again")
    t_ok(m.hero.titleFocused, "its cue back")
    t_eq(m.hero.focusIndex, -1, "no pill lit")
    t_eq(m.heroIndex, 0, "the same banner title")
    onKeyEvent("left", true)
    t_eq(m.heroIndex, 1, "Left from the title: the previous banner title")
    t_eq(m.btn, -1, "on its title")
    m.btn = 2
    onKeyEvent("right", true)
    t_eq(m.heroIndex, 0, "Right from info: the next banner title")
    t_eq(m.btn, -1, "on its title (not straight onto Play)")
    t_eq(t_hlt_cues(), 1, "one cue")
end sub

sub t_hlt_explicit()
    t_hlt_page([t_hlt_movie()])
    enterHero(false, true)
    onKeyEvent("right", true)
    onKeyEvent("OK", true)
    t_eq(m.top.action.id, "play", "the Resume pill: the explicit play action")
    t_eq(m.top.action.start, 2472, "from the resume point")
    m.top.action = invalid
    onKeyEvent("right", true)
    onKeyEvent("OK", true)
    t_eq(m.toggled, "m6", "+: Favorites")
    onKeyEvent("right", true)
    onKeyEvent("OK", true)
    t_eq(m.top.action.id, "open", "info: the details page")
end sub

sub t_hlt_play_key()
    t_hlt_page([t_hlt_movie()])
    enterHero(false, true)
    t_ok(onKeyEvent("play", true), "the Play key used on the title")
    t_eq(m.top.action.id, "quickplay", "plays the banner title")
    t_eq(m.top.action.itemId, "m6", "that title")
    t_eq(m.btn, -1, "the focus stays on the title")
end sub

sub t_hlt_up_back()
    t_hlt_page([t_hlt_movie()])
    enterHero(false, true)
    t_ok(not onKeyEvent("up", true), "Up from the title: on to the top bar")
    t_ok(not onKeyEvent("back", true), "Back: on to the top bar")
    onKeyEvent("right", true)
    t_ok(not onKeyEvent("up", true), "Up from a pill: the top bar too")
end sub

sub t_hlt_no_remote()
    t_hlt_page([t_hlt_movie()])
    enterHero(false, true)
    m.top.keys.on = false
    paintButtons()
    t_eq(t_hlt_cues(), 0, "the bar has the remote: no cue on the hero")
    t_ok(not m.hero.findNode("titleCue").visible, "the title's cue hidden")
    m.top.keys.on = true
    paintButtons()
    t_ok(m.hero.titleFocused, "back from the bar: the title again")
    m.state = "rows"
    paintButtons()
    t_eq(t_hlt_cues(), 0, "on the rows: no cue")
end sub

' ---- fakes for what the handlers call
function quickAction(card as dynamic) as dynamic
    if card = invalid then return invalid
    m.quickAsked = card.itemId
    return { id: "quickplay", itemId: card.itemId, itemType: card.itemType, title: card.title }
end function

sub toggleFavourite(it as object)
    m.toggled = it.itemId
end sub

sub showHero(i as integer)
    n = m.heroes.count()
    m.heroIndex = (i + n) mod n
    paintButtons()
end sub

sub holdHero()
end sub

sub goTop(animate as boolean)
end sub

sub showBackdrop(url as string)
end sub

sub startHeroTimer()
end sub

sub speakHero(withTitle as boolean)
end sub

sub enterRows(animate = true as boolean, takeFocus = true as boolean)
end sub

sub itemMenu(it as object)
end sub

sub showOptions()
end sub

sub pageRow(forward as boolean)
end sub

function focusedItem() as dynamic
    return invalid
end function

function isSeeAllCard(c as dynamic) as boolean
    return false
end function

function isUpcomingCard(c as dynamic) as boolean
    return false
end function

sub closeItemMenu()
end sub

sub t_hlt_browse()
    current = t_hlt_card({ itemId: "m7", title: "Ronin", resumeAt: 90.0 })
    t_hlt_page([t_hlt_movie(), current])
    m.heroIndex = 1
    m.menuItem = t_hlt_card({ itemId: "e1", itemType: "Episode" })
    m.marquee = true
    m.bannerMarquee = true
    ev = { getData: function() as object
        return { id: "banners" }
    end function }
    onItemChosen(ev)
    t_eq(m.heroIndex, 1, "Browse keeps the rotated title")
    useButton()
    t_eq(m.top.action.itemId, "m7", "details on current movie")
    m.btn = 0
    useButton()
    t_eq(m.top.action.itemId, "m7", "resume current movie")
    t_eq(m.top.action.start, 90.0, "current resume position")

    m.state = "rows"
    m.marquee = true
    m.bannerMarquee = false
    onItemChosen(ev)
    useButton()
    t_eq(m.top.action.itemId, "e1", "From Home Rows opens the displayed card")
end sub
