' (review19 PR5) OK on every media card list opens the DETAILS page and never starts playback (Liviu, global rule);
' the Play key and the explicit Play / Resume buttons still play. Run by tests/scripts/browse-look.test.js with the
' REAL deployed handlers in their own test components (tests/brs/ok-library, ok-seeall, ok-detailspage and
' ok-rowlists.brs), keys through onKeyEvent with real focus:
'   library Browse grid (movie, series, episode, collection; a loading card does nothing), Recommended shelves,
'   See All (movie, episode, series, an Upcoming episode: its series), the series page's episode cards and extras
'   (and its cast / similar / collection rows), Search, Favorites, a person's page and New.
sub Main()
    t_begin("ok-cards")
    t_case("library_grid_ok_opens_details_for_every_kind")
    t_ok_library_grid()
    t_case("library_shelf_ok_opens_details")
    t_ok_library_shelf()
    t_case("library_play_key_plays_ok_key_is_the_grids")
    t_ok_library_play()
    t_case("library_options")
    t_library_options()
    t_case("see_all_ok_opens_details_play_plays")
    t_ok_seeall()
    t_case("series_page_episode_card_ok_opens_the_episode_details")
    t_ok_details_episode()
    t_case("series_page_extras_and_other_rows_open_details")
    t_ok_details_rows()
    t_case("series_page_play_key_still_plays_the_episode")
    t_ok_details_play()
    t_case("search_favorites_person_new_ok_open_details")
    t_ok_rowlists()
    t_end()
end sub

sub t_okd_open(a as dynamic, id as string, itemType as string, what as string)
    t_ok(Util_isAA(a), what + ": an action")
    if not Util_isAA(a) then return
    t_eq(a.id, "open", what + ": the details page, not playback")
    t_eq(a.itemId, id, what + ": that title")
    t_eq(a.itemType, itemType, what + ": its type")
end sub

function t_okd_cards() as object
    return [
        { itemId: "m1", itemType: "Movie", title: "Iron Orchard", progress: 0.4, resumable: true, resumeAt: 900.0 },
        { itemId: "s1", itemType: "Series", title: "Glass Kingdom", unplayed: 3 },
        { itemId: "e1", itemType: "Episode", title: "Salt & Ember", episode: "S1:E2  ·  Tide", progress: 0.5, resumable: true, resumeAt: 600.0 },
        { itemId: "b1", itemType: "BoxSet", title: "The Harbor Collection" },
        { kind: "placeholder", itemId: "", itemType: "" }
    ]
end function

sub t_ok_library_grid()
    lib = createObject("roSGNode", "OkLibrary")
    cards = t_okd_cards()
    t_okd_open(lib.callFunc("choose", { cards: cards, at: 0 }), "m1", "Movie", "library: a started film")
    t_okd_open(lib.callFunc("choose", { cards: cards, at: 1 }), "s1", "Series", "library: a series")
    t_okd_open(lib.callFunc("choose", { cards: cards, at: 2 }), "e1", "Episode", "library (Favorites): an episode with a resume point")
    t_okd_open(lib.callFunc("choose", { cards: cards, at: 3 }), "b1", "BoxSet", "library (Collections): a collection")
    t_ok(lib.callFunc("choose", { cards: cards, at: 4 }) = invalid, "library: a loading card does nothing")
end sub

sub t_ok_library_shelf()
    lib = createObject("roSGNode", "OkLibrary")
    rows = [[{ itemId: "m2", itemType: "Movie", title: "Paper Moons" }], [{ itemId: "x0", itemType: "Movie", title: "Other" }, { itemId: "e2", itemType: "Episode", title: "Wolf Season", episode: "S2:E1", progress: 0.2, resumable: true, resumeAt: 300.0 }, { itemId: "s2", itemType: "Series", title: "Echo Valley" }]]
    t_okd_open(lib.callFunc("shelf", { rows: rows, at: [0, 0] }), "m2", "Movie", "Recommended: a film")
    t_okd_open(lib.callFunc("shelf", { rows: rows, at: [1, 1] }), "e2", "Episode", "Recommended: a started episode")
    t_okd_open(lib.callFunc("shelf", { rows: rows, at: [1, 2] }), "s2", "Series", "Recommended: a series")
    t_ok(lib.callFunc("shelf", { rows: rows, at: [1, 7] }) = invalid, "Recommended: past the cards, nothing")
