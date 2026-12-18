' (review19 PR8) Search's grouped results and its async replies, run by tests/scripts/find-look.test.js on the
' deployed SearchScreen handlers (tests/brs/find-search-page.brs) with the stand-in ItemsTask: Movies, then Series,
' then People, Collections and Episodes; a late answer of an earlier term or a second answer of the same query
' changes nothing; the focused card stays while later groups arrive; OK opens details and never plays, the Play
' key plays; empty / no results / error with Try Again; Up and Back are left to the scene (the top bar, PR3); a
' page that left the stack (released) drops what is still out and searches no more.
sub Main()
    t_begin("find-search")
    t_case("groups_movies_series_people_collections_episodes")
    t_fs_groups()
    t_case("query_a_then_b_a_answers_late")
    t_fs_late()
    t_case("same_query_answering_twice_counts_once")
    t_fs_twice()
    t_case("old_results_dimmed_not_selectable_until_new_ones")
    t_fs_dimmed()
    t_case("focused_card_kept_while_later_groups_arrive")
    t_fs_keep()
    t_case("ok_opens_details_never_plays_play_key_plays")
    t_fs_ok()
    t_case("empty_no_results_error_and_try_again")
    t_fs_states()
    t_case("partial_failure_keeps_the_answered_groups")
    t_fs_partial()
    t_case("up_and_back_reach_the_scene")
    t_fs_keys()
    t_case("back_after_a_change_searches_again_same_card")
    t_fs_stale()
    t_case("released_page_drops_late_answers_and_searches_no_more")
    t_fs_released()
    t_end()
end sub

function t_fs_page() as object
    p = createObject("roSGNode", "FindSearch")
    p.server = { url: "http://nas:8096", userId: "u1", type: "emby" }
    p.setFocus(true)
    return p
end function

function t_fs_titles() as object
    return [{ id: "m1", type: "Movie", title: "Northern Lights" }, { id: "s1", type: "Series", title: "Iron Orchard" }, { id: "v1", type: "Video", title: "Nor Clip" }, { id: "m2", type: "Movie", title: "Salt & Ember" }, { id: "s2", type: "Series", title: "Dark Meridian" }]
end function

' Every query of run gen answers: titles, people, collections, episodes
function t_fs_all(p as object, gen as integer) as object
    p.callFunc("deliver", { run: gen, key: "titles", items: t_fs_titles() })
    p.callFunc("deliver", { run: gen, key: "people", items: [{ id: "p1", type: "Person", title: "Nora North" }] })
    p.callFunc("deliver", { run: gen, key: "collections", items: [{ id: "b1", type: "BoxSet", title: "Nordic Set" }] })
    return p.callFunc("deliver", { run: gen, key: "episodes", items: [{ id: "e1", type: "Episode", title: "Iron Orchard" }] })
end function

sub t_fs_groups()
    p = t_fs_page()
    r = p.callFunc("typed", { text: "nor" })
    t_eq(r.tasks, 4, "four queries: titles, episodes, collections, people (unchanged)")
    t_eq(r.status, "Searching for " + chr(34) + "nor" + chr(34) + "...", "searching")
    r = t_fs_all(p, r.gen)
    t_eq(r.rows, "Movies:Northern Lights|Nor Clip|Salt & Ember / Series:Iron Orchard|Dark Meridian / People:Nora North / Collections:Nordic Set / Episodes:Iron Orchard", "Movies, Series, People, then Collections and Episodes; server order inside")
    t_eq(r.sizes, "216x364,216x364,190x234,216x364,400x300", "poster, poster, round photo, poster, wide tiles")
    t_eq(r.heights, "416,416,286,416,352", "each row its tile and the title room")
    t_eq(r.status, "8 results   ·   press Right to choose", "the count")
    t_eq(r.waiting, 0, "all answered")
end sub

