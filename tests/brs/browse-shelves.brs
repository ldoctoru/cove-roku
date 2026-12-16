' (review19 PR5) Recommended on a Movies / Series page, run by tests/scripts/browse-look.test.js with the REAL
' deployed shelf loading (tests/brs/browse-shelves-page.brs) and a stand-in SeeAllTask: three shelves from the
' existing library presets (Latest, Top Rated, Random), 20 cards at most each even from a 412-title answer; loading,
' empty, failed and part-failed answers; answers of an earlier load ignored.
sub Main()
    t_begin("browse-shelves")
    t_case("loading_asks_three_existing_presets_capped")
    t_bs_loading()
    t_case("answers_412_titles_capped_to_20_empty_shelf_dropped")
    t_bs_412()
    t_case("all_empty_shows_the_empty_panel_with_browse")
    t_bs_empty()
    t_case("all_failed_shows_the_error_with_try_again")
    t_bs_error()
    t_case("one_failed_shelf_leaves_the_others")
    t_bs_partial()
    t_case("answers_of_an_earlier_load_are_ignored")
    t_bs_stale()
    t_case("shelves_answered_on_browse_keep_its_failure_panel_and_focus")
    t_bs_switch_ready()
    t_case("shelves_failed_on_browse_keep_its_panel_recommended_error_on_return")
    t_bs_switch_failed()
    t_case("late_browse_refresh_behind_recommended_keeps_its_backdrop_and_loading_line_dim")
    t_bs_late_refresh()
    t_case("cached_tab_switches_bind_the_destination_card_backdrop_dim")
    t_bs_cached_switch()
    t_case("a_pending_grid_backdrop_is_dropped_on_the_way_to_loading_recommended_dim")
    t_bs_pending_to_loading()
    t_case("backdrop_off_switches_and_late_refresh_load_no_backdrop")
    t_bs_backdrop_off()
    t_case("a_stale_page_drops_the_shelf_answers_still_out_and_asks_again")
    t_bs_stale_shelves()
    t_case("loading_line_follows_the_shown_view_and_its_state")
    t_bs_loading_line()
    t_end()
end sub

function t_bs_switch(style = "dim" as string) as object
    p = createObject("roSGNode", "ShelfSwitchLibrary")
    p.callFunc("open", { lib: t_bs_lib(), style: style })
    return p
end function

' (round 3) Browse loaded with 40 titles and rested on card 7, the shelves built (hidden) meanwhile, then
' Recommended: its first card's backdrop shown
function t_bs_browse_then_shelves(p as object) as object
    p.callFunc("pick", { id: "main" })
    p.callFunc("deliverPage", { n: 40 })
    p.callFunc("focusGrid", { i: 7 })
    p.callFunc("rest", {})
    for i = 0 to 2
        p.callFunc("deliver", { i: i, n: 5 })
    end for
    p.callFunc("pick", { id: "recommended" })
    return p.callFunc("rest", {})
end function

' (round 3) Back on the page on Recommended after a watched change: the grid's refresh (on card 7) and the shelves
' are asked for again; the grid's late answer replaces its cards and puts its focus back on card 7 while
' Recommended is shown: no backdrop of the hidden grid, Recommended's Loading... line and focus kept
sub t_bs_late_refresh()
    p = t_bs_switch()
    r = t_bs_browse_then_shelves(p)
    shelfBd = "http://x/bd0_1"
    t_eq(r.shown, shelfBd, "Recommended's first card's backdrop shown")
    before = r.backdrops
    r = p.callFunc("stale", {})
    t_eq(r.view, "recommended", "on Recommended")
    t_eq(r.state, "loading", "the shelves asked for again")
    t_ok(r.status, "Recommended's Loading... line")
    r = p.callFunc("deliverPage", { n: 40 })
    t_eq(r.gridFocus, 7, "the refresh put the hidden grid's focus back on card 7")
    t_eq(r.gridCards, 40, "the refreshed cards")
    t_eq(r.backdrops, before, "the hidden grid's focus started no backdrop")
    t_eq(r.pending, shelfBd, "no grid card's backdrop queued behind Recommended")
    t_ok(not r.timer, "nothing waiting to show")
    t_eq(r.letters, 0, "no letter over Recommended")
    t_ok(r.status, "Recommended's Loading... line kept by the grid's answer")
    t_eq(r.focus, "shelves", "the shelves keep the remote")
    r = p.callFunc("rest", {})
    t_eq(r.shown, shelfBd, "Recommended's backdrop still shown")
    for i = 0 to 2
        r = p.callFunc("deliver", { i: i, n: 3 })
    end for
    t_eq(r.state, "ready", "the new shelves")
    t_ok(not r.status, "their Loading... line gone")
    r = p.callFunc("pick", { id: "main" })
    t_eq(r.reloads, 1, "the refreshed grid kept, not asked for again")
    t_eq(r.pending, "http://x/p2_7", "Browse's card 7 of the refresh bound on the way in")
    r = p.callFunc("rest", {})
    t_eq(r.shown, "http://x/p2_7", "and shown")
    t_eq(r.focus, "grid", "the grid has the remote")
