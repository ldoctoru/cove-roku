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
