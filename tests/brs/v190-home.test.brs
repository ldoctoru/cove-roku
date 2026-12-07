' v1.9.0 HOME (review 11): lighter Home on Jellyfin — pure helpers

sub v190h_clearRegistry()
    sec = CreateObject("roRegistrySection", "Cove")
    for each k in sec.getKeyList()
        sec.delete(k)
    end for
end sub

' ---------------------------------------------------------------- JA-7 newer Jellyfin routes
sub test_ja7_routesNewFor()
    t_ok(Api_routesNewFor("10.9.0"), "10.9.0")
    t_ok(Api_routesNewFor("10.10.7"), "10.10.7")
    t_ok(Api_routesNewFor("10.11.2"), "10.11.2")
    t_ok(Api_routesNewFor("12.4.0"), "12.4.0")
    t_ok(Api_routesNewFor("v10.9.1"), "v-prefixed")
    t_ok(not Api_routesNewFor("10.8.13"), "10.8.13 keeps the legacy routes")
    t_ok(not Api_routesNewFor("10.7"), "10.7")
    t_ok(not Api_routesNewFor(""), "unknown version")
    t_ok(not Api_routesNewFor("10"), "no minor")
    t_ok(not Api_routesNewFor("abc"), "garbage")
end sub

sub test_ja7_itemsList()
    b = "https://jf.example.com"
    t_eq(Api_jellyfinRoute(b + "/Users/u1/Items?ParentId=p&Limit=20"), b + "/Items?userId=u1&ParentId=p&Limit=20", "list with query")
    t_eq(Api_jellyfinRoute(b + "/Users/u1/Items"), b + "/Items?userId=u1", "list without query")
    t_eq(Api_jellyfinRoute(b + "/Users/u1/Items?"), b + "/Items?userId=u1", "empty query")
end sub

sub test_ja7_singleItem()
    b = "https://jf.example.com"
    t_eq(Api_jellyfinRoute(b + "/Users/u1/Items/abc123?Fields=MediaSources"), b + "/Items/abc123?userId=u1&Fields=MediaSources", "one item")
    t_eq(Api_jellyfinRoute(b + "/Users/u1/Items/abc123"), b + "/Items/abc123?userId=u1", "one item, no query")
    t_eq(Api_jellyfinRoute(b + "/Users/u1/Items/Root"), b + "/Items/Root?userId=u1", "root folder")
end sub

sub test_ja7_latestResume()
    b = "https://jf.example.com"
    t_eq(Api_jellyfinRoute(b + "/Users/u1/Items/Latest?ParentId=p&Limit=16"), b + "/Items/Latest?userId=u1&ParentId=p&Limit=16", "latest")
    t_eq(Api_jellyfinRoute(b + "/Users/u1/Items/Resume?Limit=20&MediaTypes=Video"), b + "/UserItems/Resume?userId=u1&Limit=20&MediaTypes=Video", "resume")
end sub

sub test_ja7_itemSubRoutes()
    b = "https://jf.example.com"
    t_eq(Api_jellyfinRoute(b + "/Users/u1/Items/i9/LocalTrailers"), b + "/Items/i9/LocalTrailers?userId=u1", "trailers")
    t_eq(Api_jellyfinRoute(b + "/Users/u1/Items/i9/SpecialFeatures"), b + "/Items/i9/SpecialFeatures?userId=u1", "extras")
    t_eq(Api_jellyfinRoute(b + "/Users/u1/Items/i9/Intros"), b + "/Items/i9/Intros?userId=u1", "intros")
    t_eq(Api_jellyfinRoute(b + "/Users/u1/Items/i9/UserData"), b + "/UserItems/i9/UserData?userId=u1", "user data")
    t_eq(Api_jellyfinRoute(b + "/Users/u1/Items/i9/Rating"), b + "/Users/u1/Items/i9/Rating", "unknown sub-route unchanged")
    t_eq(Api_jellyfinRoute(b + "/Users/u1/Items/i9/x/y"), b + "/Users/u1/Items/i9/x/y", "deeper path unchanged")
end sub

