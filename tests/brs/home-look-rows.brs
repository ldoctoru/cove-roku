' (review19 PR4) Home's rows and hero placement, run by tests/scripts/home-look.test.js: the deployed HomeScreen
' sizeRows and placeRows on a stubbed page (m.rows: a Group standing for the RowList with its size fields; m.hero:
' a Group with the hero's height). Tiles: landscape 360 x 200 cards (Continue Watching, Next Up, My Media, wide
' rows, Card Text either way) and 176 x 264 posters, 40 px apart; the first row fully on screen under the hero,
' the hero ending above it, never under the top bar.
sub Main()
    t_begin("home-look-rows")
    t_case("tile_sizes_per_row_kind")
    t_hlr_sizes()
    t_case("row_titles_in_line_with_the_first_card_and_34_px_above_it")
    t_hlr_titles()
    t_case("dense_posters_rows")
    t_hlr_dense()
    t_case("first_row_fully_visible_under_the_hero")
    t_hlr_place()
    t_case("tall_hero_never_under_the_top_bar")
    t_hlr_tall()
    t_case("no_hero_rows_at_the_top")
    t_hlr_no_hero()
    t_end()
end sub

function t_hlr_row(root as object, title as string, f as object) as object
    r = root.createChild("ContentNode")
    r.title = title
    r.addFields(f)
    return r
end function

sub t_hlr_page(state as string, heroH as integer, heroCount as integer)
    m.rows = createObject("roSGNode", "Group")
    m.rows.addFields({ rowHeights: [], rowItemSize: [], rowLabelOffset: [] })
    m.rows.translation = [60, 400]
    m.dense = false
    m.hero = createObject("roSGNode", "Group")
    m.hero.addFields({ controlHeight: heroH })
    m.heroGroup = createObject("roSGNode", "Group")
    m.state = state
    m.heroes = []
    for i = 1 to heroCount
        m.heroes.push({ itemId: "h" + i.toStr() })
    end for
    m.firstTileH = 0
    m.rowsTop = 400
    ' (the slide Animation, idle)
    m.slide = { state: "stopped" }
end sub

function t_hlr_content() as object
    root = createObject("roSGNode", "ContentNode")
    t_hlr_row(root, "Continue Watching", { landscape: true })
    t_hlr_row(root, "Recently Added Movies", { landscape: false })
    t_hlr_row(root, "My Media", { landscape: false, myMedia: true })
    t_hlr_row(root, "Next Up", { landscape: true, textUnder: true })
    return root
end function

sub t_hlr_sizes()
    t_hlr_page("hero", 442, 3)
    sizeRows(t_hlr_content())
    s = m.rows.rowItemSize
    t_eq(s.count(), 4, "one size per row")
    t_eq(s[0][0], 400, "Continue Watching: 360 card + 40 gap")
    t_eq(s[1][0], 216, "posters: 176 card + 40 gap")
    t_eq(s[2][0], 400, "My Media: wide tiles")
    t_eq(s[3][0], 400, "Card Text Under Picture: the same wide tile")
    t_eq(s[0][1], HomeLook_homeTile(true).h, "wide tile height")
    t_eq(s[1][1], HomeLook_homeTile(false).h, "poster tile height")
    t_eq(m.rows.rowHeights[0], s[0][1], "row height = tile height")
    t_eq(m.rows.rowHeights[1], s[1][1], "poster row height")
end sub

' The RowList puts the title straight on the tile (offset y 0), so the room above the card in the tile is the gap
sub t_hlr_titles()
    t_hlr_page("hero", 442, 3)
    sizeRows(t_hlr_content())
    t_eq(HomeLook_homePadTop(), 34, "row title to card: 34 px")
    t_ok(HomeLook_homePadTop() - Theme_monoLift(264) >= 20, "the lifted poster well clear of the title")
    o = m.rows.rowLabelOffset
    t_eq(o.count(), 4, "one title place per row")
    for i = 0 to o.count() - 1
        t_eq(m.rows.translation[0] + o[i][0], 80, "the title at the first card's x")
        t_eq(o[i][1], 0, "the gap is the tile's")
    end for
    t_eq(HomeLook_homeTile(false).h, 34 + 264 + 22 + 60 + 10, "poster tile: gap, art, caption gap, two lines, 10 below")
    t_eq(HomeLook_homeTile(true).h, 34 + 200 + 14 + 60 + 10, "wide tile")
    t_eq(HomeLook_homeTile(true, true).h, 34 + 200 + 10, "wide tile, text on the picture")
end sub

sub t_hlr_dense()
    t_hlr_page("hero", 442, 3)
    m.dense = true
    root = t_hlr_content()
    root.getChild(1).createChild("ContentNode")
    sizeRows(root)
    s = m.rows.rowItemSize
    t_eq(s[1], [192, 34 + 252 + 22 + 60 + 10], "nine posters: 168 x 252 card, 24 px gap, the same spacing")
    t_eq(s[0], [400, HomeLook_homeTile(true).h], "wide rows keep their tile")
    t_ok(root.getChild(1).getChild(0).densePoster, "the cards marked")
    t_eq(m.rows.rowLabelOffset[1][0], 12, "the title in line with the dense card, 12 px into its tile")
    t_eq(m.rows.rowLabelOffset[0][0], 20, "a wide row's with its own")
end sub

sub t_hlr_place()
    t_hlr_page("hero", 442, 3)
    sizeRows(t_hlr_content())
    y = m.rows.translation[1]
    t_eq(m.rows.translation[0] + 20, 80, "the first card 80 px in (the tile's 20 px half gap before the card)")
    t_ok(y + 44 + HomeLook_homeTile(true).h <= 1080, "the first row (label + cards) fully on screen: ends at " + Util_toText(y + 44 + HomeLook_homeTile(true).h))
    t_ok(y + 44 + HomeLook_homeTile(true).h + 36 + 44 < 1080, "second row artwork starts on screen")
    hy = m.heroGroup.translation[1]
    t_eq(m.heroGroup.translation[0], 96, "hero 96 px in")
    t_ok(hy + 442 <= y, "the hero ends above the first row")
    t_ok(hy >= 136, "the hero under the top bar (y " + Util_toText(hy) + ")")
    ' a poster first row: taller, so the rows and the hero sit higher
    root = createObject("roSGNode", "ContentNode")
    t_hlr_row(root, "Recently Added", { landscape: false })
    t_hlr_page("hero", 300, 3)
    sizeRows(root)
    py = m.rows.translation[1]
    t_ok(py < y, "a poster first row starts higher")
    t_ok(py + 44 + HomeLook_homeTile(false).h <= 1026, "and is fully inside action-safe")
end sub

sub t_hlr_tall()
    t_hlr_page("hero", 600, 3)
    root = createObject("roSGNode", "ContentNode")
    t_hlr_row(root, "Recently Added", { landscape: false })
    sizeRows(root)
    t_eq(m.heroGroup.translation[1], 136, "a two-line title and long overview: the hero stays under the bar")
    t_ok(m.rows.translation[1] >= 572 and m.rows.translation[1] <= 596, "fixed controls clear the row")
end sub

sub t_hlr_no_hero()
    t_hlr_page("rows", 442, 0)
    sizeRows(t_hlr_content())
    t_eq(m.rows.translation[1], 400, "on the rows: unchanged (the card details above them)")
end sub

' ---- fakes for what sizeRows / placeRows call
sub layoutHero()
end sub
