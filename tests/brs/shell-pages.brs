' (review19 PR3 round 1) Real page key handlers under the top bar, run by tests/scripts/shell-pages.test.js: a
' ShellTestScene (MainScene's deployed shell routing, the real UiTopBar) with Home, library / Recently Added, New and
' Search pages whose deployed onKeyEvent and focus handlers run in their own components. Keys go through
' _brs_.triggerKeyEvent: the focused node's onKeyEvent, then up its ancestors (the page, then the scene), as on the
' device. Each case also runs the same page outside the shell (opened from a page's content, not from the bar), where
' Up keeps its local step.
sub Main()
    t_begin("shell-pages")
    t_case("home_first_row_up_reaches_the_hero_then_the_bar")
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
    t_case("home_hero_drawn_unfocused_while_the_bar_has_the_focus")
    t_sp_home_paint()
    t_case("library_pills_drawn_unfocused_while_the_bar_has_the_focus")
    t_sp_library_paint()
    t_case("new_mark_all_drawn_unfocused_while_the_bar_has_the_focus")
    t_sp_notices_paint()
    t_case("library_long_name_pills_clipped_beside_the_count")
    t_sp_library_strip()
    t_case("library_tabs_recommended_browse_collections_one_cue")
    t_sp_library_seg()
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

' From the page to the bar and onto an entry, then OK (Home's first row: Up to its hero, then Up to the bar)
sub sp_open(id as string)
    for n = 0 to 2
        sp_key("up")
        if sp_onBar() then exit for
    end for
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
    p = m.home.callFunc("probe", {})
    t_ok(not sp_onBar(), "Up from the first row: not the bar yet")
    t_eq(p.focus, "hero", "Up from the first row: the hero")
    t_eq(p.state, "hero", "Home on its hero")
    t_eq(p.lit, "title", "the hero's default focus stop, the banner title, drawn focused (one cue)")
    t_eq(m.topBar.focused, false, "the bar drawn unfocused meanwhile")
    sp_key("up")
    t_ok(sp_onBar(), "then Up: the bar")
    t_eq(m.topBar.cursor, "home", "on the current tab, Home")
    t_eq(m.home.callFunc("probe", {}).lit, "", "no hero cue while the bar has the focus")
    sp_key("down")
    p = m.home.callFunc("probe", {})
    t_eq(p.focus, "hero", "Down from the bar: the hero")
    t_eq(p.lit, "title", "on its banner title")
    t_ok(not sp_onBar(), "the bar left")
    sp_key("down")
    t_eq(m.home.callFunc("probe", {}).focus, "rows", "Down from the hero: the first row")
    sp_key("up")
    sp_key("up")
    sp_key("OK")
    t_eq(m.home.callFunc("probe", {}).focus, "hero", "OK on the current tab: the last focused item (the hero)")
    sp_key("OK")
    t_eq(m.home.callFunc("probe", {}).used.peek(), "hero button -1", "OK on the hero uses its focus stop (review19 PR4: the title)")
    sp_key("up")
    sp_key("options")
    p = m.home.callFunc("probe", {})
    t_eq(p.focus, "hero", "* on the bar: the hero")
    t_ok(not sp_onBar(), "the bar left")
    sp_key("down")
    sp_key("back")
    t_ok(sp_onBar(), "Back from the rows: the bar")
    spoken = m.home.callFunc("probe", {}).spoken
    sp_key("down")
    p = m.home.callFunc("probe", {})
    t_eq(p.focus, "hero", "with a banner, Down after Back from the rows: the hero")
    t_eq(p.state, "hero", "Down after Back: Home on its hero")
    t_eq(p.lit, "title", "Down after Back: on the banner title, drawn focused (one cue)")
    t_eq(p.spoken - spoken, 1, "Down after Back: the hero said once")
    t_ok(not sp_onBar(), "Down after Back: the bar left")
    t_eq(m.topBar.focused, false, "Down after Back: the bar drawn unfocused")
    sp_key("down")
    t_eq(m.home.callFunc("probe", {}).focus, "rows", "then Down: the first row")
    ' (OK on the current tab after Back from the rows: the page where its focus was, as before)
    sp_key("back")
    sp_key("OK")
    t_eq(m.home.callFunc("probe", {}).focus, "rows", "Back, OK on the current tab: the rows, where the focus was")
    t_eq(sp_kinds(), "home", "nothing opened or closed")
    ' (Home without a banner: Up from the first row reaches the bar in one press, Down returns to the rows)
    sp_scene(true, 0)
    m.home.callFunc("prime", { state: "rows", noHero: true })
    sp_key("up")
    t_ok(sp_onBar(), "no banner: Up from the first row, the bar")
    t_eq(m.home.callFunc("probe", {}).state, "rows", "no banner: Home stays on its rows")
    sp_key("down")
    t_eq(m.home.callFunc("probe", {}).focus, "rows", "no banner: Down, the rows")
    sp_key("back")
    t_ok(sp_onBar(), "no banner: Back from the rows, the bar")
    sp_key("down")
    p = m.home.callFunc("probe", {})
    t_eq(p.focus, "rows", "no banner: Down after Back, the rows")
    t_eq(p.state, "rows", "no banner: Down after Back, still the rows")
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