sub test_ja7_viewsPlayedFavorites()
    b = "http://192.168.1.5:8096"
    t_eq(Api_jellyfinRoute(b + "/Users/u1/Views"), b + "/UserViews?userId=u1", "views")
    t_eq(Api_jellyfinRoute(b + "/Users/u1/Views?IncludeExternalContent=false"), b + "/UserViews?userId=u1&IncludeExternalContent=false", "views with query")
    t_eq(Api_jellyfinRoute(b + "/Users/u1/PlayedItems/i9"), b + "/UserPlayedItems/i9?userId=u1", "played")
    t_eq(Api_jellyfinRoute(b + "/Users/u1/FavoriteItems/i9"), b + "/UserFavoriteItems/i9?userId=u1", "favourite")
    t_eq(Api_jellyfinRoute(b + "/Users/u1/PlayedItems"), b + "/Users/u1/PlayedItems", "played without id unchanged")
end sub

sub test_ja7_basePathAndQuery()
    b = "https://host.example.com/jellyfin"
    t_eq(Api_jellyfinRoute(b + "/Users/u1/Items?Limit=1"), b + "/Items?userId=u1&Limit=1", "server base path kept")
    t_eq(Api_jellyfinRoute(b + "/Users/u1/Items?UserId=u1&Limit=1"), b + "/Items?UserId=u1&Limit=1", "userId already in the query: not twice")
    t_eq(Api_jellyfinRoute("https://users.example.com/Users/u1/Items/Latest"), "https://users.example.com/Items/Latest?userId=u1", "host name does not matter")
end sub

sub test_ja7_untouched()
    b = "https://jf.example.com"
    t_eq(Api_jellyfinRoute(b + "/Users/u1"), b + "/Users/u1", "the user JSON")
    t_eq(Api_jellyfinRoute(b + "/Users/Public"), b + "/Users/Public", "public users")
    t_eq(Api_jellyfinRoute(b + "/Users/AuthenticateByName"), b + "/Users/AuthenticateByName", "sign-in")
    t_eq(Api_jellyfinRoute(b + "/Users/u1/Images/Primary?tag=x"), b + "/Users/u1/Images/Primary?tag=x", "user image")
    t_eq(Api_jellyfinRoute(b + "/Users/u1/Configuration"), b + "/Users/u1/Configuration", "configuration")
    t_eq(Api_jellyfinRoute(b + "/Items?userId=u1"), b + "/Items?userId=u1", "already new")
    t_eq(Api_jellyfinRoute(b + "/Shows/NextUp?UserId=u1"), b + "/Shows/NextUp?UserId=u1", "next up")
    t_eq(Api_jellyfinRoute(b + "/Sessions?ActiveWithinSeconds=960"), b + "/Sessions?ActiveWithinSeconds=960", "sessions")
    t_eq(Api_jellyfinRoute(""), "", "empty")
end sub

sub test_ja7_sentUrlBySavedServer()
    v190h_clearRegistry()
    Servers_saveAll([
        { id: "j1", name: "JF new", url: "https://jfnew.example.com", type: "jellyfin", version: "10.10.7", users: [] },
        { id: "j2", name: "JF old", url: "https://jfold.example.com", type: "jellyfin", version: "10.8.13", users: [] },
        { id: "j3", name: "JF ?", url: "https://jfnov.example.com", type: "jellyfin", version: "", users: [] },
        { id: "e1", name: "Emby", url: "https://emby.example.com", type: "emby", version: "4.9.1", users: [] }
    ])
    m.apiJfOrigins = invalid
    m.apiJfVersions = invalid
    t_eq(Api_sentUrl("https://jfnew.example.com/Users/a/Items?Limit=1"), "https://jfnew.example.com/Items?userId=a&Limit=1&CollapseBoxSetItems=false", "Jellyfin 10.10: new route + grouping")
    t_eq(Api_sentUrl("https://jfnew.example.com/Users/a/Items/Resume?Limit=1"), "https://jfnew.example.com/UserItems/Resume?userId=a&Limit=1", "resume")
    t_eq(Api_sentUrl("https://jfold.example.com/Users/a/Items?Limit=1"), "https://jfold.example.com/Users/a/Items?Limit=1&CollapseBoxSetItems=false", "Jellyfin 10.8: legacy route")
    t_eq(Api_sentUrl("https://jfnov.example.com/Users/a/Items/x"), "https://jfnov.example.com/Users/a/Items/x", "unknown version: legacy route")
    t_eq(Api_sentUrl("https://emby.example.com/Users/a/Items/Latest"), "https://emby.example.com/Users/a/Items/Latest", "Emby unchanged")
    t_eq(Api_urlOfRequest({ url: "https://jfnew.example.com/Users/a/Items?Limit=1", legacyRoute: true }), "https://jfnew.example.com/Users/a/Items?Limit=1&CollapseBoxSetItems=false", "the 404 retry keeps the legacy route")
    t_eq(Api_urlOfRequest({ url: "https://jfnew.example.com/Users/a/Views" }), "https://jfnew.example.com/UserViews?userId=a", "a request: the new route")
    v190h_clearRegistry()
    m.apiJfOrigins = invalid
    m.apiJfVersions = invalid
