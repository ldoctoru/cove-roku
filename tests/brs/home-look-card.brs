' (review19 PR4) Home's row cards: real HomeRowCard nodes (the deployed components/home/HomeRowCard, the RowList
' item Home's rows draw, on HomeCard) around real UiCards, run by tests/scripts/home-look.test.js. A card's content node (as
' Items.node / HomeTask build it) becomes the monochrome card: landscape for Continue Watching / Next Up / My Media,
' 176 x 264 posters otherwise; one inset progress capsule for a resume point; the
' watched check, the unwatched count badge, Dim Watched; See All; long titles on one line at the card's width; the
' RowList's focus fields lift the card (whole px); a live change (liveRev) draws it again.
sub Main()
    t_begin("home-look-card")
    t_case("continue_watching_episode_is_a_landscape_card_with_one_progress_bar")
    t_hlc_resume()
    t_case("next_up_episode_without_progress")
    t_hlc_next_up()
    t_case("movie_poster_with_year_watched_and_dimmed")
    t_hlc_movie()
    t_case("series_poster_unwatched_count_badge")
    t_hlc_series()
    t_case("my_media_library_tile_is_landscape")
    t_hlc_library()
    t_case("upcoming_card_says_when")
    t_hlc_upcoming()
    t_case("see_all_card")
    t_hlc_see_all()
    t_case("long_title_one_line_at_the_card_width")
    t_hlc_long_title()
    t_case("rowlist_focus_lifts_the_card_whole_px")
    t_hlc_focus()
    t_case("live_change_draws_the_card_again")
    t_hlc_live()
    t_case("tile_sizes_hold_the_card_gap_and_lift")
    t_hlc_sizes()
    t_case("caption_gap_and_shades_at_rest_and_on_focus")
    t_hlc_caption()
    t_case("other_pages_cards_keep_their_look")
    t_hlc_other_pages()
    root = createObject("roSGNode", "ContentNode")
    root.addFields({ picturesHidden: false })
    parent = root
    parent = root.createChild("ContentNode")
    c = t_hlc_node({ title: "Test", itemType: "Movie", hdPosterUrl: "https://example.org/a" })
    parent.appendChild(c)
    tile = t_hlc_item(c, false)
    card = t_hlc_card(tile)
    root.picturesHidden = true
    t_eq(card.uri, "", "instantiated remote poster released")
    late = t_hlc_node({ title: "Late", itemType: "Movie", hdPosterUrl: "https://example.org/b" })
    parent.appendChild(late)
    tile.itemContent = late
    t_eq(card.uri, "", "late append stays hidden")
    late.hdPosterUrl = "https://example.org/c"
    root.picturesHidden = false
    t_eq(card.uri, late.hdPosterUrl, "recycled tile uses current URL")
    other = createObject("roSGNode", "ContentNode")
    other.addFields({ picturesHidden: true })
    nextCard = t_hlc_node({ itemType: "Movie", hdPosterUrl: "https://example.org/d" })
    other.appendChild(nextCard)
    tile.itemContent = nextCard
    root.picturesHidden = true
    root.picturesHidden = false
    t_eq(card.uri, "", "old root cannot restore a replacement")
    other.picturesHidden = false
    t_eq(card.uri, nextCard.hdPosterUrl, "replacement restored")
    dense = t_hlc_item(t_hlc_node({ title: "Test", itemType: "Movie", densePoster: true }), false)
    k = t_hlc_card(dense)
    t_eq(k.controlWidth, 168, "nine poster density")
    t_eq(k.translation[0], 12, "24px gap")
    t_ok(HomeLook_homeRowsX() + 8 * 192 + 12 + k.controlWidth + 5 <= 1824, "last lifted poster stays safe")
    t_end()
end sub

function t_hlc_node(f as object) as object
    c = createObject("roSGNode", "ContentNode")
    c.addFields({ itemId: "", itemType: "", collectionType: "", meta: "", heroMeta: "", chip: "", overview: "", backdrop: "", logo: "", progress: 0.0, landscape: false, favorite: false, played: false, unplayed: 0, timeLeft: "", resumeAt: 0.0, resumable: false, episode: "" })
    extra = {}
    for each k in f
        if c.hasField(k) then c.setField(k, f[k]) else extra[k] = f[k]
    end for
    if extra.count() > 0 then c.addFields(extra)
    return c
end function

