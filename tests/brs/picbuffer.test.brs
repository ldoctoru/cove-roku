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
