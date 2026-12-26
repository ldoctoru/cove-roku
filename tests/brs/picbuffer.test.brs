' (v1.23.0 A) The picture buffer's decisions: which pictures come next, the budget and what to drop. Pure: the
' pool component (PicBuffer.xml) only carries them out.

function t_pb_card(id as string, w as integer, h as integer) as object
    return { key: id + "|" + w.toStr() + "x" + h.toStr(), uri: "http://s/" + id, w: w, h: h, bytes: w * h * 4, kind: "card" }
end function

sub test_limits_are_small_and_consistent()
    t_ok(PicBuffer_maxCards() > 0 and PicBuffer_maxCards() <= 12, "a handful of cards")
    t_ok(PicBuffer_maxCardBytes() <= 4 * 1024 * 1024, "card pictures at most 4 MiB decoded")
    t_eq(PicBuffer_maxBackdrops(), 1, "one backdrop at a time")
    t_ok(PicBuffer_maxBackdropBytes() >= PicBuffer_bytesOf(1920, 704), "room for Home's backdrop")
    t_ok(PicBuffer_maxInFlight() >= 1 and PicBuffer_maxInFlight() <= 2, "few loads at once")
    t_ok(PicBuffer_settleMs() >= 250, "the focus must rest first")
    t_ok(PicBuffer_backdropRestMs() > PicBuffer_settleMs(), "the backdrop waits longer than the cards")
    t_eq(PicBuffer_bytesOf(270, 405), 437400, "width x height x 4")
    t_ok(PicBuffer_worstCaseBytes() <= 9 * 1024 * 1024, "the whole buffer stays under 9 MiB")
end sub

sub test_travel_direction()
    t_eq(PicBuffer_travel(3, 9), 1, "forward")
    t_eq(PicBuffer_travel(9, 3), -1, "back")
    t_eq(PicBuffer_travel(5, 5), 1, "no move: forward")
    t_eq(PicBuffer_travel(-1, 0), 1, "first focus")
end sub

sub test_grid_ahead_down()
    ' 6 columns, 2 visible rows, focus on row 1 (index 6..11): rows 3 and 4 are next (the rows 1 and 2 are on screen)
    a = PicBuffer_gridAhead(7, 100, 6, 2, 1, 2)
    t_eq(a.count(), 12, "two rows")
    t_eq(a[0], 18, "the first card of the row coming in")
    t_eq(a[5], 23, "left to right")
    t_eq(a[6], 24, "then the row after")
end sub

sub test_grid_ahead_up_and_bounds()
    a = PicBuffer_gridAhead(20, 100, 6, 2, -1, 2)
    t_eq(a[0], 12, "the row above, left to right")
    t_eq(a.count(), 12, "two rows above")
    t_eq(PicBuffer_gridAhead(3, 100, 6, 2, -1, 2).count(), 0, "nothing above the first row")
    e = PicBuffer_gridAhead(95, 100, 6, 2, 1, 2)
    t_eq(e.count(), 0, "nothing past the last loaded card")
    p = PicBuffer_gridAhead(54, 70, 6, 2, 1, 2)
    t_eq(p.count(), 4, "only what is loaded: 66..69")
    t_eq(PicBuffer_gridAhead(0, 0, 6, 2, 1, 2).count(), 0, "empty grid")
    t_eq(PicBuffer_gridAhead(-1, 50, 6, 2, 1, 2).count(), 0, "no focus")
end sub

sub test_grid_visible()
    v = PicBuffer_gridVisible(13, 100, 6, 2)
    t_eq(v.count(), 12, "the focus row and the one below")
    t_eq(v[0], 12, "from the row's start")
    t_eq(PicBuffer_gridVisible(98, 100, 6, 2).count(), 4, "the last row, as far as it goes (96..99)")
end sub