end sub

sub test_ja7_originVersions()
    vs = Api_originVersions([{ url: "https://a.example.com:8920/jf", version: "10.9.0" }, { url: "", version: "1" }, "x"])
    t_eq(vs["https://a.example.com:8920"], "10.9.0", "by origin")
    t_eq(vs.count(), 1, "only servers with an address")
end sub

' ---------------------------------------------------------------- JA-5 Home's Now Playing count from the socket
sub test_ja5_sessionsMode()
    t_eq(Live_sessionsMode(true, false), "np", "Now Playing open")
    t_eq(Live_sessionsMode(true, true), "np", "Now Playing wins over Home")
    t_eq(Live_sessionsMode(false, true), "home", "Home only")
    t_eq(Live_sessionsMode(false, false), "", "nobody")
end sub

sub test_ja5_sessionsModeFrame()
    t_eq(Live_sessionsModeFrame("np"), "{""MessageType"":""SessionsStart"",""Data"":""0,1500""}", "Now Playing: every 1.5 s")
    t_eq(Live_sessionsModeFrame("home"), "{""MessageType"":""SessionsStart"",""Data"":""0,10000""}", "Home: every 10 s")
    t_eq(Live_sessionsModeFrame(""), "{""MessageType"":""SessionsStop""}", "off: stop")
end sub

sub test_ja5_pushedSessionsFor()
    d = { serverId: "s1", userId: "u1", list: [{ Id: "a" }], at: 1 }
    t_eq(HomeLive_pushedSessionsFor(d, "s1", "u1").count(), 1, "this server and profile")
    t_ok(HomeLive_pushedSessionsFor(d, "s2", "u1") = invalid, "another server")
    t_ok(HomeLive_pushedSessionsFor(d, "s1", "u2") = invalid, "another profile")
    t_ok(HomeLive_pushedSessionsFor({}, "s1", "u1") = invalid, "nothing pushed yet")
    t_ok(HomeLive_pushedSessionsFor(invalid, "s1", "u1") = invalid, "invalid")
    t_ok(HomeLive_pushedSessionsFor({ serverId: "s1", userId: "u1", list: "x" }, "s1", "u1") = invalid, "not a list")
end sub

sub test_ja5_pollDue()
    t_ok(not HomeLive_sessionsPollDue(true), "socket open: no polling")
    t_ok(HomeLive_sessionsPollDue(false), "socket closed: polling")
    t_ok(HomeLive_sessionsPollDue(invalid), "no field: polling")
end sub

' ---------------------------------------------------------------- JA-8 Jellyfin: 2 Home lists at a time
sub test_ja8_inFlight()
    t_eq(HomeLive_homeInFlight(true), 2, "Jellyfin 2")
    t_eq(HomeLive_homeInFlight(false), 4, "Emby 4")
end sub

sub test_ja8_totalLine()
    t_eq(HomeLive_homeTotalLine(812, 9, 2, ""), "Cove: home total 812 ms (9 lists, 2 at a time)", "line")
    t_eq(HomeLive_homeTotalLine(1200, 10, 4, "with Upcoming"), "Cove: home total 1200 ms (10 lists, 4 at a time) with Upcoming", "with a note")
end sub

