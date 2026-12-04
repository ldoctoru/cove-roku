' v1.8.6: Jellyfin /Items lists say CollapseBoxSetItems=false unless the request chose (Api.groupingUrl and Api.sentUrl), so the server setting "Group movies into collections" can't turn films
' into collection cards in Home rows, the banner, Shuffle, notices, Recently Added or an ungrouped grid.

sub test_jg_groupingUrl_lists()
    u = "https://jf.example.com/Users/abc/Items?ParentId=1&IncludeItemTypes=Movie"
    t_eq(Api_groupingUrl(u), u + "&CollapseBoxSetItems=false", "user Items list")
    u = "https://jf.example.com/Items?userId=abc&IncludeItemTypes=Movie"
    t_eq(Api_groupingUrl(u), u + "&CollapseBoxSetItems=false", "fallback /Items list")
    u = "https://jf.example.com/jellyfin/Users/abc/Items"
    t_eq(Api_groupingUrl(u), u + "?CollapseBoxSetItems=false", "no query yet")
    u = "https://jf.example.com/Users/abc/Items?"
    t_eq(Api_groupingUrl(u), u + "CollapseBoxSetItems=false", "empty query")
end sub

sub test_jg_groupingUrl_unchanged()
    u = "https://jf.example.com/Users/abc/Items?IncludeItemTypes=Movie&CollapseBoxSetItems=true"
    t_eq(Api_groupingUrl(u), u, "Group Into Collections On kept")
    u = "https://jf.example.com/Users/abc/Items?collapseboxsetitems=false&Limit=5"
    t_eq(Api_groupingUrl(u), u, "already says no (any case)")
    u = "https://jf.example.com/Users/abc/Items/Latest?ParentId=1"
    t_eq(Api_groupingUrl(u), u, "Items/Latest")
    u = "https://jf.example.com/Users/abc/Items/123?Fields=MediaSources"
    t_eq(Api_groupingUrl(u), u, "one item")
    u = "https://jf.example.com/Shows/NextUp?UserId=abc"
    t_eq(Api_groupingUrl(u), u, "other route")
end sub
