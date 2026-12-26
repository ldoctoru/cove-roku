' (review19 PR4 round 1) Card Text Under Picture on Home's monochrome cards keeps the time left on a long Continue
' Watching episode, run by tests/scripts/home-look.test.js: the deployed HomeTask addRow / markTextUnder build the
' row as on the device (the grey line "S7:E10  ·  <name>  ·  12m left" with its parts and the name's place) and a
' real HomeCard / UiCard draws it. The line is fitted to the caption Label by measuring with its own font and width
' (v1.8 fix 1, PosterItem.fitSubline before HomeCard): only the episode name is shortened with "…", the S:E and the
' time left stay. The test supplies the device's text widths (component-harness measuringLabels: Inter Regular 20,
' 10 px a character), so 35 characters fit the 360 px caption.
sub Main()
    t_begin("home-look-subline")
    t_case("long_resumed_episode_keeps_se_and_time_left")
    t_hls_long()
    t_case("short_episode_line_unchanged")
    t_hls_short()
    t_case("recycled_tile_long_then_short")
    t_hls_recycle()
    t_end()
end sub

' The Continue Watching row HomeTask builds with Card Text Under Picture, and its first card
function t_hls_row(name as string) as object
    m.srv = {}
    m.cardsUnder = true
    it = { Id: "e7", Type: "Episode", Name: name, SeriesName: "Station Eleven", ParentIndexNumber: 7, IndexNumber: 10, UserData: { PlayedPercentage: 76, PlaybackPositionTicks: 22800000000 }, RunTimeTicks: 30000000000 }
    root = createObject("roSGNode", "ContentNode")
    addRow(root, "Continue Watching", [it], true)
    return root.getChild(0).getChild(0)
end function

function t_hls_tile(c as object) as object
    s = HomeLook_homeTile(true)
    h = createObject("roSGNode", "HomeRowCard")
    h.itemContent = c
    h.width = s.w
    h.height = s.h
    return h
end function

' UiCard's caption second line (UiCard > body, title, sub: by position, findNode searching the whole tree)
function t_hls_sub(h as object) as object
    return h.getChild(0).getChild(2)
end function

' The width of text in the caption's second-line font, on a Label of its own
function t_hls_width(text as string) as integer
    l = createObject("roSGNode", "Label")
    l.font = Theme_monoFont("regular", Theme_mono().type.cardSub)
    return UiKit_textWidth(l, text)
end function

sub t_hls_long()
    name = "The Luminous Fire of a Thousand Burning Suns"
    c = t_hls_row(name)
    t_eq(c.subline, "S7:E10  ·  " + name + "  ·  12m left", "HomeTask's grey line: S:E, the name, the time left")
    t_ok(c.hasField("subParts") and c.hasField("subNameAt"), "with its parts and the name's place")
    h = t_hls_tile(c)
    k = h.getChild(0)
    lb = t_hls_sub(h)
    t_ok(not k.captionOnArt, "Under Picture")
    text = lb.text
    t_eq(k.sub, text, "the card's second line is what the label shows")
    t_eq(lb.width, 360, "the caption keeps the card's width")
    t_ok(t_hls_width(text) <= 360, "fits the caption by its font (" + Util_toText(t_hls_width(text)) + " px): " + text)
    t_ok(text.left(11) = "S7:E10  ·  ", "the S:E stays first: " + text)
    t_ok(text.right(14) = "…  ·  12m left", "the time left stays last, after the shortened name: " + text)
    t_ok(Instr(1, text, "The Lumin") = 12, "the name shortened, not dropped: " + text)
    t_ok(text.len() < c.subline.len(), "shorter than the full line")
end sub

sub t_hls_short()
    c = t_hls_row("Rain")
    h = t_hls_tile(c)
    t_eq(t_hls_sub(h).text, "S7:E10  ·  Rain  ·  12m left", "a line that fits: unchanged")
    t_eq(h.getChild(0).sub, "S7:E10  ·  Rain  ·  12m left", "on the card too")
    t_eq(t_hls_sub(h).width, 360, "the caption's width")
end sub

sub t_hls_recycle()
    h = t_hls_tile(t_hls_row("The Luminous Fire of a Thousand Burning Suns"))
    t_ok(t_hls_sub(h).text.right(14) = "…  ·  12m left", "long: shortened")
    h.itemContent = t_hls_row("Rain")
    t_eq(t_hls_sub(h).text, "S7:E10  ·  Rain  ·  12m left", "the recycled tile with a short line: whole again")
    t_eq(t_hls_sub(h).width, 360, "the caption's width kept")
end sub

' ---- fakes for what the HomeTask subs call
sub addSeeAll(row as object, preset as dynamic)
end sub
