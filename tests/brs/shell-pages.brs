' (review19 PR3 round 1) Real page key handlers under the top bar, run by tests/scripts/shell-pages.test.js: a
' ShellTestScene (MainScene's deployed shell routing, the real UiTopBar) with Home, library / Recently Added, New and
' Search pages whose deployed onKeyEvent and focus handlers run in their own components. Keys go through
' _brs_.triggerKeyEvent: the focused node's onKeyEvent, then up its ancestors (the page, then the scene), as on the
' device. Each case also runs the same page outside the shell (opened from a page's content, not from the bar), where
' Up keeps its local step.
sub Main()
    t_begin("shell-pages")
    t_case("home_first_row_up_reaches_the_bar_in_one_press")
    t_sp_home()
    t_case("home_outside_the_shell_keeps_up_to_the_hero")
    t_sp_home_local()
    t_case("library_and_recently_added_first_row_up_and_layout")
    t_sp_library()
    t_case("library_outside_the_shell_keeps_up_to_the_pills")
    t_sp_library_local()
    t_case("new_first_row_up_and_mark_all_then_cleared_count")
    t_sp_notices()
    t_case("new_outside_the_shell_keeps_up_to_mark_all")
    t_sp_notices_local()
    t_case("search_error_panel_back_to_the_bar_then_down")
    t_sp_search_panel()
    t_case("search_error_panel_dismissed_meanwhile")
    t_sp_search_dismissed()
    t_end()
end sub

' ---------------------------------------------------------------- the scene

function sp_items(newCount as integer) as object
    libs = [{ id: "m1", title: "Movies", collectionType: "movies" }, { id: "t1", title: "Series", collectionType: "tvshows" }]
    entries = []
    for each id in ["search", "favorites", "nowplaying", "recent", "Lm1", "Lt1"]
        labels = { search: "Search", favorites: "Favorites", nowplaying: "Now Playing", recent: "Recently Added", Lm1: "Movies", Lt1: "Series" }
        entries.push({ id: id, label: labels[id], on: true, isLibrary: id.left(1) = "L", collectionType: "" })
    end for
    return ShellNav_barItems(entries, libs, newCount, 0, "Liviu")
end function

' A scene with Home (in the shell, as MainScene.showHome sets it) and the pages the bar's entries open
sub sp_scene(homeInShell as boolean, newCount as integer)
    m.scene = createObject("roSGNode", "ShellTestScene")
    m.topBar = m.scene.findNode("topBar")
    m.home = createObject("roSGNode", "ShellTestHome")
    m.home.inShell = homeInShell
    m.lib = createObject("roSGNode", "ShellTestLibrary")
    m.lib.library = { id: "m1", title: "Movies", collectionType: "movies" }
    m.recent = createObject("roSGNode", "ShellTestLibrary")
    m.recent.library = { id: "", title: "Recently Added", feed: "recent" }
    m.notices = createObject("roSGNode", "ShellTestNotices")
    m.search = createObject("roSGNode", "ShellTestSearch")
    m.scene.callFunc("start", { home: m.home, items: sp_items(newCount), pages: { "lib:0": m.lib, recent: m.recent, new: m.notices, search: m.search } })
end sub

' One key press (and release), as the device delivers it
sub sp_key(key as string)
    _brs_.triggerKeyEvent(key, true)
    _brs_.triggerKeyEvent(key, false)
end sub

' The bar's cursor onto an entry with Left / Right, as a user would
sub sp_walkTo(id as string)
    its = m.topBar.items
    want = -1
    for i = 0 to its.count() - 1
        if its[i].id = id then want = i
    end for
    for n = 0 to 20
        at = -1
        for i = 0 to its.count() - 1
            if its[i].id = m.topBar.cursor then at = i
        end for
        if at = want then return
        if at < want then sp_key("right") else sp_key("left")
    end for
end sub

' From the page to the bar and onto an entry, then OK
sub sp_open(id as string)
    sp_key("up")
    sp_walkTo(id)
    sp_key("OK")
end sub

function sp_kinds() as string
    return m.scene.callFunc("state", {}).kinds
end function