sub t_fs_late()
    p = t_fs_page()
    a = p.callFunc("typed", { text: "alien" })
    b = p.callFunc("typed", { text: "dune" })
    t_ok(b.gen > a.gen, "a new run for the new term")
    r = p.callFunc("deliver", { run: b.gen, key: "titles", items: [{ id: "d1", type: "Movie", title: "Dune" }] })
    t_eq(r.rows, "Movies:Dune", "the new term's films")
    r = p.callFunc("deliver", { run: a.gen, key: "titles", items: [{ id: "a1", type: "Movie", title: "Alien" }, { id: "a2", type: "Series", title: "Alien Earth" }] })
    t_eq(r.rows, "Movies:Dune", "the earlier term's late answer changes nothing")
    r = p.callFunc("fail", { run: a.gen, key: "people" })
    t_eq(r.status.instr("failed"), -1, "nor does its late failure")
    t_eq(r.panel, false, "no error panel")
    t_eq(r.waiting, 3, "the new run still waits for its three other queries")
    p.callFunc("deliver", { run: b.gen, key: "people", items: [] })
    p.callFunc("deliver", { run: b.gen, key: "collections", items: [] })
    r = p.callFunc("deliver", { run: b.gen, key: "episodes", items: [{ id: "e9", type: "Episode", title: "Dune: Prophecy" }] })
    t_eq(r.rows, "Movies:Dune / Episodes:Dune: Prophecy", "the new term's groups only")
    r = p.callFunc("deliver", { run: a.gen, key: "episodes", items: [{ id: "e1", type: "Episode", title: "Alien Ep" }] })
    t_eq(r.rows, "Movies:Dune / Episodes:Dune: Prophecy", "a later late answer still nothing (A, B, A late)")
    ' A again: a third run; B's late answers count no more
    c = p.callFunc("typed", { text: "alien" })
    r = p.callFunc("deliver", { run: b.gen, key: "people", items: [{ id: "p9", type: "Person", title: "Zendaya" }] })
    t_eq(r.waiting, 4, "B's late answer doesn't count for the third run")
    r = p.callFunc("deliver", { run: c.gen, key: "titles", items: [{ id: "a1", type: "Movie", title: "Alien" }] })
    t_eq(r.rows, "Movies:Alien", "the third run's answer")
end sub

sub t_fs_twice()
    p = t_fs_page()
    a = p.callFunc("typed", { text: "dune" })
    p.callFunc("deliver", { run: a.gen, key: "titles", items: [{ id: "d1", type: "Movie", title: "Dune" }] })
    r = p.callFunc("deliver", { run: a.gen, key: "titles", items: [{ id: "x", type: "Movie", title: "Again" }] })
    t_eq(r.waiting, 3, "a query answering a second time doesn't count again")
    t_eq(r.rows, "Movies:Dune", "nor replaces its group")
    r = p.callFunc("fail", { run: a.gen, key: "titles" })
    t_eq(r.waiting, 3, "nor does a failure after its answer")
    t_eq(r.status.instr("failed"), -1, "no failure named")
end sub

sub t_fs_dimmed()
    p = t_fs_page()
    a = p.callFunc("typed", { text: "nor" })
    t_fs_all(p, a.gen)
    p.callFunc("focusResults", { at: [0, 1] })
    r = p.callFunc("typed", { text: "dune" })
    t_ok(r.dimmed, "the old results dimmed")
    t_eq(r.opacity, 0.4, "at 40 %")
    t_eq(r.focus, "keyboard", "the remote back on the keyboard")
    t_eq(p.callFunc("choose", { at: [0, 0] }).id, "", "OK on a dimmed result: nothing")
    k = p.callFunc("press", { key: "right" })
    t_eq(k.p.focus, "keyboard", "Right can't reach them")
    r = p.callFunc("deliver", { run: r.gen, key: "titles", items: [{ id: "d1", type: "Movie", title: "Dune" }] })
    t_ok(not r.dimmed, "the new ones: not dimmed")
    t_eq(r.opacity, 1.0, "full")
end sub

sub t_fs_keep()
    p = t_fs_page()
    a = p.callFunc("typed", { text: "nor" })
    p.callFunc("deliver", { run: a.gen, key: "people", items: [{ id: "p1", type: "Person", title: "Nora North" }, { id: "p2", type: "Person", title: "Nils Nord" }] })
    r = p.callFunc("focusResults", { at: [0, 1] })
    t_eq(r.rows, "People:Nora North|Nils Nord", "people first while the rest load")
    r = p.callFunc("deliver", { run: a.gen, key: "titles", items: t_fs_titles() })
    t_eq(r.rows.left(7), "Movies:", "Movies now above People")
    t_eq(r.at[0], 2, "the focus followed People to its new row")
    t_eq(r.at[1], 1, "on the same person")
    t_eq(r.focus, "grid", "the results keep the remote")
end sub

sub t_fs_ok()
    p = t_fs_page()
    a = p.callFunc("typed", { text: "nor" })
    t_fs_all(p, a.gen)
    act = p.callFunc("choose", { at: [0, 0] })
    t_eq(act.id, "open", "OK on a film: its page")
    t_eq(act.itemId, "m1", "that film")
    t_eq(act.itemType, "Movie", "a film")
    act = p.callFunc("choose", { at: [1, 1] })
    t_eq(act.id, "open", "OK on a show: its page")
    t_eq(act.itemType, "Series", "a show")
    act = p.callFunc("choose", { at: [2, 0] })
    t_eq(act.id, "open", "OK on a person: their page")
    t_eq(act.itemType, "Person", "a person")
    act = p.callFunc("choose", { at: [4, 0] })
    t_eq(act.id, "open", "OK on an episode: its page, never playback")
    t_eq(act.itemType, "Episode", "an episode")
    p.callFunc("focusResults", { at: [0, 2] })
    k = p.callFunc("press", { key: "play" })
    t_ok(k.used, "Play used")
    t_eq(k.action.id, "quickplay", "the Play key plays")
    t_eq(k.action.itemId, "m2", "the focused film")
    p.callFunc("focusResults", { at: [2, 0] })
    k = p.callFunc("press", { key: "play" })
    t_eq(k.action.id, "", "Play on a person: nothing to play")
