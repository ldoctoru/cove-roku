' (review19 PR5) The library and See All grid card: real BrowseCard nodes (the deployed components/library/BrowseCard,
' the MarkupGrid item of LibraryScreen and SeeAllScreen) around real UiCards, run by tests/scripts/browse-look.test.js.
' A content node (as Items.node builds it) becomes a 260 x 390 library card in its 300 x 488 tile (a 400-wide tile: the
' 360 x 200 wide card of a wide See All list); the resume capsule, the watched check, the unwatched count and Dim
' Watched from the node's own data (no NEW without data); a loading placeholder; a long title on one line at the
' card's width; the grid's focus fields lift the card by whole px with the outline (one cue, no blur); a live change
' (liveRev) and a recycled tile draw it again.
sub Main()
    t_begin("browse-card")
    t_case("movie_is_a_260_by_390_library_card_with_the_resume_capsule")
    t_bc_movie()
    t_case("watched_title_check_and_dim")
    t_bc_watched()
    t_case("series_count_badge_and_no_new_without_data")
    t_bc_series()
    t_case("placeholder_card_has_no_caption_and_no_lift")
    t_bc_placeholder()
    t_case("long_title_one_line_at_the_card_width")
    t_bc_long()
    t_case("grid_focus_lifts_whole_px_with_one_cue")
    t_bc_focus()
    t_case("wide_tile_draws_the_wide_card_with_the_ring")
    t_bc_wide()
    t_case("live_change_and_recycled_tile_draw_again")
    t_bc_live()
    t_case("library_card_260_by_390_with_a_centred_caption")
    t_bc_library()
    t_case("library_card_lifts_whole_px_and_its_caption_goes_down_with_it")
    t_bc_library_focus()
    root = createObject("roSGNode", "ContentNode")
    root.addFields({ picturesHidden: false })
    parent = root
    c = t_bc_node({ title: "Test", itemType: "Movie", hdPosterUrl: "https://example.org/a" })
    parent.appendChild(c)
    tile = t_bc_item(c)
    card = t_bc_card(tile)
    root.picturesHidden = true
    t_eq(card.uri, "", "instantiated remote poster released")
    late = t_bc_node({ title: "Late", itemType: "Movie", hdPosterUrl: "https://example.org/b" })
    parent.appendChild(late)
    tile.itemContent = late
    t_eq(card.uri, "", "late append stays hidden")
    late.hdPosterUrl = "https://example.org/c"
    root.picturesHidden = false
    t_eq(card.uri, late.hdPosterUrl, "recycled tile uses current URL")
    other = createObject("roSGNode", "ContentNode")
    other.addFields({ picturesHidden: true })
    nextCard = t_bc_node({ itemType: "Movie", hdPosterUrl: "https://example.org/d" })
    other.appendChild(nextCard)
    tile.itemContent = nextCard
    root.picturesHidden = true
    root.picturesHidden = false
    t_eq(card.uri, "", "old root cannot restore a replacement")
    other.picturesHidden = false
    t_eq(card.uri, nextCard.hdPosterUrl, "replacement restored")
    t_end()
end sub

function t_bc_node(f as object) as object
    c = createObject("roSGNode", "ContentNode")
    c.addFields({ itemId: "", itemType: "", collectionType: "", meta: "", heroMeta: "", chip: "", overview: "", backdrop: "", logo: "", progress: 0.0, landscape: false, favorite: false, played: false, unplayed: 0, timeLeft: "", resumeAt: 0.0, resumable: false, episode: "" })
    extra = {}
    for each k in f
        if c.hasField(k) then c.setField(k, f[k]) else extra[k] = f[k]
    end for
    if extra.count() > 0 then c.addFields(extra)
    return c
end function

' A BrowseCard as the MarkupGrid makes one: the tile's size, then the content (sizeFirst false: the other order)
function t_bc_item(c as object, kind = "library" as string, sizeFirst = true as boolean) as object
    s = BrowseLook_tileSize(kind)
    b = createObject("roSGNode", "BrowseCard")
    if sizeFirst
        b.width = s.w
        b.height = s.h
        b.itemContent = c
    else
        b.itemContent = c
        b.width = s.w
        b.height = s.h
    end if
    return b
end function

function t_bc_card(b as object) as object
    return b.getChild(0)
end function

