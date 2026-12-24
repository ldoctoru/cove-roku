' (v1.23.0 A) The REAL PicPool component (components/common/PicPool), run by tests/scripts/v1230-performance.test.js:
' the pool of hidden Posters that carries out the picture buffer's decisions. Posters report loadStatus by hand
' here (the interpreter loads nothing); the cases assert what was asked of them.
sub Main()
    t_begin("picpool")
    ' (Main has no m.global: the helper component writes the one every component shares)
    m.helper = createObject("roSGNode", "PicGateHelper")
    m.helper.callFunc("setGate", { epoch: 1, off: false, reason: "" })

    t_case("loads_with_the_cards_exact_size_and_few_at_once")
    pool = t_pp_new()
    pool.plan = t_pp_plan(t_pp_cards("a", 5), [])
    posters = t_pp_posters(pool)
    t_eq(t_pp_loading(pool), 2, "two loads at once, not five")
    t_eq(posters[0].loadWidth, 270, "loadWidth as the card")
    t_eq(posters[0].loadHeight, 405, "loadHeight as the card")
    t_eq(posters[0].loadDisplayMode, "scaleToZoom", "loadDisplayMode as the card's Poster")
    t_eq(posters[0].uri, "http://s/a1", "nearest first")
    t_eq(posters[1].uri, "http://s/a2", "then the next")
    posters[0].loadStatus = "ready"
    t_eq(t_pp_loading(pool), 3, "one finished (it keeps its picture): the next is started, two still loading")
    t_eq(t_pp_posters(pool)[2].uri, "http://s/a3", "a3")

    t_case("a_finished_picture_that_comes_on_screen_is_reused_once")
    pool = t_pp_new()
    pool.plan = t_pp_plan(t_pp_cards("a", 2), [])
    p = t_pp_posters(pool)
    p[0].loadStatus = "ready"
    p[1].loadStatus = "loading"
    k = t_pp_cards("a", 2)
    pool.plan = t_pp_plan([], [k[0].key, k[1].key])
    print "MARK reuse"
    pool.release = "test end"

    t_case("moving_on_drops_what_is_no_longer_near")
    pool = t_pp_new()
    pool.plan = t_pp_plan(t_pp_cards("a", 2), [])
    p = t_pp_posters(pool)
    old = p[0]
    pool.plan = t_pp_plan(t_pp_cards("b", 2), [])
    t_ok(old.uri <> "http://s/a1", "the first load is cancelled or reused for another picture")
    uris = t_pp_uris(pool)
    t_ok(not t_pp_has(uris, "http://s/a1"), "no a1 any more")
    t_ok(not t_pp_has(uris, "http://s/a2"), "no a2 any more")
    t_ok(t_pp_has(uris, "http://s/b1"), "b1 now")

    t_case("a_late_status_of_a_released_picture_starts_nothing")
    pool = t_pp_new()
    pool.plan = t_pp_plan(t_pp_cards("a", 5), [])
    old = t_pp_posters(pool)[0]
    pool.release = "x"
    old.loadStatus = "ready"
    t_eq(t_pp_uris(pool).count(), 0, "the queued ones are gone: the late status loads nothing")

    t_case("a_failed_picture_is_silent_and_not_asked_for_again")
    m.helper.callFunc("armFail", {})
    pool = t_pp_new()
    pool.plan = t_pp_plan(t_pp_cards("a", 1), [])
    p = t_pp_posters(pool)
    p[0].loadStatus = "failed"
    t_eq(m.helper.callFunc("failCount", {}).n, 0, "no image-failed report: the recovery logic never sees it")
    pool.plan = t_pp_plan(t_pp_cards("a", 1), [])
    t_eq(t_pp_loading(pool), 0, "not asked for again while it is still wanted")
    t_ok(not t_pp_has(t_pp_uris(pool), "http://s/a1"), "its poster is free")

    t_case("release_lets_go_of_every_picture")
    pool = t_pp_new()
    pool.plan = t_pp_plan(t_pp_cards("a", 4), [])
    pool.release = "page hidden"
    t_eq(t_pp_uris(pool).count(), 0, "no poster keeps a uri")
    pool.plan = t_pp_plan(t_pp_cards("c", 1), [])
    t_eq(t_pp_uris(pool).count(), 1, "a plan after a release works again")

    t_case("a_closed_page_loads_nothing_more")
    pool = t_pp_new()
    pool.plan = t_pp_plan(t_pp_cards("a", 2), [])
    pool.release = "page closed"
    t_eq(t_pp_uris(pool).count(), 0, "released")
    pool.plan = t_pp_plan(t_pp_cards("a", 2), [])
    t_eq(t_pp_uris(pool).count(), 0, "a plan that arrives after the page closed is ignored")
    pool.touch = pool.touch + 1
    pool.getChild(0).fire = true
    t_eq(pool.due, 0, "and no more requests for plans")

    t_case("the_gate_releases_and_holds_off_until_normal")
    pool = t_pp_new()
    pool.plan = t_pp_plan(t_pp_cards("a", 2), [])
    m.helper.callFunc("setGate", { epoch: 2, off: true, reason: "memory low" })
    t_eq(t_pp_uris(pool).count(), 0, "released at low")
    pool.plan = t_pp_plan(t_pp_cards("a", 2), [])
    t_eq(t_pp_uris(pool).count(), 0, "off while low or critical")
    m.helper.callFunc("setGate", { epoch: 3, off: false, reason: "memory normal" })
    t_eq(t_pp_uris(pool).count(), 0, "still nothing loaded by itself")
    pool.plan = t_pp_plan(t_pp_cards("a", 2), [])
    t_eq(t_pp_uris(pool).count(), 2, "on again at normal")
    m.helper.callFunc("setGate", { epoch: 4, off: false, reason: "playback" })
    t_eq(t_pp_uris(pool).count(), 0, "a new epoch (playback, profile, suspend) releases")
    m.helper.callFunc("setGate", { epoch: 4.0, off: false, reason: "playback" })
    pool.plan = t_pp_plan(t_pp_cards("a", 2), [])
    m.helper.callFunc("setGate", { epoch: 4.0, off: false, reason: "again" })
    t_eq(t_pp_uris(pool).count(), 2, "the same epoch as an Integer and a Float: no release")

    t_case("the_backdrop_waits_for_the_focus_to_rest_and_is_cancelled_by_movement")
    pool = t_pp_new()
    bd = { key: "bd|1280x720", uri: "http://s/bd", w: 1280, h: 720, bytes: 3686400, kind: "backdrop" }
    pool.plan = t_pp_plan([bd], [])
    t_ok(not t_pp_has(t_pp_uris(pool), "http://s/bd"), "not before the focus rests")
    pool.getChild(1).fire = true
    t_ok(t_pp_has(t_pp_uris(pool), "http://s/bd"), "after the rest")
    pool.touch = pool.touch + 1
    t_ok(not t_pp_has(t_pp_uris(pool), "http://s/bd"), "the focus moved: the backdrop load is cancelled")

    t_case("touch_restarts_the_settle_timer_and_settling_asks_the_screen_for_a_plan")
    pool = t_pp_new()
    n = pool.due
    pool.touch = pool.touch + 1
    t_eq(pool.getChild(0).control, "start", "settle timer running")
    pool.touch = pool.touch + 1
    pool.getChild(0).fire = true
    t_eq(pool.due, n + 1, "one request after the rest, not one per key")

    t_case("never_more_than_the_budget")
    pool = t_pp_new()
    pool.plan = t_pp_plan(t_pp_cards("big", 30), [])
    bytes = 0
    for each u in t_pp_uris(pool)
        bytes = bytes + 270 * 405 * 4
    end for
    t_ok(t_pp_uris(pool).count() <= 2, "only two started; the rest wait")
    pool.plan = t_pp_plan(t_pp_cards("big", 30), [])
    t_ok(t_pp_posterCount(pool) <= PicBuffer_maxCards() + PicBuffer_maxBackdrops(), "the pool never grows past the limits")

    t_case("no_uri_in_the_summary_line")
    pool = t_pp_new()
    pool.plan = t_pp_plan(t_pp_cards("a", 1), [])
    t_pp_posters(pool)[0].loadStatus = "ready"
    print "MARK line"
    pool.release = "page hidden"
    t_end()
end sub

function t_pp_new() as object
    pool = createObject("roSGNode", "PicPool")
    pool.screenName = "test"
    return pool
end function

function t_pp_cards(prefix as string, n as integer) as object
    out = []
    for i = 1 to n
        out.push({ key: "http://s/" + prefix + i.toStr() + "|270x405", uri: "http://s/" + prefix + i.toStr(), w: 270, h: 405, bytes: 437400, kind: "card" })
    end for
    return out
end function

function t_pp_plan(want as object, visible as object) as object
    return { want: want, visible: visible }
end function

function t_pp_posters(pool as object) as object
    out = []
    for i = 0 to pool.getChildCount() - 1
        c = pool.getChild(i)
        if c.subtype() = "Poster" then out.push(c)
    end for
    return out
end function

function t_pp_posterCount(pool as object) as integer
    return t_pp_posters(pool).count()
end function

function t_pp_uris(pool as object) as object
    out = []
    for each p in t_pp_posters(pool)
        if p.uri <> "" then out.push(p.uri)
    end for
    return out
end function

function t_pp_loading(pool as object) as integer
    return t_pp_uris(pool).count()
end function

function t_pp_has(list as object, v as string) as boolean
    for each x in list
        if x = v then return true
    end for
    return false
end function

