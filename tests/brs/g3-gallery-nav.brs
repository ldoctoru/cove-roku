' (Glass3D v2, review17 PR2) Settings → About → Diagnostics → Glass3D gallery, run by
' tests/scripts/g3-components.test.js: initG3Entry, onKeyEvent, setG3Entry, openG3Gallery and onG3GalleryClosed from
' the deployed components/settings/DiagnosticsScreen.brs, with the real G3Gallery (and every G3 component it creates).
' The rest of the Diagnostics page is stubbed here: scrollBy (moves m.first like Diag.clampTop), buildFacts / askLog
' (counted), the key catcher m.keys, the hint and the entry's two nodes.
' (round 2) The entry is a sideload-only debug tool: roAppInfo.IsDev() (the brs-mocks "isDev" switch) decides; a
' channel-store install keeps the page exactly as before PR2 (no entry, the old hint, Up / OK as before, no direct
' opening).
sub Main()
    t_begin("g3-gallery-nav")
    t_case("production_keeps_the_page_as_before")
    t_gn_production()
    t_case("sideload_shows_the_entry_and_hint")
    t_gn_sideload()
    t_case("settings_row_long_value_and_label_are_disjoint")
    t_gn_settings_row()
    t_case("up_at_the_top_selects_the_entry")
    t_gn_route()
    t_case("ok_on_the_entry_opens_the_gallery_with_the_focus")
    t_gn_open()
    t_case("second_open_is_ignored")
    t_gn_twice()
    t_case("back_returns_focus_entry_and_scroll")
    t_gn_back()
    t_case("existing_keys_unchanged")
    t_gn_existing()
    t_case("gallery_states_render_as_specified")
    t_gn_states()
    t_end()
end sub

sub scrollBy(delta as integer)
    nt = m.first + delta
    if nt < 0 then nt = 0
    if nt > 40 then nt = 40
    m.first = nt
    m.scrolls = m.scrolls + 1
end sub

sub buildFacts()
    m.facts = m.facts + 1
end sub

sub askLog()
    m.asks = m.asks + 1
end sub

' The Diagnostics hint as it was before PR2 (DiagnosticsScreen.xml), and with the sideload entry's route
function t_gn_hint_before() as string
    return "Up / Down scroll, Rewind / Fast Forward page, OK reads the log again, Back closes"
end function

' roAppInfo.IsDev() from now on (brs-mocks switch)
sub t_gn_dev(isDev as boolean)
    s = createObject("roRegistrySection", "__mockFail")
    if isDev
        s.write("isDev", "1")
    else
        s.write("isDev", "0")
    end if
end sub

' A fresh page as DiagnosticsScreen.xml + init leave it: the XML's nodes (entry hidden, the old hint 1400 wide),
' then init's entry setup (initG3Entry) on a sideloaded (isDev) or channel-store install
sub t_gn_page(first as integer, isDev as boolean)
    t_gn_dev(isDev)
    m.global = createObject("roSGNode", "Node")
    m.top = createObject("roSGNode", "Group")
    m.top.addFields({ closed: false })
    m.keys = m.top.createChild("Group")
    m.keys.focusable = true
    m.keys.setFocus(true)
    m.g3Hint = m.top.createChild("Label")
    m.g3Hint.width = 1400
    m.g3Hint.text = t_gn_hint_before()
    m.g3EntryBg = m.top.createChild("Rectangle")
    m.g3EntryBg.visible = false
    m.g3EntryLabel = m.top.createChild("Label")
    m.g3EntryLabel.visible = false
    m.g3EntrySel = false
    m.g3Gallery = invalid
    m.first = first
    m.page = 29
    m.scrolls = 0
    m.facts = 0
    m.asks = 0
    m.spokenKey = "k"
    initG3Entry()
end sub

