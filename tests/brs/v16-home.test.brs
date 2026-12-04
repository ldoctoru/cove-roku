' See All queries (SeeAll) and historical What's New (WhatsNew)
function t16_opts() as object
    return { uid: "u1", isJellyfin: false, rewatch: false, cutoff: "", hideWatched: false, nowIso: "", fields: "Fields=X" }
end function

sub test_seeAll_requests()
    o = t16_opts()
    r = SeeAll_request({ kind: "resume" }, o)
    t_eq(r.path, "/Users/u1/Items/Resume?MediaTypes=Video&Fields=X", "resume")
    t_eq(r.fallback, "/UserItems/Resume?userId=u1&MediaTypes=Video&Fields=X", "resume, newer Jellyfin route")
    t_eq(SeeAll_request({ kind: "nextup" }, o).path, "/Shows/NextUp?UserId=u1&enableResumable=false&Fields=X", "next up uses Jellyfin options")
    o.isJellyfin = true
    o.rewatch = true
    t_eq(SeeAll_request({ kind: "nextup" }, o).path, "/Shows/NextUp?UserId=u1&enableRewatching=true&enableResumable=false&Fields=X", "next up keeps the rewatch option, no started episodes (Jellyfin, v1.8.7 JA-2)")
    t_eq(SeeAll_request({ kind: "upcoming" }, o).path, "/Shows/Upcoming?UserId=u1&Fields=X", "upcoming")
    t_eq(SeeAll_request({ kind: "section", sectionId: "42" }, o).path, "/Users/u1/Sections/42/Items?Fields=X", "Emby section")
    fav = SeeAll_request({ kind: "favorites" }, o)
    t_eq(fav.path, "/Users/u1/Items?Filters=IsFavorite&Recursive=true&IncludeItemTypes=Movie,Series,Episode,Video&SortBy=SortName&Fields=X", "favorites")
    t_eq(fav.fallback, "/Items?userId=u1&Filters=IsFavorite&Recursive=true&IncludeItemTypes=Movie,Series,Episode,Video&SortBy=SortName&Fields=X", "favorites fallback")
    o.hideWatched = true
    t_eq(SeeAll_request({ kind: "recent" }, o).path, "/Users/u1/Items?Recursive=true&IncludeItemTypes=Movie,Series&SortBy=DateCreated,SortName&SortOrder=Descending&IsPlayed=false&Fields=X", "recent, hide watched")
    rel = SeeAll_request({ kind: "released" }, o).path
    t_ok(Instr(1, rel, "Limit=") = 0, "released: no row limit")
    t_ok(Instr(1, rel, "IsPlayed=false") > 0, "released: hide watched")
    t_eq(SeeAll_request({ kind: "nope" }, o).path, "", "unknown kind")
    t_eq(SeeAll_request(invalid, o).path, "", "no preset")
end sub

sub test_seeAll_library()
    o = t16_opts()
    lib = SeeAll_request({ kind: "library", libId: "m1", collectionType: "movies", style: "latest" }, o)
    t_eq(lib.path, "/Users/u1/Items?ParentId=m1&Recursive=true&SortBy=DateCreated,SortName&SortOrder=Descending&IncludeItemTypes=Movie&Fields=X", "films, newest first, no limit")
    t_ok(lib.paged, "paged")
    tv = SeeAll_request({ kind: "library", libId: "t1", collectionType: "tvshows", style: "latest" }, o)
    t_ok(Instr(1, tv.path, "SortBy=DateLastContentAdded,SortName") > 0, "shows by their newest episode")
    rnd = SeeAll_request({ kind: "library", libId: "m1", collectionType: "movies", style: "random" }, o)
    t_ok(not rnd.paged, "random: one page")
    t_ok(Instr(1, SeeAll_request({ kind: "library", libId: "m1", collectionType: "movies", style: "az" }, o).path, "SortBy=SortName&SortOrder=Ascending") > 0, "A-Z")
end sub

sub test_seeAll_helpers()
    t_eq(SeeAll_withoutLimit("a=1&Limit=20&b=2"), "a=1&b=2", "limit taken out")
    t_eq(SeeAll_pagePath("/x?a=1", 36, 96), "/x?a=1&StartIndex=36&Limit=96", "page")
    t_eq(SeeAll_pagePath("/x", 0, 36), "/x?StartIndex=0&Limit=36", "page without a query")
    t_eq(SeeAll_pagePath("", 0, 36), "", "no path")
    t_eq(SeeAll_columns(true), 4, "wide columns")
    t_eq(SeeAll_columns(false), 7, "poster columns")
    t_eq(SeeAll_countText(1), "1 title", "one")
    t_eq(SeeAll_countText(24), "24 titles", "many")
end sub

sub test_whatsNew_decide()
    t_eq(WhatsNew_notes().version, "1.9", "notes version")
    t_ok(WhatsNew_notes().lines.count() >= 3, "notes lines")
    t_eq(WhatsNew_decide("", "1.9.2000", false), "store", "fresh install: remember only")
    t_eq(WhatsNew_decide("", "1.9.2000", true), "show", "update from a version without the key")
    t_eq(WhatsNew_decide("", "1.8.2000", true), "show", "a dev build still numbered 1.8 shows the 1.9 notes")
    t_eq(WhatsNew_decide("1.9", "1.9.3001", true), "none", "already shown (a patch release too)")
    t_eq(WhatsNew_decide("1.8", "1.9.0", true), "show", "older seen version")
    t_eq(WhatsNew_decide("1.10", "1.10.0", true), "none", "seen a newer version")
    t_eq(WhatsNew_decide("", "1.10.0", true), "store", "an app newer than its notes: nothing old shown")
    t_eq(WhatsNew_decide("1.5", "1.11.0", true), "store", "1.11 is newer than 1.9")
end sub

sub test_whatsNew_helpers()
    t_eq(WhatsNew_versionOf("1.6.2000"), "1.6", "app version")
    t_eq(WhatsNew_versionOf("2.0"), "2.0", "short")
    t_eq(WhatsNew_versionOf("x"), "", "not a version")
    t_ok(WhatsNew_isOlder("1.9", "1.10"), "1.9 < 1.10")
    t_ok(not WhatsNew_isOlder("1.6", "1.6"), "same")
    t_ok(WhatsNew_isOlder("1.6", "2.0"), "major")
    WhatsNew_markSeen()
    t_eq(Util_readText("whatsNewSeen"), "1.9", "seen saved")
    t_ok(Instr(1, WhatsNew_spoken(), "Continue, button") > 0, "Audio Guide text")
end sub
