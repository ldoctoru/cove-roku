' (review19 PR8) SearchLook: Search's groups and their order, the Favorites tabs, the tiles both lists use, the
' keyboard's monochrome palette and Now Playing's focus across a refresh (pure rules, build/staging/source).

sub test_pr8_search_groups_order()
    g = SearchLook_searchGroups()
    keys = []
    titles = []
    for each x in g
        keys.push(x.key)
        titles.push(x.title)
    end for
    t_eq(Util_join(keys, ","), "movies,series,people,collections,episodes", "Movies, then Series, then People; Collections and Episodes kept after them")
    t_eq(Util_join(titles, ","), "Movies,Series,People,Collections,Episodes", "group titles")
    t_eq(g[0].tile, "poster", "Movies: posters")
    t_eq(g[1].tile, "poster", "Series: posters")
    t_eq(g[2].tile, "person", "People: round photos")
    t_eq(g[3].tile, "poster", "Collections: posters")
    t_eq(g[4].tile, "landscape", "Episodes: wide cards")
end sub

sub test_pr8_search_group_of()
    t_eq(SearchLook_searchGroupOf("titles", "Movie"), "movies", "a film")
    t_eq(SearchLook_searchGroupOf("titles", "Video"), "movies", "a video with the films")
    t_eq(SearchLook_searchGroupOf("titles", "MusicVideo"), "movies", "a music video with the films")
    t_eq(SearchLook_searchGroupOf("titles", "Series"), "series", "a show")
    t_eq(SearchLook_searchGroupOf("people", "Person"), "people", "people")
    t_eq(SearchLook_searchGroupOf("collections", "BoxSet"), "collections", "collections")
    t_eq(SearchLook_searchGroupOf("episodes", "Episode"), "episodes", "episodes")
end sub

sub test_pr8_split_keeps_server_order()
    found = { titles: [{ itemType: "Movie", title: "B" }, { itemType: "Series", title: "S1" }, { itemType: "Video", title: "V" }, { itemType: "Series", title: "S2" }], people: [{ itemType: "Person", title: "P" }] }
    s = SearchLook_splitResults(found)
    t_eq(s.movies.count(), 2, "two in Movies")
    t_eq(s.movies[0].title + s.movies[1].title, "BV", "in the server's order")
    t_eq(s.series[0].title + s.series[1].title, "S1S2", "Series in order")
    t_eq(s.people.count(), 1, "people")
    t_eq(s.collections.count(), 0, "no collections answered: empty")
    t_eq(s.episodes.count(), 0, "no episodes answered: empty")
end sub

sub test_pr8_row_tiles()
    p = SearchLook_rowTile("poster", false)
    t_eq(p[0], 280, "poster tile: 240 card + 40 gap")
    t_eq(p[1], 12 + 360 + 16 + 60 + 10, "poster tile: lift room, the card, the caption 16 px under it, room below")
    l = SearchLook_rowTile("landscape", false)
    t_eq(l[0], 400, "wide tile")
    t_eq(l[1], 300, "wide tile height")
    c = SearchLook_rowTile("person", false)
    t_eq(c[0], 190, "person tile: 150 photo + 40")
    t_eq(c[1], 234, "person tile height")
    c = SearchLook_rowTile("person", true)
    t_eq(c[0], 230, "Cast & Crew Large: 190 photo")
    t_eq(SearchLook_rowLabelH(), 52, "row title room")
end sub

sub test_results_column()
    r = SearchLook_resultsList(false)
    t_eq(r.x + BrowseLook_tileCardX(), 760, "beside the keyboard: the first card at x 760")
    t_eq(760 + 4 * SearchLook_rowTile("poster", false)[0] - 40, 1840, "four posters end at the 80 px right inset")
    t_ok(r.w >= 4 * SearchLook_rowTile("poster", false)[0], "and fit the list")
    t_eq(r.x + r.w, 1920, "the list runs to the screen's edge")
    w = SearchLook_resultsList(true)
    t_eq(w.x + BrowseLook_tileCardX(), 80, "All groups: from the page's left inset")
    t_eq(w.w \ SearchLook_rowTile("poster", false)[0], 6, "six posters across")
    t_eq(w.w \ SearchLook_rowTile("landscape", false)[0], 4, "four wide cards")
    for each l in [r, w]
        t_eq(l.h, SearchLook_rowTile("poster", false)[1] + SearchLook_rowLabelH(), "a poster row and its title")
        t_eq(l.y, 44, "under the status line")
    end for
end sub

sub test_pr8_tile_kind()
    t_eq(SearchLook_tileKind(280), "search", "row tile: Search's poster")
    t_eq(SearchLook_tileKind(300), "library", "grid tile: library card")
    t_eq(SearchLook_tileKind(400), "landscape", "wide tile")
end sub

sub test_pr8_fav_tabs()
    tabs = SearchLook_favTabs()
    ids = []
    labels = []
    for each x in tabs
        ids.push(x.id)
        labels.push(x.label)
    end for
    t_eq(Util_join(labels, ","), "Movies,Series,Episodes,People,Collections", "five tabs, Collections fifth")
    t_eq(Util_join(ids, ","), "movies,series,episodes,people,collections", "tab ids")
    t_eq(SearchLook_favTabOf("Movie"), "movies", "film")
    t_eq(SearchLook_favTabOf("Video"), "movies", "video with films")
    t_eq(SearchLook_favTabOf("Series"), "series", "show")
    t_eq(SearchLook_favTabOf("Episode"), "episodes", "episode")
    t_eq(SearchLook_favTabOf("BoxSet"), "collections", "collection")
    t_eq(SearchLook_favTabOf("Person"), "people", "person")