sub t_gn_production()
    t_gn_page(0, false)
    t_eq(m.g3Dev, false, "IsDev() false: a channel-store install")
    t_eq(m.g3EntryBg.visible, false, "no entry")
    t_eq(m.g3EntryLabel.visible, false, "no entry label")
    t_eq(m.g3Hint.text, t_gn_hint_before(), "the hint as before PR2")
    t_eq(m.g3Hint.width, 1400, "at its old width")
    n = m.top.getChildCount()
    t_gn_key("up")
    t_eq(m.g3EntrySel, false, "Up at the top selects nothing")
    t_eq(m.scrolls, 1, "Up goes to the list's scroll, as before")
    t_eq(m.first, 0, "still at the top")
    t_gn_key("OK")
    t_eq(m.facts, 1, "OK reads the facts again")
    t_eq(m.asks, 1, "OK asks for the log again")
    t_ok(m.g3Gallery = invalid, "OK opens no gallery")
    ' (even with the entry flag forced on, the keys go to the page and no gallery opens)
    m.g3EntrySel = true
    t_gn_key("OK")
    t_eq(m.facts, 2, "forced flag: OK still reads the log again")
    t_ok(m.g3Gallery = invalid, "forced flag: still no gallery")
    t_gn_key("down")
    t_eq(m.first, 1, "forced flag: Down still scrolls")
    openG3Gallery()
    t_ok(m.g3Gallery = invalid, "opening directly does nothing")
    t_eq(m.top.getChildCount(), n, "nothing added over Diagnostics")
    t_eq(m.keys.hasFocus(), true, "Diagnostics keeps the focus")
    onG3GalleryClosed()
    t_eq(m.keys.hasFocus(), true, "a stray close changes nothing")
    t_gn_key("back")
    t_eq(m.top.closed, true, "Back closes Diagnostics")
    ' (a page set up as sideloaded can't open it either once IsDev() says no: the check is at opening time)
    t_gn_page(0, true)
    t_gn_dev(false)
    n = m.top.getChildCount()
    openG3Gallery()
    t_ok(m.g3Gallery = invalid, "openG3Gallery asks IsDev() itself")
    t_eq(m.top.getChildCount(), n, "nothing added")
end sub

sub t_gn_sideload()
    t_gn_page(0, true)
    t_eq(m.g3Dev, true, "IsDev() true: sideloaded")
    t_eq(m.g3EntryBg.visible, true, "the entry is shown")
    t_eq(m.g3EntryLabel.visible, true, "with its label")
    t_eq(m.g3Hint.text, t_gn_hint_before() + ". Up at the top: Glass3D gallery", "the hint names the route")
    t_eq(m.g3Hint.width, 1420, "the hint widened for it")
    t_eq(m.g3EntryBg.color, "0xFFFFFF12", "entry at rest: faint fill (review19 PR9: the Settings row's white 7 %)")
end sub

' The real G3SettingsRow (kind value) with a long label and a long value: the two Labels never overlap (24 px
' apart at least) and stay inside the row's padding; both truncate (single line) instead of overflowing
sub t_gn_settings_row()
    r = createObject("roSGNode", "G3SettingsRow")
    r.rowWidth = 520
    r.kind = "value"
    r.label = "Subtitle background opacity while paused"
    r.value = "English (United Kingdom), forced only"
    t_gn_row_disjoint(r, "long label + long value")
    name = t_gn_find(r, "name")
    v = t_gn_find(r, "val")
    t_ok(v.width >= 120, "the value keeps a readable share: " + v.width.toStr())
    t_ok(name.width >= 120, "the label keeps a readable share: " + name.width.toStr())
    r.focused = true
    t_eq(t_gn_find(r, "ring").visible, true, "focus: ring")
    t_gn_row_disjoint(r, "focused")
    ' fixed widths: a short label still fits whole beside a long value
    r.label = "Audio"
    r.value = "English (United Kingdom), forced only, Dolby Digital Plus 5.1"
    t_gn_row_disjoint(r, "short label + long value")
    t_ok(t_gn_find(r, "name").width >= G3_textWidth(createObject("roSGNode", "Label"), "Audio"), "a short label isn't truncated")
    ' a long label beside a short value: still disjoint
    r.label = "Subtitle background opacity while paused on the details page"
    r.value = "50 %"
    t_gn_row_disjoint(r, "long label + short value")
    ' switch rows: unchanged (the label up to the switch, the switch 84 wide at the right)
    s = createObject("roSGNode", "G3SettingsRow")
    s.rowWidth = 520
    s.kind = "switch"
    s.label = "Dim watched posters in every library row"
    t_eq(t_gn_find(s, "name").width, 520 - 32 - 84 - 16 - 20 - 32, "switch: label width as before")
    t_eq(t_gn_find(s, "sw").translation, [520 - 32 - 84, 19], "switch: at the right as before")
    t_eq(t_gn_find(s, "sw").visible, true, "switch shown")
    t_eq(t_gn_find(s, "val").visible, false, "no value Label on a switch row")
    s.on = true
    t_eq(t_gn_find(s, "sw").on, true, "on flips the switch")