function sp_onBar() as boolean
    return m.topBar.hasFocus()
end function

' ---------------------------------------------------------------- Home

sub t_sp_home()
    sp_scene(true, 0)
    m.home.callFunc("prime", { state: "rows" })
    t_eq(m.home.callFunc("probe", {}).focus, "rows", "Home: the focus on the first row")
    sp_key("up")
    t_ok(sp_onBar(), "one Up from the first row: the bar")
    t_eq(m.topBar.cursor, "home", "on the current tab, Home")
    t_eq(m.home.callFunc("probe", {}).state, "rows", "the hero was skipped (no extra press)")
    sp_key("down")
    p = m.home.callFunc("probe", {})
    t_eq(p.focus, "rows", "Down after Up: the last focused item (the first row)")
    t_ok(not sp_onBar(), "the bar left")
    sp_key("up")
    sp_key("OK")
    t_eq(m.home.callFunc("probe", {}).focus, "rows", "OK on the current tab: the last focused item too")
    sp_key("up")
    sp_key("options")
    p = m.home.callFunc("probe", {})
    t_eq(p.focus, "hero", "* on the bar: the hero (the skipped control)")
    t_eq(p.state, "hero", "Home on its hero")
    t_ok(not sp_onBar(), "the bar left")
    sp_key("down")
    t_eq(m.home.callFunc("probe", {}).focus, "rows", "Down from the hero: the first row")
    sp_key("up")
    sp_key("options")
    sp_key("OK")
    t_eq(m.home.callFunc("probe", {}).used.peek(), "hero button 0", "OK on the hero uses its button")
    sp_key("up")
    t_ok(sp_onBar(), "Up from the hero: the bar")
    sp_key("down")
    t_eq(m.home.callFunc("probe", {}).focus, "hero", "Down: the hero again")
    sp_key("down")
    sp_key("back")
    t_ok(sp_onBar(), "Back from the rows: the bar")
    sp_key("down")
    t_eq(m.home.callFunc("probe", {}).focus, "rows", "Down after Back: where the focus was (the rows)")
    t_eq(sp_kinds(), "home", "nothing opened or closed")
end sub

sub t_sp_home_local()
    sp_scene(false, 0)
    m.home.callFunc("prime", { state: "rows" })
    sp_key("up")
    t_ok(not sp_onBar(), "outside the shell: Up from the first row stays in the page")
    t_eq(m.home.callFunc("probe", {}).focus, "hero", "on the hero (the local step)")
    sp_key("up")
    t_ok(sp_onBar(), "then Up: the scene's bar")
end sub

' ---------------------------------------------------------------- library and Recently Added

sub sp_checkLayout(page as object, what as string)
    p = page.callFunc("probe", {})
    t_eq(p.translation, [0, 0], what + ": the page itself not moved")
    t_eq(p.bdTranslation, [0, 0], what + ": the backdrop and shade not moved")
    t_eq([p.shadeW, p.shadeH], [1920, 1080], what + ": the shade full screen")
    t_eq(p.header, false, what + ": no header of its own under the bar")
    t_ok(p.barY >= ShellNav_barBottom(), what + ": the pills under the bar (y " + Util_toText(p.barY) + ")")
    t_ok(p.barY + 52 <= p.gridY + 18 - 8, what + ": the pills above the first row's focus ring")
    t_eq(p.info[1], p.barY, what + ": the count on the pills' row")
    t_ok(p.infoRight <= 1824, what + ": the count inside the right margin")
    bottom = p.gridY + p.tileH + 426
    t_ok(bottom <= 1026, what + ": second row's focused two-line title and year end at " + Util_toText(bottom) + " (action-safe 1026)")
    t_ok(p.tileH - 2 * 18 - 294 >= 100, what + ": tiles keep two-line titles (" + Util_toText(p.tileH) + ")")
    t_eq(bottom, LibGrid_secondRowBottom(LibGrid_layout(true)), what + ": as LibGrid.layout says")
    t_eq([p.skeletonY, p.stepY], [p.gridY + 18, p.tileH], what + ": the loading cards follow the grid")
end sub

