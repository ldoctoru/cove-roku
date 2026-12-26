' (review19 PR4 followthrough) Settings → Home → Layout → Card Text on Home's monochrome cards, run by
' tests/scripts/home-look.test.js: the deployed HomeTask addRow / addUpcomingRow (what the setting marks on the
' rows and cards), HomeScreen sizeRows (the tiles) and real HomeCard / UiCard nodes. Under Picture (the default):
' the title and second line under the 360 x 200 picture, as before. On Picture: on the eligible wide cards
' (Continue Watching, Next Up, wide library rows, Upcoming) the title and second line go onto the picture's
' bottom over the card scrim, clear of the progress capsule and the resume ring; the picture keeps its 360 x 200
' and the 40 px gap, only the tile loses the caption's height. Posters, My Media, episode cards and See All never
' change.
sub Main()
    t_begin("home-look-textlayout")
    t_case("hometask_marks_wide_rows_on_picture")
    t_hltl_task_on()
    t_case("hometask_under_picture_unchanged")
    t_hltl_task_under()
    t_case("default_under_picture_caption_under_the_art")
    t_hltl_under()
    t_case("on_picture_caption_inside_the_art")
    t_hltl_on()
    t_case("on_picture_clear_of_progress_and_ring")
    t_hltl_on_resume()
    t_case("on_picture_focus_lift_keeps_text_inside")
    t_hltl_on_focus()
    t_case("not_eligible_cards_keep_caption_under")
    t_hltl_not_eligible()
    t_case("recycled_tile_switches_back")
    t_hltl_recycle()
    t_case("tiles_same_card_and_gap_shorter_on_picture")
    t_hltl_tiles()
    t_end()
end sub

function t_hltl_node(f as object) as object
    c = createObject("roSGNode", "ContentNode")
    c.addFields({ itemId: "", itemType: "", collectionType: "", meta: "", heroMeta: "", chip: "", overview: "", backdrop: "", logo: "", progress: 0.0, landscape: false, favorite: false, played: false, unplayed: 0, timeLeft: "", resumeAt: 0.0, resumable: false, episode: "" })
    extra = {}
    for each k in f
        if c.hasField(k) then c.setField(k, f[k]) else extra[k] = f[k]
    end for
    if extra.count() > 0 then c.addFields(extra)
    return c
end function

function t_hltl_item(c as object) as object
    wide = HomeLook_isLandscape(c)
    s = HomeLook_homeTile(wide, HomeLook_isOnPicture(c))
    h = createObject("roSGNode", "HomeRowCard")
    h.itemContent = c
    h.width = s.w
    h.height = s.h
    return h
end function

' UiCard's parts: body (shadow, ph, art, ...), the title and sub Labels
function t_hltl_card(h as object) as object
    return h.getChild(0)
end function

' A label's box [x, y, w, h] in the card
function t_hltl_box(k as object, id as string) as object
    lb = k.findNode(id)
    return [lb.translation[0], lb.translation[1], lb.width, lb.height]
end function

sub t_hltl_inside(k as object, id as string, r as object, what as string)
    b = t_hltl_box(k, id)
    t_ok(b[0] >= r[0] and b[1] >= r[1] and b[0] + b[2] <= r[0] + r[2] and b[1] + b[3] <= r[1] + r[3], what + " inside the picture (" + Util_toText(b[0]) + "," + Util_toText(b[1]) + " " + Util_toText(b[2]) + "x" + Util_toText(b[3]) + ")")
end sub

' ---- HomeTask
sub t_hltl_task(under as boolean)
    m.srv = {}
    m.cardsUnder = under
end sub

function t_hltl_items() as object
    return [{ Id: "e1", Type: "Episode", Name: "Harbour", SeriesName: "Station Eleven", ParentIndexNumber: 2, IndexNumber: 4, UserData: { PlayedPercentage: 40, PlaybackPositionTicks: 12000000000 }, RunTimeTicks: 30000000000 }]
end function

sub t_hltl_task_on()
    t_hltl_task(false)
    root = createObject("roSGNode", "ContentNode")
    addRow(root, "Continue Watching", t_hltl_items(), true)
    addRow(root, "Recently Added Movies", [{ Id: "m1", Type: "Movie", Name: "Heat" }], false)
    wide = root.getChild(0)
    t_ok(wide.hasField("textOn") and wide.textOn, "Card Text On Picture: the wide row marked")
    t_ok(HomeLook_rowOnPicture(wide), "its tiles on-picture")
    c = wide.getChild(0)
    t_ok(HomeLook_isOnPicture(c), "its cards on-picture")
    t_ok(not (c.hasField("textUnder") and c.textUnder), "not under")
    poster = root.getChild(1)
    t_ok(not HomeLook_rowOnPicture(poster), "a poster row never")
    t_ok(not HomeLook_isOnPicture(poster.getChild(0)), "nor its cards")
