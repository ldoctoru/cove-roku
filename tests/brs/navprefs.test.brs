' NavPrefs (source/NavPrefs.bs): the top bar / sidebar lists, the library Home row and the v1.5 migration
function n_libs() as object
    return [{ id: "m1", title: "Movies", collectionType: "movies" }, { id: "t1", title: "Shows", collectionType: "tvshows" }]
end function

' each case starts from an empty registry (the cases of one file share it)
sub n_clear()
    sec = createObject("roRegistrySection", "Cove")
    for each k in sec.getKeyList()
        sec.delete(k)
    end for
end sub

function n_ids(list as object) as object
    out = []
    for each e in list
        if e.on then out.push(e.id) else out.push("-" + e.id)
    end for
    return out
end function

sub test_places_and_defaults()
    n_clear()
    ' (review19 PR3) the top bar is the only menu: one list
    t_eq(NavPrefs_places(), ["top"], "places")
    list = NavPrefs_entries("side", n_libs())
    t_eq(n_ids(list), ["search", "favorites", "nowplaying", "recent", "Lm1", "Lt1"], "everything on by default")
    t_eq(list[4].label, "Movies", "library label")
    t_ok(list[4].isLibrary and list[4].collectionType = "movies", "library kind")
    t_ok(not list[0].isLibrary, "page")
    t_eq(Util_readText("navside"), "", "reading writes nothing")
end sub

sub test_migration_from_old_switches()
    n_clear()
    ' before v1.5: Favorites hidden, Shows hidden from the sidebar
    Prefs_setFlag("showFavorites", false)
    Prefs_setLibrary("t1", "nav", false)
    for each place in NavPrefs_places()
        t_eq(n_ids(NavPrefs_entries(place, n_libs())), ["search", "-favorites", "nowplaying", "recent", "Lm1", "-Lt1"], place + ": as before")
    end for
    t_ok(not NavPrefs_isShown("top", "favorites", n_libs()), "isShown follows")
    t_ok(NavPrefs_isShown("top", "Lm1", n_libs()), "Movies shown")
    t_ok(not NavPrefs_isShown("top", "nope", n_libs()), "unknown id")
end sub

sub test_setShown_each_place_own()
    n_clear()
    libs = n_libs()
    NavPrefs_setShown("top", "recent", false, libs)
    t_ok(not NavPrefs_isShown("top", "recent", libs), "off in the top bar")
    t_ok(NavPrefs_isShown("side", "recent", libs), "still on in the sidebar")
    t_eq(Util_readText("navtop"), "search,favorites,nowplaying,-recent,Lm1,Lt1", "compact text")
    t_eq(Util_readText("navside"), "", "sidebar untouched")
    NavPrefs_setShown("top", "recent", true, libs)
    t_eq(Util_readText("navtop"), "", "back to the default: key deleted")
    NavPrefs_setShown("top", "nope", false, libs)
    t_eq(Util_readText("navtop"), "", "unknown id writes nothing")
end sub

sub test_moveEntry()
    n_clear()
    libs = n_libs()
    t_ok(not NavPrefs_moveEntry("side", "search", -1, libs), "first can't go up")
    t_ok(not NavPrefs_moveEntry("side", "Lt1", 1, libs), "last can't go down")
    t_ok(not NavPrefs_moveEntry("side", "nope", 1, libs), "unknown id")
    t_ok(not NavPrefs_moveEntry("side", "recent", 2, libs), "one step only")
    t_ok(NavPrefs_moveEntry("side", "Lt1", -1, libs), "moved up")
    t_ok(NavPrefs_moveEntry("side", "search", 1, libs), "moved down")
    t_eq(n_ids(NavPrefs_entries("side", libs)), ["favorites", "search", "nowplaying", "recent", "Lt1", "Lm1"], "new order")
    ' (review19 PR3) an upgraded sidebar user's bar takes that list (once, migrateLegacy)
    t_eq(n_ids(NavPrefs_entries("top", libs)), ["favorites", "search", "nowplaying", "recent", "Lt1", "Lm1"], "sidebar user: the bar takes the sidebar's list")
    t_eq(Util_readText("navside"), "", "moved, not copied")