end sub

' (round 3) Cached views both ways, the focused index unchanged meanwhile: the destination's focused card's
' backdrop is bound on each switch; a card left pending (not rested on) in the other view never shows; the
' Collections tab loads its own grid with no card of Browse's queued
sub t_bs_cached_switch()
    p = t_bs_switch()
    p.callFunc("pick", { id: "main" })
    p.callFunc("deliverPage", { n: 40 })
    p.callFunc("focusGrid", { i: 7 })
    r = p.callFunc("rest", {})
    t_eq(r.shown, "http://x/p1_7", "Browse's card 7's backdrop")
    for i = 0 to 2
        r = p.callFunc("deliver", { i: i, n: 5 })
    end for
    t_eq(r.shown, "http://x/p1_7", "the hidden shelves' build changes no backdrop")
    r = p.callFunc("pick", { id: "recommended" })
    t_eq(r.pending, "http://x/bd0_1", "Recommended's focused card bound on the way in")
    t_ok(r.timer, "its rest timer started")
    r = p.callFunc("rest", {})
    t_eq(r.shown, "http://x/bd0_1", "and shown")
    r = p.callFunc("pick", { id: "main" })
    t_eq(r.reloads, 1, "the cached grid not asked for again")
    t_eq(r.gridFocus, 7, "on the same card (no focus change)")
    t_eq(r.pending, "http://x/p1_7", "Browse's card 7 bound again on the way in")
    r = p.callFunc("rest", {})
    t_eq(r.shown, "http://x/p1_7", "and shown")
    r = p.callFunc("focusGrid", { i: 12 })
    t_eq(r.pending, "http://x/p1_12", "card 12 waiting for the focus to rest")
    r = p.callFunc("pick", { id: "recommended" })
    t_eq(r.pending, "http://x/bd0_1", "Recommended's card replaces it")
    r = p.callFunc("rest", {})
    t_eq(r.shown, "http://x/bd0_1", "the grid card left pending never shown behind Recommended")
    r = p.callFunc("focusShelf", { row: 1, card: 2 })
    t_eq(r.pending, "http://x/bd1_3", "a shelf card waiting for the focus to rest")
    r = p.callFunc("pick", { id: "main" })
    t_eq(r.pending, "http://x/p1_12", "Browse's card 12 replaces it")
    r = p.callFunc("rest", {})
    t_eq(r.shown, "http://x/p1_12", "the shelf card left pending never shown behind Browse")
    r = p.callFunc("pick", { id: "collections" })
    t_eq(r.reloads, 2, "Collections asks for its own grid")
    t_eq(r.view, "grid", "the grid's view")
    t_ok(not r.timer, "no card of Browse's waiting")
    r = p.callFunc("rest", {})
    t_eq(r.shown, "http://x/p1_12", "nothing new shown while Collections loads")
    p.callFunc("deliverPage", { n: 6 })
    p.callFunc("focusGrid", { i: 2 })
    r = p.callFunc("rest", {})
    t_eq(r.shown, "http://x/p2_2", "a Collections card's backdrop")
end sub

' (round 3) A grid card still waiting for the focus to rest when Recommended (still loading, no card yet) is
' chosen: dropped; the first shelf card's backdrop once the shelves are in
sub t_bs_pending_to_loading()
    p = t_bs_switch()
    p.callFunc("pick", { id: "main" })
    p.callFunc("deliverPage", { n: 40 })
    p.callFunc("focusGrid", { i: 2 })
    r = p.callFunc("rest", {})
    t_eq(r.shown, "http://x/p1_2", "card 2's backdrop")
    r = p.callFunc("focusGrid", { i: 5 })
    t_eq(r.pending, "http://x/p1_5", "card 5 waiting for the focus to rest")
    r = p.callFunc("pick", { id: "recommended" })
    t_eq(r.state, "loading", "the shelves still loading")
    t_ok(not r.timer, "the grid card's wait stopped")
    r = p.callFunc("rest", {})
    t_eq(r.shown, "http://x/p1_2", "the grid card left pending never shown behind Recommended")
    for i = 0 to 2
        r = p.callFunc("deliver", { i: i, n: 4 })
    end for
    t_eq(r.pending, "http://x/bd0_1", "the first shelf card's backdrop once the shelves are in")
    r = p.callFunc("rest", {})
    t_eq(r.shown, "http://x/bd0_1", "and shown")
