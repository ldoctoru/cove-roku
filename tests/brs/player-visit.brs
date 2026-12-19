' (review19 PR7 round 1) Which visit of a title a chapter-bearing reply (the item's details: chapters, markers, sources)
' belongs to, run by tests/scripts/player-look.test.js on the DEPLOYED PlayerScreen subs (player-visit-page.brs):
' A, then B, then A again: the first visit's late reply never starts the third; Cinema Mode keeps the film's details
' asked before its intros (only that visit's); after Back / a Home reset nothing starts.
sub Main()
    t_begin("player-visit")
    t_case("a_b_a_late_reply_of_the_first_visit_dropped")
    t_pv_aba()
    t_case("a_b_a_this_visits_reply_then_the_late_one")
    t_pv_aba_late_second()
    t_case("cinema_mode_keeps_the_films_details_asked_before_its_intros")
    t_pv_cinema()
    t_case("cinema_mode_a_b_a_never_keeps_the_first_visits_details")
    t_pv_cinema_aba()
    t_case("up_next_visit_ownership")
    t_pv_next()
    t_case("teardown_late_replies_start_nothing")
    t_pv_teardown()
    t_end()
end sub

function t_pv_page() as object
    if m.pvPage = invalid then m.pvPage = createObject("roSGNode", "PlayerVisitPage")
    return m.pvPage
end function

function t_pv_find(list as object, kind as string, itemId as string) as integer
    for each t in list
        if t.kind = kind and t.itemId = itemId then return t.index
    end for
    t_ok(false, "no " + kind + " request for " + itemId)
    return -1
end function

function t_pv_item(id as string, cinema as boolean) as object
    it = { id: id, title: "T " + id, subtitle: "", start: 0.0 }
    if cinema then it.cinema = true
    return it
end function

function t_pv_reply(id as string, mark as string) as object
    return { Id: id, Type: "Movie", Mark: mark, Chapters: [{ Name: mark, StartPositionTicks: 0 }] }
end function

sub t_pv_aba()
    p = t_pv_page()
    a1 = t_pv_find(p.callFunc("visit", t_pv_item("a", false)), "info", "a")
    b2 = t_pv_find(p.callFunc("visit", t_pv_item("b", false)), "info", "b")
    a3 = t_pv_find(p.callFunc("visit", t_pv_item("a", false)), "info", "a")
    r = p.callFunc("answer", { index: a1, code: 200, json: t_pv_reply("a", "v1") })
    t_eq(r.calls, "", "the first visit's late reply (same title): not used")
    r = p.callFunc("answer", { index: b2, code: 200, json: t_pv_reply("b", "v2") })
    t_eq(r.calls, "", "B's late reply: not used")
    r = p.callFunc("answer", { index: a3, code: 200, json: t_pv_reply("a", "v3") })
    t_eq(r.calls, "a@v3", "this visit's reply starts the title, once")
end sub

sub t_pv_aba_late_second()
    p = t_pv_page()
    a1 =t_pv_find(p.callFunc("visit", t_pv_item("a", false)), "info", "a")
    p.callFunc("visit", t_pv_item("b", false))
    a3 = t_pv_find(p.callFunc("visit", t_pv_item("a", false)), "info", "a")
    before = p.callFunc("answer", { index: a3, code: 200, json: t_pv_reply("a", "w3") }).calls
    t_ok(Right(before, 4) = "a@w3", "this visit's reply")
    r = p.callFunc("answer", { index: a1, code: 200, json: t_pv_reply("a", "w1") })
    t_eq(r.calls, before, "then the first visit's, late: the title doesn't start again")
end sub