' ---------------------------------------------------------------- JF-5a Manage Server hints (Jellyfin)
function v190h_folders() as object
    return [
        { Name: "Movies", CollectionType: "movies", LibraryOptions: { EnableTrickplayImageExtraction: false } },
        { Name: "Shows", CollectionType: "tvshows", LibraryOptions: { EnableTrickplayImageExtraction: true } },
        { Name: "Documentary", LibraryOptions: { EnableTrickplayImageExtraction: false } },
        { Name: "Collections", CollectionType: "boxsets", LibraryOptions: { EnableTrickplayImageExtraction: false } },
        { Name: "Music", CollectionType: "music", LibraryOptions: { EnableTrickplayImageExtraction: false } }
    ]
end function

sub test_jf5a_trickplayCounts()
    c = Admin_trickplayCounts(v190h_folders())
    t_eq(c.off, 2, "off in films + no-kind library")
    t_eq(c.total, 3, "box sets and music don't count")
    t_ok(Admin_trickplayCounts([{ Name: "Old", CollectionType: "movies", LibraryOptions: {} }]) = invalid, "no field (before 10.9): unknown")
    t_ok(Admin_trickplayCounts(invalid) = invalid, "no answer")
    t_ok(Admin_trickplayCounts([]) = invalid, "no libraries")
end sub

sub test_jf5a_trickplayLine()
    t_eq(Admin_trickplayLine(v190h_folders()), "Seek thumbnails (trickplay): off in 2 of 3 libraries  ·  turn on in Dashboard → Libraries", "line")
    allOn = [{ Name: "Movies", CollectionType: "movies", LibraryOptions: { EnableTrickplayImageExtraction: true } }]
    t_eq(Admin_trickplayLine(allOn), "", "all on: no line")
    t_eq(Admin_trickplayLine(invalid), "", "unknown: no line")
end sub

sub test_jf5a_segmentProviders()
    t_eq(Admin_segmentProviders({ MediaSegmentProviders: [] }, invalid), "no", "AvailableOptions: none")
    t_eq(Admin_segmentProviders({ MediaSegmentProviders: [{ Name: "Intro Skipper" }] }, invalid), "yes", "AvailableOptions: one")
    t_eq(Admin_segmentProviders({ MediaSegmentProviders: [] }, [{ Name: "Intro Skipper" }]), "no", "AvailableOptions decides first")
    t_eq(Admin_segmentProviders({}, [{ Name: "Intro Skipper" }]), "yes", "plugins: Intro Skipper")
    t_eq(Admin_segmentProviders({}, [{ Name: "Chapter Segments Provider" }]), "yes", "plugins: chapter segments")
    t_eq(Admin_segmentProviders({}, [{ Name: "TMDb" }, { Name: "OpenSubtitles" }]), "no", "plugins: none")
    t_eq(Admin_segmentProviders({}, invalid), "", "nothing known")
    t_eq(Admin_segmentProviders(invalid, invalid), "", "no answers")
end sub

sub test_jf5a_segmentLine()
    t_eq(Admin_segmentLine({ MediaSegmentProviders: [] }, invalid), "Skip markers: no segment provider (Skip Intro uses chapter names only)", "none: the line")
    t_eq(Admin_segmentLine({}, [{ Name: "Intro Skipper" }]), "", "a provider: no line")
    t_eq(Admin_segmentLine({}, invalid), "", "unknown: no line")
end sub

sub test_jf5a_trickplayKind()
    t_ok(Admin_trickplayKind("movies"), "movies")
    t_ok(Admin_trickplayKind(""), "no kind")
    t_ok(Admin_trickplayKind("homevideos"), "home videos")
    t_ok(not Admin_trickplayKind("boxsets"), "box sets")
    t_ok(not Admin_trickplayKind("Music"), "music")
end sub

' ---------------------------------------------------------------- JA-3 user-data changes in place
function v190h_msg() as object
    return { UserId: "u1", UserDataList: [
        { ItemId: "a", Played: true, IsFavorite: false, PlaybackPositionTicks: 0, PlayedPercentage: 0, Key: "x" },
        { ItemId: "b", Played: false, IsFavorite: true, PlaybackPositionTicks: 18000000000&, PlayedPercentage: 50 },
        { ItemId: "c", Played: false, UnplayedItemCount: 3 },
        { ItemId: "a", Played: false }
    ] }
