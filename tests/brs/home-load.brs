' (review19 PR4 round 1) Home's loading, empty, failed and retried loads, run by tests/scripts/home-look.test.js:
' a HomeLoadTestScreen (the deployed HomeScreen load / onContent / onError / error panel subs, home-load-screen.brs)
' with the stand-in HomeTask (home-load-task.brs) answering as the real one does. While loading there are no rows
' to focus; a load with no rows (empty success) and a failed load end on the error panel, which takes the remote;
' Try Again (OK on the panel's first button, through the real ErrorPanel) starts a new load and its rows come back
' with the focus on the hero or a real card, never on an empty row; the old task's late answer is ignored.
sub Main()
    t_begin("home-load")
    t_case("loading_no_focusable_rows")
    t_hld_loading()
    t_case("empty_success_reaches_the_info_panel")
    t_hld_empty()
    t_case("fetch_failure_reaches_the_error_panel")
    t_hld_failure()
    t_case("retry_success_restores_hero_focus")
    t_hld_retry_hero()
    t_case("retry_after_empty_restores_card_focus_without_blank_row")
    t_hld_retry_rows()
    t_case("launch_with_delayed_banner_and_retained_home")
    h = t_hld_home()
    bar = createObject("roSGNode", "Group")
    bar.focusable = true
    bar.setFocus(true)
    h.barActive = true
    task = h.callFunc("currentTask", invalid)
    task.content = t_hld_two_rows(false)
    t_eq(h.callFunc("probe", invalid).marks, 1, "visible rows reachable from bar")
    t_ok(bar.hasFocus(), "launch stays on Home tab")
    h.resetHome = true
    t_ok(bar.hasFocus(), "resume without a banner")
    task.heroItems = t_hld_two_rows(true).getChild(0)
    p = h.callFunc("probe", invalid)
    t_eq(p.state, "hero", "delayed titles reach banner")
    t_ok(bar.hasFocus(), "delayed banner leaves focus on tab")
    t_ok(p.rotating, "delayed banner rotates")
    h.findNode("rows").rowItemFocused = [1, 0]
    h.suspended = true
    h.resetHome = true
    t_ok(not h.callFunc("probe", invalid).rotating, "paused during reset")
    h.suspended = false
    p = h.callFunc("probe", invalid)
    t_eq(p.jump, [0, 0], "resume resets scroll")
    t_ok(bar.hasFocus(), "resume stays on Home tab")
    t_ok(p.rotating, "retained banner rotates")
    h = t_hld_home()
    h.visible = false
    bar.setFocus(true)
    task = h.callFunc("currentTask", invalid)
    task.partial = true
    task.content = t_hld_two_rows(false)
    t_eq(h.callFunc("probe", invalid).marks, 0, "covered partial rows are not usable")
    h.visible = true
    h.barActive = true
    t_eq(h.callFunc("probe", invalid).marks, 1, "uncover emits without another response")
    task.partial = false
    task.content = t_hld_two_rows(false)
    t_eq(h.callFunc("probe", invalid).marks, 1, "full response does not repeat milestone")
    t_end()
end sub

' A Home with the remote, loading (its server set, as MainScene does)
function t_hld_home() as object
    h = createObject("roSGNode", "HomeLoadTestScreen")
    h.setFocus(true)
    h.server = { id: "s1", url: "https://jf.example.com", userId: "u1", userName: "Liviu" }
    return h
end function