' (review19 PR5) The parts under the bar: the tabs (Movies, Series), the buttons, the Browse grid whose focused row
' (the lifted card and its two-line caption) ends inside action-safe
sub sp_checkLayout(page as object, what as string)
    p = page.callFunc("probe", {})
    t_eq(p.translation, [0, 0], what + ": the page itself not moved")
    t_eq(p.bdTranslation, [0, 0], what + ": the backdrop and shade not moved")
    t_eq([p.shadeW, p.shadeH], [1920, 1080], what + ": the shade full screen")
    t_eq(p.header, false, what + ": no header of its own under the bar")
    top = p.barY
    if p.hasSeg
        top = p.segY
        t_eq(p.segX, 80, what + ": the tabs 80 px in")
        t_ok(p.segY + 56 <= p.barY, what + ": the tabs above the buttons")
    end if
    t_ok(top >= ShellNav_barBottom(), what + ": under the bar (y " + Util_toText(top) + ")")
    t_ok(p.barY + 56 <= p.gridY + BrowseLook_tilePadTop() - Theme_monoLift(390), what + ": the buttons above the first row's lifted card")
    t_eq(p.info[1], p.barY, what + ": the count on the buttons' row")
    t_ok(p.infoRight <= 1824, what + ": the count inside the right margin")
    t_eq([p.gridX, p.tileW, p.tileH], [60, 300, 490], what + ": Browse tiles, the first card 80 px in")
    t_ok(p.gridY + p.tileH <= 1026, what + ": the focused row's caption ends at " + Util_toText(p.gridY + p.tileH) + " (action-safe 1026)")
    t_eq(p.gridY, LibGrid_layout(true, p.hasSeg).gridY, what + ": as LibGrid.layout says")
    t_eq([p.skeletonY, p.stepY], [p.gridY + BrowseLook_tilePadTop(), p.tileH], what + ": the loading cards follow the grid")
end sub

sub t_sp_library()
    sp_scene(true, 0)
    ' (first: the first pill as the real renderer draws them; (review19 PR5) the tabs have their own row above the
    ' buttons, so a movie library's first button is Shuffle; Recently Added has no tabs or Shuffle)
    for each tab in [{ id: "lib:0", page: m.lib, what: "Movies", first: "shuffle", seg: true }, { id: "recent", page: m.recent, what: "Recently Added", first: "sort", seg: false }]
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
        ' (review19 PR5) Down from the bar: Movies / Series its tabs (then the buttons, then the grid, where it was);
        ' a library without tabs the last focused item
        sp_key("down")
        sp_downToGrid(tab, "grid", what + ", Down after Up")
        sp_key("options")
        p = tab.page.callFunc("probe", {})
        t_eq(p.focus, "pills", what + ": * reaches the pills")
        t_eq(p.inBar, true, what + ": the pills active")
        sp_key("OK")
        t_eq(tab.page.callFunc("probe", {}).used.peek(), tab.first, what + ": OK uses the pill")
        sp_key("up")
        t_ok(sp_onBar(), what + ": Up from the pills: the bar in one press, tabs or not")
        sp_key("down")
        sp_downToGrid(tab, "pills", what + ", Down after Up from the pills")
        sp_key("back")
        t_ok(sp_onBar(), what + ": Back from the grid: the bar")
        sp_key("down")
        sp_downToGrid(tab, "grid", what + ", Down after Back")
        sp_checkLayout(tab.page, what + " (after the keys)")
    end for
