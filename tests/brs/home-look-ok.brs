' (review19 PR4) What OK and Play do on Home (Liviu: OK on any Home card or the hero's title opens its DETAILS page,
' never playback; the Play key plays; the hero's Resume / Play pill stays the explicit play action), run by
' tests/scripts/home-look.test.js: the deployed HomeScreen onItemSelected (the RowList's rowItemSelected, i.e. OK
' on a card), openAction, focusedItem, onKeyEvent and useButton on a stubbed page (m.rows: a Group standing for
' the RowList with its content and rowItemFocused). quickAction (the Play key's action, QuickPlay.cardAction) is
' faked: the interpreter's nodes aren't roSGNode for it.
sub Main()
    t_begin("home-look-ok")
    t_case("ok_on_a_continue_watching_episode_opens_details")
    t_hlo_cw()
    t_case("ok_on_a_next_up_episode_opens_details")
    t_hlo_next_up()
    t_case("ok_on_a_movie_opens_details")
    t_hlo_movie()
    t_case("ok_on_a_library_row_title_opens_details")
    t_hlo_library_row()
    t_case("ok_on_an_upcoming_episode_opens_its_series")
    t_hlo_upcoming()
    t_case("ok_on_see_all_opens_the_row")
    t_hlo_see_all()
    t_case("ok_on_an_empty_row_does_nothing")
    t_hlo_empty()
    t_case("ok_key_on_the_rows_is_never_play")
    t_hlo_ok_key()
    t_case("play_key_on_a_card_plays")
    t_hlo_play_card()
    t_case("play_key_on_the_hero_plays")
    t_hlo_play_hero()
    t_case("hero_pill_plays_info_opens_details")
    t_hlo_hero_buttons()
    t_end()
end sub

function t_hlo_card(f as object) as object
    c = createObject("roSGNode", "ContentNode")
    c.addFields({ itemId: "", itemType: "", collectionType: "", title: "", meta: "", heroMeta: "", chip: "", overview: "", backdrop: "", logo: "", progress: 0.0, landscape: false, favorite: false, played: false, unplayed: 0, timeLeft: "", resumeAt: 0.0, resumable: false, episode: "" })
    extra = {}
    for each k in f
        if c.hasField(k) then c.setField(k, f[k]) else extra[k] = f[k]
    end for
    if extra.count() > 0 then c.addFields(extra)
    return c
end function

' Home with these rows ([title, [cards]]), the focus on row r, card i
sub t_hlo_page(rows as object, r as integer, i as integer, state = "rows" as string)
    root = createObject("roSGNode", "ContentNode")
    for each row in rows
        rn = root.createChild("ContentNode")
        rn.title = row[0]
        for each c in row[1]
            rn.appendChild(c)
        end for
    end for
    m.rows = createObject("roSGNode", "Group")
    m.rows.addFields({ rowItemFocused: [r, i] })
    m.rows.addField("content", "node", false)
    m.rows.content = root
    m.state = state
    m.heroes = []
    m.heroIndex = 0
    m.btn = 0
    m.quickAsked = ""
    m.toggled = ""
    m.wantHint = false
    m.hintBar = { show: false }
    m.top = { action: invalid, inShell: true, server: {} }
end sub

' The action OK on the focused card sends (the RowList's rowItemSelected)
function t_hlo_ok() as dynamic
    m.top.action = invalid
    onItemSelected()
    return m.top.action
end function

sub t_hlo_is_details(a as dynamic, id as string, itemType as string, what as string)
    t_ok(Util_isAA(a), what + ": an action")
    if not Util_isAA(a) then return
    t_eq(a.id, "open", what + ": the details page, not playback")
    t_eq(a.itemId, id, what + ": that title")
    t_eq(a.itemType, itemType, what + ": its type")
end sub

sub t_hlo_cw()
    ep = t_hlo_card({ itemId: "e1", itemType: "Episode", title: "Station Eleven", episode: "S2:E4  ·  Harbour", landscape: true, progress: 0.4, resumable: true, resumeAt: 1200.0 })
    t_hlo_page([["Continue Watching", [ep]]], 0, 0)
    t_hlo_is_details(t_hlo_ok(), "e1", "Episode", "Continue Watching episode with a resume point")
end sub

sub t_hlo_next_up()
    ep = t_hlo_card({ itemId: "e2", itemType: "Episode", title: "Copper Creek", episode: "S1:E3", landscape: true })
    other = t_hlo_card({ itemId: "e9", itemType: "Episode", title: "Other", landscape: true })
    t_hlo_page([["Continue Watching", [other]], ["Next Up", [other, ep]]], 1, 1)
    t_hlo_is_details(t_hlo_ok(), "e2", "Episode", "Next Up episode")
end sub

sub t_hlo_movie()
    mv = t_hlo_card({ itemId: "m1", itemType: "Movie", title: "Arrival", progress: 0.3, resumable: true, resumeAt: 900.0 })
    t_hlo_page([["Continue Watching", [mv]]], 0, 0)
    t_hlo_is_details(t_hlo_ok(), "m1", "Movie", "a started film in Continue Watching")
    fresh = t_hlo_card({ itemId: "m2", itemType: "Movie", title: "Heat" })
    t_hlo_page([["Recently Added Movies", [fresh]]], 0, 0)
    t_hlo_is_details(t_hlo_ok(), "m2", "Movie", "a film in Recently Added")