end function

sub test_ja3_userDataOf()
    ud = HomeLive_userDataOf(v190h_msg(), ["a", "b", "zz"])
    t_eq(ud.count(), 2, "only the changed ids that came")
    t_ok(ud.a.Played = true, "first entry of an id wins")
    t_ok(ud.a.doesExist("Key") = false, "only card fields kept")
    t_ok(ud.b.IsFavorite = true, "favourite")
    t_eq(HomeLive_userDataOf(invalid, ["a"]).count(), 0, "no message")
    t_eq(HomeLive_userDataOf({ UserDataList: "x" }, ["a"]).count(), 0, "no list")
end sub

sub test_ja3_favChanged()
    seen = {}
    t_ok(HomeLive_favChanged(v190h_msg(), seen), "unseen ids count as changed")
    seen = { a: "p0f0b0", b: "p0f1b1", c: "p0f0b0" }
    t_ok(not HomeLive_favChanged(v190h_msg(), seen), "same favourite flags: no change")
    seen.b = "p0f0b1"
    t_ok(HomeLive_favChanged(v190h_msg(), seen), "b became a favourite")
    t_ok(not HomeLive_favChanged(invalid, {}), "no message")
end sub

sub test_ja3_cardFields_progress()
    ' 30 min into a 60 min film (50 %)
    f = HomeLive_cardFields({ Played: false, IsFavorite: true, PlaybackPositionTicks: 18000000000&, PlayedPercentage: 50 }, 0.0, 0.0)
    t_ok(f.played = false, "played")
    t_ok(f.favorite = true, "favourite")
    t_ok(Abs(f.progress - 0.5) < 0.001, "progress 0.5")
    t_ok(f.resumable, "resume ring")
    t_ok(Abs(f.resumeAt - 1800) < 0.01, "resume point")
    t_eq(f.timeLeft, "30m left", "time left")
end sub

sub test_ja3_cardFields_watched()
    f = HomeLive_cardFields({ Played: true, PlaybackPositionTicks: 0, PlayedPercentage: 0 }, 0.4, 1200.0)
    t_ok(f.played, "watched")
    t_ok(f.progress = 0, "no progress")
    t_ok(not f.resumable, "no ring")
    t_eq(f.timeLeft, "", "nothing left shown")
    t_ok(not f.doesExist("favorite"), "favourite not sent: not touched")
end sub

sub test_ja3_cardFields_runtimeFromCard()
    ' no percentage: the card's own progress / resume point give the runtime (1200 s at 0.2 = 6000 s)
    f = HomeLive_cardFields({ PlaybackPositionTicks: 30000000000& }, 0.2, 1200.0)
    t_ok(Abs(f.progress - 0.5) < 0.001, "3000 of 6000 s")
    t_eq(f.timeLeft, "50m left", "50 min left")
    g = HomeLive_cardFields({ PlaybackPositionTicks: 200000000& }, 0.0, 0.0)
    t_ok(not g.resumable, "20 s in: no ring")
    t_eq(HomeLive_cardFields({ UnplayedItemCount: 4 }, 0.0, 0.0).unplayed, 4, "unplayed count")
    t_eq(HomeLive_cardFields(invalid, 0.0, 0.0).count(), 0, "nothing")
end sub

sub test_ja3_leftText()
    t_eq(HomeLive_leftText(1500), "25m left", "minutes")
    t_eq(HomeLive_leftText(3600), "1h left", "one hour")
    t_eq(HomeLive_leftText(3900), "1h 5m left", "hour and minutes")
    t_eq(HomeLive_leftText(0), "", "nothing")
end sub

sub test_ja3_refetchIds()
    shown = ["resume", "nextup", "libraries", "favorites", "Labc"]
    t_eq(Util_join(HomeLive_refetchIds(shown, false), ","), "resume,nextup", "no favourite change")
    t_eq(Util_join(HomeLive_refetchIds(shown, true), ","), "resume,nextup,favorites", "favourite changed")
    t_eq(HomeLive_refetchIds(["Labc", "recent"], true).count(), 0, "none of them on Home")
end sub