end sub

sub t_ok_library_play()
    lib = createObject("roSGNode", "OkLibrary")
    lib.callFunc("choose", { cards: t_okd_cards(), at: 2 })
    r = lib.callFunc("press", { where: "grid", key: "play" })
    t_ok(r.used, "Play on the grid: used")
    t_eq(r.asked, "e1", "Play: the focused card's play action")
    t_eq(r.action.id, "quickplay", "Play plays")
    r = lib.callFunc("press", { where: "grid", key: "OK" })
    t_ok(not r.used, "OK on the grid is the grid's own (itemSelected: the details page)")
    t_ok(r.action = invalid, "the page starts nothing itself on OK")
    t_eq(r.asked, "", "no play lookup on OK")
    lib.callFunc("shelf", { rows: [[{ itemId: "m2", itemType: "Movie", title: "Paper Moons" }]], at: [0, 0] })
    r = lib.callFunc("press", { where: "shelves", key: "play" })
    t_eq(r.asked, "m2", "Play on a shelf card: its play action")
    t_eq(r.action.id, "quickplay", "plays")
    r = lib.callFunc("press", { where: "shelves", key: "OK" })
    t_ok(not r.used and r.action = invalid, "OK on a shelf is the RowList's (rowItemSelected: details)")
    lib.callFunc("choose", { cards: t_okd_cards(), at: 4 })
    r = lib.callFunc("press", { where: "grid", key: "play" })
    t_ok(r.action = invalid, "Play on a loading card: nothing")
end sub

sub t_ok_seeall()
    sa = createObject("roSGNode", "OkSeeAll")
    cards = t_okd_cards()
    t_okd_open(sa.callFunc("choose", { cards: cards, at: 0 }), "m1", "Movie", "See All: a started film")
    t_okd_open(sa.callFunc("choose", { cards: cards, at: 1 }), "s1", "Series", "See All: a series")
    t_okd_open(sa.callFunc("choose", { cards: cards, at: 2 }), "e1", "Episode", "See All (Continue Watching): an episode")
    up = [{ itemId: "e5", itemType: "Episode", title: "Andor", upcoming: true, seriesId: "s5" }]
    t_okd_open(sa.callFunc("choose", { cards: up, at: 0 }), "s5", "Series", "See All (Upcoming): not aired, its series")
    r = sa.callFunc("press", { cards: cards, at: 2, key: "play" })
    t_ok(r.used, "Play used")
    t_eq(r.action.id, "quickplay", "See All: Play plays")
    t_eq(r.asked, "e1", "the focused episode")
    r = sa.callFunc("press", { cards: cards, at: 2, key: "OK" })
    t_ok(not r.used and r.action = invalid, "See All: OK is the grid's (details)")
end sub

sub t_ok_details_episode()
    d = createObject("roSGNode", "OkDetails")
    r = d.callFunc("choose", { row: "episodes", at: 1 })
    t_okd_open(r.open, "ep2", "Episode", "series page: an episode card with a resume point")
    t_eq(r.open.seriesId, "ser1", "with its series")
    t_eq(r.open.title, "The Tide", "the episode's name")
    t_eq(r.played, "", "nothing played")
    r = d.callFunc("choose", { row: "episodes", at: 0 })
    t_okd_open(r.open, "ep1", "Episode", "series page: an unwatched episode")
    t_eq(r.played, "", "nothing played")
end sub