sub test_row_ahead()
    a = PicBuffer_rowAhead(2, 30, 4, 1, 4)
    t_eq(a.count(), 4, "four cards")
    t_eq(a[0], 6, "past the cards across the screen (2 + 4)")
    t_eq(a[3], 9, "in order")
    b = PicBuffer_rowAhead(10, 30, 4, -1, 3)
    t_eq(b[0], 9, "back: the card just before")
    t_eq(b[2], 7, "away from the focus")
    t_eq(PicBuffer_rowAhead(28, 30, 4, 1, 4).count(), 0, "the end of the row")
    t_eq(PicBuffer_rowAhead(0, 30, 4, -1, 4).count(), 0, "the start of the row")
    t_eq(PicBuffer_rowAhead(26, 30, 4, 1, 4).count(), 0, "26 + 4 is past 29")
    t_eq(PicBuffer_rowAhead(24, 30, 4, 1, 4).count(), 2, "28, 29")
end sub

sub test_rows_entering()
    t_eq(PicBuffer_rowsEntering(2, 10, 3, 1, 1)[0], 5, "down: the row below the three on screen")
    t_eq(PicBuffer_rowsEntering(4, 10, 3, -1, 1)[0], 3, "up: the row above")
    t_eq(PicBuffer_rowsEntering(8, 10, 3, 1, 1).count(), 0, "no row below")
    t_eq(PicBuffer_rowsEntering(0, 10, 3, -1, 1).count(), 0, "no row above")
end sub

sub test_card_spec_uses_the_cards_own_uri_and_size()
    c = createObject("roSGNode", "ContentNode")
    c.addFields({ hdPosterUrl: "http://s/Items/1/Images/Primary?maxWidth=240&quality=85&tag=a", kind: "movie" })
    s = PicBuffer_cardSpec(c, 270, 405, "dim")
    t_eq(s.uri, "http://s/Items/1/Images/Primary?maxWidth=240&quality=85&tag=a", "the uri the card loads")
    t_eq(s.w, 270, "its loadWidth")
    t_eq(s.h, 405, "its loadHeight")
    t_eq(s.bytes, 437400, "decoded size")
    t_ok(s.key <> "", "a key")
    t_eq(s.kind, "card", "kind")
end sub

sub test_card_spec_skips_what_the_card_does_not_load()
    c = createObject("roSGNode", "ContentNode")
    c.addFields({ hdPosterUrl: "", kind: "movie" })
    t_ok(PicBuffer_cardSpec(c, 270, 405, "dim") = invalid, "no art")
    d = createObject("roSGNode", "ContentNode")
    d.addFields({ hdPosterUrl: "pkg:/images/x.png" })
    t_ok(PicBuffer_cardSpec(d, 270, 405, "dim") = invalid, "an icon in the package needs no loading")
    p = createObject("roSGNode", "ContentNode")
    p.addFields({ hdPosterUrl: "http://s/a", kind: "placeholder" })
    t_ok(PicBuffer_cardSpec(p, 270, 405, "dim") = invalid, "a loading placeholder")
    s = createObject("roSGNode", "ContentNode")
    s.addFields({ hdPosterUrl: "http://s/a", kind: "seeall" })
    t_ok(PicBuffer_cardSpec(s, 270, 405, "dim") = invalid, "the See All card")
    q = createObject("roSGNode", "ContentNode")
    q.addFields({ hdPosterUrl: "http://s/a", kind: "person" })
    t_ok(PicBuffer_cardSpec(q, 270, 405, "dim") = invalid, "a person's photo is not a card picture")
    t_ok(PicBuffer_cardSpec(invalid, 270, 405, "dim") = invalid, "no node")
end sub

sub test_card_spec_follows_backdrop_style_off()
    c = createObject("roSGNode", "ContentNode")
    c.addFields({ hdPosterUrl: "http://s/Items/1/Images/Backdrop/0?maxWidth=480", nonBackdropArt: "http://s/Items/1/Images/Primary?maxWidth=480" })
    t_eq(PicBuffer_cardSpec(c, 360, 200, "dim").uri, "http://s/Items/1/Images/Backdrop/0?maxWidth=480", "dim: the backdrop card")
    t_eq(PicBuffer_cardSpec(c, 360, 200, "off").uri, "http://s/Items/1/Images/Primary?maxWidth=480", "off: the card's other art, as the card itself")
    d = createObject("roSGNode", "ContentNode")
    d.addFields({ hdPosterUrl: "http://s/Items/1/Images/Backdrop/0?maxWidth=480" })
    t_ok(PicBuffer_cardSpec(d, 360, 200, "off") = invalid, "off and no other art: nothing")