end sub

' Just after Down from the bar: with tabs, the tabs, then Down the buttons, then Down the grid on its card; without,
' the last focused item (last: "grid" or "pills"), then on Down to the grid
sub sp_downToGrid(tab as object, last as string, what as string)
    if tab.seg
        t_eq(tab.page.callFunc("probe", {}).focus, "seg", what + ": the tabs")
        t_eq(tab.page.callFunc("probe", {}).segFocused, true, what + ": the tabs' cursor drawn")
        sp_key("down")
        t_eq(tab.page.callFunc("probe", {}).focus, "pills", what + ", Down: the buttons")
        sp_key("down")
    else
        t_eq(tab.page.callFunc("probe", {}).focus, last, what + ": the last focused item")
        if last = "pills" then sp_key("down")
    end if
    t_eq(tab.page.callFunc("probe", {}).focus, "grid", what + ": the grid")
end sub

sub t_sp_library_local()
    sp_scene(true, 0)
    m.scene.callFunc("pushPage", m.lib)
    p = m.lib.callFunc("probe", {})
    t_eq(m.lib.inShell, false, "a library opened from Home's content: not in the shell")
    t_eq(p.translation, [0, 0], "full screen")
    t_eq(p.header, true, "its own header")
    full = LibGrid_layout(false, true)
    t_eq([p.segY, p.barY, p.gridY, p.tileH], [full.segY, full.barY, full.gridY, 490], "the full-screen layout under its header")
    t_eq(m.topBar.visible, false, "no bar over it")
    sp_key("up")
    p = m.lib.callFunc("probe", {})
    t_eq(p.focus, "pills", "Up from the first row: the pills (the local step)")
    sp_key("up")
    t_eq(m.lib.callFunc("probe", {}).focus, "seg", "Up on the pills: the tabs")
    sp_key("up")
    t_eq(m.lib.callFunc("probe", {}).focus, "seg", "Up on the tabs: nothing above")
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

' ---------------------------------------------------------------- (round 3) drawn focus follows the actual focus

' The ids of the pills drawn focused (solid white with dark content), as the real renderer painted them
' (review19 PR5) The pills drawn focused: the white capsule with the black label (the monochrome buttons)
function sp_litPills(page as object) as string
    lit = []
    for each p in page.callFunc("probe", {}).pills
        if p.uri = UiKit_capsule(56, "focus") and p.color = Theme_mono().chrome.onFocus then lit.push(p.id)
    end for
    return lit.join(",")
end function