sub t_pv_cinema()
    p = t_pv_page()
    n0 = p.callFunc("seen", invalid).calls
    asked = p.callFunc("visit", t_pv_item("f", true))
    intros = t_pv_find(asked, "intros", "f")
    info = t_pv_find(asked, "info", "f")
    r = p.callFunc("answer", { index: intros, code: 200, json: { Items: [{ Id: "t1", Name: "Trailer" }] } })
    t_eq(r.item, "t1", "the intro plays first")
    r = p.callFunc("answer", { index: info, code: 200, json: t_pv_reply("f", "pre") })
    t_eq(r.calls, n0, "the film's details during its intro: kept, nothing starts")
    p.callFunc("toFilm", invalid)
    r = p.callFunc("seen", invalid)
    t_eq(r.item, "f", "the film after its intro")
    t_ok(Right(r.calls, 5) = "f@pre", "starts from the details asked before its intros")
end sub

sub t_pv_cinema_aba()
    p = t_pv_page()
    f1 = t_pv_find(p.callFunc("visit", t_pv_item("f", true)), "info", "f")
    p.callFunc("visit", t_pv_item("b", false))
    asked = p.callFunc("visit", t_pv_item("f", true))
    intros = t_pv_find(asked, "intros", "f")
    f3 = t_pv_find(asked, "info", "f")
    p.callFunc("answer", { index: intros, code: 200, json: { Items: [{ Id: "t1", Name: "Trailer" }] } })
    p.callFunc("answer", { index: f3, code: 200, json: t_pv_reply("f", "x3") })
    n0 = p.callFunc("answer", { index: f1, code: 200, json: t_pv_reply("f", "x1") }).calls
    p.callFunc("toFilm", invalid)
    r = p.callFunc("seen", invalid)
    t_ok(Len(r.calls) > Len(n0), "the film starts")
    t_ok(Right(r.calls, 4) = "f@x3", "from this visit's details, never the first visit's late reply")
end sub

sub t_pv_teardown()
    p = t_pv_page()
    a = t_pv_find(p.callFunc("visit", t_pv_item("a", false)), "info", "a")
    n0 = p.callFunc("seen", invalid).calls
    p.callFunc("leave", invalid)
    r = p.callFunc("answer", { index: a, code: 200, json: t_pv_reply("a", "z") })
    t_eq(r.calls, n0, "after Back / a Home reset: nothing starts")
end sub

sub t_pv_next()
    p = t_pv_page()
    p.callFunc("visit", t_pv_item("a", false))
    late = t_pv_find(p.callFunc("askEpisodes", true), "episodes", "a")
    first = t_pv_find(p.callFunc("askEpisodes", true), "episodes", "a")
    pending = { Items: [{ Id: "a" }, { Id: "pending", Type: "Episode", SeriesId: "series" }] }
    p.callFunc("answer", { index: first, code: 200, json: pending })
    rating = t_pv_find(p.callFunc("askEpisodes", false), "epSeries", "a")
    p.callFunc("visit", t_pv_item("b", false))
    p.callFunc("visit", t_pv_item("a", false))
    fresh = t_pv_find(p.callFunc("askEpisodes", true), "episodes", "a")
    r = p.callFunc("answer", { index: fresh, code: 200, json: { Items: [{ Id: "a" }, { Id: "blocked", OfficialRating: "R" }, { Id: "next", OfficialRating: "G" }] } })
    t_eq(r.candidate, "next", "current visit filters restricted episode")
    r = p.callFunc("answer", { index: late, code: 200, json: { Items: [{ Id: "a" }, { Id: "old", OfficialRating: "G" }] } })
    t_eq(r.candidate, "next", "old list cannot replace next")
    fresh = t_pv_find(p.callFunc("askEpisodes", true), "episodes", "a")
    p.callFunc("answer", { index: fresh, code: 200, json: pending })
    current = t_pv_find(p.callFunc("askEpisodes", false), "epSeries", "a")
    ratings = { Items: [{ Id: "series", OfficialRating: "G" }] }
    r = p.callFunc("answer", { index: rating, code: 200, json: ratings })
    t_ok(r.waiting, "old ratings cannot consume pending episodes")
    t_eq(r.candidate, "next", "candidate retained")
    r = p.callFunc("answer", { index: current, code: 200, json: ratings })
    t_eq(r.candidate, "pending", "current ratings complete list")
end sub