end sub

sub test_library_added_and_removed()
    n_clear()
    libs = n_libs()
    NavPrefs_setShown("side", "Lm1", false, libs)
    NavPrefs_moveEntry("side", "recent", 1, libs)
    ' (search, favorites, nowplaying, -Lm1, recent, Lt1)
    ' a new library on the server: after the last library, on
    more = [{ id: "m1", title: "Movies" }, { id: "t1", title: "Shows" }, { id: "k1", title: "Kids", collectionType: "movies" }]
    t_eq(n_ids(NavPrefs_entries("side", more)), ["search", "favorites", "nowplaying", "-Lm1", "recent", "Lt1", "Lk1"], "new library at the end of the libraries")
    ' Movies gone (another server / profile): not listed, but its place and switch come back with it
    fewer = [{ id: "t1", title: "Shows" }]
    t_eq(n_ids(NavPrefs_entries("side", fewer)), ["search", "favorites", "nowplaying", "recent", "Lt1"], "missing library not listed")
    NavPrefs_setShown("side", "favorites", false, fewer)
    t_eq(Util_readText("navside"), "search,-favorites,nowplaying,-Lm1,recent,Lt1", "missing library kept in the text")
    t_eq(n_ids(NavPrefs_entries("side", libs)), ["search", "-favorites", "nowplaying", "-Lm1", "recent", "Lt1"], "back with its switch")
    ' no libraries known yet (Settings before Home loaded): nothing is lost either
    t_ok(NavPrefs_moveEntry("side", "nowplaying", -1, []), "move without libraries")
    t_eq(Util_readText("navside"), "search,nowplaying,-favorites,-Lm1,recent,Lt1", "libraries kept")
end sub

sub test_unknown_libraries_bounded()
    n_clear()
    toks = []
    for i = 1 to 30
        toks.push("Lold" + i.toStr())
    end for
    ' (a top bar user's saved list)
    Util_writeText("navStyle", "topbar")
    Util_writeText("navtop", Util_join(toks, ","))
    NavPrefs_setShown("top", "search", false, n_libs())
    saved = Util_readText("navtop").split(",")
    unknown = 0
    for each tk in saved
        if tk.left(4) = "Lold" then unknown = unknown + 1
    end for
    t_eq(unknown, NavPrefs_keepUnknown(), "at most keepUnknown missing libraries")
    t_eq(saved[0], "Lold7", "the first ones dropped")
    t_ok(not NavPrefs_isShown("top", "search", n_libs()), "the change itself saved")
end sub

sub test_saved_text_is_robust()
    n_clear()
    Util_writeText("navside", ",recent,,-,search,recent,-Lt1,bogus")
    t_eq(n_ids(NavPrefs_entries("side", n_libs())), ["recent", "search", "-Lt1", "Lm1", "favorites", "nowplaying"], "empty, duplicate and unknown tokens skipped")
end sub

sub test_library_on_home_and_migration()
    n_clear()
    ' m1: in the sidebar, on Home; t1: hidden from the sidebar but home = true (had no row before v1.5);
    ' k1: hidden from the sidebar and off Home
    Prefs_setLibrary("t1", "nav", false)
    Prefs_setLibrary("k1", "nav", false)
    Prefs_setLibrary("k1", "home", false)
    t_ok(NavPrefs_libraryOnHome("m1"), "m1 on Home")
    t_ok(not NavPrefs_libraryOnHome("t1"), "t1: no row, as before the update")
    t_ok(not NavPrefs_libraryOnHome("k1"), "k1 off")
    libs = [{ id: "m1" }, { id: "t1" }, { id: "k1" }]
    t_eq(NavPrefs_migrateHome(libs), 2, "t1 and k1 migrated")
    t_eq(Prefs_library("t1").home, false, "t1 home written false")
    t_eq(NavPrefs_migrateHome(libs), 0, "only once")
    t_ok(not NavPrefs_libraryOnHome("t1"), "still no row")
    ' now the Home switch is independent of the sidebar
    NavPrefs_setLibraryOnHome("t1", true)
    t_ok(NavPrefs_libraryOnHome("t1"), "row on, library still hidden from the sidebar")
    t_eq(NavPrefs_migrateHome(libs), 0, "the migration doesn't undo it")
    t_ok(NavPrefs_libraryOnHome("t1"), "still on")
    t_eq(Prefs_library("t1").nav, false, "sidebar switch untouched")
    NavPrefs_setLibraryOnHome("m1", false)
    t_ok(not NavPrefs_libraryOnHome("m1"), "m1 off")
    t_ok(NavPrefs_isShown("side", "Lm1", [{ id: "m1", title: "Movies" }]), "m1 still in the sidebar")