sub t_sp_library()
    sp_scene(true, 0)
    for each tab in [{ id: "lib:0", page: m.lib, what: "Movies" }, { id: "recent", page: m.recent, what: "Recently Added" }]
        what = tab.what
        sp_open(tab.id)
        t_eq(sp_kinds(), "home,library", what + ": opened from the bar over Home")
        t_eq(tab.page.inShell, true, what + ": in the shell")
        sp_checkLayout(tab.page, what)
        t_eq(tab.page.callFunc("probe", {}).focus, "grid", what + ": the focus on the grid's first row")
        sp_key("up")
        t_ok(sp_onBar(), what + ": one Up from the first row: the bar")
        t_eq(m.topBar.cursor, tab.id, what + ": on its tab")
        t_eq(tab.page.callFunc("probe", {}).inBar, false, what + ": the pills were skipped")
        sp_key("down")
        t_eq(tab.page.callFunc("probe", {}).focus, "grid", what + ": Down after Up: the last focused item (the grid)")
        sp_key("options")
        p = tab.page.callFunc("probe", {})
        t_eq(p.focus, "pills", what + ": * reaches the pills")
        t_eq(p.inBar, true, what + ": the pills active")
        sp_key("OK")
        t_eq(tab.page.callFunc("probe", {}).used.peek(), "shuffle", what + ": OK uses the pill")
        sp_key("up")
        t_ok(sp_onBar(), what + ": Up from the pills: the bar")
        sp_key("down")
        t_eq(tab.page.callFunc("probe", {}).focus, "pills", what + ": Down: the pills again (last focused)")
        sp_key("down")
        t_eq(tab.page.callFunc("probe", {}).focus, "grid", what + ": Down: the grid")
        sp_key("back")
        t_ok(sp_onBar(), what + ": Back from the grid: the bar")
        sp_key("down")
        t_eq(tab.page.callFunc("probe", {}).focus, "grid", what + ": Down after Back: the grid, where it was")
        sp_checkLayout(tab.page, what + " (after the keys)")
    end for
end sub

sub t_sp_library_local()
    sp_scene(true, 0)
    m.scene.callFunc("pushPage", m.lib)
    p = m.lib.callFunc("probe", {})
    t_eq(m.lib.inShell, false, "a library opened from Home's content: not in the shell")
    t_eq(p.translation, [0, 0], "full screen")
    t_eq(p.header, true, "its own header")
    t_eq([p.barY, p.gridY, p.tileH], [116, 168, 432], "the full-screen layout as before")
    t_eq(m.topBar.visible, false, "no bar over it")
    sp_key("up")
    p = m.lib.callFunc("probe", {})
    t_eq(p.focus, "pills", "Up from the first row: the pills (the local step)")
    sp_key("up")
    t_eq(m.lib.callFunc("probe", {}).focus, "pills", "Up on the pills: nothing above")
end sub

' ---------------------------------------------------------------- New