end sub

sub t_gn_row_disjoint(r as object, what as string)
    name = t_gn_find(r, "name")
    v = t_gn_find(r, "val")
    nx = name.translation[0]
    vx = v.translation[0]
    t_ok(nx >= 32, what + ": label inside the padding")
    t_ok(nx + name.width + 24 <= vx, what + ": label ends 24 px before the value (" + (nx + name.width).toStr() + " / " + vx.toStr() + ")")
    t_ok(vx + v.width <= r.rowWidth - 32, what + ": value inside the padding")
    t_eq(name.wrap, false, what + ": label one line (truncates)")
    t_eq(v.wrap, false, what + ": value one line (truncates)")
end sub

sub t_gn_key(key as string)
    onKeyEvent(key, true)
    onKeyEvent(key, false)
end sub

sub t_gn_route()
    t_gn_page(3, true)
    t_gn_key("up")
    t_eq(m.first, 2, "Up scrolls while the list isn't at the top")
    t_eq(m.g3EntrySel, false, "entry not selected yet")
    t_gn_key("up")
    t_gn_key("up")
    t_eq(m.first, 0, "at the top")
    t_eq(m.g3EntrySel, false, "reaching the top doesn't select it")
    t_gn_key("up")
    t_eq(m.g3EntrySel, true, "Up at the top selects Glass3D gallery")
    t_eq(m.first, 0, "no scroll")
    t_eq(m.g3EntryBg.color, "0xFFFFFFFF", "selected: solid white (the flat focus)")
    t_eq(m.g3EntryLabel.color, "0x000000FF", "selected: black label")
    t_gn_key("down")
    t_eq(m.g3EntrySel, false, "Down goes back to the list")
    t_eq(m.first, 0, "Down from the entry doesn't scroll")
    t_eq(m.g3EntryBg.color, "0xFFFFFF12", "rest: faint fill")
    t_eq(m.g3EntryLabel.color, "0xEDEDEDFF", "rest: light label")
end sub

sub t_gn_open()
    t_gn_page(0, true)
    t_gn_key("up")
    t_gn_key("OK")
    g = m.g3Gallery
    t_ok(g <> invalid, "the gallery was created")
    if g = invalid then return
    t_eq(g.subtype(), "G3Gallery", "a G3Gallery node")
    t_ok(m.top.getChild(m.top.getChildCount() - 1).isSameNode(g), "over Diagnostics (its top child)")
    t_eq(g.hasFocus(), true, "the gallery has the focus")
    t_eq(m.keys.hasFocus(), false, "Diagnostics' keys lost it")
    t_eq(m.facts + m.asks, 0, "OK on the entry doesn't read the log again")
    t_ok(g.findNode("items").getChildCount() >= 10, "every component drawn")
end sub

sub t_gn_twice()
    t_gn_page(0, true)
    openG3Gallery()
    first = m.g3Gallery
    n = m.top.getChildCount()
    openG3Gallery()
    t_ok(m.g3Gallery.isSameNode(first), "the same gallery")
    t_eq(m.top.getChildCount(), n, "not added twice")
end sub