sub t_sp_home_paint()
    sp_scene(true, 0)
    m.home.callFunc("prime", { state: "rows" })
    sp_key("up")
    sp_key("up")
    t_ok(sp_onBar(), "Up, Up from the first row: the bar")
    sp_key("options")
    p = m.home.callFunc("probe", {})
    t_eq(p.focus, "hero", "* on the bar: the hero")
    ' (review19 PR4) the banner title first, then Play, then +
    t_eq(p.lit, "title", "the hero: the banner title drawn focused (one cue)")
    sp_key("right")
    t_eq(m.home.callFunc("probe", {}).lit, "btnPlay", "Right: Play drawn focused")
    sp_key("right")
    t_eq(m.home.callFunc("probe", {}).lit, "btnFav", "Right: + drawn focused")
    for each way in ["up", "back"]
        sp_key(way)
        t_ok(sp_onBar(), way + " from the hero: the bar")
        t_eq(m.topBar.callFunc("paintState").focusId, "home", way + ": the bar shows the focus on Home")
        p = m.home.callFunc("probe", {})
        t_eq(p.lit, "", way + ": no hero button drawn focused while the bar has the focus")
        t_eq(p.playRest, UiKit_pillPaint(false, false, true, "hero").fill, way + ": Play back to its resting fill")
        sp_key("down")
        p = m.home.callFunc("probe", {})
        t_eq(p.focus, "hero", way + ", Down: the hero")
        t_eq(p.lit, "btnFav", way + ", Down: + drawn focused again (the same button)")
    end for
end sub

sub t_sp_library_paint()
    sp_scene(true, 0)
    sp_open("lib:0")
    t_eq(sp_litPills(m.lib), "", "the grid focused: no pill drawn focused")
    t_eq(m.lib.callFunc("probe", {}).segFocused, false, "nor the tabs")
    sp_key("options")
    t_eq(sp_litPills(m.lib), "shuffle", "*: the first pill drawn focused")
    sp_key("right")
    t_eq(sp_litPills(m.lib), "sort", "Right: Sort drawn focused")
    for each way in ["up", "back"]
        sp_key(way)
        t_ok(sp_onBar(), way + " from the pills: the bar")
        t_eq(m.topBar.callFunc("paintState").focusId, "lib:0", way + ": the bar shows the focus on the library's tab")
        t_eq(sp_litPills(m.lib), "", way + ": no pill drawn focused while the bar has the focus")
        t_eq(m.lib.callFunc("probe", {}).segFocused, false, way + ": nor the tabs")
        sp_key("down")
        p = m.lib.callFunc("probe", {})
        t_eq(p.focus, "seg", way + ", Down: the tabs")
        t_eq(p.segFocused, true, way + ", Down: the tabs' white cursor drawn")
        t_eq(sp_litPills(m.lib), "", way + ", Down: no pill drawn focused (one cue)")
        sp_key("up")
        t_ok(sp_onBar(), way + ", Up from the tabs: the bar")
        t_eq(m.lib.callFunc("probe", {}).segFocused, false, way + ": the tabs drawn unfocused while the bar has the focus")
        sp_key("down")
        sp_key("down")
        t_eq(m.lib.callFunc("probe", {}).focus, "pills", way + ", Down, Down: the pills")
        t_eq(sp_litPills(m.lib), "sort", way + ": Sort drawn focused again (the same pill)")
        t_eq(m.lib.callFunc("probe", {}).segFocused, false, way + ": the tabs unfocused")
    end for
    t_eq(m.lib.callFunc("probe", {}).segFocused, false, "the tabs unfocused")
    sp_key("down")
    t_eq(m.lib.callFunc("probe", {}).focus, "grid", "Down: the grid")
    t_eq(sp_litPills(m.lib), "", "Down to the grid: no pill drawn focused")
end sub

sub t_sp_notices_paint()
    sp_scene(true, 2)
    sp_open("new")
    t_eq(m.notices.callFunc("probe", {}).readAllFocused, false, "the rows focused: Mark All as Read drawn unfocused")
    sp_key("options")
    t_eq(m.notices.callFunc("probe", {}).readAllFocused, true, "*: Mark All as Read drawn focused")
    for each way in ["up", "back"]
        sp_key(way)
        t_ok(sp_onBar(), way + " from Mark All as Read: the bar")
        t_eq(m.topBar.callFunc("paintState").focusId, "new", way + ": the bar shows the focus on New")
        t_eq(m.notices.callFunc("probe", {}).readAllFocused, false, way + ": Mark All as Read drawn unfocused while the bar has the focus")
        sp_key("down")
        p = m.notices.callFunc("probe", {})
        t_eq(p.focus, "markAll", way + ", Down: Mark All as Read")
        t_eq(p.readAllFocused, true, way + ", Down: drawn focused again")
    end for