end sub

sub t_hltl_task_under()
    t_hltl_task(true)
    root = createObject("roSGNode", "ContentNode")
    addRow(root, "Continue Watching", t_hltl_items(), true)
    wide = root.getChild(0)
    t_ok(not HomeLook_rowOnPicture(wide), "Under Picture: the row's tiles keep the caption")
    t_ok(not HomeLook_isOnPicture(wide.getChild(0)), "the cards too")
    t_ok(wide.getChild(0).textUnder, "marked under, as before")
end sub

' ---- the cards
sub t_hltl_under()
    c = t_hltl_node({ itemId: "e2", itemType: "Episode", title: "Copper Creek", landscape: true, episode: "S1:E3", textUnder: true, subline: "S1:E3  ·  Rain" })
    k = t_hltl_card(t_hltl_item(c))
    t_ok(not k.captionOnArt, "the caption under the picture")
    t_eq(k.cardHeight, 200, "360 x 200")
    t_ok(k.findNode("title").translation[1] >= 200, "the title under the art")
    t_ok(k.findNode("sub").translation[1] > k.findNode("title").translation[1], "the second line under it")
    t_ok(not k.findNode("scrim").visible, "no scrim on the art")
    t_eq(k.controlHeight, UiKit_captionLayout(200, 14).total, "the caption's height under the card")
end sub

sub t_hltl_on()
    c = t_hltl_node({ itemId: "e2", itemType: "Episode", title: "Copper Creek", landscape: true, episode: "S1:E3  ·  Rain", textOn: true })
    h = t_hltl_item(c)
    k = t_hltl_card(h)
    t_ok(k.captionOnArt, "On Picture: the caption on the art")
    t_eq(k.controlWidth, 360, "the picture keeps 360")
    t_eq(k.cardHeight, 200, "and 200")
    t_eq(k.title, "Copper Creek", "the same title")
    t_eq(k.sub, "S1:E3", "the same second line")
    r = [0, 0, 360, 200]
    t_hltl_inside(k, "title", r, "the title")
    t_hltl_inside(k, "sub", r, "the second line")
    t_ok(k.findNode("sub").translation[1] > k.findNode("title").translation[1], "the second line under the title")
    sc = k.findNode("scrim")
    t_ok(sc.visible, "the card scrim under the text")
    t_eq(k.getChild(1).color, Theme_mono().text, "on the picture the title keeps its full shade")
    t_eq(k.getChild(2).color, Theme_mono().soft, "and the second line its own")
    t_eq(sc.uri, "pkg:/images/ui/scrim_card.png", "an existing asset")
    t_ok(sc.translation[1] + sc.height = 200 and sc.width = 360, "along the picture's bottom")
    t_eq(k.controlHeight, 200, "nothing under the card")
    t_eq(h.getChild(0).translation[0], 20, "half the 40 px gap")
    ' a long title stays one line inside the picture
    c.title = "An Extraordinarily Long Series Title That Never Fits On The Picture"
    c.liveRev = 1
    t_hltl_inside(k, "title", r, "a long title")
    t_ok(not k.findNode("title").wrap, "one line")
    ' Upcoming as HomeTask builds it (the air date already leads the episode label): said once
    up = t_hltl_node({ itemId: "e4", itemType: "Episode", title: "Andor", landscape: true, episode: "Tomorrow  ·  S2:E1  ·  One Year Later", airLabel: "Tomorrow", upcoming: true, textOn: true })
    ku = t_hltl_card(t_hltl_item(up))
    t_ok(ku.captionOnArt, "Upcoming on the picture")
    t_eq(ku.sub, "Tomorrow  ·  S2:E1  ·  One Year Later", "the air date once")
end sub

sub t_hltl_on_resume()
    c = t_hltl_node({ itemId: "e1", itemType: "Episode", title: "Station Eleven", landscape: true, episode: "S2:E4  ·  Harbour", progress: 0.4, resumable: true, timeLeft: "38m left", textOn: true })
    k = t_hltl_card(t_hltl_item(c))
    t_eq(k.sub, "S2:E4  ·  38m left", "the episode and time left")
    t_ok(k.findNode("track").visible, "the inset progress capsule")
    t_ok(not k.findNode("ring").visible, "one progress indicator")
    track = k.findNode("track")
    sb = t_hltl_box(k, "sub")
    t_ok(sb[1] + sb[3] <= track.translation[1], "the text ends above the capsule")
    for each id in ["title", "sub"]
        b = t_hltl_box(k, id)
        t_ok(b[0] + b[2] <= 360, id + " inside the picture")
    end for
end sub

