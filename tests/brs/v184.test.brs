' v1.8.4: Group Into Collections on movie libraries (LibGrid helpers + the libFilters field c)

sub t184_clearReg()
    sec = createObject("roRegistrySection", "Cove")
    for each k in sec.getKeyList()
        sec.delete(k)
    end for
    sec.flush()
end sub

' ---------------------------------------------------------------- where the switch applies
sub test_g_canGroup()
    t_eq(LibGrid_canGroup("", "movies", "main"), true, "movie library, main grid")
    t_eq(LibGrid_canGroup("", "Movies", "main"), true, "case of the collection type")
    t_eq(LibGrid_canGroup("", "movies", "collections"), false, "Collections tab")
    t_eq(LibGrid_canGroup("", "tvshows", "main"), false, "TV library")
    t_eq(LibGrid_canGroup("", "", "main"), false, "mixed / folder")
    t_eq(LibGrid_canGroup("", "boxsets", "main"), false, "collections library")
    t_eq(LibGrid_canGroup("favorites", "", "main"), false, "Favorites")
    t_eq(LibGrid_canGroup("recent", "movies", "main"), false, "Recently Added")
    t_eq(LibGrid_canGroup("tag", "movies", "main"), false, "genre / studio page")
end sub

' ---------------------------------------------------------------- the query
sub test_g_groupQuery_emby()
    q = LibGrid_groupQuery("Movie", "emby", true)
    t_eq(q.types, "Movie,BoxSet", "Emby: BoxSet added")
    t_eq(q.extra, "&GroupItemsIntoCollections=true", "Emby: GroupItemsIntoCollections")
    q = LibGrid_groupQuery("Movie,BoxSet", "", true)
    t_eq(q.types, "Movie,BoxSet", "BoxSet not added twice; an unknown kind is Emby")
end sub

sub test_g_groupQuery_jellyfin()
    q = LibGrid_groupQuery("Movie", "jellyfin", true)
    t_eq(q.types, "Movie", "Jellyfin: the types unchanged")
    t_eq(q.extra, "&CollapseBoxSetItems=true", "Jellyfin: CollapseBoxSetItems")
    q = LibGrid_groupQuery("Movie", "Jellyfin", true)
    t_eq(q.extra, "&CollapseBoxSetItems=true", "case of the server type")
end sub

sub test_g_groupQuery_off()
    q = LibGrid_groupQuery("Movie", "emby", false)
    t_eq(q.types, "Movie", "Emby off: types unchanged")
    t_eq(q.extra, "", "Emby off: no parameter")
    q = LibGrid_groupQuery("Movie", "jellyfin", false)
    t_eq(q.types, "Movie", "Jellyfin off: types unchanged")
    t_eq(q.extra, "", "Jellyfin off: no parameter")
end sub

sub test_g_groupQuery_notApplicable()
    ' (the screen only asks when canGroup; a page with no types never gets a parameter)
    q = LibGrid_groupQuery("", "emby", true)
    t_eq(q.types, "", "no types: nothing added")
    t_eq(q.extra, "", "no types: no parameter")
    applies = LibGrid_canGroup("", "tvshows", "main") and true
    q = LibGrid_groupQuery("Series", "emby", applies)
    t_eq(q.types, "Series", "TV library: types unchanged")
    t_eq(q.extra, "", "TV library: no parameter")
end sub

sub test_g_positionTab()
    t_eq(LibGrid_positionTab("main", false), "main", "off: the tab")
    t_eq(LibGrid_positionTab("main", true), "main+group", "on: its own key")
end sub

' ---------------------------------------------------------------- saved with the page's filters
sub test_g_groupSaved()
    t_eq(LibGrid_groupSaved(invalid), false, "nothing saved: off")
    t_eq(LibGrid_groupSaved({ id: "1", s: "year" }), false, "older entry without c: off")
    t_eq(LibGrid_groupSaved({ id: "1", c: "1" }), true, "c = 1: on")
    t_eq(LibGrid_groupSaved({ id: "1", c: "0" }), false, "other text: off")
    t_eq(LibGrid_groupSaved({ id: "1", c: true }), false, "not text: off")
end sub

sub test_g_libFilters_roundTrip_with()
    t184_clearReg()
    Prefs_setLibFilters("lib1", { s: "year", c: "1" })
    e = Prefs_libFilters("lib1")
    t_eq(Util_toText(e.s), "year", "sort kept")
    t_eq(Util_toText(e.c), "1", "c stored")
    t_eq(LibGrid_groupSaved(e), true, "reads as on")
    ' only the switch: the entry stays
    Prefs_setLibFilters("lib1", { c: "1" })
    t_eq(LibGrid_groupSaved(Prefs_libFilters("lib1")), true, "c alone keeps the entry")
    Prefs_forgetLibFilter("lib1", "c")
    t_ok(Prefs_libFilters("lib1") = invalid, "switch off with nothing else: the entry goes")
end sub

sub test_g_libFilters_roundTrip_without()
    t184_clearReg()
    ' an entry saved by v1.8.3 (no c)
    Util_writeText("libFilters", "[{" + chr(34) + "id" + chr(34) + ":" + chr(34) + "lib2" + chr(34) + "," + chr(34) + "s" + chr(34) + ":" + chr(34) + "rating" + chr(34) + "}]")
    e = Prefs_libFilters("lib2")
    t_eq(Util_toText(e.s), "rating", "old entry read")
    t_ok(e.c = invalid, "old entry: no c")
    t_eq(LibGrid_groupSaved(e), false, "old entry: off")
    Prefs_setLibFilters("lib2", { s: "rating", c: "" })
    e = Prefs_libFilters("lib2")
    t_ok(e.c = invalid, "off isn't stored")
    t_eq(Util_toText(e.s), "rating", "the rest kept")
end sub
