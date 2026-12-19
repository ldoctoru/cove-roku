' (review19 PR3) ShellNav (source/ShellNav.bs): the top bar's entries, the Up / Down / Back model between the bar,
' the avatar menu and the page, where the bar shows, the tab strip layout and the page inset under the bar

function sn_libs() as object
    return [{ id: "m1", title: "Movies", collectionType: "movies" }, { id: "t1", title: "Series", collectionType: "tvshows" }]
end function

function sn_entries(tokens as object) as object
    out = []
    labels = { search: "Search", favorites: "Favorites", nowplaying: "Now Playing", recent: "Recently Added", Lm1: "Movies", Lt1: "Series", Lz9: "Gone" }
    for each tk in tokens
        on = tk.left(1) <> "-"
        id = tk
        if not on then id = tk.mid(1)
        out.push({ id: id, label: labels[id], on: on, isLibrary: id.left(1) = "L", collectionType: "" })
    end for
    return out
end function

function sn_ids(items as object) as object
    out = []
    for each it in items
        out.push(it.id)
    end for
    return out
end function

sub test_bar_items_default_order()
    items = ShellNav_barItems(sn_entries(["search", "favorites", "nowplaying", "recent", "Lm1", "Lt1"]), sn_libs(), 0, 0, "Liviu")
    t_eq(sn_ids(items), ["search", "home", "favorites", "nowplaying", "recent", "lib:0", "lib:1", "profile"], "Search circle, Home, the list, the avatar")
    t_eq(items[0].kind, "search", "search is the circle")
    t_eq(items[1].kind, "tab", "Home is a tab")
    t_eq(items[1].label, "Home", "Home label")
    t_eq(items[5].label, "Movies", "a library by its name")
    t_eq(items[5].libId, "m1", "with its id")
    t_eq(items[7].kind, "avatar", "the avatar last")
    t_eq(items[7].initial, "L", "the profile's initial")
    t_eq(items[7].label, "Liviu", "the profile's name")
end sub

sub test_bar_items_keep_user_order_and_hidden()
    items = ShellNav_barItems(sn_entries(["Lt1", "-favorites", "nowplaying", "-search", "Lm1", "-recent"]), sn_libs(), 0, 0, "ana")
    t_eq(sn_ids(items), ["home", "lib:1", "nowplaying", "lib:0", "profile"], "the user's order; hidden entries and a hidden Search left out")
    t_eq(items[4].initial, "A", "initial upper case")
    onlyHome = ShellNav_barItems(sn_entries(["-search", "-favorites", "-nowplaying", "-recent", "-Lm1", "-Lt1"]), sn_libs(), 0, 0, "")
    t_eq(sn_ids(onlyHome), ["home", "profile"], "everything hidden: Home and the avatar stay")
    t_eq(onlyHome[1].label, "Profiles", "no name: Profiles")
    t_eq(onlyHome[1].initial, "?", "no name: a question mark")
end sub

sub test_bar_items_empty_and_unknown_libraries()
    items = ShellNav_barItems(sn_entries(["search", "favorites", "Lm1", "Lz9"]), [], 0, 0, "Liviu")
    t_eq(sn_ids(items), ["search", "home", "favorites", "profile"], "no libraries yet: library entries wait")
    items = ShellNav_barItems(sn_entries(["Lz9", "Lt1"]), sn_libs(), 0, 0, "Liviu")
    t_eq(sn_ids(items), ["home", "lib:1", "profile"], "a library the server doesn't list is skipped")
    items = ShellNav_barItems(invalid, invalid, 0, 0, "Liviu")
    t_eq(sn_ids(items), ["home", "profile"], "nothing read yet")
end sub

sub test_bar_items_counts()
    items = ShellNav_barItems(sn_entries(["nowplaying", "favorites"]), sn_libs(), 3, 2, "Liviu")
    t_eq(sn_ids(items), ["home", "new", "nowplaying", "favorites", "profile"], "New after Home while there are new episodes")
    t_eq(ShellNav_tabText(items[1]), "New  3", "New with its count")
    t_eq(ShellNav_tabText(items[2]), "Now Playing  2", "Now Playing with its count")
    t_eq(ShellNav_tabText(items[3]), "Favorites", "no count")
    t_eq(ShellNav_tabText({ label: "X", badge: 0 }), "X", "zero: no count")
end sub

sub test_scene_key_model()
    ' content -> bar
    t_eq(ShellNav_sceneKey("up", "content", true), "bar", "Up from the page's first row: the bar")
    t_eq(ShellNav_sceneKey("back", "content", true), "bar", "Back in the page: the bar")
    t_eq(ShellNav_sceneKey("down", "content", true), "", "Down is the page's")
    t_eq(ShellNav_sceneKey("left", "content", true), "", "Left is the page's")
    ' a page without the bar (details, player, Settings, dialogs): MainScene's usual Back
    t_eq(ShellNav_sceneKey("back", "content", false), "", "no bar: Back as before")
    t_eq(ShellNav_sceneKey("up", "content", false), "", "no bar: Up not used")
    ' bar
    t_eq(ShellNav_sceneKey("down", "bar", true), "content", "Down from the bar: the page")
    t_eq(ShellNav_sceneKey("back", "bar", true), "exit", "Back on the bar: the app's exit")
    t_eq(ShellNav_sceneKey("up", "bar", true), "keep", "Up on the bar: nothing")
    t_eq(ShellNav_sceneKey("play", "bar", true), "keep", "other keys swallowed on the bar")
    ' avatar menu
    t_eq(ShellNav_sceneKey("back", "menu", true), "closeMenu", "Back closes the avatar menu")
    t_eq(ShellNav_sceneKey("left", "menu", true), "keep", "other keys stay in the menu")
