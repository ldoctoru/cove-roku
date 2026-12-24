' (v1.23.0 C) SeeAll.takePage: one walk over a page, fresh cards only, the card to come back on found on the way.
function t_pg_page(ids as object) as object
    nodes = []
    for each id in ids
        nodes.push({ itemId: id })
    end for
    return { nodes: nodes, visits: 0, getChildCount: function() as integer
        return m.nodes.count()
    end function, getChild: function(i as integer) as object
        m.visits = m.visits + 1
        return m.nodes[i]
    end function }
end function

sub test_take_page_walks_once()
    page = t_pg_page(["a", "b", "c", "d"])
    seen = {}
    r = SeeAll_takePage(page, ["a", "b", "c", "d"], seen, "", 0)
    t_eq(r.cards.count(), 4, "all new")
    t_eq(page.visits, 4, "each card read once")
    t_eq(seen.count(), 4, "ids remembered")
end sub

sub test_take_page_overlap_and_repeats()
    seen = { a: true, b: true }
    page = t_pg_page(["b", "c", "c", "d"])
    r = SeeAll_takePage(page, ["b", "c", "c", "d"], seen, "", 0)
    t_eq(r.cards.count(), 2, "b was shown, the repeated c once")
    t_eq(r.cards[0].itemId, "c", "in order")
    t_eq(r.cards[1].itemId, "d", "in order")
    t_eq(r.fresh, 2, "two new ids")
end sub

sub test_take_page_nothing_new()
    seen = { a: true }
    page = t_pg_page(["a"])
    r = SeeAll_takePage(page, ["a"], seen, "", 0)
    t_eq(r.fresh, 0, "nothing new")
    t_eq(r.cards.count(), 0, "no cards")
    t_eq(page.visits, 0, "no card read")
end sub

sub test_take_page_filtered_ids()
    ' "h" was hidden by the rating limit: in the answer's ids, not in its cards
    seen = {}
    page = t_pg_page(["a", "c"])
    r = SeeAll_takePage(page, ["a", "h", "c"], seen, "", 0)
    t_eq(r.cards.count(), 2, "the allowed cards")
    t_ok(seen.doesExist("h"), "the hidden id is not asked for again")
    r = SeeAll_takePage(t_pg_page(["h2"]), ["h2"], seen, "", 0)
    t_eq(r.cards.count(), 1, "another page")
end sub

sub test_take_page_keeps_the_place_of_the_card()
    seen = {}
    page = t_pg_page(["a", "b", "c"])
    r = SeeAll_takePage(page, ["a", "b", "c"], seen, "c", 100)
    t_eq(r.keepAt, 102, "the place in the joined list (base 100)")
    r = SeeAll_takePage(t_pg_page(["x"]), ["x"], {}, "c", 0)
    t_eq(r.keepAt, -1, "not on this page")
    r = SeeAll_takePage(t_pg_page(["a", "b"]), invalid, {}, "b", 5)
    t_eq(r.keepAt, 6, "a page without ids keeps every card")
    t_eq(r.fresh, -1, "(and says nothing about fresh ones)")
    seen = { c: true }
    r = SeeAll_takePage(t_pg_page(["c", "d"]), ["c", "d"], seen, "c", 0)
    t_eq(r.keepAt, -1, "a card shown before is not found again")
end sub