sub t_bc_movie()
    c = t_bc_node({ itemId: "m1", itemType: "Movie", title: "Iron Orchard", shortDescriptionLine2: "2020", progress: 0.45, resumable: true, hdPosterUrl: "http://srv/m1.jpg" })
    for each first in [true, false]
        k = t_bc_card(t_bc_item(c, "library", first))
        what = "size first"
        if not first then what = "content first"
        t_eq(k.subtype(), "UiCard", what + ": the PR2 card")
        t_eq(k.kind, "library", what + ": the library's kind")
        t_eq([k.controlWidth, k.cardHeight], [260, 390], what + ": 260 x 390")
        t_eq(k.title, "Iron Orchard", what + ": its title")
        t_eq(k.sub, "2020", what + ": the year")
        t_eq(Int(k.progress * 100 + 0.5), 45, what + ": the inset resume capsule")
        t_ok(k.resume < 0, what + ": no ring on a poster")
        t_eq(k.uri, "http://srv/m1.jpg", what + ": its picture")
        t_eq(k.translation, [20, 12], what + ": half the gap in, the lift room above")
    end for
end sub

sub t_bc_watched()
    c = t_bc_node({ itemId: "m2", itemType: "Movie", title: "The Last Harbor", shortDescriptionLine2: "2019", played: true })
    k = t_bc_card(t_bc_item(c))
    t_ok(k.watched, "the watched check")
    t_ok(k.findNode("check").visible, "drawn")
    t_ok(k.dim, "Dim Watched (on by default)")
    t_eq(Int(k.findNode("art").opacity * 10 + 0.5), 6, "the art at 60 %")
    t_ok(k.progress < 0, "no capsule")
end sub

sub t_bc_series()
    k = t_bc_card(t_bc_item(t_bc_node({ itemId: "s1", itemType: "Series", title: "Glass Kingdom", unplayed: 7 })))
    t_eq(k.badge, "7", "the unwatched count in the badge slot")
    t_ok(k.findNode("badgeBg").visible, "drawn")
    k2 = t_bc_card(t_bc_item(t_bc_node({ itemId: "m3", itemType: "Movie", title: "Blue Hour" })))
    t_eq(k2.badge, "", "nothing the data doesn't say: no NEW")
    t_ok(not k2.findNode("badgeBg").visible, "no badge drawn")
end sub

sub t_bc_placeholder()
    b = t_bc_item(t_bc_node({ kind: "placeholder", itemId: "" }))
    k = t_bc_card(b)
    t_eq(k.title, "", "no title")
    t_eq(k.uri, "", "no picture: the placeholder surface")
    b.gridHasFocus = true
    b.focusPercent = 1.0
    t_ok(not k.focused, "a loading card is not lifted")
end sub

sub t_bc_long()
    long = "The Extraordinarily Long Title Of A Film That Never Fits On One Line Anywhere At All"
    k = t_bc_card(t_bc_item(t_bc_node({ itemId: "m4", itemType: "Movie", title: long, shortDescriptionLine2: "2001" })))
    t_eq(k.title, long, "the whole title given")
    lb = k.getChild(1)
    t_eq(lb.width, 260, "cut at the card's width")
    t_ok(not lb.wrap, "on one line")
    t_eq(k.getChild(2).width, 260, "the second line too")
end sub

sub t_bc_focus()
    b = t_bc_item(t_bc_node({ itemId: "m5", itemType: "Movie", title: "Dark Meridian", shortDescriptionLine2: "2022" }))
    k = t_bc_card(b)
    t_ok(not k.focused, "at rest")
    b.gridHasFocus = true
    b.focusPercent = 1.0
    t_ok(k.focused, "focused: lifted")
    o = k.findNode("outline")
    t_ok(o.visible, "the white outline")
    t_eq(o.width, 274, "lifted 1.05 by whole px (width)")
    t_eq(o.height, 410, "lifted 1.05 by whole px (height)")
    t_eq(o.translation, [-7, -10], "the same whole px each side")
    t_eq(k.getChild(1).width, 260, "the caption keeps its size (no scale)")
    b.focusPercent = 0.4
    t_ok(not k.focused, "moving away: not lifted (no half state)")
    b.focusPercent = 1.0
    b.gridHasFocus = false
    t_ok(not k.focused, "the grid without the remote (bar, buttons, tabs): no card lit")
end sub