sub test_ja3_inPlaceOk()
    t_ok(HomeLive_inPlaceOk(["a"], { a: {} }), "known")
    t_ok(not HomeLive_inPlaceOk(["a", "b"], { a: {} }), "one without its state")
    t_ok(not HomeLive_inPlaceOk([], {}), "nothing")
    t_ok(not HomeLive_inPlaceOk(["a"], invalid), "no data")
    many = []
    data = {}
    for i = 1 to 21
        many.push("i" + i.toStr())
        data["i" + i.toStr()] = {}
    end for
    t_ok(not HomeLive_inPlaceOk(many, data), "more than 20: full reload")
end sub

sub test_ja3_insertAt()
    shown = [{ id: "resume", title: "Continue Watching" }, { id: "nextup", title: "Next Up" }, { id: "favorites", title: "Favorites" }, { id: "L1", title: "New in Movies" }]
    ' (v1.10.4 AP-5) the rows on screen by their row ids ("" for a Because You Watched row)
    t_eq(HomeLive_insertAt(shown, "nextup", ["resume", "favorites", "L1"]), 1, "after Continue Watching")
    t_eq(HomeLive_insertAt(shown, "resume", ["nextup", "favorites"]), 0, "first")
    t_eq(HomeLive_insertAt(shown, "favorites", ["L1"]), 0, "nothing before it on screen")
    t_eq(HomeLive_insertAt(shown, "favorites", ["resume", "", "L1"]), 1, "after the nearest one on screen")
    ' two rows of the same title: placed after the one with the right id
    same = [{ id: "L1", title: "New in Movies" }, { id: "nextup", title: "Next Up" }, { id: "L2", title: "New in Movies" }]
    t_eq(HomeLive_insertAt(same, "nextup", ["L1", "L2"]), 1, "after L1, not after the last New in Movies")
end sub

sub test_ja3_userDataLine()
    t_eq(HomeLive_userDataLine(3, 5, ["resume", "nextup"]), "Cove: live userdata 3 items, in place 5, rows refetched resume,nextup", "line")
    t_eq(HomeLive_userDataLine(1, 0, []), "Cove: live userdata 1 items, in place 0, rows refetched none", "none")
end sub

sub test_ja3_patchCard()
    c = CreateObject("roSGNode", "ContentNode")
    c.addFields({ itemId: "b", progress: 0.0, resumeAt: 0.0, played: true, favorite: false, resumable: false, timeLeft: "", unplayed: 0 })
    data = HomeLive_userDataOf(v190h_msg(), ["b"])
    t_ok(HomeLive_patchCard(c, data), "patched")
    t_ok(c.favorite = true, "favourite set")
    t_ok(c.played = false, "unwatched")
    t_eq(c.timeLeft, "30m left", "time left")
    t_eq(c.liveRev, 1, "redraw signal")
    t_ok(HomeLive_patchCard(c, data), "again")
    t_eq(c.liveRev, 2, "bumped")
    o = CreateObject("roSGNode", "ContentNode")
    o.addFields({ itemId: "zz" })
    t_ok(not HomeLive_patchCard(o, data), "another title")
    t_ok(not HomeLive_patchCard(invalid, data), "no node")
    row = CreateObject("roSGNode", "ContentNode")
    row.appendChild(c)
    row.appendChild(o)
    root = CreateObject("roSGNode", "ContentNode")
    root.appendChild(row)
    t_eq(HomeLive_patchCards(root, data, true), 1, "rows: one card")
    t_eq(HomeLive_patchCards(row, data, false), 1, "grid: one card")
end sub

' ---------------------------------------------------------------- JA-12 library additions
sub test_ja12_latestRowIds()
    t_eq(Util_join(HomeLive_latestRowIds(["resume", "recent", "Labc", "libraries", "L", "favorites", "Ldef"]), ","), "recent,Labc,Ldef", "Recently Added and library rows")
    t_eq(HomeLive_latestRowIds(["resume", "nextup"]).count(), 0, "none")
end sub

sub test_ja12_mergedIds()
    t_eq(Util_join(HomeLive_mergedIds(["resume", "nextup"], ["recent", "resume"]), ","), "resume,nextup,recent", "union in order")
    t_eq(Util_join(HomeLive_mergedIds(invalid, ["recent"]), ","), "recent", "nothing running")
end sub