' A row card as the RowList makes one: content first, then the tile's size (and the other order too)
function t_hlc_item(c as object, landscape as boolean, sizeFirst = false as boolean, kind = "HomeRowCard" as string) as object
    s = HomeLook_homeTile(landscape)
    h = createObject("roSGNode", kind)
    if sizeFirst
        h.width = s.w
        h.height = s.h
        h.itemContent = c
    else
        h.itemContent = c
        h.width = s.w
        h.height = s.h
    end if
    return h
end function

function t_hlc_card(h as object) as object
    return h.getChild(0)
end function

sub t_hlc_resume()
    c = t_hlc_node({ itemId: "e1", itemType: "Episode", title: "Station Eleven Nine", landscape: true, episode: "S2:E4  ·  The Harbour", progress: 0.4, resumable: true, timeLeft: "38m left", resumeAt: 1000.0, unplayed: 2, hdPosterUrl: "http://srv/e1.jpg" })
    shelf = t_hlc_card(t_hlc_item(c, true))
    t_ok(shelf.resume > 0, "library shelf retains its ring")
    c.addFields({textUnder:true})
    h = t_hlc_item(c, true)
    k = t_hlc_card(h)
    t_eq(k.subtype(), "UiCard", "the PR2 card")
    t_eq(k.kind, "landscape", "360 x 200")
    t_eq(k.controlWidth, 360, "card width")
    t_eq(k.cardHeight, 200, "card height")
    t_eq(k.title, "Station Eleven Nine", "the series name")
    t_eq(k.sub, "S2:E4  ·  38m left", "episode and time left")
    t_eq(Int(k.progress * 100 + 0.5), 40, "the inset progress capsule")
    t_ok(k.resume < 0, "Home omits duplicate progress ring")
    t_eq(k.badge, "", "no count on a wide card")
    t_eq(k.uri, "http://srv/e1.jpg", "its picture")
    t_eq(k.translation[0], 20, "half the 40 px gap on the left")
end sub

sub t_hlc_next_up()
    c = t_hlc_node({ itemId: "e2", itemType: "Episode", title: "Copper Creek", landscape: true, episode: "S1:E3  ·  Rain", progress: 0.0, resumable: false })
    k = t_hlc_card(t_hlc_item(c, true, true))
    t_eq(k.kind, "landscape", "wide")
    t_eq(k.sub, "S1:E3", "the episode only")
    t_ok(k.progress < 0, "no capsule")
    t_ok(k.resume < 0, "no ring")
end sub

sub t_hlc_movie()
    c = t_hlc_node({ itemId: "m1", itemType: "Movie", title: "Arrival", shortDescriptionLine2: "2016", played: true })
    h = t_hlc_item(c, false)
    k = t_hlc_card(h)
    t_eq(k.kind, "poster", "176 x 264")
    t_eq(k.controlWidth, 176, "poster width")
    t_eq(k.cardHeight, 264, "poster height")
    t_eq(k.sub, "2016", "the year")
    t_ok(k.watched, "the watched check")
    t_ok(k.dim, "dimmed (Dim Watched on by default)")
    t_eq(Int(k.getChild(0).getChild(2).opacity * 10 + 0.5), 6, "the art drawn at 60 %")
    t_ok(k.progress < 0, "no capsule")
    c2 = t_hlc_node({ itemId: "m2", itemType: "Movie", title: "Heat", shortDescriptionLine2: "1995", progress: 0.25, resumable: true })
    k2 = t_hlc_card(t_hlc_item(c2, false))
    t_eq(Int(k2.progress * 100 + 0.5), 25, "a started film: the capsule")
    t_ok(k2.resume < 0, "posters carry no ring")
    t_ok(not k2.dim, "not dimmed")
    t_eq(k2.getChild(0).getChild(2).opacity, 1.0, "the art at full")
end sub

sub t_hlc_series()
    c = t_hlc_node({ itemId: "s1", itemType: "Series", title: "Severance", shortDescriptionLine2: "2022", unplayed: 3 })
    k = t_hlc_card(t_hlc_item(c, false))
    t_eq(k.badge, "3", "unwatched count")
    c2 = t_hlc_node({ itemId: "s2", itemType: "Series", title: "Lost", unplayed: 140 })
    t_eq(t_hlc_card(t_hlc_item(c2, false)).badge, "99+", "capped")
end sub