end sub

sub test_backdrop_spec()
    s = PicBuffer_backdropSpec("http://s/Items/1/Images/Backdrop/0?maxWidth=1280", "dim", 1280, 720)
    t_eq(s.kind, "backdrop", "kind")
    t_eq(s.bytes, 3686400, "1280 x 720 x 4")
    t_ok(PicBuffer_backdropSpec("http://s/x", "off", 1280, 720) = invalid, "Backdrop style Off loads nothing")
    t_ok(PicBuffer_backdropSpec("", "dim", 1280, 720) = invalid, "no url")
    t_ok(PicBuffer_backdropSpec("pkg:/a.png", "dim", 1280, 720) = invalid, "not a server picture")
end sub

sub test_fit_counts_and_bytes()
    want = []
    for i = 1 to 20
        want.push(t_pb_card("c" + i.toStr(), 176, 264))
    end for
    t = PicBuffer_fit(want, {})
    t_eq(t.count(), PicBuffer_maxCards(), "no more than maxCards")
    t_eq(t[0].uri, "http://s/c1", "the nearest first")
    big = []
    for i = 1 to 20
        big.push(t_pb_card("b" + i.toStr(), 270, 405))
    end for
    t = PicBuffer_fit(big, {})
    bytes = 0
    for each s in t
        bytes = bytes + s.bytes
    end for
    t_ok(bytes <= PicBuffer_maxCardBytes(), "bytes within the card budget")
    t_ok(t.count() < PicBuffer_maxCards(), "the bytes bind before the count for the big cards")
    t_ok(t.count() >= 5, "and still a useful number")
end sub

sub test_fit_stops_at_the_first_that_does_not_fit()
    want = [t_pb_card("a", 270, 405), t_pb_card("b", 270, 405), t_pb_card("c", 270, 405), t_pb_card("d", 270, 405), t_pb_card("e", 270, 405), t_pb_card("f", 270, 405), t_pb_card("g", 270, 405), t_pb_card("h", 270, 405), t_pb_card("tiny", 10, 10)]
    t = PicBuffer_fit(want, {})
    t_ok(t[t.count() - 1].uri <> "http://s/tiny", "a small card further away never jumps the queue")
end sub

sub test_fit_drops_duplicates_and_visible()
    a = t_pb_card("a", 176, 264)
    t = PicBuffer_fit([a, a, t_pb_card("b", 176, 264)], {})
    t_eq(t.count(), 2, "a repeated picture once")
    v = {}
    v[a.key] = true
    t = PicBuffer_fit([a, t_pb_card("b", 176, 264)], v)
    t_eq(t.count(), 1, "a picture already on screen is not buffered")
    t_eq(t[0].uri, "http://s/b", "the other")
end sub

sub test_fit_keeps_one_backdrop_in_its_own_budget()
    cards = [t_pb_card("a", 176, 264)]
    b1 = { key: "bd1", uri: "http://s/bd1", w: 1280, h: 720, bytes: 3686400, kind: "backdrop" }
    b2 = { key: "bd2", uri: "http://s/bd2", w: 1280, h: 720, bytes: 3686400, kind: "backdrop" }
    t = PicBuffer_fit([cards[0], b1, b2], {})
    t_eq(t.count(), 2, "the card and one backdrop")
    t_eq(t[1].key, "bd1", "the first backdrop")
    huge = { key: "bdx", uri: "http://s/bdx", w: 3840, h: 2160, bytes: 3840 * 2160 * 4, kind: "backdrop" }
    t_eq(PicBuffer_fit([huge], {}).count(), 0, "a backdrop over the byte budget is not buffered")
end sub

sub test_reconcile_starts_new_drops_old_and_keeps_shared()
    a = t_pb_card("a", 176, 264)
    b = t_pb_card("b", 176, 264)
    c = t_pb_card("c", 176, 264)
    held = [{ key: a.key, state: "ready", kind: "card", bytes: a.bytes }, { key: b.key, state: "loading", kind: "card", bytes: b.bytes }]
    r = PicBuffer_reconcile([b, c], held, {})
    t_eq(r.start.count(), 1, "c is new")
    t_eq(r.start[0].key, c.key, "c")
    t_eq(r.drop.count(), 1, "a is no longer near the focus")
    t_eq(r.drop[0].key, a.key, "a")
    t_ok(not r.drop[0].shown, "never reached the screen")
    t_ok(not r.drop[0].onScreen, "so it counts as dropped")
