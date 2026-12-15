' (review19 PR4) Home's rows and hero placement, run by tests/scripts/home-look.test.js: the deployed HomeScreen
' sizeRows and placeRows on a stubbed page (m.rows: a Group standing for the RowList with its size fields; m.hero:
' a Group with the hero's height). Tiles: landscape 360 x 200 cards (Continue Watching, Next Up, My Media, wide
' rows, Card Text either way) and 176 x 264 posters, 40 px apart; the first row fully on screen under the hero,
' the hero ending above it, never under the top bar.
sub Main()
    t_begin("home-look-rows")
    t_case("tile_sizes_per_row_kind")
    t_hlr_sizes()
    t_case("first_row_fully_visible_under_the_hero")
    t_hlr_place()
    t_case("tall_hero_never_under_the_top_bar")
    t_hlr_tall()
    t_case("no_hero_rows_at_the_top")
    t_hlr_no_hero()
    t_case("no_rows_nothing_sized_hero_still_placed")
    t_hlr_empty()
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
    m.rows.addFields({ rowHeights: [], rowItemSize: [] })
    m.rows.translation = [60, 400]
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
    t_eq(s[0][1], HomeLook_tileSize(true).h, "wide tile height")
    t_eq(s[1][1], HomeLook_tileSize(false).h, "poster tile height")
    t_eq(m.rows.rowHeights[0], s[0][1], "row height = tile height")
    t_eq(m.rows.rowHeights[1], s[1][1], "poster row height")
end sub

sub t_hlr_place()
    t_hlr_page("hero", 442, 3)
    sizeRows(t_hlr_content())
    y = m.rows.translation[1]
    t_eq(m.rows.translation[0], 60, "rows 80 px in (the tile's 20 px half gap before the card)")
    t_ok(y + 44 + HomeLook_tileSize(true).h <= 1080, "the first row (label + cards) fully on screen: ends at " + Util_toText(y + 44 + HomeLook_tileSize(true).h))
    hy = m.heroGroup.translation[1]
    t_eq(m.heroGroup.translation[0], 88, "hero 88 px in")
    t_ok(hy + 442 <= y, "the hero ends above the first row")
    t_ok(hy >= 136, "the hero under the top bar (y " + Util_toText(hy) + ")")
    ' a poster first row: taller, so the rows and the hero sit higher
    root = createObject("roSGNode", "ContentNode")
    t_hlr_row(root, "Recently Added", { landscape: false })
    t_hlr_page("hero", 300, 3)
    sizeRows(root)
    py = m.rows.translation[1]
    t_ok(py < y, "a poster first row starts higher")
    t_ok(py + 44 + HomeLook_tileSize(false).h <= 1080, "and is fully on screen")
end sub

sub t_hlr_tall()
    t_hlr_page("hero", 600, 3)
    root = createObject("roSGNode", "ContentNode")
    t_hlr_row(root, "Recently Added", { landscape: false })
    sizeRows(root)
    t_eq(m.heroGroup.translation[1], 136, "a two-line title and long overview: the hero stays under the bar")
    t_ok(m.rows.translation[1] >= 136 + 600, "and the rows move down below it")
end sub

sub t_hlr_no_hero()
    t_hlr_page("rows", 442, 0)
    sizeRows(t_hlr_content())
    t_eq(m.rows.translation[1], 400, "on the rows: unchanged (the card details above them)")
end sub

' (a load with no rows ends on the error panel, onContent; sizing them must not fail on the way)
sub t_hlr_empty()
    t_hlr_page("loading", 442, 0)
    sizeRows(createObject("roSGNode", "ContentNode"))
    t_eq(m.rows.rowItemSize.count(), 0, "no tiles")
    t_eq(m.firstTileH, 0, "no first row")
    t_eq(m.rows.translation[1], 400, "rows not moved without a banner")
    t_ok(m.heroGroup.translation[1] >= HomeLook_contentTop(), "the (hidden) hero still under the bar")
end sub

' ---- fakes for what sizeRows / placeRows call
sub layoutHero()
end sub