end sub

sub test_fingerprint()
    n_clear()
    a = NavPrefs_fingerprint("s1")
    t_eq(NavPrefs_fingerprint("s1"), a, "stable")
    NavPrefs_setShown("top", "recent", false, n_libs())
    b = NavPrefs_fingerprint("s1")
    t_ok(a <> b, "a list change shows")
    NavPrefs_setLibraryOnHome("m1", false)
    c = NavPrefs_fingerprint("s1")
    t_ok(b <> c, "a Home row change shows")
    Util_writeText("navside", "recent,search")
    t_ok(NavPrefs_fingerprint("s1") <> c, "the legacy sidebar list shows (the bar may read it)")
end sub

' ---------------------------------------------------------------- (review19 PR3) the upgrade from the sidebar

' The stored keys as an upgraded install has them: one server ("srv1aaaa0000", tag "srv1aaaa") with profile A
' ("userAAAA1111", p "userAAAA") active and profile B; the lists per profile and server ("navtop:srv1aaaa@userAAAA"),
' the menu style per profile ("navStyle@userAAAA"), the moved mark per profile and server like the lists.
' Nothing written through NavPrefs.
function n_keys() as object
    return { style: "navStyle@userAAAA", top: "navtop:srv1aaaa@userAAAA", side: "navside:srv1aaaa@userAAAA", mark: "navtop:srv1aaaa.moved@userAAAA" }
end function

sub n_upgrade(style as dynamic, top as string, side as string)
    n_clear()
    Servers_saveAll([{ id: "srv1aaaa0000", name: "Home", url: "http://192.168.1.2:8096", type: "emby", cur: "userAAAA1111", users: [{ i: "userAAAA1111", n: "Liviu", t: "tok1" }, { i: "userBBBB2222", n: "Kids", t: "tok2" }] }])
    Servers_setActive("srv1aaaa0000")
    k = n_keys()
    sec = createObject("roRegistrySection", "Cove")
    if style <> invalid then sec.write(k.style, style)
    if top <> "" then sec.write(k.top, top)
    if side <> "" then sec.write(k.side, side)
    sec.flush()
end sub

' A new launch: the per-thread key lookup built again, the profile scope synced as main.bs does
sub n_relaunch()
    m.coveScopeKeys = invalid
    PrefScope_sync()
end sub

function n_raw(key as string) as dynamic
    sec = createObject("roRegistrySection", "Cove")
    if not sec.exists(key) then return invalid
    return sec.read(key)
end function

sub test_upgrade_keys_are_scoped()
    n_upgrade(invalid, "", "")
    k = n_keys()
    t_eq(PrefScope_current(), "userAAAA", "profile A active")
    t_eq(PrefScope_personalOf(NavPrefs_navKey("top")), k.top, "the bar's list: " + k.top)
    t_eq(PrefScope_personalOf(NavPrefs_navKey("side")), k.side, "the sidebar's list: " + k.side)
    t_eq(PrefScope_personalOf("navStyle"), k.style, "the menu style: " + k.style)
    t_eq(PrefScope_personalOf(NavPrefs_movedKey()), k.mark, "the moved mark: " + k.mark)
    t_eq(PrefScope_serverTagOfKey(NavPrefs_movedKey()), "srv1aaaa", "the mark is on the server")
end sub