sub t_gn_back()
    t_gn_page(0, true)
    t_gn_key("up")
    n = m.top.getChildCount()
    t_gn_key("OK")
    m.g3Gallery.closed = true
    onG3GalleryClosed()
    t_eq(m.g3Gallery, invalid, "the gallery is released")
    t_eq(m.top.getChildCount(), n, "removed from Diagnostics")
    t_eq(m.keys.hasFocus(), true, "Diagnostics' keys have the focus again")
    t_eq(m.g3EntrySel, true, "Glass3D gallery is still selected")
    t_eq(m.g3EntryBg.color, "0xFFFFFFFF", "and drawn selected")
    t_eq(m.first, 0, "the scroll position is kept")
    t_eq(m.scrolls, 0, "nothing scrolled")
    t_eq(m.top.closed, false, "Diagnostics stays open")
    onG3GalleryClosed()
    t_eq(m.top.getChildCount(), n, "a second close does nothing")
    t_gn_key("OK")
    t_ok(m.g3Gallery <> invalid, "OK opens it again")
end sub

sub t_gn_existing()
    t_gn_page(5, true)
    t_gn_key("down")
    t_eq(m.first, 6, "Down scrolls")
    t_gn_key("OK")
    t_eq(m.facts, 1, "OK reads the facts again")
    t_eq(m.asks, 1, "OK asks for the log again")
    t_gn_key("replay")
    t_eq(m.asks, 2, "Replay too")
    t_eq(m.g3Gallery, invalid, "no gallery from the list")
    t_gn_key("fastforward")
    t_ok(m.first > 6, "Fast Forward pages")
    t_gn_key("back")
    t_eq(m.top.closed, true, "Back closes Diagnostics")
    t_gn_page(0, true)
    t_gn_key("up")
    t_gn_key("back")
    t_eq(m.top.closed, true, "Back on the entry closes Diagnostics too")
    t_eq(m.g3Gallery, invalid, "without opening the gallery")
end sub

' The visible Posters under a node (the card's layer count at that state)
function t_gn_posters(n as object) as integer
    c = 0
    for i = 0 to n.getChildCount() - 1
        k = n.getChild(i)
        if k.visible
            if k.subtype() = "Poster" then c = c + 1
            c = c + t_gn_posters(k)
        end if
    end for
    return c
end function

' A descendant by id, searched under n only (the interpreter's findNode can answer from another instance)
function t_gn_find(n as object, id as string) as object
    for i = 0 to n.getChildCount() - 1
        k = n.getChild(i)
        if k.id = id then return k
        f = t_gn_find(k, id)
        if f <> invalid then return f
    end for
    return invalid
end function

