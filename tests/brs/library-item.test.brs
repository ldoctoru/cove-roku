function li_labels(rows as object) as object
    labels = []
    for each row in rows
        labels.push(row.label)
    end for
    return labels
end function

sub test_library_item_actions()
    s = { url: "base", userId: "u" }
    c = { itemId: "42", itemType: "Movie", title: "Test", playedKnown: true, favoriteKnown: true, played: false, favorite: false }
    t_eq(li_labels(LibraryItem_rows(c, s, true)), ["Mark as Watched", "Add to Favorites", "Refresh Metadata", "Details", "Library Options"], "admin movie")
    c.played = true
    c.favorite = true
    c.itemType = "Series"
    s.maxRating = "PG"
    t_eq(li_labels(LibraryItem_rows(c, s, true)), ["Mark as Unwatched", "Remove from Favorites", "Details", "Library Options"], "kids admin")
    c.playedKnown = false
    c.favoriteKnown = false
    s.maxRating = ""
    t_eq(li_labels(LibraryItem_rows(c, s, false)), ["Details", "Library Options"], "unknown flags and non-admin")
    for each action in ["watched", "unwatched"]
        confirm = LibraryItem_confirm(c, action)
        t_eq(confirm[0].id, "cancel", "safe default")
        t_ok(instr(1, confirm[1].label, "Test") > 0 and instr(1, lcase(confirm[1].label), action) > 0, "name and direction")
    end for
end sub

sub test_library_item_requests()
    s = { url: "base", userId: "u" }
    for each a in [["watched","POST","PlayedItems"],["unwatched","DELETE","PlayedItems"],["add","POST","FavoriteItems"],["remove","DELETE","FavoriteItems"]]
        r = LibraryItem_request(s, "42", a[0])
        t_eq([r.method,r.url,r.fallbackUrl], [a[1],"base/Users/u/"+a[2]+"/42","base/User"+a[2]+"/42?userId=u"], a[0])
    end for
    t_eq(LibraryItem_request(s, "42", "refresh").url, "base"+DetailsHead_refreshPath("42"), "single item metadata")
    t_eq(LibraryItem_request(s, "../Other", "add"), invalid, "unsafe")
    t_eq(LibraryItem_request(s, "42", "cancel"), invalid, "cancel")
    t_ok(LibraryItem_refilter("watched","unwatched") and LibraryItem_refilter("unwatched","watched") and LibraryItem_refilter("favourites","remove"), "leaves filter")
    t_ok(not LibraryItem_refilter("all","remove") and not LibraryItem_refilter("watched","add"), "keep position")
end sub

sub test_library_item_known_fields()
    s = {url:"base",userId:"u"}
    it = {Id:"m1",Type:"Movie",Name:"Film"}
    c = Items_node(s,it,false)
    t_eq([c.playedKnown,c.favoriteKnown],[false,false],"absent user data")
    it.UserData = {Played:false,IsFavorite:"false"}
    c = Items_node(s,it,false)
    t_eq([c.playedKnown,c.favoriteKnown],[true,false],"explicit boolean only")
    it.UserData = {Played:true,IsFavorite:false}
    c = Items_node(s,it,false)
    t_eq(li_labels(LibraryItem_rows(c,s,false)),["Mark as Unwatched","Add to Favorites","Details","Library Options"],"real card fields")
end sub