' Both lists saved, the sidebar on screen (Menu Style Sidebar, unset = the old default, or any old value but
' exactly "topbar"): the sidebar's list, moved once; then an edit and a relaunch keep the edit
sub test_upgrade_sidebar_user_both_lists()
    libs = n_libs()
    k = n_keys()
    sideList = "Lt1,-favorites,search,nowplaying,recent,Lm1"
    for each style in ["sidebar", invalid, "", "weird", "TOPBAR ", "0"]
        what = "style " + chr(34) + Util_toText(style) + chr(34)
        n_upgrade(style, "recent,-search,favorites", sideList)
        t_eq(n_ids(NavPrefs_entries("top", libs)), ["Lt1", "-favorites", "search", "nowplaying", "recent", "Lm1"], what + ": the sidebar's list, not the top bar's")
        t_eq(n_raw(k.top), sideList, what + ": saved as the bar's list")
        t_eq(n_raw(k.side), invalid, what + ": the sidebar's list deleted")
        t_eq(n_raw(k.mark), "1", what + ": marked, so it moves once")
        t_eq(n_raw(k.style), style, what + ": the old style left as it was")
    end for
    ' read again: nothing moves (the bar's list is what was moved)
    t_eq(n_ids(NavPrefs_entries("top", libs))[0], "Lt1", "second read: the same")
    ' the user edits the bar's list after the update, then the app is launched again
    t_ok(NavPrefs_moveEntry("top", "Lm1", -1, libs), "edit: Movies one up")
    NavPrefs_setShown("top", "favorites", true, libs)
    edited = ["Lt1", "favorites", "search", "nowplaying", "Lm1", "recent"]
    t_eq(n_ids(NavPrefs_entries("top", libs)), edited, "the edit shows")
    n_relaunch()
    t_eq(n_ids(NavPrefs_entries("top", libs)), edited, "relaunch: the edit stays")
    t_eq(n_raw(k.top), Util_join(edited, ","), "saved in the profile's own key")
    t_eq(n_raw(k.side), invalid, "no sidebar list again")
end sub

' Both lists saved, the top bar on screen (Menu Style Top Bar): the top bar's list; the sidebar's goes
sub test_upgrade_topbar_user_both_lists()
    libs = n_libs()
    k = n_keys()
    n_upgrade("topbar", "recent,-search,favorites", "Lt1,-favorites,search,nowplaying,recent,Lm1")
    t_eq(n_ids(NavPrefs_entries("top", libs)), ["recent", "-search", "favorites", "nowplaying", "Lm1", "Lt1"], "the top bar's list, not the sidebar's")
    t_eq(n_raw(k.top), "recent,-search,favorites", "the bar's list unchanged")
    t_eq(n_raw(k.side), invalid, "the sidebar's list deleted")
    t_eq(n_raw(k.style), "topbar", "the style as it was")
    t_eq(n_raw(k.mark), "1", "marked")
    t_ok(NavPrefs_moveEntry("top", "search", -1, libs), "edit: Search first")
    edited = ["-search", "recent", "favorites", "nowplaying", "Lm1", "Lt1"]
    n_relaunch()
    t_eq(n_ids(NavPrefs_entries("top", libs)), edited, "relaunch: the edit stays")
    t_eq(n_raw(k.side), invalid, "no sidebar list again")
end sub

' The sidebar on screen with its default list (nothing saved for it), a top bar list saved before: the bar shows the
' default the sidebar showed; the first edit marks the style, so a relaunch keeps it
sub test_upgrade_sidebar_user_default_list()
    libs = n_libs()
    k = n_keys()
    n_upgrade("sidebar", "recent,-search,favorites", "")
    t_eq(n_ids(NavPrefs_entries("top", libs)), ["search", "favorites", "nowplaying", "recent", "Lm1", "Lt1"], "the default the sidebar showed")
    t_eq(n_raw(k.top), invalid, "the top bar's old list deleted")
    t_ok(NavPrefs_moveEntry("top", "recent", -1, libs), "edit: Recently Added one up")
    t_eq(n_raw(k.mark), "1", "the edit marks the list as moved")
    t_eq(n_raw(k.style), "sidebar", "the old style left as it was")
    n_relaunch()
    t_eq(n_ids(NavPrefs_entries("top", libs)), ["search", "favorites", "recent", "nowplaying", "Lm1", "Lt1"], "relaunch: the edit stays (not taken for an old list)")
    ' nothing saved at all (a new install): reading writes nothing
    n_upgrade(invalid, "", "")
    NavPrefs_entries("top", libs)
    t_eq(n_raw(k.style), invalid, "new install: no style written by a read")
    t_eq(n_raw(k.top), invalid, "nor a list")