end sub

sub test_reconcile_counts_reuse_only_for_finished_loads()
    a = t_pb_card("a", 176, 264)
    b = t_pb_card("b", 176, 264)
    held = [{ key: a.key, state: "ready", kind: "card", bytes: a.bytes }, { key: b.key, state: "loading", kind: "card", bytes: b.bytes }]
    vis = {}
    vis[a.key] = true
    vis[b.key] = true
    r = PicBuffer_reconcile([], held, vis)
    t_eq(r.reused, 1, "only a had finished loading when it came on screen")
    t_eq(r.drop.count(), 2, "both are on screen now: their slots are free")
    t_ok(r.drop[0].shown, "a was shown")
    t_ok(not r.drop[1].shown, "b was still loading: not a reuse")
    t_ok(r.drop[1].onScreen, "but it is on screen: not a drop either")
end sub

sub test_reconcile_never_restarts_a_failed_picture()
    a = t_pb_card("a", 176, 264)
    held = [{ key: a.key, state: "failed", kind: "card", bytes: 0 }]
    r = PicBuffer_reconcile([a], held, {})
    t_eq(r.start.count(), 0, "failed: not asked again while it is wanted")
    t_eq(r.drop.count(), 0, "kept as a failed entry")
end sub

sub test_pick_starts_keeps_few_in_flight()
    states = ["loading", "queued", "queued", "queued", "ready"]
    p = PicBuffer_pickStarts(states, 2)
    t_eq(p.count(), 1, "one slot left")
    t_eq(p[0], 1, "the first queued, in order")
    t_eq(PicBuffer_pickStarts(["loading", "loading", "queued"], 2).count(), 0, "full")
    t_eq(PicBuffer_pickStarts(["queued", "queued", "queued"], 2).count(), 2, "two at most")
end sub

sub test_pick_starts_holds_the_backdrop_until_it_rests()
    states = ["queued", "queued"]
    kinds = ["card", "backdrop"]
    t_eq(PicBuffer_pickStartsFor(states, kinds, 2, false).count(), 1, "the card only")
    t_eq(PicBuffer_pickStartsFor(states, kinds, 2, true).count(), 2, "both once the focus has rested")
end sub

sub test_summary_line_has_no_uri()
    st = { ahead: 14, reused: 9, dropped: 3, peakBytes: 2672640 }
    l = PicBuffer_summaryLine("library", st, "page hidden")
    t_eq(l, "Cove: pictures library ahead 14 reused 9 dropped 3 est 2610 KB (page hidden)", "the line")
    t_eq(PicBuffer_summaryLine("home", st, ""), "Cove: pictures home ahead 14 reused 9 dropped 3 est 2610 KB", "no reason")
    t_ok(PicBuffer_hasActivity(st), "has activity")
    t_ok(not PicBuffer_hasActivity({ ahead: 0, reused: 0, dropped: 0, peakBytes: 0 }), "no activity: no line")
end sub

sub test_summary_throttle()
    t_ok(PicBuffer_summaryDue(0, 100), "never logged")
    t_ok(not PicBuffer_summaryDue(100, 110), "10 s later")
    t_ok(PicBuffer_summaryDue(100, 100 + PicBuffer_summaryGapSecs()), "after the gap")
end sub

sub test_gate_decisions()
    t_ok(PicBuffer_gateOff({ off: true, epoch: 3, reason: "x" }), "off")
    t_ok(not PicBuffer_gateOff({ off: false, epoch: 3, reason: "x" }), "on")
    t_ok(not PicBuffer_gateOff(invalid), "no gate: on")
    t_ok(PicBuffer_gateChanged(2, { off: false, epoch: 3, reason: "x" }), "a new epoch")
    t_ok(not PicBuffer_gateChanged(3, { off: false, epoch: 3, reason: "x" }), "same epoch")
    t_ok(PicBuffer_gateChanged(3, { off: false, epoch: 3.0, reason: "x" }) = false, "an Integer and a Float epoch compare equal")
    t_eq(PicBuffer_gateReason({ off: true, epoch: 3, reason: "memory low" }), "memory low", "reason")
    t_eq(PicBuffer_gateReason(invalid), "", "no gate")