end sub

' (round 3, control) Settings → Backdrop Style Off: the same switches, pending cards and late refresh start no
' backdrop and load no picture
sub t_bs_backdrop_off()
    p = t_bs_switch("off")
    r = t_bs_browse_then_shelves(p)
    t_eq(r.view, "recommended", "on Recommended")
    p.callFunc("pick", { id: "main" })
    p.callFunc("focusGrid", { i: 12 })
    p.callFunc("pick", { id: "recommended" })
    p.callFunc("stale", {})
    r = p.callFunc("deliverPage", { n: 40 })
    t_eq(r.gridFocus, 12, "the refresh back on card 12")
    r = p.callFunc("rest", {})
    t_eq(r.backdrops, 0, "no backdrop timer started")
    t_ok(not r.timer, "none waiting")
    t_eq(r.shown, "", "no picture loaded")
    t_eq(r.focus, "shelves", "the shelves keep the remote")
end sub

' (round 3) Shelves still loading when Browse is chosen; back on the page after a watched change while on Browse:
' the shelves are forgotten and the answers still out are dropped, so they build nothing and Recommended asks
' again when it is shown next
sub t_bs_stale_shelves()
    p = t_bs_switch()
    p.callFunc("pick", { id: "main" })
    p.callFunc("deliverPage", { n: 40 })
    r = p.callFunc("stale", {})
    t_eq(r.view, "grid", "on Browse")
    t_eq(r.state, "", "Recommended's shelves forgotten")
    gen = r.gen
    for i = 0 to 2
        r = p.callFunc("deliver", { i: i, n: 4, old: true })
    end for
    t_eq(r.state, "", "the answers of the forgotten load build nothing")
    t_eq(r.rows.count(), 0, "no shelves from them")
    r = p.callFunc("pick", { id: "recommended" })
    t_eq(r.state, "loading", "Recommended asks again")
    t_ok(r.gen > gen, "a new load")
    t_eq(r.tasks, 3, "its three requests")
    t_ok(r.status, "with its Loading... line")
    for i = 0 to 2
        r = p.callFunc("deliver", { i: i, n: 2 })
    end for
    t_eq(r.state, "ready", "the new answers build the shelves")
    t_eq(r.rows.count(), 3, "three shelves")
    t_eq(r.rows[0].n, 2, "of the new answers")
    t_eq(r.focus, "shelves", "the shelves have the remote")
end sub

