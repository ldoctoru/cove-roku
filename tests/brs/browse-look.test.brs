' (review19 PR5) Movies / Series / other libraries and See All in the monochrome look (source/BrowseLook.bs and the
' grid maths in source/LibGrid.bs): a library's cards 260 x 390 in 300 x 488 tiles (the card, the 40 px gap, the
' whole-px lift room and the two-line caption), See All's and Favorites' 270 x 405 in 298 x 505, both 6 across from
' x 80; wide See All cards 4 across; the page parts under the
' top bar with and without the Recommended / Browse / Collections tabs; the tabs a library gets; the Recommended
' shelves (existing presets, capped); the alphabet rail; the card view from existing data only (resume capsule,
' watched check, unwatched count, Dim Watched; no NEW without data); the paging maths over a 412-title library.

function t_bl_node(f as object) as object
    c = createObject("roSGNode", "ContentNode")
    c.addFields({ itemId: "", itemType: "", collectionType: "", meta: "", heroMeta: "", chip: "", overview: "", backdrop: "", logo: "", progress: 0.0, landscape: false, favorite: false, played: false, unplayed: 0, timeLeft: "", resumeAt: 0.0, resumable: false, episode: "" })
    extra = {}
    for each k in f
        if c.hasField(k) then c.setField(k, f[k]) else extra[k] = f[k]
    end for
    if extra.count() > 0 then c.addFields(extra)
    return c
end function

sub test_browse_tiles()
    b = BrowseLook_tileSize("browse")
    t_eq([b.cardW, b.cardH], [270, 405], "Browse card 270 x 405")
    t_eq(b.w, 298, "tile: the card and the 28 px gap")
    t_eq(b.h, 12 + 483 + 10, "tile: lift room above, the card with its two-line caption, room below")
    t_ok(Theme_monoLift(405) <= BrowseLook_tilePadTop(), "the 1.05 lift fits above the card")
    t_ok(Theme_monoLift(270) <= BrowseLook_tileCardX(), "and beside it")
    w = BrowseLook_tileSize("landscape")
    t_eq([w.cardW, w.cardH, w.w], [360, 200, 400], "wide See All card 360 x 200 in a 400 tile")
    t_eq(BrowseLook_columns("browse"), 6, "6 Browse cards across")
    t_eq(BrowseLook_columns("landscape"), 4, "4 wide cards across")
    t_eq(BrowseLook_gridX(), 66, "the grid 80 px in, less the tile's half gap")
    t_eq(BrowseLook_gridX() + BrowseLook_tileCardX(), 80, "the first card at x 80")
    right = BrowseLook_gridX() + BrowseLook_tileCardX() + 6 * b.w - 28
    t_ok(right = 1920 - 80, "6 cards end inside the 80 px right inset (" + Util_toText(right) + ")")
    t_eq(BrowseLook_cardKind(300), "browse", "a 300 tile: Browse card")
    t_eq(BrowseLook_cardKind(400), "landscape", "a 400 tile: wide card")
    t_eq(BrowseLook_cardKind(0), "browse", "before the size is known: Browse")
end sub

sub test_library_tiles()
    b = BrowseLook_tileSize("library")
    t_eq([b.cardW, b.cardH], [260, 390], "library card 260 x 390")
    t_eq(b.w, 300, "tile: the card and the 40 px gap")
    t_eq(b.h, 12 + 390 + 16 + 60 + 10, "tile: lift room, the card, the caption 16 px under it, room below")
    t_ok(Theme_monoLift(390) <= BrowseLook_tilePadTop(), "the lift fits above the card")
    t_ok(Theme_monoLift(260) <= BrowseLook_tileCardX("library"), "and beside it")
    t_ok(Theme_monoLift(390) <= BrowseLook_tilePadBottom(), "and the caption, down by the lift, stays inside the tile")
    t_eq(BrowseLook_columns("library"), 6, "6 across")
    t_eq(BrowseLook_gridX("library") + BrowseLook_tileCardX("library"), 80, "the first card at x 80")
    t_eq(80 + 6 * b.w - 40, 1920 - 80, "6 cards end at the 80 px right inset")
    t_eq(BrowseLook_tileSize("browse").w, 298, "See All and Favorites keep their tile")
end sub

sub test_library_audit_positions()
    seg = LibGrid_layout(true, true)
    t_eq(seg.segY, 140, "the tabs stay where they were")
    t_eq(seg.barY, 248, "sort and filter buttons at y 248")
    t_eq(seg.skeletonY, 332, "the first card at y 332")
    t_eq(seg.tileH, 488, "the library's tile")
    t_eq(seg.shelvesY, 214, "Recommended's shelves stay where they were")
    home = LibGrid_layout(false, true)
    t_eq([home.segY, home.barY, home.skeletonY, home.shelvesY], [116, 224, 308, 190], "opened from Home: the same steps under its own header")
    plain = LibGrid_layout(true, false)
    t_eq([plain.barY, plain.skeletonY, plain.shelvesY], [140, 224, 140], "no tabs: the buttons in their place")
end sub

sub test_browse_layout_in_shell()
    seg = LibGrid_layout(true, true)
    t_eq(seg.header, false, "under the top bar: no header of its own")
    t_ok(seg.segY >= ShellNav_barBottom(), "the tabs under the top bar")
    t_ok(seg.barY >= seg.segY + 56 + 8, "the buttons under the tabs")
    t_ok(seg.gridY + BrowseLook_tilePadTop() - Theme_monoLift(390) >= seg.barY + 52 + 8, "the lifted first row clear of the buttons")
    t_eq(seg.barX, 80, "tabs and buttons 80 px in")
    t_eq(seg.skeletonY, seg.gridY + BrowseLook_tilePadTop(), "loading cards where the cards go")
    t_ok(seg.gridY + BrowseLook_tileSize("library").h <= 1026, "the focused row with its caption inside action-safe")
    t_ok(seg.infoX + seg.infoW <= 1824, "the count inside the right margin")
    t_ok(seg.barX + seg.barRoom <= seg.infoX, "the buttons' room ends before the count")
    t_ok(seg.shelvesY >= seg.segY + 56 + 8, "Recommended's shelves under the tabs")
    t_ok(seg.railX >= 1840 + Theme_monoLift(260), "the alphabet rail right of the sixth column")
    t_ok(seg.railY + 28 * BrowseLook_railStep() <= 1040, "all 28 rail entries on screen")
    plain = LibGrid_layout(true, false)
    t_eq(plain.barY, seg.segY, "no tabs (Recently Added, a folder): the buttons take their place")
    t_eq(plain.gridY - plain.barY, seg.gridY - seg.barY, "the grid under them as before")
end sub

sub test_browse_layout_full_screen()
    lay = LibGrid_layout(false, true)
    t_eq(lay.header, true, "opened from Home's rows: its own header")
    t_ok(lay.segY >= 96 + 12, "the tabs under the header")
    t_ok(lay.gridY + BrowseLook_tileSize("library").h <= 1026, "the focused row inside action-safe")
    t_eq(lay.barX, 80, "80 px in")
    t_eq(LibGrid_layout(false, false).barY, lay.segY, "no tabs: the buttons take their place")
end sub

sub test_browse_seg_tabs()
    mv = BrowseLook_segTabs("movies", "")
    t_eq(BrowseLook_segIds(mv).join(","), "recommended,main,collections", "a movie library: Recommended, Browse, Collections")
    t_eq(BrowseLook_segLabels(mv).join(","), "Recommended,Browse,Collections", "their labels")
    t_eq(BrowseLook_segIds(BrowseLook_segTabs("tvshows", "")).join(","), "recommended,main", "a TV library: Recommended, Browse")
    t_eq(BrowseLook_segTabs("TvShows", "").count(), 2, "any case")
    t_eq(BrowseLook_segTabs("homevideos", "").count(), 0, "another library: no tabs (the buttons only)")
    t_eq(BrowseLook_segTabs("movies", "recent").count(), 0, "Recently Added: none")
    t_eq(BrowseLook_segTabs("movies", "favorites").count(), 0, "Favorites: none")
    t_eq(BrowseLook_segTabs("", "tag").count(), 0, "a genre page: none")
    t_eq(BrowseLook_segIndex(mv, "grid", "main"), 1, "Browse selected on the grid")
    t_eq(BrowseLook_segIndex(mv, "grid", "collections"), 2, "Collections")
    t_eq(BrowseLook_segIndex(mv, "recommended", "main"), 0, "Recommended")
    t_eq(BrowseLook_segIndex([], "grid", "main"), 0, "no tabs: 0")
end sub

sub test_browse_shelves()
    s = BrowseLook_shelves("lib7", "movies")
    t_eq(s.count(), 3, "three shelves")
    titles = []
    styles = []
    for each sh in s
        titles.push(sh.title)
        styles.push(sh.preset.style)
        t_eq(sh.preset.kind, "library", sh.title + ": the existing library preset (SeeAll.request)")
        t_eq(sh.preset.libId, "lib7", sh.title + ": this library")
        t_eq(sh.preset.collectionType, "movies", sh.title + ": its kind")
        t_ok(SeeAll_request(sh.preset, { uid: "u1", isJellyfin: false, rewatch: false, cutoff: "", hideWatched: false, nowIso: "", fields: "Fields=x" }).path <> "", sh.title + ": a request SeeAll already builds")
    end for
    t_eq(titles.join("|"), "Recently Added|Top Rated|Picked at Random", "their titles")
    t_eq(styles.join(","), "latest,top,random", "Latest, Top Rated, Random")
    t_eq(BrowseLook_shelfMax(), 20, "at most 20 cards a shelf")
    t_eq(BrowseLook_shelves("", "movies").count(), 0, "no library id: none")
end sub

sub test_browse_rail()
    t_eq(BrowseLook_railStep(), 24, "the rail's entries 24 px apart")
    r = BrowseLook_railLetters()
    t_eq(r.count(), 28, "All, # and A to Z")
    t_eq(r[0], "All", "All first")
    t_eq(r[1], "#", "then #")
    t_eq(r[2], "A", "then A")
    t_eq(r[27], "Z", "Z last")
    t_eq(BrowseLook_railIndex("C", "added", ""), 4, "a Letter filter: that letter, any sort")
    t_eq(BrowseLook_railIndex("#", "name", "B"), 1, "# filter")
    t_eq(BrowseLook_railIndex("", "name", "C"), 4, "Name sort: the focused title's letter")
    t_eq(BrowseLook_railIndex("", "name", "#"), 1, "a title starting with a digit")
    t_eq(BrowseLook_railIndex("", "name", ""), 0, "Name sort, no letter known: All")
    t_eq(BrowseLook_railIndex("", "added", "C"), -1, "another sort, no filter: none marked")
    t_ok(BrowseLook_railShown("grid", "name", ""), "Browse by Name: shown")
    t_ok(BrowseLook_railShown("grid", "rating", "D"), "a Letter filter: shown")
    t_ok(not BrowseLook_railShown("grid", "rating", ""), "by Rating: hidden")
    t_ok(not BrowseLook_railShown("recommended", "name", ""), "Recommended: hidden")
end sub

sub test_browse_card_view_existing_data()
    mv = t_bl_node({ itemId: "m1", itemType: "Movie", title: "Iron Orchard", shortDescriptionLine2: "2020", progress: 0.45, resumable: true })
    v = BrowseLook_cardView(mv, true, "browse")
    t_eq(v.kind, "browse", "a Browse card")
    t_eq(v.title, "Iron Orchard", "its title")
    t_eq(v.sub, "2020", "the year")
    t_eq(Int(v.progress * 100 + 0.5), 45, "the resume capsule from the resume point")
    t_ok(v.resume < 0, "no ring on a poster")
    t_ok(not v.placeholder, "a real card")
    w = t_bl_node({ itemId: "m2", itemType: "Movie", title: "Paper Moons", played: true })
    v = BrowseLook_cardView(w, true, "browse")
    t_ok(v.watched, "the watched check")
    t_ok(v.dim, "Dim Watched on: dimmed")
    t_ok(not BrowseLook_cardView(w, false, "browse").dim, "Dim Watched off: full")
    sr = t_bl_node({ itemId: "s1", itemType: "Series", title: "Glass Kingdom", unplayed: 7 })
    t_eq(BrowseLook_cardView(sr, true, "browse").badge, "7", "the unwatched count")
    t_eq(BrowseLook_cardView(t_bl_node({ itemId: "m3", itemType: "Movie", title: "Blue Hour" }), true, "browse").badge, "", "no NEW without data for it")
    ph = t_bl_node({ kind: "placeholder", itemId: "" })
    v = BrowseLook_cardView(ph, true, "browse")
    t_ok(v.placeholder, "a loading card")
    t_eq(v.title, "", "no caption on it")
    ep = t_bl_node({ itemId: "e1", itemType: "Episode", title: "Salt & Ember", landscape: true, episode: "S1:E2  ·  Tide", progress: 0.3, resumable: true, timeLeft: "20m left" })
    v = BrowseLook_cardView(ep, true, "landscape")
    t_eq(v.kind, "landscape", "a wide See All card")
    t_eq(Int(v.resume * 100 + 0.5), 30, "with the resume ring")
    t_eq(v.sub, "S1:E2  ·  20m left", "episode and time left")
    v = BrowseLook_cardView(ep, true, "browse")
    t_eq(v.kind, "browse", "the grid's own kind wins over the node's")
    t_eq(BrowseLook_cardView(invalid, true, "browse").title, "", "no node: an empty card")
end sub

' (400+ titles) the paging, placeholders, jumps and restore maths for 5 columns over a 412-title library
sub test_browse_412_titles()
    t_eq(LibGrid_cols(), 6, "6 columns")
    total = 412
    loaded = LibGrid_firstPage()
    asks = 1
    focused = 0
    while loaded < total
        if LibGrid_needsMore(focused, loaded, LibGrid_cols())
            loaded = loaded + LibGrid_nextPage()
            if loaded > total then loaded = total
            asks = asks + 1
        end if
        focused = focused + LibGrid_cols()
    end while
    t_eq(asks, 5, "36 then 96 at a time: 5 requests for 412")
    t_eq(LibGrid_placeholderCount(36, 5), 9, "rest of the row (4) + one row")
    t_eq(LibGrid_placeholderCount(35, 5), 5, "a full row: one row")
    screen = LibGrid_cols() * 2
    t_eq(LibGrid_jumpTarget(3, total, LibGrid_jumpSize(0, screen), true), 15, "Fast Forward: a screen on, same column")
    t_eq(LibGrid_jumpTarget(405, total, screen, true), 411, "stops at the last title")
    t_eq(LibGrid_cardsToShow(411), (68 + 3) * 6, "the last title's row and two more")
    t_eq(LibGrid_restoreLimit(411, LibGrid_restoreCap()), 420, "back on the last title: one request reaches it")
    t_eq(LibGrid_restoreTarget(411, total), 411, "landed on it")
end sub

' (review19 PR5 round 4) BrowseLook.isCurrent over the interleavings a library page sees, for each kind of late
' arrival, with the arguments LibraryScreen passes: every kind by the view generation captured when it started (a
' tab switch since drops it, shown or hidden), a shelf's answer and a grid page / refresh also by their own request
' generation. Back on the first tab (A → B → A) revives nothing of A's: what was still out is asked for again
sub test_browse_generation_matrix()
    kinds = [
        { id: "shelf answer", own: "shelf" },
        { id: "grid page / refresh", own: "page" },
        { id: "rest timer", own: "" },
        { id: "backdrop picture", own: "" },
        { id: "panel choice", own: "" },
    ]
    ' each interleaving since the start (tab switches, grid reloads / refreshes, shelf loads) and what stays current
    steps = [
        { id: "nothing", views: 0, page: 0, shelf: 0, current: "shelf answer,grid page / refresh,rest timer,backdrop picture,panel choice" },
        { id: "a tab switch", views: 1, page: 0, shelf: 0, current: "" },
        { id: "A to B to A", views: 2, page: 0, shelf: 0, current: "" },
        { id: "a grid reload or refresh", views: 0, page: 1, shelf: 0, current: "shelf answer,rest timer,backdrop picture,panel choice" },
        { id: "the shelves asked for again", views: 0, page: 0, shelf: 1, current: "grid page / refresh,rest timer,backdrop picture,panel choice" },
        { id: "a switch, then a new tab's first page", views: 1, page: 1, shelf: 0, current: "" },
        { id: "A to B to A, the shelves asked for again", views: 2, page: 0, shelf: 1, current: "" },
        { id: "a stale page (refresh and shelves again)", views: 0, page: 1, shelf: 1, current: "rest timer,backdrop picture,panel choice" },
    ]
    for each k in kinds
        for each s in steps
            startedView = 3
            nowView = startedView + s.views
            startedGen = 0
            nowGen = 0
            if k.own = "page"
                startedGen = 7
                nowGen = 7 + s.page
            else if k.own = "shelf"
                startedGen = 4
                nowGen = 4 + s.shelf
            end if
            want = Instr(1, "," + s.current + ",", "," + k.id + ",") > 0
            t_eq(BrowseLook_isCurrent(true, startedView, nowView, startedGen, nowGen), want, k.id + " after " + s.id)
            ' (another node: the timer a switch replaced, the other poster, an earlier load's task) never counts
            t_ok(not BrowseLook_isCurrent(false, startedView, nowView, startedGen, nowGen), k.id + " from a replaced node after " + s.id)
        end for
    end for
end sub

' (round 4) The backdrop picture a tab switch drops: the one asked for last while the front poster still loads it
' (just pointed at, loading, or failed: the back poster's is what is on screen); kept once loaded (cached or not),
' and nothing to drop with no picture asked for or the front pointed elsewhere
sub test_browse_poster_in_flight()
    t_ok(BrowseLook_posterInFlight("http://x/a", "http://x/a", ""), "just pointed at: dropped")
    t_ok(BrowseLook_posterInFlight("http://x/a", "http://x/a", "loading"), "loading: dropped")
    t_ok(BrowseLook_posterInFlight("http://x/a", "http://x/a", "failed"), "failed: dropped (the back picture is on screen)")
    t_ok(not BrowseLook_posterInFlight("http://x/a", "http://x/a", "ready"), "loaded (or cached): kept")
    t_ok(not BrowseLook_posterInFlight("", "", ""), "no picture asked for: nothing")
    t_ok(not BrowseLook_posterInFlight("", "http://x/a", "loading"), "front emptied: nothing")
    t_ok(not BrowseLook_posterInFlight("http://x/a", "http://x/b", "loading"), "front pointed at another url: nothing")
end sub