end sub

' Lists from before per-profile settings (v1.5.x: shared keys, read by every profile without its own copy): each
' profile moves them for itself, the shared ones stay for the others
sub test_upgrade_shared_legacy_keys()
    libs = n_libs()
    n_upgrade(invalid, "", "")
    sec = createObject("roRegistrySection", "Cove")
    sec.write("navStyle", "sidebar")
    sec.write("navtop:srv1aaaa", "recent,search")
    sec.write("navside:srv1aaaa", "Lt1,search")
    sec.flush()
    t_eq(n_ids(NavPrefs_entries("top", libs))[0], "Lt1", "A: the shared sidebar list")
    t_eq(n_raw("navtop:srv1aaaa@userAAAA"), "Lt1,search", "A's own bar list")
    t_eq(n_raw("navside:srv1aaaa@userAAAA"), "", "A's sidebar list emptied (the shared one stays for B)")
    t_eq(n_raw("navside:srv1aaaa"), "Lt1,search", "shared sidebar list kept")
    Servers_useUser("srv1aaaa0000", "userBBBB2222")
    n_relaunch()
    t_eq(n_ids(NavPrefs_entries("top", libs))[0], "Lt1", "B: the same shared sidebar list")
    t_eq(n_raw("navtop:srv1aaaa.moved@userBBBB"), "1", "B marked")
    t_eq(n_raw("navStyle@userBBBB"), invalid, "B: no style written")
    t_eq(n_raw("navStyle"), "sidebar", "the shared style left as it was")
    Servers_useUser("srv1aaaa0000", "userAAAA1111")
    n_relaunch()
    t_eq(n_ids(NavPrefs_entries("top", libs))[0], "Lt1", "A again: its own list")
end sub

