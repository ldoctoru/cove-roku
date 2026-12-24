' (v1.23.0 A) The DEPLOYED picture-buffer glue of Home's row list (touchPicBuffer, onPicDue, onPicVisible,
' onPicReleased), run by tests/scripts/v1230-performance.test.js with the pool and the RowList stood in.
sub Main()
    t_begin("picscreen-home")
    t_case("a_focus_move_touches_the_pool_and_remembers_where_it_came_from")
    t_psr_setup()
    t_psr_touch(1, 3)
    t_psr_touch(1, 4)
    t_eq(m.picPool.touch, 2, "one touch per move")
    t_eq(m.picPrev.item, 3, "where it was")
    t_eq(m.picFocus.item, 4, "where it is")

    t_case("a_rested_focus_asks_along_the_row_and_into_the_next_row")
    t_psr_setup()
    t_psr_touch(1, 2)
    m.rowsList.rowItemFocused = [1, 3]
    onPicDue()
    p = m.picPool.plan
    t_ok(p <> invalid, "a plan")
    t_eq(p.want[0].w, 176, "the poster card's loadWidth")
    t_eq(p.want[0].h, 264, "its loadHeight")
    t_eq(p.want[0].uri, "http://s/p/1_11", "8 across: past item 3 + 8")

    t_case("nothing_is_asked_for_while_hidden_closed_or_off_the_list")
    t_psr_setup()
    m.top.visible = false
    onPicDue()
    t_ok(m.picPool.plan = invalid, "hidden page")
    t_psr_setup()
    m.top.released = true
    onPicDue()
    t_ok(m.picPool.plan = invalid, "closed page")
    t_psr_setup()
    m.focus = false
    onPicDue()
    t_ok(m.picPool.plan = invalid, "the focus is elsewhere")

    t_case("the_window_home_remembers_for_the_row_places_the_look_ahead")
    t_psr_setup()
    m.visits["r1"] = { first: 2, slot: 7 }
    t_psr_touch(1, 8)
    t_psr_touch(1, 9)
    onPicDue()
    t_eq(m.picPool.plan.want[0].uri, "http://s/p/1_10", "focus on the window's right edge: the next card off screen")

    t_case("a_banner_marquee_keeps_its_own_backdrop")
    t_psr_setup()
    t_psr_touch(1, 3)
    onPicDue()
    t_ok(t_psr_backdrops(m.picPool.plan) = 1, "the next card's backdrop while Home follows the focus")
    t_psr_setup()
    m.bannerMarquee = true
    t_psr_touch(1, 3)
    onPicDue()
    t_eq(t_psr_backdrops(m.picPool.plan), 0, "none while the banner rotates on its own")
    t_ok(m.picPool.plan.want.count() > 0, "the cards still")

    t_case("hiding_and_closing_release")
    t_psr_setup()
    m.top.visible = false
    onPicVisible()
    t_eq(m.picPool.release, "page hidden", "hidden")
    m.picPool.release = ""
    m.top.released = true
    t_psr_closed()
    t_eq(m.picPool.release, "page closed", "closed")
    t_end()
end sub

sub t_psr_setup()
    m.global = createObject("roSGNode", "Node")
    m.global.addFields({ backdropStyle: "dim" })
    m.top = { visible: true, released: false, suspended: false }
    m.picPool = { touch: 0, plan: invalid, release: "" }
    m.picFocus = invalid
    m.picPrev = invalid
    m.state = "rows"
    m.editor = invalid
    m.picker = invalid
    m.wantBackdrop = ""
    m.visits = {}
    m.bannerMarquee = false
    m.focus = true
    root = createObject("roSGNode", "ContentNode")
    for r = 0 to 5
        row = root.createChild("ContentNode")
        row.addFields({ rowId: "r" + r.toStr() })
        for i = 0 to 29
            c = createObject("roSGNode", "ContentNode")
            c.addFields({ hdPosterUrl: "http://s/p/" + r.toStr() + "_" + i.toStr(), backdrop: "http://s/b/" + r.toStr() + "_" + i.toStr(), kind: "movie", landscape: false })
            row.appendChild(c)
        end for
    end for
    fake = { content: root, rowItemFocused: [1, 2], rowItemSize: [[216, 364]], itemSize: [1728, 300], numRows: 3, isInFocusChain: function() as boolean
        return GetGlobalAA().focus
    end function }
    m.rows = fake
    m.grid = fake
    m.rowsList = fake
end sub

sub t_psr_touch(row as integer, item as integer)
    m.rowsList.rowItemFocused = [row, item]
    t_psr_call_touch()
end sub

sub t_psr_call_touch()
    touchPicBuffer()
end sub

sub t_psr_closed()
    onPicReleased()
end sub

function t_psr_backdrops(p as dynamic) as integer
    n = 0
    if p = invalid then return n
    for each s in p.want
        if s.kind = "backdrop" then n = n + 1
    end for
    return n
end function