end sub

sub test_root_key_golden()
    ' Launch and resume start on Home. shell-pages.brs checks Down to Play, then Continue Watching.
    cases = [
        ["down","bar","home","home","content"],
        ["up","bar","home","home","keep"],
        ["play","bar","home","home","keep"],
        ["up","content","recent","recent","bar"],
        ["back","bar","recent","recent","home"],
        ["OK","bar","home","search","push"],
        ["OK","bar","home","home","content"],
        ["back","bar","home","home","exit"],
        ["back","bar","home","search","home"],
        ["back","bar","recent","home","home"],
        ["OK","bar","recent","search","push"],
        ["OK","bar","recent","recent","content"],
        ["OK","bar","recent","home","home"],
        ["options","bar","home","home","keep"],
        ["up","hero","home","home","bar"],
        ["down","hero","home","home",""],
        ["up","rows","home","home","bar"],
        ["down","rows","home","home",""]
    ]
    for each c in cases
        t_eq(ShellNav_sceneKey(c[0], c[1], true, c[2], c[3]), c[4], c.join(" "))
    end for
    t_ok(not ShellNav_previewReady(1,1,249), "before dwell")
    t_ok(ShellNav_previewReady(1,1,250), "settled")
    t_ok(not ShellNav_previewReady(1,2,250), "cancelled generation")
    t_eq(ShellNav_avatarBounds(false), {x:1686,y:3,size:58,ring:0}, "avatar")
    t_eq(ShellNav_avatarBounds(true), {x:1684,y:2,size:60,ring:3}, "focus ring")
    t_eq(ShellNav_dimPlan(0.85,true), {values:[0.85,0.7],duration:0.2}, "dim")
    t_eq(ShellNav_dimPlan(0.76,false), {values:[0.76,1.0],duration:0.2}, "reverse")
    t_eq(ShellNav_stripLayout([58,1260],8,1344,true).x0, 18, "last tab fully visible at tight fit")
    t_eq(ShellNav_stripLayout([58,1300],8,1344,true).x0, 0, "overflow scrolls from the left")
    t_eq(ShellNav_stripLayout([58,120,180],8,1344,true).x0, 518, "text centred")
end sub

sub test_bar_shown()
    t_ok(ShellNav_barShown(1, true, false, false), "Home alone")
    t_ok(ShellNav_barShown(2, false, true, false), "a page opened from the bar")
    t_ok(not ShellNav_barShown(2, false, false, false), "a page opened from Home's content (See All, a library tile)")
    t_ok(not ShellNav_barShown(3, false, false, false), "details over a tab page (shown only when summoned)")
    t_ok(not ShellNav_barShown(3, false, true, false), "a tab page can only sit right over Home")
    t_ok(not ShellNav_barShown(1, true, false, true), "a picker open on Home")
    t_ok(not ShellNav_barShown(0, false, false, false), "empty stack")
end sub

sub test_avatar_menu_items()
    items = ShellNav_avatarMenuItems()
    t_eq(sn_ids(items), ["settings", "profile", "switch", "signout"], "only what Cove has (no History, no Watch Party)")
    t_eq(items[0].label, "Settings", "Settings")
    t_eq(items[1].label, "Switch Profile", "Switch Profile")
    t_eq(items[2].label, "Switch Server", "Switch Server")
    t_eq(items[3].label, "Sign Out", "Sign Out")
    t_eq(items[3].danger, true, "Sign Out marked")
end sub

sub test_strip_layout()
    s = ShellNav_stripLayout([100, 200, 50], 8, 1000)
    t_eq(s.xs, [0, 108, 316], "8 apart")
    t_eq(s.total, 366, "total")
    t_eq(s.x0, 317, "centred while it fits")
    s = ShellNav_stripLayout([600, 600], 8, 1000)
    t_eq(s.x0, 0, "too wide: from the left, the bar scrolls")
    s = ShellNav_stripLayout([], 8, 1000)
    t_eq(s.total, 0, "empty")
    t_eq(s.x0, 500, "empty centred")
end sub

sub test_page_inset_clears_the_bar()
    mono = Theme_mono()
    t_eq(ShellNav_barBottom(), mono.bar.top + mono.bar.height, "the bar's bottom edge")
    t_eq(ShellNav_barBottom(), 120, "56 + 64")
    ' the tab pages' own headers start at y 34 (library / See All) to 64 (Now Playing)
    t_ok(34 + ShellNav_pageInset() >= ShellNav_barBottom() + 8, "a page header clears the bar")
    t_ok(ShellNav_pageInset() <= 128, "and doesn't push the page further than needed")
end sub