sub t_ok_details_rows()
    d = createObject("roSGNode", "OkDetails")
    r = d.callFunc("choose", { row: "extras", at: 0 })
    t_okd_open(r.open, "x1", "Trailer", "extras: the trailer's page")
    t_eq(r.played, "", "not played on OK")
    t_okd_open(d.callFunc("choose", { row: "similar", at: 0 }).open, "sim1", "Movie", "More Like This")
    t_okd_open(d.callFunc("choose", { row: "cast", at: 0 }).open, "p1", "Person", "cast: the person's page")
    t_okd_open(d.callFunc("choose", { row: "box", at: 0 }).open, "bx1", "BoxSet", "the collection it is in")
end sub

sub t_ok_details_play()
    d = createObject("roSGNode", "OkDetails")
    r = d.callFunc("press", { row: "episodes", at: 1, key: "play" })
    t_eq(r.played, "ep2@1200", "Play on an episode card: that episode from its resume point")
    t_ok(not Util_isAA(r.open), "no page opened")
    r = d.callFunc("press", { row: "episodes", at: 0, key: "play" })
    t_eq(r.played, "ep1@0", "an unwatched one from the start")
    r = d.callFunc("press", { row: "extras", at: 0, key: "play" })
    t_eq(r.played, "extra0", "Play on an extra: plays it (as a trailer)")
end sub

sub t_ok_rowlists()
    rows = [[{ itemId: "m9", itemType: "Movie", title: "Heat" }], [{ itemId: "x", itemType: "Movie", title: "x" }, { itemId: "e9", itemType: "Episode", title: "Station", episode: "S1:E1", progress: 0.5, resumable: true, resumeAt: 700.0 }]]
    for each name in ["OkSearch", "OkFavorites", "OkPerson", "OkNotices"]
        s = createObject("roSGNode", name)
        t_okd_open(s.callFunc("choose", { rows: rows, at: [1, 1] }), "e9", "Episode", name + ": a started episode")
        t_okd_open(s.callFunc("choose", { rows: rows, at: [0, 0] }), "m9", "Movie", name + ": a film")
    end for
end sub

