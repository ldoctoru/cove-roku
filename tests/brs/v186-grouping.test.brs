' v1.8.6: Jellyfin /Items lists say CollapseBoxSetItems=false unless the request chose (Api.groupingUrl,
' Api.jellyfinOrigins, Api.sentUrl), so the server setting "Group movies into collections" can't turn films
' into collection cards in Home rows, the banner, Shuffle, notices, Recently Added or an ungrouped grid.

sub t186_clearReg()
    sec = createObject("roRegistrySection", "Cove")
    for each k in sec.getKeyList()
        sec.delete(k)
    end for
    sec.flush()
end sub

sub test_jg_groupingUrl_lists()
    u = "https://jf.example.com/Users/abc/Items?ParentId=1&IncludeItemTypes=Movie"
    t_eq(Api_groupingUrl(u, true), u + "&CollapseBoxSetItems=false", "user Items list")
    u = "https://jf.example.com/Items?userId=abc&IncludeItemTypes=Movie"
    t_eq(Api_groupingUrl(u, true), u + "&CollapseBoxSetItems=false", "fallback /Items list")
    u = "https://jf.example.com/jellyfin/Users/abc/Items"
    t_eq(Api_groupingUrl(u, true), u + "?CollapseBoxSetItems=false", "no query yet")
    u = "https://jf.example.com/Users/abc/Items?"
    t_eq(Api_groupingUrl(u, true), u + "CollapseBoxSetItems=false", "empty query")
end sub

sub test_jg_groupingUrl_unchanged()
    u = "https://jf.example.com/Users/abc/Items?IncludeItemTypes=Movie&CollapseBoxSetItems=true"
    t_eq(Api_groupingUrl(u, true), u, "Group Into Collections On kept")
    u = "https://jf.example.com/Users/abc/Items?collapseboxsetitems=false&Limit=5"
    t_eq(Api_groupingUrl(u, true), u, "already says no (any case)")
    u = "https://jf.example.com/Users/abc/Items/Latest?ParentId=1"
    t_eq(Api_groupingUrl(u, true), u, "Items/Latest")
    u = "https://jf.example.com/Users/abc/Items/123?Fields=MediaSources"
    t_eq(Api_groupingUrl(u, true), u, "one item")
    u = "https://jf.example.com/Shows/NextUp?UserId=abc"
    t_eq(Api_groupingUrl(u, true), u, "other route")
    u = "https://emby.example.com/Users/abc/Items?IncludeItemTypes=Movie"
    t_eq(Api_groupingUrl(u, false), u, "Emby unchanged")
end sub

sub test_jg_jellyfinOrigins()
    list = [{ url: "https://JF.example.com/", type: "jellyfin" }, { url: "http://192.168.1.5:8096", type: "emby" }, "x", { url: "", type: "jellyfin" }]
    o = Api_jellyfinOrigins(list)
    t_eq(o["https://jf.example.com:443"], true, "Jellyfin origin")
    t_eq(o["http://192.168.1.5:8096"], false, "Emby origin")
    t_eq(o.count(), 2, "bad entries skipped")
end sub

sub test_jg_sentUrl_bySavedServer()
    t186_clearReg()
    m.apiJfOrigins = invalid
    Servers_saveAll([{ id: "j1", name: "KongMax", url: "https://jf.example.com", type: "jellyfin", users: [] }, { id: "e1", name: "KongFlix", url: "https://emby.example.com", type: "emby", users: [] }])
    t_eq(Api_sentUrl("https://jf.example.com/Users/a/Items?Limit=1"), "https://jf.example.com/Users/a/Items?Limit=1&CollapseBoxSetItems=false", "saved Jellyfin")
    t_eq(Api_sentUrl("https://emby.example.com/Users/a/Items?Limit=1"), "https://emby.example.com/Users/a/Items?Limit=1", "saved Emby")
    t_eq(Api_sentUrl("https://new.example.com/Users/a/Items?Limit=1"), "https://new.example.com/Users/a/Items?Limit=1", "unknown server")
    ' a server added later in the same thread is picked up
    Servers_saveAll([{ id: "j2", name: "New", url: "https://new2.example.com", type: "jellyfin", users: [] }])
    t_eq(Api_sentUrl("https://new2.example.com/Items?x=1"), "https://new2.example.com/Items?x=1&CollapseBoxSetItems=false", "added later")
    t186_clearReg()
    m.apiJfOrigins = invalid
end sub