sub t_gn_states()
    t_gn_page(0, true)
    openG3Gallery()
    items = m.g3Gallery.findNode("items")
    g = Theme_glass3d()
    pills = items.getChild(0)
    rest = pills.getChild(1)
    foc = pills.getChild(2)
    off = pills.getChild(3)
    t_eq(t_gn_find(rest, "fill").uri, g.images.pillAccent, "pill rest: accent fill")
    t_eq(t_gn_find(foc, "fill").uri, g.images.pillFocus, "pill focus: pillFocus replaces the fill")
    t_eq(t_gn_find(foc, "ring").visible, true, "pill focus: ring")
    t_eq(t_gn_find(foc, "ring").uri, g.images.focusPill, "pill focus: the pill ring + glow")
    t_eq(t_gn_find(foc, "body").scale, [1.06, 1.06], "pill focus: zoom 1.06")
    t_eq(t_gn_find(foc, "body").scaleRotateCenter, [Int(foc.pillWidth / 2), 33], "pill focus: about the centre")
    t_eq(t_gn_find(off, "body").opacity, 0.35, "pill disabled: 35 %")
    t_eq(t_gn_find(off, "ring").visible, false, "pill disabled: no ring")
    t_ok(rest.pillWidth > 68 + 30, "pill: measured label + glyph")
    posters = items.getChild(5)
    t_eq(t_gn_posters(posters.getChild(1)), 3, "poster rest: art + edge + NEW badge")
    t_eq(t_gn_posters(posters.getChild(2)), 3, "poster focus: art + edge + ring")
    t_eq(t_gn_find(posters.getChild(3), "ring").uri, Theme_g3RingFrame(62), "poster progress: the resume ring frame")
    t_eq(t_gn_find(posters.getChild(4), "check").visible, true, "poster watched: check")
    stills = items.getChild(6)
    t_eq(stills.getChild(1).controlWidth, 400, "still: 400 wide")
    t_eq(stills.getChild(1).cardHeight, 225, "still: 225 high")
    t_eq(t_gn_find(stills.getChild(3), "barFill").width, 248, "still progress: 62 % of 400")
    ' (round 2) the rounded r14 corners: bright art with a 100 % bar, and missing art (the placeholder), both sizes
    for each c in [{ row: posters, w: 220, what: "poster" }, { row: stills, w: 400, what: "still" }]
        bright = c.row.getChild(5)
        missing = c.row.getChild(6)
        t_eq(t_gn_find(bright, "art").uri, "pkg:/images/ui/g3_fixture_bright.png", c.what + " bright: the bright fixture art")
        t_eq(t_gn_find(bright, "barFill").visible, true, c.what + " bright: progress bar")
        t_eq(t_gn_find(bright, "barFill").width, c.w, c.what + " bright: 100 % reaches both rounded corners")
        t_eq(t_gn_posters(bright), 2, c.what + " bright: still 2 Posters (art + edge)")
        t_eq(t_gn_find(missing, "art").uri, "", c.what + " missing: no art")
        t_eq(t_gn_find(missing, "ph").visible, true, c.what + " missing: the placeholder")
        t_eq(t_gn_posters(missing), 2, c.what + " missing: 2 Posters")
        for each card in [bright, missing]
            t_gn_edge_on_top(card, c.what)
        end for
        last = c.row.getChild(c.row.getChildCount() - 1)
        t_ok(last.translation[0] + c.w <= 1920 - 72 * 2, c.what + ": every state on screen (rows wrap)")
    end for
    toggles = items.getChild(8)
    t_eq(t_gn_find(toggles.getChild(1), "knob").translation, [4, 4], "toggle off: knob left")
    t_eq(t_gn_find(toggles.getChild(2), "track").blendColor, g.accent, "toggle on: green")
    ' (round 2) SettingsRow long value, at rest and focused
    rows = items.getChild(9)
    t_eq(G3_galleryStates("G3SettingsRow"), ["off", "on", "focus", "long", "long focus"], "settings row states")
    longRest = rows.getChild(4)
    longFoc = rows.getChild(5)
    t_eq(longRest.kind, "value", "long: a value row")
    t_ok(Len(longRest.value) >= 30, "long: a long value")
    t_gn_row_disjoint(longRest, "gallery long")
    t_eq(t_gn_find(longRest, "ring").visible, false, "long: at rest")
    t_gn_row_disjoint(longFoc, "gallery long focus")
    t_eq(t_gn_find(longFoc, "ring").visible, true, "long focus: ring")
    t_ok(longFoc.translation[0] + longFoc.controlWidth <= 1920 - 72 * 2, "settings rows on screen (rows wrap)")
end sub

' The edge (light edge + page-coloured r14 corners, one 9-patch) is above the art, the placeholder and the bar,
' under the adornments: the corners round all four
sub t_gn_edge_on_top(card as object, what as string)
    body = t_gn_find(card, "body")
    at = {}
    for i = 0 to body.getChildCount() - 1
        at[body.getChild(i).id] = i
    end for
    for each under in ["ph", "art", "barTrack", "barFill"]
        t_ok(at[under] < at["edge"], what + ": " + under + " under the edge")
    end for
    for each over in ["ring", "check", "badgeBg", "badgeText", "focusRing"]
        t_ok(at[over] > at["edge"], what + ": " + over + " over the edge")
    end for
    edge = t_gn_find(card, "edge")
    t_eq(edge.uri, Theme_glass3d().images.edge, what + ": the edge 9-patch")
    t_eq([edge.width, edge.height], [card.controlWidth, card.cardHeight], what + ": edge at the card's rect")
    ' (the interpreter reports a never-set translation as [], the device as [0, 0])
    tr = edge.translation
    t_ok(tr.count() = 0 or (tr[0] = 0 and tr[1] = 0), what + ": edge at the card's origin")
end sub