' The menu style is per profile, the lists per profile and server: one profile on two servers (B restored from
' A's backup keeps its user ids, so both read "navStyle@userAAAA"), the sidebar on screen, each server with a
' sidebar list and a different top bar list. Moving A's list must not decide B's: B takes its own sidebar list too
sub test_upgrade_sidebar_user_two_servers()
    libs = n_libs()
    n_clear()
    Servers_saveAll([{ id: "srv1aaaa0000", name: "A", url: "http://192.168.1.2:8096", type: "emby", cur: "userAAAA1111", users: [{ i: "userAAAA1111", n: "Liviu", t: "tok1" }] }, { id: "srv2bbbb0000", name: "B", url: "http://192.168.1.3:8096", type: "emby", cur: "userAAAA1111", users: [{ i: "userAAAA1111", n: "Liviu", t: "tok2" }] }])
    Servers_setActive("srv1aaaa0000")
    sideA = "Lt1,-favorites,search,nowplaying,recent,Lm1"
    sideB = "Lm1,-Lt1,recent,search"
    sec = createObject("roRegistrySection", "Cove")
    sec.write("navStyle@userAAAA", "sidebar")
    sec.write("navtop:srv1aaaa@userAAAA", "recent,-search,favorites")
    sec.write("navside:srv1aaaa@userAAAA", sideA)
    sec.write("navtop:srv2bbbb@userAAAA", "nowplaying,-recent")
    sec.write("navside:srv2bbbb@userAAAA", sideB)
    sec.flush()
    n_relaunch()
    listA = ["Lt1", "-favorites", "search", "nowplaying", "recent", "Lm1"]
    t_eq(n_ids(NavPrefs_entries("top", libs)), listA, "A: its sidebar list")
    t_eq(n_raw("navtop:srv1aaaa@userAAAA"), sideA, "A: saved as A's bar list")
    t_eq(n_raw("navside:srv1aaaa@userAAAA"), invalid, "A: A's sidebar list deleted")
    t_eq(n_raw("navside:srv2bbbb@userAAAA"), sideB, "A: B's sidebar list untouched")
    t_eq(n_raw("navtop:srv2bbbb@userAAAA"), "nowplaying,-recent", "A: B's bar list untouched")
    Servers_setActive("srv2bbbb0000")
    n_relaunch()
    listB = ["Lm1", "-Lt1", "recent", "search", "favorites", "nowplaying"]
    t_eq(n_ids(NavPrefs_entries("top", libs)), listB, "B: its own sidebar list, not its old bar list")
    t_eq(n_raw("navtop:srv2bbbb@userAAAA"), sideB, "B: saved as B's bar list")
    t_eq(n_raw("navside:srv2bbbb@userAAAA"), invalid, "B: B's sidebar list deleted")
    t_eq(n_raw("navStyle@userAAAA"), "sidebar", "the old style is never rewritten")
    ' an edit on B after the update, then a relaunch: the edit stays (the old style still says sidebar)
    t_ok(NavPrefs_moveEntry("top", "search", -1, libs), "B: edit, Search one up")
    editedB = ["Lm1", "-Lt1", "search", "recent", "favorites", "nowplaying"]
    n_relaunch()
    t_eq(n_ids(NavPrefs_entries("top", libs)), editedB, "B relaunch: the edit stays")
    ' back on A: its moved list, nothing moved again
    Servers_setActive("srv1aaaa0000")
    n_relaunch()
    t_eq(n_ids(NavPrefs_entries("top", libs)), listA, "A again: its list")
    t_eq(n_raw("navtop:srv1aaaa@userAAAA"), sideA, "A again: unchanged")
    Servers_setActive("srv2bbbb0000")
    n_relaunch()
    t_eq(n_ids(NavPrefs_entries("top", libs)), editedB, "B again: its edit")
end sub

sub test_no_sidebar_actions()
    ' Settings no longer offers the sidebar: Set All has no sidebar actions
    for each a in NavPrefs_setAllActions()
        t_ok(a.id.split(":")[1] <> "side", a.id + ": no sidebar action")
    end for
end sub

' (v1.5) Settings → Libraries → Set All Libraries
sub test_setAll_v15()
    n_clear()
    libs = n_libs()
    t_eq(NavPrefs_setAllActions().count(), 6, "six actions (review19 PR3: no sidebar)")
    t_eq(NavPrefs_setAllLibraries("hide:top", libs), 2, "two libraries")
    t_eq(n_ids(NavPrefs_entries("top", libs)), ["search", "favorites", "nowplaying", "recent", "-Lm1", "-Lt1"], "bar libraries off, pages kept")
    t_eq(NavPrefs_setAllLibraries("hide:side", libs), 0, "the sidebar is no place any more")
    NavPrefs_setAllLibraries("show:top", libs)
    t_eq(Util_readText("navtop"), "", "back to the default list: key deleted")
    NavPrefs_setAllLibraries("hide:home", libs)
    t_ok(not NavPrefs_libraryOnHome("m1") and not NavPrefs_libraryOnHome("t1"), "Home rows off")
    t_ok(NavPrefs_libraryInMyMedia("m1"), "My Media untouched")
    NavPrefs_setAllLibraries("hide:media", libs)
    t_ok(not NavPrefs_libraryInMyMedia("t1"), "My Media off")
    NavPrefs_setAllLibraries("show:media", libs)
    t_ok(NavPrefs_libraryInMyMedia("t1"), "My Media on")
    t_eq(NavPrefs_setAllLibraries("bogus", libs), 0, "unknown action")
    t_eq(NavPrefs_setAllLibraries("show:nowhere", libs), 0, "unknown place")
    t_eq(NavPrefs_setAllLibraries("show:top", []), 0, "no libraries")
end sub
