' (review19 PR8) Search's and Favorites' cards and Now Playing's session card, run by tests/scripts/find-look.test.js
' on real nodes: the deployed components/search/CatalogTile (the RowList item of Search, the MarkupGrid item of
' Favorites) around the real UiCard, and components/nowplaying/SessionItem. The tile's width picks the card (280:
' Search's 240 x 360 poster, 300: the library's 260 x 390 card, 400: the 360 x 200 wide card); a person is the round
' photo with the initial until the photo is drawn (a photo that finishes for a tile's earlier person never hides
' the initial of the one it shows now); a long title stays one line at the card's width; a missing poster leaves
' the raised placeholder; the RowList's or the grid's focus lifts the card (one cue). A session card: long title
' on one line, no poster, paused / direct play, the progress fill, the white outline when focused.
sub Main()
    t_begin("find-tile")
    t_case("poster_tile_draws_the_240_poster_card")
    t_ft_poster()
    t_case("long_title_one_line_missing_poster_placeholder")
    t_ft_long()
    t_case("grid_and_wide_tiles")
    t_ft_kinds()
    t_case("person_round_photo_initial_and_late_photo")
    t_ft_person()
    t_case("person_photo_requests_kept_apart_late_ready_and_failure")
    t_ft_requests()
    t_case("row_and_grid_focus_light_one_card")
    t_ft_focus()
    t_case("session_card_text_progress_and_focus")
    t_ft_session()
    t_end()
end sub

function t_ft_node(f as object) as object
    c = createObject("roSGNode", "ContentNode")
    c.addFields({ itemId: "", itemType: "", collectionType: "", kind: "", progress: 0.0, landscape: false, played: false, unplayed: 0, resumable: false, episode: "", timeLeft: "" })
    extra = {}
    for each k in f
        if k = "title"
            c.title = f.title
        else if k = "hdPosterUrl"
            c.hdPosterUrl = f.hdPosterUrl
        else if k = "shortDescriptionLine2"
            c.shortDescriptionLine2 = f.shortDescriptionLine2
        else if c.hasField(k)
            c.setField(k, f[k])
        else
            extra[k] = f[k]
        end if
    end for
    if extra.count() > 0 then c.addFields(extra)
    return c
end function

' A CatalogTile as its list makes one: the tile's size, then the content
function t_ft_tile(c as object, w as integer, h as integer) as object
    b = createObject("roSGNode", "CatalogTile")
    b.width = w
    b.height = h
    b.itemContent = c
    return b
end function

sub t_ft_poster()
    t = SearchLook_rowTile("poster", false)
    b = t_ft_tile(t_ft_node({ itemId: "m1", itemType: "Movie", title: "Northern Lights", shortDescriptionLine2: "2025", hdPosterUrl: "http://x/p1.jpg" }), t[0], t[1])
    card = b.getChild(0)
    t_eq(b.look, "card", "a title card")
    t_ok(card.visible, "the card shows")
    t_ok(not b.getChild(1).visible, "no person tile")
    t_eq(card.kind, "search", "Search's poster")
    t_eq([card.controlWidth, card.cardHeight], [240, 360], "240 x 360")
    art = card.getChild(0).getChild(2)
    t_eq([art.loadWidth, art.loadHeight], [240, 360], "its picture decoded at that size")
    t_eq([card.getChild(1).horizAlign, card.getChild(1).translation], ["center", [0, 376]], "the caption centred, 16 px under it")
    t_eq(card.uri, "http://x/p1.jpg", "its poster")
    t_eq(card.title, "Northern Lights", "the title")
    t_eq(card.sub, "2025", "the year")
    t_eq(card.translation[0], 20, "half the gap in")
    t_eq(card.translation[1], 12, "the lift room above")
    t_ok(not card.focused, "unlit at rest")
end sub

sub t_ft_long()
    t = SearchLook_rowTile("poster", false)
    long = "The Extraordinarily Long Title Of A Film That Never Ends Anywhere"
    b = t_ft_tile(t_ft_node({ itemId: "m1", itemType: "Movie", title: long, hdPosterUrl: "" }), t[0], t[1])
    card = b.getChild(0)
    title = card.getChild(1)
    t_eq(title.text, long, "the whole title given to the label")
    t_eq(title.width, 240, "cut at the card's width")
    t_ok(not title.wrap, "one line")
    t_eq(card.uri, "", "no poster")
    body = card.getChild(0)
    t_ok(not body.getChild(2).visible, "no art drawn")
    t_ok(body.getChild(1).visible, "the raised placeholder")
end sub

sub t_ft_kinds()
    g = SearchLook_gridTile("movies", false)
    b = t_ft_tile(t_ft_node({ itemId: "m1", itemType: "Movie", title: "Paper Moons" }), g.w, g.h)
    card = b.getChild(0)
    t_eq(card.kind, "library", "a Favorites grid tile: the library's card")
    t_eq([card.controlWidth, card.cardHeight], [260, 390], "260 x 390")
    t_eq(card.translation, [20, 12], "half the 40 px gap in, the lift room above")
    w = SearchLook_rowTile("landscape", false)
    b = t_ft_tile(t_ft_node({ itemId: "e1", itemType: "Episode", title: "Iron Orchard", landscape: true, progress: 0.4, resumable: true, episode: "S1:E2  ·  Pilot" }), w[0], w[1])
    card = b.getChild(0)
    t_eq(card.kind, "landscape", "a wide tile: the 360 x 200 card")
    t_ok(card.resume >= 0, "the resume ring for a resume point")
    t_eq(card.sub, "S1:E2", "the episode under it")
end sub

sub t_ft_person()
    t = SearchLook_rowTile("person", false)
    b = t_ft_tile(t_ft_node({ itemId: "p1", itemType: "Person", kind: "person", title: "Nora North", shortDescriptionLine2: "", hdPosterUrl: "" }), t[0], t[1])
    person = b.getChild(1)
    t_eq(b.look, "person", "a person")
    t_ok(person.visible, "the round photo tile")
    t_ok(not b.getChild(0).visible, "no title card")
    t_eq(person.getChild(5).text, "Nora North", "the name")
    t_eq(person.getChild(1).text, "N", "the initial")
    t_ok(person.getChild(1).visible, "shown without a photo")
    t_eq(person.getChild(2).width, 150, "150 px photo")
    b.itemContent = t_ft_node({ itemId: "p2", itemType: "Person", kind: "person", title: "Ada Ames", hdPosterUrl: "http://x/ada.jpg" })
    photo = person.getChild(2)
    t_eq(photo.uri, "http://x/ada.jpg", "the photo asked for")
    t_ok(person.getChild(1).visible, "the initial until it is drawn")
    b.itemContent = t_ft_node({ itemId: "p3", itemType: "Person", kind: "person", title: "Zed Zane", hdPosterUrl: "" })
    t_eq(person.getChild(1).text, "Z", "the recycled tile's person")
    photo.loadStatus = "ready"
    t_ok(person.getChild(1).visible, "Ada's photo finishing late doesn't hide Zed's initial")
    b.itemContent = t_ft_node({ itemId: "p2", itemType: "Person", kind: "person", title: "Ada Ames", hdPosterUrl: "http://x/ada.jpg" })
    ' (the photo this request's: the tile's photo Poster now)
    photo = person.getChild(2)
    photo.loadStatus = "ready"
    t_ok(not person.getChild(1).visible, "the photo drawn for its own person: the initial goes")
end sub

' (review19 PR8 rework) A person tile recycled from A to B: each photo request its own Poster (A's detached), so A's
' photo finishing or failing late neither hides B's initial nor reports a failure; B's own load does; B failing,
' then asked for again, is a new request
sub t_ft_requests()
    g = createObject("roSGNode", "FindGlobal")
    t = SearchLook_rowTile("person", false)
    b = t_ft_tile(t_ft_node({ itemId: "pa", itemType: "Person", kind: "person", title: "Ada Ames", hdPosterUrl: "http://x/a.jpg" }), t[0], t[1])
    person = b.getChild(1)
    pa = person.getChild(2)
    t_eq(pa.uri, "http://x/a.jpg", "A's photo asked for")
    b.itemContent = t_ft_node({ itemId: "pb", itemType: "Person", kind: "person", title: "Bo Berg", hdPosterUrl: "http://x/b.jpg" })
    pb = person.getChild(2)
    t_eq(pb.uri, "http://x/b.jpg", "B's photo asked for, in the photo's place")
    t_ok(not pb.isSameNode(pa), "B's request: its own Poster")
    t_ok(pa.getParent() = invalid, "A's Poster detached")
    t_eq(person.getChildCount(), 7, "one photo Poster")
    t_eq(pb.width, 150, "the photo's size")
    t_eq(pb.loadWidth, 150, "loaded at it")
    t_eq(person.getChild(1).text, "B", "B's initial")
    g.callFunc("arm", {})
    pa.loadStatus = "ready"
    t_ok(person.getChild(1).visible, "A ready late: B's initial stays")
    pa.loadStatus = "failed"
    t_eq(g.callFunc("lastFail", {}).kind, invalid, "A failing late: no failure reported")
    t_ok(person.getChild(1).visible, "B's initial still")
    pb.loadStatus = "ready"
    t_ok(not person.getChild(1).visible, "B drawn: its initial goes")
    t_eq(g.callFunc("lastFail", {}).kind, invalid, "nothing failed")
    b.itemContent = t_ft_node({ itemId: "pc", itemType: "Person", kind: "person", title: "Cy Cole", hdPosterUrl: "http://x/c.jpg" })
    pc = person.getChild(2)
    t_ok(person.getChild(1).visible, "C's initial until its photo")
    pb.loadStatus = "failed"
    t_eq(g.callFunc("lastFail", {}).kind, invalid, "B failing late: nothing for C")
    pc.loadStatus = "failed"
    t_eq(g.callFunc("lastFail", {}).kind, "card", "C's own failure reported")
    t_ok(person.getChild(1).visible, "C's initial kept")
    b.itemContent = t_ft_node({ itemId: "pc", itemType: "Person", kind: "person", title: "Cy Cole", hdPosterUrl: "http://x/c.jpg" })
    pc2 = person.getChild(2)
    t_ok(not pc2.isSameNode(pc), "C again after its failure: a new request")
    t_eq(pc2.uri, "http://x/c.jpg", "for the same picture")
    b.itemContent = t_ft_node({ itemId: "pc", itemType: "Person", kind: "person", title: "Cy Cole", hdPosterUrl: "http://x/c.jpg" })
    t_ok(person.getChild(2).isSameNode(pc2), "the same picture still loading: the same request")
    b.itemContent = t_ft_node({ itemId: "pd", itemType: "Person", kind: "person", title: "Di Dunn", hdPosterUrl: "" })
    t_eq(person.getChild(2).uri, "", "no photo: none asked for")
    pc2.loadStatus = "ready"
    t_ok(person.getChild(1).visible, "C's photo landing late: D's initial stays")
