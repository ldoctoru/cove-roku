sub test_supported_server()
    info = { id: "server123", ProductName: "Jellyfin Server", Version: "10.10.0", StartupWizardCompleted: true }
    t_eq(Servers_supportError(info), "", "minimum supported version")
    info.Version = "12.4.0"
    t_eq(Servers_supportError(info), "", "new major version")
    info.Version = "10.9.11"
    t_ok(Servers_supportError(info) <> "", "old Jellyfin is rejected")
    info.Version = "12bad.10"
    t_ok(Servers_supportError(info) <> "", "invalid version is rejected")
    info.Version = "10.10.1"
    info.StartupWizardCompleted = false
    t_ok(Servers_supportError(info) <> "", "incomplete setup is rejected")
    info.StartupWizardCompleted = true
    info.ProductName = "Emby Server"
    t_ok(Servers_supportError(info) <> "", "Emby is rejected")
    info.ProductName = "Not Jellyfin Server"
    t_ok(Servers_supportError(info) <> "", "lookalike product is rejected")
end sub

sub test_Emby_migration_preserves_Jellyfin()
    sec = CreateObject("roRegistrySection", "Cove")
    emby = { id: "emby1234abcd", type: "emby", url: "http://emby.test", cur: "goneuser1234", users: [{ i: "goneuser1234", r: "PG" }, { i: "sameuser1234" }] }
    jellyfin = { id: "jell1234abcd", type: "jellyfin", url: "https://jellyfin.test", cur: "sameuser1234", users: [{ i: "sameuser1234", t: "fixture" }] }
    sec.write("servers", FormatJson([emby, jellyfin]))
    sec.write("active", emby.id)
    sec.write("homeRows:" + emby.id + "@sameuser", "old")
    sec.write("homeRows:" + jellyfin.id + "@sameuser", "keep")
    sec.write("lib:emby1234:movies", "old")
    sec.write("lib:jell1234:movies", "keep")
    sec.write("subLang@goneuser", "old")
    sec.write("subLang@sameuser", "keep")
    sec.write("seriesLangs@sameuser", FormatJson([{ id: "emby1234:gone" }, { id: "jell1234:keep" }, { id: "legacy" }]))
    sec.write("newMedia", FormatJson([{ k: "emby1234:goneuser" }, { k: "jell1234:sameuser" }]))
    gone = emby.id + ":goneuser"
    keep = jellyfin.id + ":sameuser"
    cache = { order: [gone, keep] }
    cache[gone] = { lang: "eng" }
    cache[keep] = { lang: "ron" }
    sec.write("acctCache", FormatJson(cache))
    sec.flush()

    t_ok(Servers_migrateEmby(), "migration succeeds")
    t_eq(ParseJson(sec.read("servers")), [jellyfin], "Jellyfin record is preserved")
    t_ok(not sec.exists("active"), "removed server is no longer active")
    t_eq(sec.read("jfChooseProfile"), "1", "require an explicit profile choice")
    t_eq(sec.read("jfRemovedNotice"), "1", "notice is pending")
    t_ok(not sec.exists("homeRows:" + emby.id + "@sameuser"), "delete Emby scoped rows")
    t_eq(sec.read("homeRows:" + jellyfin.id + "@sameuser"), "keep", "preserve Jellyfin scoped rows")
    t_ok(not sec.exists("lib:emby1234:movies"), "delete Emby library")
    t_eq(sec.read("lib:jell1234:movies"), "keep", "preserve Jellyfin library")
    t_ok(not sec.exists("subLang@goneuser"), "delete removed profile preferences")
    t_eq(sec.read("subLang@sameuser"), "keep", "preserve shared profile tag")
    t_eq(ParseJson(sec.read("seriesLangs@sameuser")), [{ id: "jell1234:keep" }, { id: "legacy" }], "preserve identifiable Jellyfin and ambiguous legacy preferences")
    t_eq(ParseJson(sec.read("newMedia")), [{ k: "jell1234:sameuser" }], "only Jellyfin notices stay")
    savedCache = ParseJson(sec.read("acctCache"))
    t_eq(savedCache.order, [keep], "only Jellyfin account cache order stays")
    t_eq(savedCache[keep], cache[keep], "Jellyfin account defaults stay")
    t_ok(not savedCache.doesExist(gone), "Emby account defaults removed")
    sec.delete("jfRemovedNotice")
    t_ok(Servers_migrateEmby(), "migration is repeatable")
    t_ok(not sec.exists("jfRemovedNotice"), "notice does not repeat")
end sub

sub test_restricted_latest_query()
    movieQuery = HomeLayout_restrictedLatestQuery("films", "Movie")
    t_ok(movieQuery.instr("ParentId=films&Recursive=true") = 0, "library latest searches the entire library")
    t_ok(movieQuery.instr("IncludeItemTypes=Movie") >= 0, "movie library uses movie titles")
    tvQuery = HomeLayout_restrictedLatestQuery("shows", "Series")
    t_ok(tvQuery.instr("SortBy=DateLastContentAdded,SortName") >= 0, "TV latest sorts by the newest episode")
    t_ok(tvQuery.instr("IncludeItemTypes=Series") >= 0, "TV latest keeps one card per series")
    recentQuery = HomeLayout_restrictedLatestQuery("", "Movie,Series")
    t_ok(recentQuery.instr("ParentId") = -1, "server-wide row omits parent")
    t_ok(recentQuery.instr("CollapseBoxSetItems=false") >= 0, "no collection grouping on recently added titles")