sub t_hlc_library()
    c = t_hlc_node({ itemId: "l1", itemType: "CollectionFolder", title: "Movies", kind: "library" })
    k = t_hlc_card(t_hlc_item(c, true))
    t_eq(k.kind, "landscape", "My Media: a wide tile")
    t_eq(k.title, "Movies", "its name")
    t_eq(k.sub, "", "no second line")
end sub

sub t_hlc_upcoming()
    c = t_hlc_node({ itemId: "e3", itemType: "Episode", title: "Andor", landscape: true, episode: "S2:E1  ·  One Year Later", upcoming: true, airLabel: "Tomorrow" })
    k = t_hlc_card(t_hlc_item(c, true))
    t_eq(k.sub, "Tomorrow  ·  S2:E1  ·  One Year Later", "when it airs and the episode")
end sub

sub t_hlc_see_all()
    c = t_hlc_node({ itemType: "SeeAll", landscape: false, kind: "seeall", seeAll: { kind: "recent" } })
    h = t_hlc_item(c, false)
    k = t_hlc_card(h)
    t_eq(k.uri, "", "no picture")
    t_eq(k.title, "", "no caption")
    sa = h.getChild(1)
    t_ok(sa.visible, "the See All label shown")
    lb = sa.getChild(0)
    t_eq(lb.text, "See All", "its text")
    arrow = sa.getChild(1)
    t_ok(arrow.visible, "the arrow disc")
    t_eq(arrow.uri, "pkg:/images/ui/mono_see_all_66.png", "its picture")
    t_eq([arrow.width, arrow.height], [66, 66], "66 px")
    t_eq(sa.translation[0] + arrow.translation[0], 20 + (176 - 66) / 2, "centred on the card")
    t_eq(lb.translation[1], arrow.translation[1] + 66 + 18, "18 px above the label")
    topGap = sa.translation[1] + arrow.translation[1] - 34
    t_eq(topGap, 264 - (topGap + 66 + 18 + lb.height), "disc and label centred on the card's height")
    wide = t_hlc_item(t_hlc_node({ itemType: "SeeAll", landscape: true, kind: "seeall" }), true).getChild(1)
    t_eq(wide.translation[0] + wide.getChild(1).translation[0], 20 + (360 - 66) / 2, "centred on a wide card")
    t_ok(wide.translation[1] >= 34 and wide.translation[1] + wide.getChild(0).translation[1] + 30 <= 34 + 200, "inside the wide card")
    dense = t_hlc_item(t_hlc_node({ itemType: "SeeAll", kind: "seeall", densePoster: true }), false).getChild(1)
    t_eq(dense.translation[0] + dense.getChild(1).translation[0], 12 + (168 - 66) / 2, "centred on a dense card")
    c2 = t_hlc_node({ itemId: "m1", itemType: "Movie", title: "Arrival" })
    h.itemContent = c2
    t_ok(not sa.visible, "a recycled tile hides it again")
    t_eq(k.title, "Arrival", "and draws the title")
end sub

sub t_hlc_long_title()
    long = "The Extraordinarily Long Title Of A Film That Never Fits On One Line Anywhere"
    c = t_hlc_node({ itemId: "m3", itemType: "Movie", title: long, shortDescriptionLine2: "2001" })
    k = t_hlc_card(t_hlc_item(c, false))
    t_eq(k.title, long, "the whole title given")
    lb = k.getChild(1)
    t_eq(lb.width, 176, "cut at the card's width")
    t_ok(not lb.wrap, "one line")
end sub

sub t_hlc_focus()
    c = t_hlc_node({ itemId: "e1", itemType: "Episode", title: "Station", landscape: true, episode: "S1:E1" })
    h = t_hlc_item(c, true)
    k = t_hlc_card(h)
    t_ok(not k.focused, "at rest")
    h.rowListHasFocus = true
    h.focusPercent = 1.0
    t_ok(k.focused, "focused: lifted")
    outline = k.findNode("outline")
    t_ok(outline.visible, "the outline shown")
    t_eq(outline.translation[0], Int(outline.translation[0]), "whole px x")
    t_eq(outline.width, 360 + 2 * Theme_monoLift(360), "1.05 lift in whole px")
    h.focusPercent = 0.4
    t_ok(not k.focused, "moving away: not lifted (no half state)")
    h.focusPercent = 1.0
    h.rowListHasFocus = false
    t_ok(not k.focused, "rows without the remote (hero, bar): no card lit")
end sub