end sub

' The pills' viewport: from the pills' left inset, the capsule's height, ending before the count's range
sub sp_checkStrip(p as object, what as string)
    t_eq(p.clip.count(), 4, what + ": the pills' group has a clipping rectangle")
    t_ok(p.clip[2] > 0 and p.clip[1] <= -6 and p.clip[1] + p.clip[3] >= 62, what + ": the viewport holds the 56 px pills (" + formatJson(p.clip) + ")")
    t_eq(p.viewLeft, 80, what + ": the viewport starts at the side inset")
    t_ok(p.viewRight <= p.info[0], what + ": the viewport ends at x " + Util_toText(p.viewRight) + ", before the count from x " + Util_toText(p.info[0]))
end sub

' The focused pill drawn whole inside the viewport
sub sp_checkLit(p as object, id as string, what as string)
    for each pill in p.pills
        if pill.id = id then t_ok(pill.x >= p.viewLeft and pill.x + pill.w <= p.viewRight, what + ": " + id + " (x " + Util_toText(pill.x) + " to " + Util_toText(pill.x + pill.w) + ") inside the viewport")
    end for
end sub

sub t_sp_library_strip()
    sp_scene(true, 0)
    long = "The Complete Archive of Restored Feature Films, Director's Cuts and Festival Premieres 1920-2020"
    m.lib.library = { id: "m1", title: long, collectionType: "movies" }
    sp_open("lib:0")
    p = m.lib.callFunc("probe", {})
    t_eq(p.focus, "grid", "the grid focused")
    t_eq(p.infoText, "412 movies", "the count, in the library's own word")
    t_eq([p.info[0], p.infoRight], [1424, 1824], "the count right-aligned in x 1424 to 1824")
    ids = []
    for each pill in p.pills
        ids.push(pill.id)
    end for
    ' (review19 PR5) the long name is the top bar's tab only: the tabs row says Recommended / Browse / Collections
    t_eq(ids.join(","), "shuffle,sort,filters,more", "the buttons only (the tabs have their own row)")
    t_eq(p.segItems.join(","), "Recommended,Browse,Collections", "the tabs, not the long name")
    sp_checkStrip(p, "grid focused")
    sp_key("options")
    for i = 0 to ids.count() - 1
        p = m.lib.callFunc("probe", {})
        t_eq(sp_litPills(m.lib), ids[i], "pill " + Util_toText(i) + " drawn focused")
        sp_checkStrip(p, ids[i] + " focused")
        sp_checkLit(p, ids[i], ids[i] + " focused")
        if i < ids.count() - 1 then sp_key("right")
    end for
    sp_key("back")
    t_ok(sp_onBar(), "Back from the last pill: the bar")
    p = m.lib.callFunc("probe", {})
    sp_checkStrip(p, "the bar focused")
    sp_checkLit(p, "more", "the bar focused, the pills' place kept")
    sp_key("down")
    t_eq(m.lib.callFunc("probe", {}).focus, "seg", "Down: the tabs first")
    sp_key("down")
    p = m.lib.callFunc("probe", {})
    t_eq(sp_litPills(m.lib), "more", "Down, Down: the last pill drawn focused again")
    sp_checkLit(p, "more", "Down")
    sp_key("down")
    p = m.lib.callFunc("probe", {})
    t_eq(p.focus, "grid", "Down: the grid")
    sp_checkStrip(p, "the grid focused again")
    sp_checkLit(p, "shuffle", "the grid focused: the strip from its start")
end sub