end sub

sub test_jellyfin_parental_policy()
    policy = Account_fromUser({ Policy: { MaxParentalRating: 0, BlockUnratedItems: ["Movie", "Series"] } })
    t_eq(policy.parentalRating, "0", "score zero is a configured restriction")
    t_eq(policy.blockUnrated, ["Movie", "Series"], "retain the server's blocked unrated categories")
    policy = Account_fromUser({ Policy: { BlockUnratedItems: [] } })
    t_eq(policy.parentalRating, "", "a policy can have no maximum rating")
    t_eq(policy.blockUnrated, [], "known empty unrated categories")
    account = Account_fromUser({ Configuration: {} })
    t_eq(account.parentalRating, invalid, "missing policy has unknown limits")
end sub

sub test_jc14_canonical_authorization()
    srv = { url: "https://jf.example", type: "jellyfin", token: "test-token" }
    h = Api_headers(srv, true)
    t_ok(h["Authorization"].startsWith("MediaBrowser "), "canonical scheme")
    t_ok(Api_tokenInRequest({ headers: h }), "signed-in request")
    h = Api_headers(srv, false)
    t_ok(h["Authorization"].startsWith("MediaBrowser "), "anonymous sign-in still identifies the client")
    t_ok(not Api_tokenInRequest({ headers: h }), "anonymous request omits the saved token")
    t_ok(not Api_tokenInRequest({ headers: { "X-Emby-Token": "retired" } }), "retired token header is ignored")
end sub

sub test_jc10_canonical_routes_without_version_cache()
    base = "https://fresh.example/jellyfin"
    t_eq(Api_sentUrl(base + "/Users/u/Items?Limit=1"), base + "/Items?userId=u&Limit=1&CollapseBoxSetItems=false", "collection uses canonical route and grouping")
    t_eq(Api_sentUrl(base + "/Users/u/Items/Latest"), base + "/Items/Latest?userId=u", "Latest keeps its distinct route")
    t_eq(Api_sentUrl(base + "/Users/u/Items/id"), base + "/Items/id?userId=u", "item detail keeps its distinct route")
    t_eq(Api_sentUrl(base + "/Users/u"), base + "/Users/u", "user detail remains a user route")
end sub

sub test_core_next_up_uses_jellyfin_options_for_legacy_callers()
    t_eq(HomeLayout_nextUpQuery(false, true, "", true), "&enableRewatching=true&enableResumable=false", "legacy compatibility flag never disables Jellyfin Home options")
end sub

sub test_core_migration_discards_old_authorization_memory()
    sec = CreateObject("roRegistrySection", "Cove")
    sec.write("authShape", "[]")
    sec.flush()
    t_ok(Servers_migrateEmby(), "migration succeeds without retired servers")
    t_ok(not sec.exists("authShape"), "retired authorization cache removed")
end sub

sub test_jc2_startup_rows()
    enabled = ["libraries", "favorites", "Lmusic", "resume", "released", "because", "upcoming", "nextup", "recent"]
    t_eq(HomeLayout_startupRows(enabled, false), ["favorites", "resume", "released", "upcoming", "nextup", "recent"], "only rows independent of Views, in requested order")
    t_eq(HomeLayout_startupRows([], false), [], "Cove rows disabled")
    t_eq(HomeLayout_startupRows(enabled, true), ["resume", "nextup"], "server mode preloads only candidates from Jellyfin's layout")
end sub

sub test_jc9_live_account_event_scope()
    t_ok(Live_currentUserEvent("UserUpdated", { Id: "AB-CD" }, "abcd"), "matching update")
    t_ok(Live_currentUserEvent("UserDeleted", "AB-CD", "abcd"), "matching deletion")
    t_ok(not Live_currentUserEvent("UserUpdated", { Id: "different" }, "abcd"), "different account")
    t_ok(not Live_currentUserEvent("UserDeleted", invalid, "abcd"), "missing target")
    t_ok(not Live_currentUserEvent("UserDeleted", "", ""), "empty account")
end sub

sub test_jc9_restart_retry_window()
    t_eq(Live_restartRetrySecs(10, 0), 5, "restart starts at five seconds")
    t_eq(Live_restartRetrySecs(10, 119999), 5, "fast within two minutes")
    t_eq(Live_restartRetrySecs(10, 120000), Live_retrySecs(10), "ordinary backoff after window")
    t_eq(Live_restartRetrySecs(0, -1), Live_retrySecs(0), "ordinary close")
end sub

sub test_jc6_quick_connect_visible_code()
    t_ok(Api_quickConnectCodeValid("081234"), "six digits including the leading zero")
    t_ok(not Api_quickConnectCodeValid("secret"), "a secret-shaped string never renders as the visible code")
    t_ok(not Api_quickConnectCodeValid("1234567"), "seven digits")
    t_ok(not Api_quickConnectCodeValid("12345"), "five digits")
    t_ok(not Api_quickConnectCodeValid("123456" + chr(10)), "a code followed by a newline")
end sub