sub t_hltl_on_focus()
    c = t_hltl_node({ itemId: "e2", itemType: "Episode", title: "Copper Creek", landscape: true, episode: "S1:E3", textOn: true })
    h = t_hltl_item(c)
    k = t_hltl_card(h)
    h.rowListHasFocus = true
    h.focusPercent = 1.0
    t_ok(k.focused, "lifted")
    o = k.findNode("outline")
    r = [o.translation[0], o.translation[1], o.width, o.height]
    t_hltl_inside(k, "title", r, "focused: the title")
    t_hltl_inside(k, "sub", r, "focused: the second line")
    sc = k.findNode("scrim")
    t_eq(sc.width, o.width, "the scrim follows the lift")
    t_eq(sc.translation[0], Int(sc.translation[0]), "whole px")
    t_ok(h.getChild(0).translation[1] - Theme_monoLift(200) >= 0, "the lift inside the tile")
end sub

sub t_hltl_not_eligible()
    poster = t_hltl_node({ itemId: "m1", itemType: "Movie", title: "Heat", shortDescriptionLine2: "1995", textOn: true })
    k = t_hltl_card(t_hltl_item(poster))
    t_ok(not k.captionOnArt, "a poster: under")
    lib = t_hltl_node({ itemId: "l1", itemType: "CollectionFolder", title: "Movies", kind: "library", textOn: true })
    t_ok(not t_hltl_card(t_hltl_item(lib)).captionOnArt, "My Media: under")
    ep = t_hltl_node({ itemId: "e5", itemType: "Episode", title: "Pilot", landscape: true, kind: "episode", textOn: true })
    t_ok(not HomeLook_isOnPicture(ep), "an episode card: its own layout")
    sa = t_hltl_node({ itemType: "SeeAll", landscape: true, kind: "seeall", textOn: true })
    h = t_hltl_item(sa)
    t_ok(not t_hltl_card(h).captionOnArt, "See All: no caption on the art")
    t_ok(h.getChild(1).visible, "its label")
end sub

sub t_hltl_recycle()
    on = t_hltl_node({ itemId: "e2", itemType: "Episode", title: "Copper Creek", landscape: true, episode: "S1:E3", textOn: true })
    h = t_hltl_item(on)
    k = t_hltl_card(h)
    t_ok(k.captionOnArt, "on the art")
    under = t_hltl_node({ itemId: "e3", itemType: "Episode", title: "Rain", landscape: true, episode: "S1:E4", textUnder: true })
    h.itemContent = under
    t_ok(not k.captionOnArt, "a recycled tile with an under card: under again")
    t_ok(not k.findNode("scrim").visible, "scrim gone")
    t_ok(k.findNode("title").translation[1] >= 200, "title under the art")
end sub

sub t_hltl_tiles()
    under = HomeLook_homeTile(true)
    on = HomeLook_homeTile(true, true)
    t_eq(on.w, under.w, "the same tile width: 360 + the 40 px gap")
    t_eq(on.w, 400, "400")
    t_eq(on.cardW, 360, "card 360")
    t_eq(on.cardH, 200, "card 200")
    t_ok(on.h < under.h, "shorter tile without the caption under")
    t_ok(on.h >= HomeLook_homePadTop() + 200 + Theme_monoLift(200), "still holds the lift")
    t_eq(HomeLook_homeTile(false, true).h, HomeLook_homeTile(false).h, "posters never change")
    ' sizeRows: per row
    m.rows = createObject("roSGNode", "Group")
    m.rows.addFields({ rowHeights: [], rowItemSize: [], rowLabelOffset: [] })
    m.hero = createObject("roSGNode", "Group")
    m.hero.addFields({ controlHeight: 442 })
    m.heroGroup = createObject("roSGNode", "Group")
    ' (the slide Animation, idle)
    m.slide = { state: "stopped" }
    m.state = "hero"
    m.heroes = [{ itemId: "h1" }]
    root = createObject("roSGNode", "ContentNode")
    for each f in [{ landscape: true, textOn: true }, { landscape: true, textUnder: true }, { landscape: false, myMedia: true, textOn: true }, { landscape: false }]
        r = root.createChild("ContentNode")
        r.addFields(f)
    end for
    sizeRows(root)
    s = m.rows.rowItemSize
    t_eq(s[0][0], 400, "On Picture row: the same width")
    t_eq(s[0][1], on.h, "the shorter tile")
    t_eq(s[1][1], under.h, "Under Picture row: as before")
    t_eq(s[2][1], under.h, "My Media: as before")
    t_eq(m.rows.rowHeights[0], on.h, "row height follows")
    t_eq(m.firstTileH, on.h, "the hero placed for the first row's tile")
end sub

' ---- fakes for what the HomeTask / HomeScreen subs call
sub addSeeAll(row as object, preset as dynamic)
end sub

sub layoutHero()
end sub