end sub

sub test_memory_gate_follows_the_level()
    t_ok(PicBuffer_gateForLevel("low"), "off at low")
    t_ok(PicBuffer_gateForLevel("critical"), "off at critical")
    t_ok(not PicBuffer_gateForLevel("normal"), "on again at normal")
end sub

' ---- plans from a list's content

function t_pb_node(id as string, kind = "movie" as string) as object
    c = createObject("roSGNode", "ContentNode")
    c.addFields({ hdPosterUrl: "http://s/p/" + id, backdrop: "http://s/b/" + id, kind: kind })
    return c
end function

function t_pb_grid(n as integer) as object
    root = createObject("roSGNode", "ContentNode")
    for i = 0 to n - 1
        root.appendChild(t_pb_node(i.toStr()))
    end for
    return root
end function

function t_pb_g() as object
    return { cols: 6, rows: 2, w: 270, h: 405, style: "dim", bdW: 1280, bdH: 720, shown: "" }
end function

sub test_card_sizes_follow_the_cards()
    c = createObject("roSGNode", "ContentNode")
    c.addFields({ landscape: false })
    t_eq(PicBuffer_homeSize(c).w, 176, "a poster row card")
    c.landscape = true
    t_eq(PicBuffer_homeSize(c).w, 360, "a wide row card")
    d = createObject("roSGNode", "ContentNode")
    d.addFields({ landscape: true, densePoster: true })
    t_eq(PicBuffer_homeSize(d).w, 168, "dense")
    t_eq(PicBuffer_browseSize(300).w, 260, "library tile")
    t_eq(PicBuffer_browseSize(400).w, 360, "wide tile")
end sub

sub test_library_cards_held_at_once()
    want = []
    for i = 0 to 11
        want.push(t_pb_card("l" + i.toStr(), 260, 390))
    end for
    fitted = PicBuffer_fit(want, {})
    t_eq(fitted.count(), 7, "seven library cards inside the byte limit, as many as of the 270 x 405 ones")
end sub

sub test_search_posters_held_at_once()
    want = []
    for i = 0 to 11
        want.push(t_pb_card("s" + i.toStr(), 240, 360))
    end for
    t_eq(PicBuffer_fit(want, {}).count(), 9, "nine of Search's posters inside the byte limit: two rows' worth of four")
end sub

sub test_likely_next()
    t_eq(PicBuffer_likelyNext(10, 9, 6, 100), 11, "moving right: the next card")
    t_eq(PicBuffer_likelyNext(16, 10, 6, 100), 22, "moving down: the card below")
    t_eq(PicBuffer_likelyNext(9, 10, 6, 100), 8, "moving left")
    t_eq(PicBuffer_likelyNext(10, 10, 6, 100), 11, "no move: the next")
    t_eq(PicBuffer_likelyNext(10, -1, 6, 100), 11, "first focus: the next")
    t_eq(PicBuffer_likelyNext(99, 98, 6, 100), -1, "past the last")
    t_eq(PicBuffer_likelyNext(0, 5, 6, 100), -1, "before the first")
    t_eq(PicBuffer_likelyNext(40, 0, 6, 100), 46, "a long jump: one row, not the whole way")
end sub

sub test_grid_plan_asks_for_the_rows_ahead_and_one_backdrop()
    content = t_pb_grid(100)
    p = PicBuffer_gridPlan(content, 7, 1, t_pb_g())
    cards = []
    bds = []
    for each s in p.want
        if s.kind = "card" then cards.push(s) else bds.push(s)
    end for
    t_eq(cards.count(), 12, "two rows ahead")
    t_eq(cards[0].uri, "http://s/p/18", "the first card of the row coming in")
    t_eq(cards[0].w, 270, "at the card's own size")
    t_eq(bds.count(), 1, "one backdrop")
    t_eq(bds[0].uri, "http://s/b/13", "the likely next title (down one row from 7)")
    t_eq(bds[0].w, 1280, "at the page's decode size")
    t_eq(p.visible.count(), 12, "what is on screen by the same model")
    t_eq(p.visible[0], PicBuffer_keyOf("http://s/p/6", 270, 405), "keys, not uris")