' The rows HomeTask answers with: each row's cards (titles), wide or not; withArt: the cards have a backdrop (the
' banner takes them)
function t_hld_rows(rows as object, withArt as boolean) as object
    root = createObject("roSGNode", "ContentNode")
    for each r in rows
        row = root.createChild("ContentNode")
        row.title = r.title
        row.addFields({ landscape: r.wide = true })
        for i = 0 to r.cards.count() - 1
            c = row.createChild("ContentNode")
            c.title = r.cards[i]
            art = ""
            if withArt then art = "https://jf.example.com/bd/" + r.cards[i]
            c.addFields({ itemId: r.title + i.toStr(), itemType: "Episode", backdrop: art, resumeAt: 0.0, favorite: false })
        end for
    end for
    return root
end function

function t_hld_two_rows(withArt as boolean) as object
    return t_hld_rows([{ title: "Continue Watching", wide: true, cards: ["Harbour", "Rain"] }, { title: "Recently Added Movies", cards: ["Heat"] }], withArt)
end function

' OK on the error panel's focused button (Try Again first), as the remote sends it
sub t_hld_ok()
    _brs_.triggerKeyEvent("OK", true)
    _brs_.triggerKeyEvent("OK", false)
end sub

sub t_hld_loading()
    h = t_hld_home()
    p = h.callFunc("probe", invalid)
    t_eq(p.state, "loading", "loading")
    t_ok(p.statusVisible, "the loading line shows")
    t_ok(not p.rowsVisible, "no rows on screen")
    t_ok(not p.rowsFocusable, "nothing in the rows to focus")
    t_ok(p.focus <> "rows", "the rows don't hold the remote (focus: " + p.focus + ")")
    t_ok(not p.errorVisible, "no error panel")
    t_eq(p.rowHeights, 0, "no rows sized")
    t_eq(h.callFunc("currentTask", invalid).control, "RUN", "HomeTask started")
end sub

sub t_hld_empty()
    h = t_hld_home()
    h.callFunc("currentTask", invalid).content = createObject("roSGNode", "ContentNode")
    p = h.callFunc("probe", invalid)
    t_eq(p.state, "error", "an empty Home is the panel's state")
    t_ok(p.errorVisible, "the panel shows")
    t_eq(p.icon, "info", "an empty page, not a failure")
    t_ok(Instr(1, p.message, "nothing to show on Home") > 0, "says there is nothing to show: " + p.message)
    t_eq(p.focus, "error", "the panel has the remote")
    t_ok(not p.rowsVisible and not p.statusVisible, "no rows, no loading line")
    t_eq(p.marks, 0, "empty Home has no usable row")
    t_eq(p.rowCount, 0, "no rows set")
    t_eq(p.actions, "ready", "launch complete reported once")
end sub

sub t_hld_failure()
    h = t_hld_home()
    h.callFunc("currentTask", invalid).error = "Couldn't reach the server."
    p = h.callFunc("probe", invalid)
    t_eq(p.state, "error", "failed")
    t_ok(p.errorVisible, "the panel shows")
    t_eq(p.icon, "error", "a failure")
    t_eq(p.message, "Couldn't reach the server.", "the task's message")
    t_eq(p.focus, "error", "the panel has the remote")
    t_ok(not p.rowsVisible and not p.rowsFocusable, "no rows to focus")
    t_ok(not p.statusVisible, "no loading line")
    t_ok(not p.heroVisible, "no banner")
end sub

sub t_hld_retry_hero()
    h = t_hld_home()
    first = h.callFunc("currentTask", invalid)
    first.error = "Couldn't reach the server."
    t_hld_ok()
    task = h.callFunc("currentTask", invalid)
    t_ok(not task.isSameNode(first), "Try Again: a new load")
    p = h.callFunc("probe", invalid)
    t_eq(p.state, "loading", "loading again")
    t_ok(not p.errorVisible, "the panel gone")
    t_ok(p.statusVisible, "the loading line again")
    t_ok(not p.rowsFocusable, "still nothing in the rows to focus")
    t_eq(p.focus, "hero", "the remote kept on Home (the hero's key node), not on a hidden panel")
    task.content = t_hld_two_rows(true)
    p = h.callFunc("probe", invalid)
    t_ok(p.retried, "retry distinguished in launch metric")
    t_eq(p.state, "hero", "the banner")
    t_eq(p.focus, "hero", "the actions have the remote")
    t_ok(p.heroVisible, "the banner shows")
    t_ok(p.rowsVisible and not p.statusVisible and not p.errorVisible, "the rows, no loading line, no panel")
    t_eq(p.rowCount, 2, "both rows")
    t_eq(p.rowHeights, 2, "both sized")
    t_eq(p.emptyRows, 0, "no blank row")
    ' the failed load's task answering late changes nothing
    first.error = "late"
    p = h.callFunc("probe", invalid)
    t_ok(p.rowsVisible and not p.errorVisible, "the old task's late error ignored")
    t_eq(p.focus, "hero", "the focus stays")
end sub

sub t_hld_retry_rows()
    h = t_hld_home()
    h.callFunc("currentTask", invalid).content = createObject("roSGNode", "ContentNode")
    t_eq(h.callFunc("probe", invalid).focus, "error", "the empty panel has the remote")
    t_hld_ok()
    p = h.callFunc("probe", invalid)
    t_eq(p.state, "loading", "Try Again from the empty panel: loading")
    t_ok(not p.errorVisible, "the panel gone")
    ' no backdrops: no banner, the rows take the remote
    h.callFunc("currentTask", invalid).content = t_hld_two_rows(false)
    p = h.callFunc("probe", invalid)
    t_eq(p.state, "rows", "no banner: the rows")
    t_eq(p.focus, "rows", "the rows have the remote")
    t_eq(p.focusedCard, "Harbour", "on the first row's first card")
    t_eq(p.emptyRows, 0, "no blank row")
    t_eq(p.rowCount, 2, "both rows")
    t_ok(not p.errorVisible and not p.statusVisible, "no panel, no loading line")
end sub
