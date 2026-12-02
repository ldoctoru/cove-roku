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
    t_eq(q.extra, "&CollapseBoxSetItems=false", "Jellyfin off: says no grouping (server setting may group)")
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

' ---------------------------------------------------------------- the filter bar redesign: Sort button
sub test_fb_sortName()
    t_eq(LibGrid_sortName("name"), "Name", "name")
    t_eq(LibGrid_sortName("added"), "Date Added", "added")
    t_eq(LibGrid_sortName("year"), "Year", "year")
    t_eq(LibGrid_sortName("rating"), "Rating", "rating")
    t_eq(LibGrid_sortName("other"), "Name", "unknown: Name")
end sub

sub test_fb_isDescending()
    t_eq(LibGrid_isDescending("name", ""), false, "Name's own: A to Z")
    t_eq(LibGrid_isDescending("added", ""), true, "Date Added's own: newest first")
    t_eq(LibGrid_isDescending("rating", ""), true, "Rating's own: highest first")
    t_eq(LibGrid_isDescending("name", "desc"), true, "chosen desc")
    t_eq(LibGrid_isDescending("year", "asc"), false, "chosen asc")
end sub

sub test_fb_sortArrowIcon()
    t_eq(LibGrid_sortArrowIcon("name", ""), "pkg:/images/ui/icon_lib_up_28.png", "ascending: up")
    t_eq(LibGrid_sortArrowIcon("added", ""), "pkg:/images/ui/icon_lib_down_28.png", "descending: down")
    t_eq(LibGrid_sortArrowIcon("added", "asc"), "pkg:/images/ui/icon_lib_up_28.png", "flipped: up")
end sub

sub test_fb_sortPick_other()
    r = LibGrid_sortPick("name", "desc", "added")
    t_eq(r.sort, "added", "another sort")
    t_eq(r.order, "", "with its own direction")
    r = LibGrid_sortPick("added", "asc", "name")
    t_eq(r.sort, "name", "back to Name")
    t_eq(r.order, "", "Name's own direction")
end sub

sub test_fb_sortPick_flip()
    r = LibGrid_sortPick("name", "", "name")
    t_eq(r.sort, "name", "same sort")
    t_eq(r.order, "desc", "Name flipped to descending")
    r = LibGrid_sortPick("name", "desc", "name")
    t_eq(r.order, "", "flipped back: the sort's own, nothing saved")
    r = LibGrid_sortPick("added", "", "added")
    t_eq(r.order, "asc", "Date Added flipped to ascending")
    r = LibGrid_sortPick("added", "asc", "added")
    t_eq(r.order, "", "and back")
    r = LibGrid_sortPick("rating", "desc", "rating")
    t_eq(r.order, "asc", "an explicit desc on a desc sort flips to asc")
end sub

sub test_fb_sortIsDefault()
    t_eq(LibGrid_sortIsDefault("name", "", "name"), true, "the library default")
    t_eq(LibGrid_sortIsDefault("added", "", "added"), true, "a Settings default other than Name")
    t_eq(LibGrid_sortIsDefault("added", "", "name"), false, "another sort: dot")
    t_eq(LibGrid_sortIsDefault("name", "desc", "name"), false, "another direction: dot")
end sub

' ---------------------------------------------------------------- Filters button and summary
sub test_fb_activeFilterCount()
    t_eq(LibGrid_activeFilterCount("all", "", "", false), 0, "nothing set")
    t_eq(LibGrid_activeFilterCount("", "", "", false), 0, "empty show: none")
    t_eq(LibGrid_activeFilterCount("unwatched", "", "", false), 1, "Show")
    t_eq(LibGrid_activeFilterCount("all", "Action", "", false), 1, "Genre")
    t_eq(LibGrid_activeFilterCount("all", "", "#", false), 1, "Letter #")
    t_eq(LibGrid_activeFilterCount("all", "", "", true), 1, "Group")
    t_eq(LibGrid_activeFilterCount("favourites", "Drama", "B", true), 4, "all four")
end sub

sub test_fb_filtersLabel()
    t_eq(LibGrid_filtersLabel(0), "Filters", "none")
    t_eq(LibGrid_filtersLabel(2), "Filters · 2", "two")
    t_eq(LibGrid_filtersLabel(-1), "Filters", "negative: none")
end sub

sub test_fb_filterSummary()
    t_eq(LibGrid_filterSummary("all", "", "", false), "", "nothing set: empty")
    t_eq(LibGrid_filterSummary("unwatched", "Action", "A", true), "Unwatched · Action · A · Grouped", "the mockup's line")
    t_eq(LibGrid_filterSummary("favourites", "", "", false), "Favorites", "Show alone")
    t_eq(LibGrid_filterSummary("all", "Science Fiction", "#", false), "Science Fiction · #", "Genre and Letter")
    t_eq(LibGrid_filterSummary("all", "", "", true), "Grouped", "Group alone")
end sub

sub test_fb_showName()
    t_eq(LibGrid_showName("all"), "All", "all")
    t_eq(LibGrid_showName("unwatched"), "Unwatched", "unwatched")
    t_eq(LibGrid_showName("watched"), "Watched", "watched")
    t_eq(LibGrid_showName("favourites"), "Favorites", "favourites")
end sub
