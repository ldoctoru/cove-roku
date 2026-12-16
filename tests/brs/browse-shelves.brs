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
    t_end()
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