end sub

sub test_grid_plan_leaves_the_backdrop_out_when_it_is_shown_or_off_or_not_wanted()
    content = t_pb_grid(100)
    g = t_pb_g()
    g.shown = "http://s/b/13"
    p = PicBuffer_gridPlan(content, 7, 1, g)
    n = 0
    for each s in p.want
        if s.kind = "backdrop" then n = n + 1
    end for
    t_eq(n, 0, "the backdrop already on screen")
    g = t_pb_g()
    g.style = "off"
    p = PicBuffer_gridPlan(content, 7, 1, g)
    for each s in p.want
        t_ok(s.kind <> "backdrop", "Backdrop style Off: none")
    end for
    g = t_pb_g()
    g.bdW = 0
    p = PicBuffer_gridPlan(content, 7, 1, g)
    for each s in p.want
        t_ok(s.kind <> "backdrop", "a page with no backdrop")
    end for
end sub

sub test_grid_plan_skips_placeholders_and_empty_content()
    content = createObject("roSGNode", "ContentNode")
    for i = 0 to 59
        k = "movie"
        if i >= 18 and i < 24 then k = "placeholder"
        content.appendChild(t_pb_node(i.toStr(), k))
    end for
    p = PicBuffer_gridPlan(content, 7, 1, t_pb_g())
    cards = 0
    for each s in p.want
        if s.kind = "card" then cards = cards + 1
    end for
    t_eq(cards, 6, "the placeholders are not loaded")
    t_eq(PicBuffer_gridPlan(invalid, 0, -1, t_pb_g()).want.count(), 0, "no content")
    t_eq(PicBuffer_gridPlan(createObject("roSGNode", "ContentNode"), 0, -1, t_pb_g()).want.count(), 0, "empty content")
end sub

sub test_grid_plan_reads_few_nodes()
    content = t_pb_grid(5000)
    createObject("roRegistrySection", "__mockFail").write("visits", "")
    p = PicBuffer_gridPlan(content, 2500, 2499, t_pb_g())
    v = createObject("roRegistrySection", "__mockFail").read("visits").toInt()
    t_ok(v <= 40, "node visits " + v.toStr() + ": the windows, not the list")
    t_ok(p.want.count() > 0, "a plan")
end sub

function t_pb_rows(rows as integer, perRow as integer, wide as boolean) as object
    root = createObject("roSGNode", "ContentNode")
    for r = 0 to rows - 1
        row = root.createChild("ContentNode")
        for i = 0 to perRow - 1
            c = t_pb_node(r.toStr() + "_" + i.toStr())
            c.addFields({ landscape: wide })
            row.appendChild(c)
        end for
    end for
    return root
end function

function t_pb_rg() as object
    return { mode: "home", rowItemSize: [[216, 364]], width: 1728, visibleRows: 3, style: "dim", bdW: 1920, bdH: 704, shown: "" }
end function

sub test_rows_plan_home_looks_along_the_row_and_into_the_next_row()
    content = t_pb_rows(8, 30, false)
    p = PicBuffer_rowsPlan(content, 1, 2, { row: 1, item: 1 }, t_pb_rg())
    uris = []
    for each s in p.want
        if s.kind = "card" then uris.push(s.uri)
    end for
    ' 1728 / 216 = 8 across: the cards after item 2 + 8 are 10..13; the row coming into view is row 4 (1 + 3)
    t_eq(uris[0], "http://s/p/1_10", "past the 8 across, along the row")
    t_eq(uris[3], "http://s/p/1_13", "four ahead")
    t_eq(uris[4], "http://s/p/4_0", "then the first cards of the row coming into view")
    t_eq(p.want[0].w, 176, "a poster row's card size")
    t_ok(p.visible.count() > 0, "visible keys")
end sub