end sub

sub t_ft_focus()
    t = SearchLook_rowTile("poster", false)
    b = t_ft_tile(t_ft_node({ itemId: "m1", itemType: "Movie", title: "Lit" }), t[0], t[1])
    card = b.getChild(0)
    b.rowListHasFocus = true
    b.focusPercent = 1.0
    t_ok(card.focused, "the results' focused card lifts")
    o = card.getChild(0).getChild(11)
    t_eq([o.translation, o.width, o.height], [[-6, -9], 252, 378], "1.05 by whole px")
    t_eq(card.getChild(1).translation, [0, 385], "its caption goes down with it")
    t_ok(card.translation[1] + card.getChild(2).translation[1] + 26 <= t[1], "still inside the tile the list clips to")
    b.rowFocusPercent = 0.2
    t_ok(not card.focused, "not while its row slides away")
    b.rowFocusPercent = 1.0
    b.rowListHasFocus = false
    t_ok(not card.focused, "the keyboard has the remote: unlit")
    g = SearchLook_gridTile("movies", false)
    gb = t_ft_tile(t_ft_node({ itemId: "m2", itemType: "Movie", title: "Grid" }), g.w, g.h)
    gb.gridHasFocus = true
    gb.focusPercent = 1.0
    t_ok(gb.getChild(0).focused, "the grid's focused card lifts")
    t_eq(gb.getChild(0).getChild(0).getChild(11).translation, [-7, -10], "as in the library")
    gb.focusPercent = 0.3
    t_ok(not gb.getChild(0).focused, "not half-lit while the grid moves")
    p = SearchLook_rowTile("person", false)
    pb = t_ft_tile(t_ft_node({ itemId: "p1", itemType: "Person", kind: "person", title: "Nora North" }), p[0], p[1])
    pb.rowListHasFocus = true
    pb.focusPercent = 1.0
    t_ok(pb.getChild(1).getChild(4).visible, "a focused person: the white ring")
    pb.focusPercent = 0.0
    t_ok(not pb.getChild(1).getChild(4).visible, "unfocused: no ring")