sub t_sp_notices()
    sp_scene(true, 2)
    sp_open("new")
    t_eq(sp_kinds(), "home,notices", "New opened from the bar")
    p = m.notices.callFunc("probe", {})
    t_eq(p.translation, [0, 0], "the page itself not moved")
    t_eq([p.titleY, p.readAllY, p.rowsY], [40 + ShellNav_pageInset(), 44 + ShellNav_pageInset(), 170 + ShellNav_pageInset()], "its parts under the bar")
    t_eq(p.focus, "rows", "the focus on the first row")
    sp_key("up")
    t_ok(sp_onBar(), "one Up from the first row: the bar")
    t_eq(m.topBar.cursor, "new", "on New")
    t_eq(m.notices.callFunc("probe", {}).inBar, false, "Mark All as Read skipped")
    sp_key("down")
    t_eq(m.notices.callFunc("probe", {}).focus, "rows", "Down after Up: the last focused item (the rows)")
    sp_key("options")
    p = m.notices.callFunc("probe", {})
    t_eq(p.focus, "markAll", "* from the rows: Mark All as Read")
    t_eq(p.readAllFocused, true, "drawn focused")
    sp_key("down")
    t_eq(m.notices.callFunc("probe", {}).focus, "rows", "Down: the rows")
    sp_key("back")
    sp_key("down")
    t_eq(m.notices.callFunc("probe", {}).focus, "rows", "Back, Down: the rows, where it was")
    ' Mark All as Read: the list empties, the New count clears and Home's list comes without New
    sp_key("options")
    sp_key("OK")
    t_eq(m.notices.ask.op, "read", "OK on Mark All as Read asks to mark all")
    m.notices.callFunc("markedAll", {})
    p = m.notices.callFunc("probe", {})
    t_eq([p.readAllShown, p.rowsShown], [false, false], "the list empty")
    m.scene.callFunc("homeItems", sp_items(0))
    ids = []
    for each it in m.topBar.items
        ids.push(it.id)
    end for
    t_eq(ids[2], "new", "the count cleared: New still in the bar while current")
    t_eq(m.topBar.current, "new", "and selected")
    sp_key("back")
    t_ok(sp_onBar(), "Back: the bar")
    st = m.topBar.callFunc("paintState")
    t_eq(st.focusId, "new", "the focus shown on New")
    t_eq(st.new.focused, true, "New drawn focused")
    opened = m.scene.callFunc("state", {}).opened.count()
    sp_key("OK")
    t_eq(m.topBar.chosen.id, "new", "OK chose New, the entry shown focused")
    t_eq(m.scene.callFunc("state", {}).opened.count(), opened, "nothing opened again")
    t_eq(sp_kinds(), "home,notices", "New's page kept")
    t_eq(m.notices.callFunc("probe", {}).focus, "page", "the focus back in New's page")
    sp_key("up")
    t_ok(sp_onBar(), "Up from the empty page: the bar")
    sp_key("down")
    t_eq(m.notices.callFunc("probe", {}).focus, "page", "Down after Up: the page, where the focus was")
end sub

sub t_sp_notices_local()
    sp_scene(true, 2)
    m.scene.callFunc("pushPage", m.notices)
    t_eq(m.notices.inShell, false, "New opened from a page: not in the shell")
    p = m.notices.callFunc("probe", {})
    t_eq([p.titleY, p.rowsY], [40, 170], "its parts where NoticesScreen.xml puts them")
    sp_key("up")
    p = m.notices.callFunc("probe", {})
    t_eq(p.focus, "markAll", "Up from the first row: Mark All as Read (the local step)")
    t_ok(not sp_onBar(), "not the bar")
end sub

' ---------------------------------------------------------------- Search

sub sp_searchPanel()
    sp_scene(true, 0)
    sp_open("search")
    t_eq(sp_kinds(), "home,search", "Search opened from the bar")
    m.search.callFunc("showError", {})
    sp_key("right")
    t_eq(m.search.callFunc("probe", {}).focus, "panel", "Right: the error panel")
    sp_key("right")
    t_eq(m.search.callFunc("probe", {}).index, 1, "Right: Switch Server")
    sp_key("back")
    t_ok(sp_onBar(), "Back: the bar")
    t_eq(m.topBar.cursor, "search", "on Search")
end sub

sub t_sp_search_panel()
    sp_searchPanel()
    sp_key("down")
    p = m.search.callFunc("probe", {})
    t_eq(p.focus, "panel", "Down: the error panel again (still shown)")
    t_eq(p.index, 1, "on Switch Server, where it was")
    sp_key("OK")
    t_eq(m.search.action, { id: "switch" }, "OK: Switch Server's action")
end sub

sub t_sp_search_dismissed()
    sp_searchPanel()
    m.search.callFunc("dismiss", {})
    t_eq(m.search.callFunc("probe", {}).panelShown, false, "the panel went while the bar had the focus")
    sp_key("down")
    t_eq(m.search.callFunc("probe", {}).focus, "keyboard", "Down: the keyboard (no panel to return to)")
    sp_key("right")
    t_eq(m.search.callFunc("probe", {}).focus, "keyboard", "Right: nothing to go to")
    sp_key("back")
    sp_key("down")
    t_eq(m.search.callFunc("probe", {}).focus, "keyboard", "Back, Down: the keyboard again")
end sub