end sub

sub t_fs_states()
    p = t_fs_page()
    r = p.callFunc("typed", { text: "n" })
    t_eq(r.status, "Type to search your libraries.", "too short: the prompt")
    t_eq(r.tasks, 0, "nothing asked")
    r = p.callFunc("typed", { text: "zzz" })
    for each k in ["titles", "people", "collections", "episodes"]
        r = p.callFunc("deliver", { run: r.gen, key: k, items: [] })
    end for
    t_eq(r.status, "No results for " + chr(34) + "zzz" + chr(34) + ".", "no results")
    t_eq(r.rows, "", "no rows")
    t_eq(r.panel, false, "no error panel")
    r = p.callFunc("typed", { text: "err" })
    for each k in ["titles", "people", "collections", "episodes"]
        r = p.callFunc("fail", { run: r.gen, key: k })
    end for
    t_ok(r.panel, "every query failed: the error panel")
    t_ok(r.panelText.instr("HTTP 500") >= 0, "with the reason")
    t_eq(r.status.left(13), "Search failed", "not 'No results'")
    k = p.callFunc("press", { key: "right" })
    t_eq(k.p.focus, "panel", "Right: Try Again")
    before = r.gen
    r = p.callFunc("retry", {})
    t_ok(r.gen > before, "Try Again searches again")
    t_eq(r.tasks, 4, "the four queries")
    t_eq(r.panel, false, "the panel goes")
    t_eq(r.focus, "keyboard", "the remote back on the keyboard")
    r = t_fs_all(p, r.gen)
    t_eq(r.rows.left(7), "Movies:", "results after Try Again")
end sub

sub t_fs_partial()
    p = t_fs_page()
    r = p.callFunc("typed", { text: "nor" })
    p.callFunc("fail", { run: r.gen, key: "titles" })
    p.callFunc("deliver", { run: r.gen, key: "people", items: [{ id: "p1", type: "Person", title: "Nora North" }] })
    p.callFunc("deliver", { run: r.gen, key: "collections", items: [] })
    r = p.callFunc("deliver", { run: r.gen, key: "episodes", items: [] })
    t_eq(r.rows, "People:Nora North", "the group that answered")
    t_ok(r.status.instr("Movies & Shows failed") > 0, "the failed query named")
    t_eq(r.panel, false, "no panel with hits")
end sub

sub t_fs_keys()
    p = t_fs_page()
    r = p.callFunc("typed", { text: "nor" })
    t_fs_all(p, r.gen)
    p.callFunc("focusKeyboard", {})
    k = p.callFunc("press", { key: "up" })
    t_ok(not k.used, "Up from the keyboard's top: the scene's (the top bar)")
    k = p.callFunc("press", { key: "back" })
    t_ok(not k.used, "Back on the keyboard: the scene's, unchanged")
    k = p.callFunc("press", { key: "right" })
    t_ok(k.used, "Right: the results")
    t_eq(k.p.focus, "grid", "the results have the remote")
    k = p.callFunc("press", { key: "up" })
    t_ok(not k.used, "Up from the first group: the scene's (the top bar)")
    k = p.callFunc("press", { key: "back" })
    t_ok(not k.used, "Back in the results: the scene's, unchanged")
    k = p.callFunc("press", { key: "OK" })
    t_ok(not k.used, "OK is the list's (onSelected), not a key the page takes")
    k = p.callFunc("press", { key: "left" })
    t_eq(k.p.focus, "keyboard", "Left: the keyboard")
end sub

sub t_fs_stale()
    p = t_fs_page()
    r = p.callFunc("typed", { text: "nor" })
    t_fs_all(p, r.gen)
    p.callFunc("focusResults", { at: [1, 1] })
    before = r.gen
    r = p.callFunc("backStale", {})
    t_ok(r.gen > before, "searched again")
    r = t_fs_all(p, r.gen)
    t_eq(r.at[0], 1, "back on Series")
    t_eq(r.at[1], 1, "on the same show")
    t_eq(r.focus, "grid", "the results have the remote")
end sub

sub t_fs_released()
    p = t_fs_page()
    r = p.callFunc("typed", { text: "nor" })
    gen = r.gen
    p.callFunc("release", {})
    r = t_fs_all(p, gen)
    t_eq(r.rows, "", "answers still out after the page left: nothing drawn")
    t_eq(r.status, "Searching for " + chr(34) + "nor" + chr(34) + "...", "nothing updated")
    r = p.callFunc("typing", { text: "dune" })
    r = p.callFunc("fire", {})
    t_eq(r.gen, gen, "a late debounce fire searches no more")
    t_eq(p.callFunc("choose", { at: [0, 0] }).id, "", "no action")
end sub