end sub

sub t_ft_session()
    c = createObject("roSGNode", "ContentNode")
    c.addFields({ itemId: "i1", itemType: "Episode", line2: "S1:E2  ·  Pilot", who: "ann", where: "TV  ·  Cove", pos: "", frac: 0.25, paused: true, method: "Direct play", liveRev: 0, nonBackdropArt: "", sessionKey: "k" })
    long = "A Very Long Series Name That Goes On And On Beyond Any Card Width"
    c.title = long
    c.hdPosterUrl = ""
    s = createObject("roSGNode", "SessionItem")
    s.itemContent = c
    c.pos = "15:00 / 1:00:00"
    t_eq(s.getChild(2).uri, "", "no poster")
    t_ok(s.getChild(1).visible, "the raised placeholder under it")
    title = s.getChild(3)
    t_eq(title.text, long, "the whole title")
    t_ok(not title.wrap, "one line")
    t_eq(title.width, 660, "cut at the card's text width")
    t_eq(s.getChild(4).text, "S1:E2  ·  Pilot", "the episode")
    t_eq(s.getChild(5).text, "ann   ·   TV  ·  Cove", "who and where")
    t_eq(s.getChild(7).width, 109, "the fill a quarter of the track (1 px inside)")
    t_case("session_fill_bounds")
    for each sample in [[0.0, 0], [0.001, 0], [0.25, 109], [1.5, 438]]
        c.frac = sample[0]
        c.liveRev = c.liveRev + 1
        t_eq(s.getChild(7).visible, sample[1] > 0, "only nonzero fill visible")
        t_eq(s.getChild(7).width, sample[1], "bounded fill")
    end for
    t_eq(s.getChild(8).text, "15:00 / 1:00:00", "the position")
    t_eq(s.getChild(9).text, "Paused   ·   Direct play", "paused and how it plays")
    t_ok(not s.getChild(10).visible, "no outline at rest")
    s.gridHasFocus = true
    s.focusPercent = 1.0
    t_ok(s.getChild(10).visible, "focused: the white outline")
    t_eq(s.getChild(0).blendColor, "0xFFFFFF24", "and the selected fill")
    s.focusPercent = 0.0
    t_ok(not s.getChild(10).visible, "unfocused again")
    t_eq(s.getChild(0).blendColor, "0xFFFFFF12", "the resting fill")
end sub