sub t_bc_wide()
    c = t_bc_node({ itemId: "e1", itemType: "Episode", title: "Salt & Ember", landscape: true, episode: "S1:E2  ·  Tide", progress: 0.3, resumable: true, timeLeft: "20m left" })
    k = t_bc_card(t_bc_item(c, "landscape"))
    t_eq(k.kind, "landscape", "360 x 200")
    t_eq([k.controlWidth, k.cardHeight], [360, 200], "its size")
    t_eq(Int(k.resume * 100 + 0.5), 30, "the white resume ring")
    t_eq(k.sub, "S1:E2  ·  20m left", "episode and time left")
end sub

' A LibraryCard (a library's grid) in its tile
function t_bc_lib(f as object) as object
    s = BrowseLook_tileSize("library")
    b = createObject("roSGNode", "LibraryCard")
    b.width = s.w
    b.height = s.h
    b.itemContent = t_bc_node(f)
    return b
end function

sub t_bc_library()
    k = t_bc_card(t_bc_lib({ itemId: "m8", itemType: "Movie", title: "Iron Orchard", shortDescriptionLine2: "2020", progress: 0.45, resumable: true, hdPosterUrl: "http://srv/m8.jpg" }))
    t_eq(k.kind, "library", "the library kind")
    t_eq([k.controlWidth, k.cardHeight], [260, 390], "260 x 390")
    art = k.getChild(0).getChild(2)
    t_eq([art.loadWidth, art.loadHeight], [260, 390], "its picture decoded at that size")
    t_eq(k.translation, [20, 12], "half the 40 px gap in, the lift room above")
    t_eq(k.uri, "http://srv/m8.jpg", "its picture")
    t_eq(Int(k.progress * 100 + 0.5), 45, "the resume capsule")
    t_eq([k.title, k.sub], ["Iron Orchard", "2020"], "its caption")
    title = k.getChild(1)
    subLine = k.getChild(2)
    t_eq([title.horizAlign, subLine.horizAlign], ["center", "center"], "centred")
    t_eq([title.width, subLine.width], [260, 260], "across the card")
    t_eq([title.translation, subLine.translation], [[0, 406], [0, 440]], "16 px under the card")
    t_eq([title.color, subLine.color], [Theme_mono().text, Theme_mono().text3], "in the grid's usual shades")
    sa = t_bc_card(t_bc_item(t_bc_node({ itemId: "m9", itemType: "Movie", title: "Blue Hour" })))
    t_eq([sa.getChild(1).horizAlign, sa.getChild(1).translation], ["center", [0, 406]], "See All's card has the same caption")
    ph = t_bc_card(t_bc_lib({ kind: "placeholder", itemId: "" }))
    t_eq([ph.title, ph.cardHeight], ["", 390], "a loading card at the same size")
end sub

sub t_bc_library_focus()
    b = t_bc_lib({ itemId: "m10", itemType: "Movie", title: "Dark Meridian", shortDescriptionLine2: "2022" })
    k = t_bc_card(b)
    b.gridHasFocus = true
    b.focusPercent = 1.0
    t_ok(k.focused, "focused")
    o = k.getChild(0).getChild(11)
    t_eq(o.id, "outline", "the outline")
    t_eq([o.translation, o.width, o.height], [[-7, -10], 274, 410], "lifted 1.05 by whole px, centred")
    t_eq([k.getChild(1).translation, k.getChild(2).translation], [[0, 416], [0, 450]], "the caption still 16 px under the picture")
    s = BrowseLook_tileSize("library")
    t_ok(k.translation[1] - 10 >= 0 and k.translation[1] + 450 + 26 <= s.h, "all of it inside the tile the grid clips to")
    t_ok(k.translation[0] - 7 >= 0 and k.translation[0] - 7 + 274 <= s.w, "sideways too")
    b.focusPercent = 0.0
    t_eq([o.visible, k.getChild(1).translation], [false, [0, 406]], "back at rest")
end sub

sub t_bc_live()
    c = t_bc_node({ itemId: "m6", itemType: "Movie", title: "Quiet Signal", shortDescriptionLine2: "2021" })
    b = t_bc_item(c)
    k = t_bc_card(b)
    t_ok(not k.watched, "unwatched")
    c.played = true
    c.liveRev = 1
    t_ok(k.watched, "watched elsewhere: drawn again")
    b.itemContent = t_bc_node({ kind: "placeholder", itemId: "" })
    t_eq(k.title, "", "recycled as a loading card: no caption")
    b.itemContent = t_bc_node({ itemId: "m7", itemType: "Movie", title: "Wolf Season" })
    t_eq(k.title, "Wolf Season", "recycled again: the new title")
    t_ok(not k.watched, "no check left over")
end sub
