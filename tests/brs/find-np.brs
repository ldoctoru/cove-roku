' (review19 PR8) Now Playing's refresh, run by tests/scripts/find-look.test.js on the deployed NowPlayingScreen
' handlers (tests/brs/find-np-page.brs) with the stand-in ApiTask: a refresh while the user moves between cards keeps
' the focus on the same session (the one before it when it ended); a slow poll can't replace a newer list and polls
' older than the list shown are let go; a page that left the stack draws no poll still out; OK opens the title.
sub Main()
    t_begin("find-np")
    t_case("refresh_during_navigation_keeps_the_session")
    t_fn_keep()
    t_case("session_id_keeps_focus_through_reorder_and_episode_change")
    t_fn_session_id()
    t_case("identical_sessions_told_apart_by_id")
    t_fn_twins()
    t_case("slow_poll_dropped_and_let_go")
    t_fn_slow()
    t_case("released_page_draws_no_poll_still_out")
    t_fn_released()
    t_case("ok_opens_the_title")
    t_fn_ok()
    t_end()
end sub

function t_fn_page() as object
    p = createObject("roSGNode", "FindNowPlaying")
    p.setFocus(true)
    return p
end function

sub t_fn_keep()
    p = t_fn_page()
    g = p.callFunc("poll", {})
    ' (the server's lists given by user: the interpreter's sortBy leaves an array of objects as it is)
    r = p.callFunc("answer", { gen: g, users: ["ann", "bob", "cat"] })
    t_eq(r.cards, "ann,bob,cat", "a card per session")
    t_eq(r.count, "3 active", "the count")
    p.callFunc("focusCard", { i: 1 })
    g = p.callFunc("poll", {})
    r = p.callFunc("answer", { gen: g, users: ["abe", "ann", "bob", "cat"] })
    t_eq(r.cards, "abe,ann,bob,cat", "a new session above")
    t_eq(r.at, 2, "the focus stayed on bob's session")
    g = p.callFunc("poll", {})
    r = p.callFunc("answer", { gen: g, users: ["abe", "ann", "cat"] })
    t_eq(r.cards, "abe,ann,cat", "bob's session ended")
    t_eq(r.at, 2, "the card at its place")
    g = p.callFunc("poll", {})
    r = p.callFunc("answer", { gen: g, users: ["abe", "ann"] })
    t_eq(r.at, 1, "the last one ended: the one before it (SC-12)")
    g = p.callFunc("poll", {})
    r = p.callFunc("answer", { gen: g, users: [] })
    t_eq(r.cards, "", "nothing playing")
    t_ok(r.statusShown, "the empty line")
    t_eq(r.busy, false, "no spinner over it")
    t_eq(r.status, "Nothing is playing right now.", "says so")
end sub

' (review19 PR8 rework) The focus follows the server's session Id: through a reorder and the session moving on to
' the next episode; an unchanged list keeps its cards
sub t_fn_session_id()
    p = t_fn_page()
    g = p.callFunc("poll", {})
    r = p.callFunc("answerList", { gen: g, list: [{ id: "s1", user: "ann", item: "e1", series: "Iron Orchard", name: "Pilot", episode: 1 }, { id: "s2", user: "bob", item: "m1" }] })
    t_eq(r.items, "e1,m1", "ann's episode, bob's film")
    p.callFunc("focusCard", { i: 0 })
    g = p.callFunc("poll", {})
    moved = [{ id: "s2", user: "bob", item: "m1" }, { id: "s1", user: "ann", item: "e2", series: "Iron Orchard", name: "The Graft", episode: 2 }]
    r = p.callFunc("answerList", { gen: g, list: moved })
    t_eq(r.items, "m1,e2", "reordered, ann on the next episode")
    t_eq(r.at, 1, "the focus followed ann's session")
    before = r.content
    g = p.callFunc("poll", {})
    r = p.callFunc("answerList", { gen: g, list: moved })
    t_ok(r.content.isSameNode(before), "the same sessions again: the cards stay")
    t_eq(r.at, 1, "and the focus")
end sub

' (review19 PR8 rework) Two sessions with the same user, device, client and title are told apart by their Ids: a
' reorder rebuilds the cards and the focus stays on its session; sessions without an Id fall back to their content
sub t_fn_twins()
    p = t_fn_page()
    g = p.callFunc("poll", {})
    r = p.callFunc("answerList", { gen: g, list: [{ id: "sx", user: "ann", item: "m1" }, { id: "sy", user: "ann", item: "m1" }] })
    t_eq(r.keys, "id:sx,id:sy", "a card per session, by Id")
    p.callFunc("focusCard", { i: 1 })
    g = p.callFunc("poll", {})
    r = p.callFunc("answerList", { gen: g, list: [{ id: "sy", user: "ann", item: "m1" }, { id: "sx", user: "ann", item: "m1" }] })
    t_eq(r.keys, "id:sy,id:sx", "the twins swapped: the cards follow")
    t_eq(r.at, 0, "the focus stayed on sy's session")
    q = t_fn_page()
    g = q.callFunc("poll", {})
    q.callFunc("answerList", { gen: g, list: [{ id: "", user: "ann", item: "m1" }, { id: "", user: "bob", item: "m2" }] })
    q.callFunc("focusCard", { i: 1 })
    g = q.callFunc("poll", {})
    r = q.callFunc("answerList", { gen: g, list: [{ id: "", user: "abe", item: "m3" }, { id: "", user: "ann", item: "m1" }, { id: "", user: "bob", item: "m2" }] })
    t_eq(r.at, 2, "no Ids: the focus follows the session's content, as before")
end sub

sub t_fn_slow()
    p = t_fn_page()
    g1 = p.callFunc("poll", {})
    g2 = p.callFunc("poll", {})
    r = p.callFunc("answer", { gen: g2, users: ["ann", "bob"] })
    t_eq(r.cards, "ann,bob", "the newer poll's list")
    t_eq(r.pending, 0, "the older poll let go with it")
    r = p.callFunc("answer", { gen: g1, users: ["zed"] })
    t_eq(r.cards, "ann,bob", "the slow poll changes nothing")
end sub

sub t_fn_released()
    p = t_fn_page()
    g1 = p.callFunc("poll", {})
    g2 = p.callFunc("poll", {})
    p.callFunc("release", {})
    r = p.callFunc("answer", { gen: g1, users: ["ann"] })
    t_eq(r.cards, "", "the older poll still out draws nothing")
    r = p.callFunc("answer", { gen: g2, users: ["ann"] })
    t_eq(r.cards, "", "nor the newer one")
    t_eq(r.status, "Loading...", "nothing updated")
    t_eq(r.busy, true, "still loading")
end sub

sub t_fn_ok()
    p = t_fn_page()
    g = p.callFunc("poll", {})
    p.callFunc("answer", { gen: g, users: ["ann", "bob"] })
    act = p.callFunc("choose", { i: 1 })
    t_eq(act.id, "open", "OK: the title's page, never playback")
    t_eq(act.itemId, "i-bob", "bob's title")
    t_eq(act.itemType, "Movie", "its type")
end sub