end sub

sub test_pr8_fav_grid_tiles()
    b = SearchLook_gridTile("movies", false)
    t_eq(b.w, 300, "library card tile")
    t_eq(b.h, 488, "library card tile height")
    t_eq(b.columns, 6, "six across")
    e = SearchLook_gridTile("episodes", false)
    t_eq(e.w, 400, "episodes: wide")
    t_eq(e.columns, 4, "four across")
    pp = SearchLook_gridTile("people", false)
    t_eq(pp.w, 190, "people: round photo tile")
    t_eq(pp.columns, 9, "nine across")
    pl = SearchLook_gridTile("people", true)
    t_eq(pl.columns, 7, "Cast & Crew Large: seven across")
    t_eq(SearchLook_gridTile("collections", false).w, 300, "collections: library cards")
end sub

sub test_pr8_first_filled_tab()
    t_eq(SearchLook_firstFilledTab([0, 0, 3, 0, 0]), 2, "first tab with something")
    t_eq(SearchLook_firstFilledTab([1, 0, 3, 0, 0]), 0, "Movies when it has some")
    t_eq(SearchLook_firstFilledTab([0, 0, 0, 0, 0]), 0, "none: Movies")
end sub

sub test_pr8_fav_empty_text()
    t_eq(SearchLook_favEmptyText("movies"), "No favorite movies yet", "movies")
    t_eq(SearchLook_favEmptyText("people"), "No favorite people yet", "people")
    t_eq(SearchLook_favEmptyText("collections"), "No favorite collections yet", "collections")
end sub

sub test_pr8_keyboard_palette()
    k = SearchLook_keyboardColors()
    t_eq(k["KeyboardColor"], "0x000000FF", "black keyboard")
    t_eq(k["PrimaryTextColor"], "0xEDEDEDFF", "keys in the mono text colour")
    t_eq(k["FocusColor"], "0xFFFFFFFF", "focused key: pure white")
    t_eq(k["FocusItemColor"], "0x000000FF", "black label on it")
    for each key in k
        t_ok(LCase(k[key]).instr("52b54b") < 0, key + ": no green")
    end for
end sub

sub test_pr8_session_focus()
    t_eq(SearchLook_sessionFocus("b", 1, ["x", "a", "b", "c"]), 2, "the same session where it moved to")
    t_eq(SearchLook_sessionFocus("b", 1, ["a", "c"]), 1, "it ended: the card at its place")
    t_eq(SearchLook_sessionFocus("c", 2, ["a", "b"]), 1, "the last one ended: the one before it")
    t_eq(SearchLook_sessionFocus("", 0, []), -1, "nothing left")
    t_eq(SearchLook_sessionFocus("", -1, ["a"]), -1, "nothing focused before: unchanged")
end sub

' (review19 PR8 rework) Now Playing's keys: the server's session Id first, what the session shows without one
sub test_pr8_session_keys()
    a = { Id: "s1", UserName: "Ann", DeviceName: "TV", Client: "Cove", NowPlayingItem: { Id: "e1" } }
    a2 = { Id: "s1", UserName: "Ann", DeviceName: "TV", Client: "Cove", NowPlayingItem: { Id: "e2" } }
    twin = { Id: "s2", UserName: "Ann", DeviceName: "TV", Client: "Cove", NowPlayingItem: { Id: "e1" } }
    noId = { UserName: "Ann", DeviceName: "TV", Client: "Cove", NowPlayingItem: { Id: "e1" } }
    t_eq(SearchLook_sessionKey(a), "id:s1", "the session Id")
    t_eq(SearchLook_sessionKey(a2), SearchLook_sessionKey(a), "the next episode: the same session")
    t_ok(SearchLook_sessionKey(twin) <> SearchLook_sessionKey(a), "an identical session: another key")
    t_eq(SearchLook_sessionKey(noId), "e1|Ann|TV|Cove", "no Id: what it shows")
    t_eq(SearchLook_sessionContentKey(a), Live_sessionKeysOf([a]), "the same content key as the live connection's")
    t_ok(SearchLook_sessionListKey([a, twin]) <> SearchLook_sessionListKey([twin, a]), "identical sessions swapped: another list")
    t_ok(SearchLook_sessionListKey([a]) <> SearchLook_sessionListKey([a2]), "the next episode: another list")
    t_eq(SearchLook_sessionListKey([a, twin]), SearchLook_sessionListKey([a, twin]), "the same list: the same key")
    t_eq(SearchLook_sessionListKey([]), "", "none")
end sub

sub test_recent_selections()
    entries = {}
    for each q in ["one","two","three","four","five"," TWO "]
        entries = Items_updateSearch(entries, "a", q, true)
    end for
    t_eq(Util_join(Items_recentTerms(entries,"a"), ","), "TWO,five,four,three", "trim, deduplicate and cap")
    t_eq(Items_recentTerms(entries,"b").count(), 0, "another server")
    entries = Items_updateSearch(entries, "a", "", false)
    t_eq(Items_recentTerms(entries,"a").count(), 4, "clear query preserves history")
    entries = Items_updateSearch(entries, "a", "", false, true)
    t_eq(Items_recentTerms(entries,"a").count(), 0, "clear history")
    t_eq(Items_recallTerm(entries,"a"), "", "clear recall too")
    t_ok(Items_restricted({maxRating:"PG"}), "restricted directories suppressed")
end sub