sub test_rows_plan_backwards_and_edges()
    content = t_pb_rows(8, 30, false)
    p = PicBuffer_rowsPlan(content, 4, 12, { row: 4, item: 13 }, t_pb_rg())
    t_eq(p.want[0].uri, "http://s/p/4_11", "back along the row")
    d = PicBuffer_rowsPlan(content, 7, 29, { row: 7, item: 28 }, t_pb_rg())
    cards = 0
    for each s in d.want
        if s.kind = "card" then cards = cards + 1
    end for
    t_eq(cards, 0, "the end of the last row: nothing ahead")
    t_eq(PicBuffer_rowsPlan(invalid, 0, 0, { row: 0, item: 0 }, t_pb_rg()).want.count(), 0, "no content")
    t_eq(PicBuffer_rowsPlan(content, -1, 0, { row: 0, item: 0 }, t_pb_rg()).want.count(), 0, "no focus")
end sub

sub test_rows_plan_home_backdrop_is_the_next_card_in_the_row()
    content = t_pb_rows(4, 30, true)
    p = PicBuffer_rowsPlan(content, 0, 5, { row: 0, item: 4 }, t_pb_rg())
    bd = invalid
    for each s in p.want
        if s.kind = "backdrop" then bd = s
    end for
    t_ok(bd <> invalid, "a backdrop")
    t_eq(bd.uri, "http://s/b/0_6", "the card the focus is heading to")
    t_eq(bd.w, 1920, "Home's decode size")
    g = t_pb_rg()
    g.bdW = 0
    p = PicBuffer_rowsPlan(content, 0, 5, { row: 0, item: 4 }, g)
    for each s in p.want
        t_ok(s.kind <> "backdrop", "none where the page has no backdrop")
    end for
end sub

sub test_rows_plan_search_sizes_from_the_tile()
    content = t_pb_rows(5, 20, false)
    g = { mode: "search", rowItemSize: [[280, 458]], width: 1180, visibleRows: 3, style: "dim", bdW: 0, bdH: 0, shown: "" }
    p = PicBuffer_rowsPlan(content, 0, 0, { row: 0, item: 0 }, g)
    t_ok(p.want.count() > 0, "a plan")
    t_eq(p.want[0].w, 240, "the width CatalogTile gives a tile this wide")
    t_eq(p.want[0].h, 360, "and its height")
end sub

' A floating focus moves across the row and scrolls it only past the window's edge: with the window the page
' remembers (g.first), the look-ahead starts right after the cards on screen, wherever the focus sits in them
sub test_rows_plan_follows_the_floating_focus_window()
    content = t_pb_rows(8, 30, false)
    g = t_pb_rg()
    g.first = 2
    p = PicBuffer_rowsPlan(content, 1, 9, { row: 1, item: 8 }, g)
    t_eq(p.want[0].uri, "http://s/p/1_10", "focus on the right edge (2..9 on screen): the next card is 10")
    t_eq(p.want[3].uri, "http://s/p/1_13", "four ahead")
    t_ok(t_pb_keyed(p.visible, "http://s/p/1_2"), "the window's first card is on screen")
    t_ok(not t_pb_keyed(p.visible, "http://s/p/1_10"), "the card after the window is not")
    g.first = 12
    b = PicBuffer_rowsPlan(content, 1, 12, { row: 1, item: 13 }, g)
    t_eq(b.want[0].uri, "http://s/p/1_11", "back on the left edge: the card before the window")
    g.first = 20
    s = PicBuffer_rowsPlan(content, 1, 9, { row: 1, item: 8 }, g)
    t_eq(s.want[0].uri, "http://s/p/1_17", "a window that does not hold the focus is ignored")
end sub

function t_pb_keyed(keys as object, uri as string) as boolean
    for each k in keys
        if Left(k, Len(uri) + 1) = uri + "|" then return true
    end for
    return false
end function

' Low or critical turns the buffers off; only a measured normal (a percentage, or the device's own level) turns
' them on again
sub test_gate_after_a_memory_reading()
    t_ok(PicBuffer_gateAfter(false, "low", false), "low: off")
    t_ok(PicBuffer_gateAfter(false, "critical", true), "critical: off")
    t_ok(PicBuffer_gateAfter(true, "normal", false), "an unmeasured normal keeps it off")
    t_ok(not PicBuffer_gateAfter(true, "normal", true), "a measured normal: on")
    t_ok(not PicBuffer_gateAfter(false, "normal", false), "on stays on")
end sub