' (round 3) The shared Loading... line belongs to Recommended's loading: not over a cached Browse (no new request
' there), back on Recommended while it still loads, kept there when Browse's answer comes in late
sub t_bs_loading_line()
    p = t_bs_switch()
    p.callFunc("pick", { id: "main" })
    p.callFunc("deliverPage", { n: 40 })
    r = p.callFunc("pick", { id: "recommended" })
    t_eq(r.state, "loading", "the shelves still loading")
    t_ok(r.status, "Loading... back on Recommended while they load")
    for i = 0 to 2
        r = p.callFunc("deliver", { i: i, error: true })
    end for
    t_eq(r.panel, "error:Couldn't load the recommendations.:retry,browse", "Recommended's error")
    r = p.callFunc("press", { id: "retry" })
    t_eq(r.state, "loading", "Try Again loads the shelves")
    t_ok(r.status, "Loading...")
    r = p.callFunc("pick", { id: "main" })
    t_eq(r.reloads, 1, "the cached grid not asked for again")
    t_ok(not r.status, "no Loading... line over the cached Browse")
    t_eq(r.focus, "grid", "the grid has the remote")
    r = p.callFunc("pick", { id: "recommended" })
    t_ok(r.status, "Loading... again on Recommended")
    r = p.callFunc("pick", { id: "main" })
    t_ok(not r.status, "none over Browse again")
    p.callFunc("focusGrid", { i: 3 })
    r = p.callFunc("stale", {})
    t_ok(not r.status, "no Loading... line over Browse's refresh")
    r = p.callFunc("pick", { id: "recommended" })
    t_eq(r.state, "loading", "the forgotten shelves asked for again")
    t_ok(r.status, "Loading...")
    r = p.callFunc("deliverPage", { n: 40 })
    t_eq(r.gridCards, 40, "Browse's refresh came in late")
    t_ok(r.status, "Recommended's Loading... line kept")
    for i = 0 to 2
        r = p.callFunc("deliver", { i: i, n: 3 })
    end for
    t_ok(not r.status, "gone once the shelves are in")
    t_eq(r.state, "ready", "ready")
end sub

function t_bs_page() as object
    return createObject("roSGNode", "ShelfTestLibrary")
end function

function t_bs_lib() as object
    return { id: "lib7", title: "Movies", collectionType: "movies" }
end function

sub t_bs_loading()
    p = t_bs_page()
    r = p.callFunc("open", { lib: t_bs_lib() })
    t_eq(r.tasks.count(), 3, "three shelf requests")
    styles = []
    for each t in r.tasks
        styles.push(t.style)
        t_eq(t.kind, "library", "the existing library preset")
        t_eq(t.libId, "lib7", "this library")
        t_eq(t.limit, 20, "20 cards asked for")
        t_eq(t.start, 0, "from the start")
        t_eq(t.control, "RUN", "started")
    end for
    t_eq(styles.join(","), "latest,top,random", "Latest, Top Rated, Random")
    t_ok(r.status, "Loading... shown")
    t_eq(r.statusText, "Loading...", "its text")
    t_eq(r.rows.count(), 0, "no shelves yet")
    t_eq(r.state, "loading", "loading")
end sub

sub t_bs_412()
    p = t_bs_page()
    p.callFunc("open", { lib: t_bs_lib() })
    p.callFunc("deliver", { i: 0, n: 412 })
    p.callFunc("deliver", { i: 1, n: 5 })
    r = p.callFunc("deliver", { i: 2, n: 0 })
    t_eq(r.rows.count(), 2, "the empty shelf dropped")
    t_eq(r.rows[0].title, "Recently Added", "first shelf")
    t_eq(r.rows[0].n, 20, "412 titles in the answer: 20 cards kept (bounded)")
    t_eq(r.rows[1].title, "Top Rated", "second")
    t_eq(r.rows[1].n, 5, "all 5")
    t_ok(not r.status, "Loading... gone")
    t_eq(r.panel, "", "no panel")
    t_eq(r.state, "ready", "ready")
    s = HomeLook_tileSize(false)
    t_eq(r.sizes, [[s.w, s.h], [s.w, s.h]], "poster tiles as Home's rows (176 x 264 cards)")
    t_eq(r.heights, [s.h, s.h], "their heights")
    t_eq(r.focus, "shelves", "the page had the focus: the first shelf takes it")
end sub

sub t_bs_empty()
    p = t_bs_page()
    p.callFunc("open", { lib: t_bs_lib() })
    for i = 0 to 2
        r = p.callFunc("deliver", { i: i, n: 0 })
    end for
    t_eq(r.rows.count(), 0, "no shelves")
    t_eq(r.panel, "empty:Nothing to recommend yet:browse", "the empty panel, Browse on it")
    t_ok(not r.status, "Loading... gone")
    t_eq(r.state, "empty", "empty")
end sub

sub t_bs_error()
    p = t_bs_page()
    p.callFunc("open", { lib: t_bs_lib() })
    for i = 0 to 2
        r = p.callFunc("deliver", { i: i, error: true })
    end for
    t_eq(r.panel, "error:Couldn't load the recommendations.:retry,browse", "the error, Try Again and Browse")
    t_eq(r.state, "error", "failed")
    t_ok(not r.status, "Loading... gone")
end sub

sub t_bs_partial()
    p = t_bs_page()
    p.callFunc("open", { lib: t_bs_lib() })
    p.callFunc("deliver", { i: 0, error: true })
    p.callFunc("deliver", { i: 1, n: 3 })
    r = p.callFunc("deliver", { i: 2, n: 4 })
    t_eq(r.rows.count(), 2, "the two that came")
    t_eq(r.rows[0].title, "Top Rated", "in their order")
    t_eq(r.rows[1].title, "Picked at Random", "the random shelf")
    t_eq(r.panel, "", "no panel")
end sub

sub t_bs_stale()
    p = t_bs_page()
    p.callFunc("open", { lib: t_bs_lib() })
    p.callFunc("open", { lib: t_bs_lib() })
    r = p.callFunc("probe", {})
    t_eq(r.tasks.count(), 3, "the new load's three tasks only")
    for i = 0 to 2
        r = p.callFunc("deliver", { i: i, n: 9, old: true })
    end for
    t_eq(r.rows.count(), 0, "the earlier load's answers ignored")
    t_eq(r.state, "loading", "still loading the current one")
    for i = 0 to 2
        r = p.callFunc("deliver", { i: i, n: 2 })
    end for
    t_eq(r.rows.count(), 3, "the current answers build the shelves")
end sub

' (rework) Recommended left for Browse before the shelves answered; Browse's first page fails; the shelves then
' come back (the last answer a success): Browse keeps its error panel with the focus and Try Again; back on
' Recommended the shelves already built show, nothing asked for again
sub t_bs_switch_ready()
    p = createObject("roSGNode", "ShelfSwitchLibrary")
    r = p.callFunc("open", { lib: t_bs_lib() })
    t_eq(r.tasks, 3, "three shelf requests")
    t_eq(r.state, "loading", "shelves loading")
    r = p.callFunc("pick",{ id: "main" })
    t_eq(r.view, "grid", "Browse shown")
    t_eq(r.reloads, 1, "Browse's first page asked for")
    t_ok(not r.status, "no Loading... line over Browse")
    r = p.callFunc("failPage", { message: "Couldn't reach the server." })
    browseErr = "error:Couldn't reach the server.:retry,switch,settings"
    t_eq(r.panel, browseErr, "Browse's error panel")
    t_eq(r.focus, "panel", "the panel has the remote")
    p.callFunc("deliver", { i: 0, error: true })
    p.callFunc("deliver", { i: 1, n: 4 })
    r = p.callFunc("deliver", { i: 2, n: 6 })
    t_eq(r.state, "ready", "the shelves built meanwhile")
    t_eq(r.rows.count(), 2, "two shelves kept")
    t_eq(r.view, "grid", "still on Browse")
    t_eq(r.panel, browseErr, "Browse's panel still shown")
    t_eq(r.panelView, "grid", "it is still Browse's")
    t_eq(r.focus, "panel", "the panel keeps the remote")
    t_ok(not r.shelvesShown, "the shelves stay hidden")
    t_ok(not r.status, "no Loading... line")
    t_eq(r.backdrops, 0, "a hidden shelf's focus changes no backdrop")
    r = p.callFunc("press", { id: "retry" })
    t_eq(r.reloads, 2, "Try Again asks for Browse's first page again")
    t_eq(r.panel, "", "the panel put away while it loads")
    t_eq(r.view, "grid", "on Browse")
    r = p.callFunc("pick",{ id: "recommended" })
    t_eq(r.view, "recommended", "Recommended shown")
    t_eq(r.tasks, 3, "no shelf asked for again")
    t_eq(r.state, "ready", "the built shelves")
    t_eq(r.rows.count(), 2, "their cards")
    t_eq(r.rows[0].title, "Top Rated", "first shelf")
    t_eq(r.rows[1].n, 6, "second shelf's cards")
    t_ok(r.shelvesShown, "the shelves shown")
    t_eq(r.panel, "", "no panel over them")
    t_eq(r.focus, "shelves", "the shelves have the remote")
end sub

' (rework) The same with every shelf failing while Browse is shown (the last answer an error): Browse's panel and
' focus are kept; back on Recommended its own error shows with Try Again, which asks again
sub t_bs_switch_failed()
    p = createObject("roSGNode", "ShelfSwitchLibrary")
    p.callFunc("open", { lib: t_bs_lib() })
    p.callFunc("pick",{ id: "main" })
    r = p.callFunc("failPage", { message: "Couldn't reach the server." })
    browseErr = "error:Couldn't reach the server.:retry,switch,settings"
    t_eq(r.panel, browseErr, "Browse's error panel")
    for i = 0 to 2
        r = p.callFunc("deliver", { i: i, error: true })
    end for
    t_eq(r.state, "error", "every shelf failed")
    t_eq(r.panel, browseErr, "Browse's panel kept")
    t_eq(r.focus, "panel", "with the remote")
    r = p.callFunc("pick",{ id: "recommended" })
    t_eq(r.panel, "error:Couldn't load the recommendations.:retry,browse", "Recommended's own error")
    t_eq(r.panelView, "recommended", "Recommended's panel")
    t_eq(r.focus, "panel", "with the remote")
    t_eq(r.tasks, 3, "nothing asked for on the way back")
    r = p.callFunc("press", { id: "retry" })
    t_eq(r.state, "loading", "Try Again asks for the shelves again")
    t_eq(r.reloads, 1, "Browse not asked for again")
end sub