end sub

sub t_hlo_library_row()
    sr = t_hlo_card({ itemId: "s1", itemType: "Series", title: "Severance" })
    t_hlo_page([["Latest in Shows", [sr]]], 0, 0)
    t_hlo_is_details(t_hlo_ok(), "s1", "Series", "a series in a library row")
end sub

sub t_hlo_upcoming()
    ep = t_hlo_card({ itemId: "e3", itemType: "Episode", title: "Andor", landscape: true, upcoming: true, seriesId: "s7", airLabel: "Tomorrow" })
    t_hlo_page([["Upcoming", [ep]]], 0, 0)
    t_hlo_is_details(t_hlo_ok(), "s7", "Series", "an episode that hasn't aired: its series page")
end sub

sub t_hlo_see_all()
    sa = t_hlo_card({ itemType: "SeeAll", kind: "seeall", seeAll: { kind: "recent" } })
    t_hlo_page([["Recently Added", [sa]]], 0, 0)
    a = t_hlo_ok()
    t_ok(Util_isAA(a), "an action")
    if Util_isAA(a) then t_eq(a.id, "seeall", "the row's whole list")
end sub

sub t_hlo_empty()
    t_hlo_page([["Continue Watching", []]], 0, 0)
    t_ok(t_hlo_ok() = invalid, "no card: no action")
    t_ok(onKeyEvent("play", true) = false, "Play with no card: not used")
    t_ok(m.top.action = invalid, "nothing plays")
end sub

sub t_hlo_ok_key()
    ep = t_hlo_card({ itemId: "e1", itemType: "Episode", title: "Station Eleven", landscape: true, progress: 0.4, resumable: true, resumeAt: 1200.0 })
    t_hlo_page([["Continue Watching", [ep]]], 0, 0)
    used = onKeyEvent("OK", true)
    t_ok(not used, "OK on the rows is the RowList's (rowItemSelected: the details page)")
    t_ok(m.top.action = invalid, "Home itself starts nothing on OK")
    t_eq(m.quickAsked, "", "no play lookup")
end sub

sub t_hlo_play_card()
    ep = t_hlo_card({ itemId: "e1", itemType: "Episode", title: "Station Eleven", landscape: true, progress: 0.4, resumable: true, resumeAt: 1200.0 })
    mv = t_hlo_card({ itemId: "m1", itemType: "Movie", title: "Arrival" })
    t_hlo_page([["Continue Watching", [ep]], ["Recently Added Movies", [mv]]], 0, 0)
    t_ok(onKeyEvent("play", true), "the Play key used")
    t_eq(m.quickAsked, "e1", "through the Play key's action")
    t_eq(m.top.action.id, "quickplay", "plays the Continue Watching episode")
    m.rows.rowItemFocused = [1, 0]
    m.top.action = invalid
    onKeyEvent("play", true)
    t_eq(m.top.action.id, "quickplay", "and a film")
    t_eq(m.top.action.itemId, "m1", "that film")
end sub

sub t_hlo_play_hero()
    mv = t_hlo_card({ itemId: "m5", itemType: "Movie", title: "Dune" })
    t_hlo_page([["Recently Added Movies", [mv]]], 0, 0, "hero")
    m.heroes = [mv]
    m.btn = 2
    t_ok(onKeyEvent("play", true), "the Play key used on the hero")
    t_eq(m.top.action.id, "quickplay", "plays the hero's title (whichever button is lit)")
    t_eq(m.top.action.itemId, "m5", "that title")
end sub

sub t_hlo_hero_buttons()
    mv = t_hlo_card({ itemId: "m6", itemType: "Movie", title: "Heat", resumeAt: 2472.0 })
    t_hlo_page([["Recently Added Movies", [mv]]], 0, 0, "hero")
    m.heroes = [mv]
    m.btn = 0
    t_ok(onKeyEvent("OK", true), "OK on the hero used")
    t_eq(m.top.action.id, "play", "the Resume pill plays (the explicit play action)")
    t_eq(m.top.action.start, 2472, "from the resume point")
    m.top.action = invalid
    m.btn = 2
    onKeyEvent("OK", true)
    t_eq(m.top.action.id, "open", "info: the details page")
    t_eq(m.top.action.itemId, "m6", "of the hero's title")
    ep = t_hlo_card({ itemId: "e8", itemType: "Episode", title: "Station", episode: "S1:E1" })
    m.heroes = [ep]
    m.btn = 0
    m.top.action = invalid
    onKeyEvent("OK", true)
    t_eq(m.top.action.id, "play", "an episode's Play pill plays it")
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

sub holdHero()
end sub

sub itemMenu(it as object)
end sub

sub showOptions()
end sub

sub pageRow(forward as boolean)
end sub

sub enterHero(animate = true as boolean, takeFocus = true as boolean)
end sub

sub enterRows(animate = true as boolean, takeFocus = true as boolean)
end sub

sub showHero(i as integer)
end sub

sub speakHero(withTitle as boolean)
end sub

sub paintButtons()
end sub
