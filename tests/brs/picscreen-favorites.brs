' (v1.23.0 A) The DEPLOYED picture-buffer glue of the Favorites grid (onPicFocused, onPicDue, onPicVisible,
' onPicReleased), run by tests/scripts/v1230-performance.test.js with the pool and the grid stood in.
sub Main()
    t_begin("picscreen-favorites")
    t_case("a_focus_move_touches_the_pool_and_remembers_where_it_came_from")
    t_psg_setup()
    m.grid.itemFocused = 3
    onPicFocused()
    m.grid.itemFocused = 9
    onPicFocused()
    t_eq(m.picPool.touch, 2, "one touch per move")
    t_eq(m.picPrev, 3, "where it was")
    t_eq(m.picFocus, 9, "where it is")

    t_case("a_rested_focus_asks_for_the_rows_past_the_screen_at_the_cards_own_size")
    t_psg_setup()
    m.grid.itemFocused = 7
    m.picPrev = 1
    onPicDue()
    p = m.picPool.plan
    t_ok(p <> invalid, "a plan")
    t_eq(p.want[0].uri, "http://s/p/18", "the row past the two on screen")
    t_eq(p.want[0].w, 260, "loadWidth of a library card")
    t_eq(p.want[0].h, 390, "loadHeight of a library card")
    t_eq(p.want[0].bytes, 260 * 390 * 4, "decoded size")
    t_eq(p.visible.count(), 12, "what is on screen")
    for each s in p.want
        t_ok(s.kind <> "backdrop", "no backdrop on this page")
    end for

    t_case("nothing_is_asked_for_while_hidden_closed_or_off_the_grid")
    t_psg_setup()
    m.top.visible = false
    onPicDue()
    t_ok(m.picPool.plan = invalid, "hidden page")
    t_psg_setup()
    m.released = true
    onPicDue()
    t_ok(m.picPool.plan = invalid, "closed page")
    t_psg_setup()
    m.focus = false
    onPicDue()
    t_ok(m.picPool.plan = invalid, "the focus is on the bar")
    t_psg_setup()
    m.released = true
    onPicDue()
    t_ok(m.picPool.plan = invalid, "released")

    t_case("a_plan_after_all")
    t_psg_setup()
    onPicDue()
    t_ok(m.picPool.plan <> invalid, "the pictures of the cards")

    t_case("hiding_and_closing_release")
    t_psg_setup()
    onPicVisible()
    t_eq(m.picPool.release, "", "visible: nothing")
    m.top.visible = false
    onPicVisible()
    t_eq(m.picPool.release, "page hidden", "hidden")
    m.picPool.release = ""
    m.top.released = true
    onPicReleased()
    t_eq(m.picPool.release, "page closed", "closed")
    t_end()
end sub

sub t_psg_setup()
    m.global = createObject("roSGNode", "Node")
    m.global.addFields({ backdropStyle: "dim" })
    m.top = { visible: true, released: false }
    m.released = false
    m.picPool = { touch: 0, plan: invalid, release: "" }
    m.picFocus = -1
    m.picPrev = -1
    m.cols = 6
    m.bdUrl = ""
    m.focus = true
    root = createObject("roSGNode", "ContentNode")
    for i = 0 to 99
        c = createObject("roSGNode", "ContentNode")
        c.addFields({ hdPosterUrl: "http://s/p/" + i.toStr(), backdrop: "http://s/b/" + i.toStr(), kind: "movie" })
        root.appendChild(c)
    end for
    tile = SearchLook_gridTile("movies", false)
    m.grid = { content: root, itemFocused: 7, numRows: 2, numColumns: 6, itemSize: [tile.w, tile.h], isInFocusChain: function() as boolean
        return GetGlobalAA().focus
    end function }
end sub