sub t_library_options()
    lib = createObject("roSGNode", "OkLibrary")
    film = {itemId:"m2",itemType:"Movie",title:"Film",playedKnown:true,favoriteKnown:true}
    series = {itemId:"s1",itemType:"Series",title:"Show",playedKnown:true,favoriteKnown:true}
    star = {key:"options"}
    lib.callFunc("choose", {cards:[series,film],at:0})
    r = lib.callFunc("menuStep", {start:"movies",move:1,key:"options"})
    t_eq([r.title,r.look,r.rows[0].id], ["Film","mono","watched"], "focus wins over selected")
    t_ok(r.url = invalid, "opening sends nothing")
    t_eq(lib.callFunc("menuStep",{cancel:true}).focus,"m2","cancel returns to film")
    lib.callFunc("menuStep",star)
    r = lib.callFunc("menuStep",{choice:"watched"})
    t_eq(r.url,"base/Users/u/PlayedItems/m2","target id")
    t_ok(lib.callFunc("menuStep",star).rows = invalid,"pending blocks duplicate")
    lib.callFunc("menuStep",{move:0,code:204})
    t_eq(lib.callFunc("menuStep",star).rows[0].id,"watched","other card untouched")
    lib.callFunc("menuStep",{cancel:true})
    t_eq(lib.callFunc("menuStep",{move:1,key:"options"}).rows[0].id,"unwatched","reopen after success")
    lib.callFunc("menuStep",{choice:"add"})
    t_eq(lib.callFunc("menuStep",{code:403}).feedback,"info","error feedback")
    t_eq(lib.callFunc("menuStep",star).rows[1].id,"add","no false favorite")
    lib.callFunc("menuStep",{choice:"add"})
    lib.callFunc("menuStep",{switch:true,code:200})
    t_eq(lib.callFunc("menuStep",star).rows[1].id,"add","old generation ignored")
    lib.callFunc("menuStep",{choice:"add"})
    lib.callFunc("menuStep",{server:{url:"base",userId:"other"},code:200})
    t_eq(lib.callFunc("menuStep",star).rows[1].id,"add","old profile ignored")
    t_eq(lib.callFunc("menuStep",{choice:"library"}).calls.peek(),"enterBar","toolbar")
    lib.callFunc("shelf",{rows:[[film,series]],at:[0,1]})
    r = lib.callFunc("menuStep",{start:"tvshows",key:"options"})
    t_eq(r.title,"Show","shelf title")
    r = lib.callFunc("menuStep",{choice:"watched"})
    t_ok(r.url = invalid and r.rows[0].id = "cancel","confirmation first")
    t_eq(lib.callFunc("menuStep",{choice:"cancel"}).focus,"s1","cancel returns to shelf")
    lib.callFunc("menuStep",star)
    lib.callFunc("menuStep",{choice:"watched"})
    t_eq(lib.callFunc("menuStep",{choice:"watched"}).url,"base/Users/u/PlayedItems/s1","confirmed series")
    lib.callFunc("menuStep",{code:200})
    lib.callFunc("menuStep",star)
    t_eq(lib.callFunc("menuStep",{choice:"unwatched"}).rows[1].id,"unwatched","reverse confirmation")
    lib.callFunc("menuStep",{cancel:true})
    lib.callFunc("menuStep",star)
    t_eq(lib.callFunc("menuStep",{choice:"library"}).calls.peek(),"enterSeg","tabs")
    lib.callFunc("menuStep",star)
    t_eq(lib.callFunc("menuStep",{choice:"open"}).action.itemId,"s1","shelf Details")
    lib.callFunc("choose",{cards:[film],at:0})
    lib.callFunc("menuStep",{start:"movies",filter:"unwatched",key:"options"})
    lib.callFunc("menuStep",{choice:"watched"})
    t_eq(lib.callFunc("menuStep",{code:204}).calls.peek(),"refresh","filtered reload")
    lib.callFunc("choose",{cards:[film],at:0})
    r = lib.callFunc("menuStep",{start:"movies",admin:true,key:"options"})
    t_eq(r.rows[2].id,"refresh","cached admin")
    t_ok(lib.callFunc("menuStep",{admin:false,choice:"refresh"}).url = invalid,"admin revoked")
    lib.callFunc("menuStep",{admin:true,key:"options"})
    t_eq(lib.callFunc("menuStep",{choice:"refresh"}).url,"base"+DetailsHead_refreshPath("m2"),"only focused film")
    lib.callFunc("menuStep",{code:204})
    lib.callFunc("menuStep",star)
    lib.callFunc("menuStep",{choice:"add"})
    lib.callFunc("menuStep",{code:200,server:{url:"another",userId:"u"}})
    t_eq(lib.callFunc("menuStep",star).rows[1].id,"add","old server ignored")
    lib.callFunc("menuStep",{choice:"add"})
    lib.callFunc("menuStep",{code:200,data:{IsFavorite:false}})
    t_eq(lib.callFunc("menuStep",star).rows[1].id,"add","server did not favorite")
    lib.callFunc("menuStep",{choice:"add"})
    lib.callFunc("menuStep",{code:204})
    t_eq(lib.callFunc("menuStep",star).rows[1].id,"remove","added")
    lib.callFunc("menuStep",{choice:"remove"})
    lib.callFunc("menuStep",{code:204})
    t_eq(lib.callFunc("menuStep",star).rows[1].id,"add","removed")
    lib.callFunc("menuStep",{cancel:true})
    lib.callFunc("choose",{cards:[{itemType:"Episode",itemId:"e1",title:"Episode"}],at:0})
    t_eq(lib.callFunc("menuStep",star).calls.peek(),"enterBar","non-title fallback")
    lib.callFunc("choose",{cards:[],at:0})
    t_eq(lib.callFunc("menuStep",star).calls.peek(),"enterBar","empty fallback")
end sub
