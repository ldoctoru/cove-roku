' (Glass3D v2, review17 PR2) Settings → About → Diagnostics → Glass3D gallery, run by
' tests/scripts/g3-components.test.js: onKeyEvent, setG3Entry, openG3Gallery and onG3GalleryClosed from the deployed
' components/settings/DiagnosticsScreen.brs, with the real G3Gallery (and every G3 component it creates). The rest of
' the Diagnostics page is stubbed here: scrollBy (moves m.first like Diag.clampTop), buildFacts / askLog (counted),
' the key catcher m.keys and the entry's two nodes.
sub Main()
    t_begin("g3-gallery-nav")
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

sub t_gn_page(first as integer)
    m.global = createObject("roSGNode", "Node")
    m.top = createObject("roSGNode", "Group")
    m.top.addFields({ closed: false })
    m.keys = m.top.createChild("Group")
    m.keys.focusable = true
    m.keys.setFocus(true)
    m.g3EntryBg = m.top.createChild("Rectangle")
    m.g3EntryLabel = m.top.createChild("Label")
    m.g3EntrySel = false
    m.g3Gallery = invalid
    m.first = first
    m.page = 29
    m.scrolls = 0
    m.facts = 0
    m.asks = 0
    m.spokenKey = "k"
    setG3Entry(false)
end sub

sub t_gn_key(key as string)
    onKeyEvent(key, true)
    onKeyEvent(key, false)
end sub

sub t_gn_route()
    t_gn_page(3)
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
    t_eq(m.g3EntryLabel.color, "0x111111FF", "selected: dark label")
    t_gn_key("down")
    t_eq(m.g3EntrySel, false, "Down goes back to the list")
    t_eq(m.first, 0, "Down from the entry doesn't scroll")
    t_eq(m.g3EntryBg.color, "0xFFFFFF1F", "rest: faint fill")
    t_eq(m.g3EntryLabel.color, "0xFFFFFFFF", "rest: white label")
end sub

sub t_gn_open()
    t_gn_page(0)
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
    t_gn_page(0)
    openG3Gallery()
    first = m.g3Gallery
    n = m.top.getChildCount()
    openG3Gallery()
    t_ok(m.g3Gallery.isSameNode(first), "the same gallery")
    t_eq(m.top.getChildCount(), n, "not added twice")
end sub

sub t_gn_back()
    t_gn_page(0)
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
    t_gn_page(5)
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
    t_gn_page(0)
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
    t_gn_page(0)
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
    toggles = items.getChild(8)
    t_eq(t_gn_find(toggles.getChild(1), "knob").translation, [4, 4], "toggle off: knob left")
    t_eq(t_gn_find(toggles.getChild(2), "track").blendColor, g.accent, "toggle on: green")
end sub