sub t_hlc_live()
    c = t_hlc_node({ itemId: "m4", itemType: "Movie", title: "Dune", shortDescriptionLine2: "2021" })
    k = t_hlc_card(t_hlc_item(c, false))
    t_ok(not k.watched, "unwatched")
    c.played = true
    c.liveRev = 1
    t_ok(k.watched, "watched elsewhere: drawn again")
end sub

sub t_hlc_sizes()
    p = HomeLook_homeTile(false)
    l = HomeLook_homeTile(true)
    t_eq(p.w, 176 + 40, "poster tile: card + gap")
    t_eq(l.w, 360 + 40, "landscape tile: card + gap")
    t_ok(p.h >= 34 + 264 + 82 + Theme_monoLift(264), "poster tile holds the lift and the caption (" + Util_toText(p.h) + ")")
    t_ok(l.h >= 34 + 200 + 74 + Theme_monoLift(200), "landscape tile holds the lift and the caption (" + Util_toText(l.h) + ")")
    t_ok(Theme_monoLift(264) <= 34 and Theme_monoLift(200) <= 34, "the lift fits the 34 px above the card")
end sub

sub t_hlc_caption()
    kinds = [
        { name: "poster", wide: false, h: 264, gap: 22, lift: 7, c: t_hlc_node({ itemType: "Movie", title: "Heat", shortDescriptionLine2: "1995" }) },
        { name: "wide", wide: true, h: 200, gap: 14, lift: 5, c: t_hlc_node({ itemType: "Episode", title: "Rain", landscape: true, episode: "S1:E1", textUnder: true }) },
        { name: "dense", wide: false, h: 252, gap: 22, lift: 6, c: t_hlc_node({ itemType: "Movie", title: "Heat", shortDescriptionLine2: "1995", densePoster: true }) }
    ]
    for each x in kinds
        h = t_hlc_item(x.c, x.wide)
        k = t_hlc_card(h)
        title = k.getChild(1)
        second = k.getChild(2)
        t_eq(k.translation[1], 34, x.name + ": 34 px under the row title")
        t_eq(title.translation[1], x.h + x.gap, x.name + ": caption gap")
        t_eq(second.translation[1], x.h + x.gap + 34, x.name + ": second line")
        t_eq(title.color, "0xEDEDED73", x.name + ": title 45 % at rest")
        t_eq(second.color, "0xEDEDED52", x.name + ": second line 32 % at rest")
        h.rowListHasFocus = true
        h.focusPercent = 1.0
        t_eq(Theme_monoLift(x.h), x.lift, x.name + ": the lift")
        t_eq(title.translation[1], x.h + x.gap + x.lift, x.name + ": down by the lift")
        t_eq(second.translation[1], x.h + x.gap + 34 + x.lift, x.name + ": the second line too")
        t_eq(title.color, "0xFFFFFFFF", x.name + ": focused title white")
        t_eq(second.color, "0xFFFFFF66", x.name + ": focused second line white 40 %")
        tileH = HomeLook_homeTile(x.wide).h
        if x.name = "dense" then tileH = tileH - 12
        t_ok(k.translation[1] + second.translation[1] + second.height <= tileH, x.name + ": inside the tile when focused")
        h.focusPercent = 0.0
        t_eq(title.translation[1], x.h + x.gap, x.name + ": back at rest")
        t_eq(title.color, "0xEDEDED73", x.name + ": and dim again")
    end for
end sub

' HomeCard as a library's shelves and a person's titles use it
sub t_hlc_other_pages()
    h = t_hlc_item(t_hlc_node({ itemType: "Movie", title: "Heat", shortDescriptionLine2: "1995" }), false, false, "HomeCard")
    k = t_hlc_card(h)
    t_eq(k.translation[1], 12, "12 px down its tile")
    t_eq(k.getChild(1).translation[1], 264 + 18, "caption 18 px under the art")
    t_eq(k.getChild(1).color, "0xEDEDEDFF", "title at full")
    t_eq(k.getChild(2).color, "0xFFFFFF66", "second line white 40 %")
    h.rowListHasFocus = true
    h.focusPercent = 1.0
    t_eq(k.getChild(1).translation[1], 264 + 18, "the caption stays on focus")
    sa = t_hlc_item(t_hlc_node({ itemType: "SeeAll", kind: "seeall" }), false, false, "HomeCard").getChild(1)
    t_ok(not sa.getChild(1).visible, "See All: text only")
    t_eq(sa.translation[1], 12 + (264 - 44) / 2, "in the middle")
end sub