' (review19 PR5) Movies' tabs under the bar: Up from the first row reaches the bar, Down from the bar the tabs; Left /
' Right move the white cursor (the only cue), OK on Recommended shows the shelves (no buttons, no grid, no rail), Down
' reaches the shelves, Up from the first shelf is the bar, Back the bar, Down the tabs again; * from the shelves the
' tabs; Browse again shows the grid kept as it was (no reload); Collections reachable
sub t_sp_library_seg()
    sp_scene(true, 0)
    sp_open("lib:0")
    p = m.lib.callFunc("probe", {})
    t_eq(p.view, "grid", "Browse at first")
    t_eq(p.segIndex, 1, "Browse selected")
    t_ok(p.railShown, "the alphabet rail beside the Name-sorted grid")
    sp_key("up")
    t_ok(sp_onBar(), "Up from the first row: the bar")
    sp_key("down")
    p = m.lib.callFunc("probe", {})
    t_eq(p.focus, "seg", "Down from the bar: the tabs")
    t_eq(p.segCursor, 1, "the cursor on Browse")
    sp_key("left")
    p = m.lib.callFunc("probe", {})
    t_eq(p.segCursor, 0, "Left: Recommended under the cursor")
    t_eq(p.segIndex, 1, "still Browse until OK")
    sp_key("left")
    t_eq(m.lib.callFunc("probe", {}).focus, "seg", "Left at the first tab: stays")
    sp_key("OK")
    p = m.lib.callFunc("probe", {})
    t_eq(p.view, "recommended", "OK: Recommended")
    t_eq(p.segIndex, 0, "selected")
    t_eq(p.shelvesLoads, 1, "the shelves asked for")
    t_eq(p.gridVisible, false, "the grid hidden")
    t_eq(p.barVisible, false, "no buttons on Recommended")
    t_eq(p.railShown, false, "no rail")
    t_eq(p.infoShown, false, "no count")
    t_eq(p.shelvesVisible, true, "the shelves shown")
    t_eq(p.shelvesY, LibGrid_layout(true, true).shelvesY, "where the buttons were")
    sp_key("down")
    t_eq(m.lib.callFunc("probe", {}).focus, "shelves", "Down: the shelves")
    t_eq(m.lib.callFunc("probe", {}).segFocused, false, "the tabs unfocused (one cue)")
    sp_key("up")
    t_ok(sp_onBar(), "Up from the first shelf: the bar")
    sp_key("down")
    t_eq(m.lib.callFunc("probe", {}).focus, "seg", "Down from the bar: the tabs")
    t_eq(m.lib.callFunc("probe", {}).segIndex, 0, "Recommended still selected")
    sp_key("down")
    t_eq(m.lib.callFunc("probe", {}).focus, "shelves", "Down: the shelves again")
    sp_key("back")
    t_ok(sp_onBar(), "Back from the shelves: the bar")
    sp_key("down")
    sp_key("down")
    t_eq(m.lib.callFunc("probe", {}).focus, "shelves", "Down, Down: the shelves")
    sp_key("options")
    t_eq(m.lib.callFunc("probe", {}).focus, "seg", "* on the shelves: the tabs")
    sp_key("right")
    sp_key("OK")
    p = m.lib.callFunc("probe", {})
    t_eq(p.view, "grid", "OK on Browse: the grid")
    t_eq(p.gridVisible, true, "shown")
    t_eq(p.barVisible, true, "the buttons back")
    t_eq(p.reloads, 0, "the grid kept as it was (no reload)")
    sp_key("right")
    sp_key("OK")
    p = m.lib.callFunc("probe", {})
    t_eq(p.segIndex, 2, "Collections")
    t_eq(p.reloads, 1, "its grid loaded")
    t_eq(p.railShown, true, "the rail on a Name-sorted Collections grid")
    sp_key("down")
    t_eq(m.lib.callFunc("probe", {}).focus, "pills", "Down from the tabs: the buttons")
    sp_key("up")
    t_ok(sp_onBar(), "Up from the buttons: the bar directly (tabs skipped)")
    sp_key("down")
    t_eq(m.lib.callFunc("probe", {}).segIndex, 2, "Down: the tabs, Collections still selected")
    sp_key("down")
    sp_key("back")
    t_ok(sp_onBar(), "Back from the buttons: the bar (the scene's; Back there leaves as before)")
end sub
