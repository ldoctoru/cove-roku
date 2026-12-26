' (v1.23.0 A) The DEPLOYED picture-buffer glue of Search's results list (onPicFocused, onPicDue, onPicVisible), run by tests/scripts/v1230-performance.test.js with the pool and the RowList stood in.
sub Main()
    t_begin("picscreen-search")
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
    m.rowsList.rowItemFocused = [1, 2]
    onPicDue()
    p = m.picPool.plan
    t_ok(p <> invalid, "a plan")
    t_eq(p.want[0].w, 240, "the loadWidth of Search's poster")
    t_eq(p.want[0].h, 360, "its loadHeight")
    t_eq(p.want[0].bytes, 240 * 360 * 4, "decoded size")
    t_eq(p.want[0].uri, "http://s/p/1_4", "4 across (1180 / 280), the focus on the third: 0..3 on screen, 4 next")

    t_case("the_look_ahead_follows_the_floating_focus_window")
    t_psr_setup()
    for i = 0 to 7
        t_psr_touch(1, i)
    end for
    onPicDue()
    t_eq(m.picPool.plan.want[0].uri, "http://s/p/1_8", "walked right to 7: 4..7 on screen, 8 next")
    t_psr_touch(1, 6)
    t_psr_touch(1, 5)
    t_psr_touch(1, 4)
    t_psr_touch(1, 3)
    t_psr_touch(1, 2)
    onPicDue()
    t_eq(m.picPool.plan.want[0].uri, "http://s/p/1_1", "back past the left edge: 2..5 on screen, 1 next")
    t_psr_touch(2, 0)
    t_psr_touch(2, 1)
    onPicDue()
    t_eq(m.picPool.plan.want[0].uri, "http://s/p/2_4", "another row keeps its own window")
    m.grid.content = t_psr_root()
    t_psr_touch(1, 2)
    t_psr_touch(1, 3)
    onPicDue()
    t_eq(m.picPool.plan.want[0].uri, "http://s/p/1_4", "new results start their windows again (the old one, 2..5, would give 6)")

    t_case("nothing_is_asked_for_while_hidden_closed_or_off_the_list")
    t_psr_setup()
    m.top.visible = false
    onPicDue()
    t_ok(m.picPool.plan = invalid, "hidden page")
    t_psr_setup()
    m.released = true
    onPicDue()
    t_ok(m.picPool.plan = invalid, "closed page")
    t_psr_setup()
    m.focus = false
    onPicDue()
    t_ok(m.picPool.plan = invalid, "the focus is elsewhere")

    t_case("hiding_and_closing_release")
    t_psr_setup()
    m.top.visible = false
    onPicVisible()
    t_eq(m.picPool.release, "page hidden", "hidden")
    t_end()
end sub

sub t_psr_setup()
    m.global = createObject("roSGNode", "Node")
    m.global.addFields({ backdropStyle: "dim" })
    m.top = { visible: true }
    m.released = false
    m.picPool = { touch: 0, plan: invalid, release: "" }
    m.picFocus = invalid
    m.picPrev = invalid
    m.state = "rows"
    m.editor = invalid
    m.picker = invalid
    m.wantBackdrop = ""
    m.focus = true
    results = SearchLook_resultsList(false)
    fake = { content: t_psr_root(), rowItemFocused: [1, 2], rowItemSize: [SearchLook_rowTile("poster", false)], itemSize: [results.w, results.h], numRows: 3, isInFocusChain: function() as boolean
        return GetGlobalAA().focus
    end function }
    m.rows = fake
    m.grid = fake
    m.rowsList = fake
end sub

function t_psr_root() as object
    root = createObject("roSGNode", "ContentNode")
    for r = 0 to 5
        row = root.createChild("ContentNode")
        for i = 0 to 29
            c = createObject("roSGNode", "ContentNode")
            c.addFields({ hdPosterUrl: "http://s/p/" + r.toStr() + "_" + i.toStr(), backdrop: "http://s/b/" + r.toStr() + "_" + i.toStr(), kind: "movie", landscape: false })
            row.appendChild(c)
        end for
    end for
    return root
end function

sub t_psr_touch(row as integer, item as integer)
    m.rowsList.rowItemFocused = [row, item]
    t_psr_call_touch()
end sub

sub t_psr_call_touch()
    onPicFocused()
end sub
