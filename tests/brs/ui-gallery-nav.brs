' (review19 PR2) Settings → About → Diagnostics → Monochrome UI gallery, run by tests/scripts/ui-components.test.js:
' initG3Entry, initUiEntry, onKeyEvent, setG3Entry, setUiEntry, open/close of both galleries from the deployed
' components/settings/DiagnosticsScreen.brs, with the real UiGallery (and every Ui component it creates). The rest of
' the Diagnostics page is stubbed here: scrollBy (moves m.first like Diag.clampTop), buildFacts / askLog (counted),
' the key catcher m.keys, the hint, the row count and both entries' nodes.
' The entry is a sideload-only debug tool: roAppInfo.IsDev() (the brs-mocks "isDev" switch) decides; a channel-store
' install keeps the page exactly as before (no entry, the row count where it was, Up / OK as before).
sub Main()
    t_begin("ui-gallery-nav")
    t_case("production_keeps_the_page_as_before")
    t_ug_production()
    t_case("sideload_shows_both_entries")
    t_ug_sideload()
    t_case("up_up_selects_the_monochrome_entry")
    t_ug_route()
    t_case("ok_opens_the_gallery_with_the_focus")
    t_ug_open()
    t_case("second_open_is_ignored")
    t_ug_twice()
    t_case("back_returns_focus_entry_and_scroll")
    t_ug_back()
    t_case("glass3d_entry_and_page_keys_unchanged")
    t_ug_existing()
    t_case("pill_tab_seg_states")
    t_ug_controls()
    t_case("card_states_both_sizes")
    t_ug_cards()
    t_case("hero_row_settings_toggle_states")
    t_ug_rest()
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

function t_ug_hint_before() as string
    return "Up / Down scroll, Rewind / Fast Forward page, OK reads the log again, Back closes"
end function

sub t_ug_dev(isDev as boolean)
    s = createObject("roRegistrySection", "__mockFail")
    if isDev
        s.write("isDev", "1")
    else
        s.write("isDev", "0")
    end if
end sub

' A fresh page as DiagnosticsScreen.xml + init leave it (both entries hidden, the row count at [1324, 52]), then
' init's entry setup on a sideloaded (isDev) or channel-store install
sub t_ug_page(first as integer, isDev as boolean)
    t_ug_dev(isDev)
    m.global = createObject("roSGNode", "Node")
    m.top = createObject("roSGNode", "Group")
    m.top.addFields({ closed: false })
    m.keys = m.top.createChild("Group")
    m.keys.focusable = true
    m.keys.setFocus(true)
    m.g3Hint = m.top.createChild("Label")
    m.g3Hint.width = 1400
    m.g3Hint.text = t_ug_hint_before()
    m.where = m.top.createChild("Label")
    m.where.translation = [1324, 52]
    m.g3EntryBg = m.top.createChild("Rectangle")
    m.g3EntryBg.visible = false
    m.g3EntryLabel = m.top.createChild("Label")
    m.g3EntryLabel.visible = false
    m.uiEntryBg = m.top.createChild("Rectangle")
    m.uiEntryBg.visible = false
    m.uiEntryLabel = m.top.createChild("Label")
    m.uiEntryLabel.visible = false
    m.g3EntrySel = false
    m.uiEntrySel = false
    m.g3Gallery = invalid
    m.uiGallery = invalid
    m.first = first
    m.page = 29
    m.scrolls = 0
    m.facts = 0
    m.asks = 0
    m.spokenKey = "k"
    initG3Entry()
    initUiEntry()
end sub

sub t_ug_key(key as string)
    onKeyEvent(key, true)
    onKeyEvent(key, false)
end sub

sub t_ug_production()
    t_ug_page(0, false)
    t_eq(m.uiEntryBg.visible, false, "no entry")
    t_eq(m.uiEntryLabel.visible, false, "no entry label")
    t_eq(m.where.translation, [1324, 52], "the row count where it was")
    t_eq(m.g3Hint.text, t_ug_hint_before(), "the hint as before")
    n = m.top.getChildCount()
    t_ug_key("up")
    t_ug_key("up")
    t_eq(m.uiEntrySel, false, "Up selects nothing")
    t_eq(m.scrolls, 2, "Up goes to the list's scroll, as before")
    t_ug_key("OK")
    t_eq(m.facts, 1, "OK reads the facts again")
    t_ok(m.uiGallery = invalid, "OK opens no gallery")
    m.uiEntrySel = true
    t_ug_key("OK")
    t_eq(m.facts, 2, "forced flag: OK still reads the log again")
    t_ok(m.uiGallery = invalid, "forced flag: still no gallery")
    openUiGallery()
    t_ok(m.uiGallery = invalid, "opening directly does nothing")
    t_eq(m.top.getChildCount(), n, "nothing added over Diagnostics")
    onUiGalleryClosed()
    t_eq(m.keys.hasFocus(), true, "a stray close changes nothing")
    t_ug_page(0, true)
    t_ug_dev(false)
    openUiGallery()
    t_ok(m.uiGallery = invalid, "openUiGallery asks IsDev() itself")
end sub

sub t_ug_sideload()
    t_ug_page(0, true)
    t_eq(m.uiEntryBg.visible, true, "the entry is shown")
    t_eq(m.uiEntryLabel.visible, true, "with its label")
    t_eq(m.g3EntryBg.visible, true, "the Glass3D entry too")
    t_eq(m.uiEntryBg.color, "0xFFFFFF12", "entry at rest: faint fill (review19 PR9: the Settings row's white 7 %)")
    t_eq(m.uiEntryLabel.color, "0xEDEDEDFF", "entry at rest: light label")
    t_eq(m.where.translation, [1024, 52], "the row count moves left of the stacked entries")
    t_eq(m.g3Hint.text, t_ug_hint_before() + ". Up at the top: Glass3D gallery", "the Glass3D hint unchanged")
end sub

sub t_ug_route()
    t_ug_page(2, true)
    t_ug_key("up")
    t_ug_key("up")
    t_eq(m.first, 0, "at the top")
    t_eq(m.g3EntrySel, false, "nothing selected yet")
    t_ug_key("up")
    t_eq(m.g3EntrySel, true, "Up at the top: Glass3D gallery")
    t_eq(m.uiEntrySel, false, "not the monochrome entry yet")
    t_ug_key("up")
    t_eq(m.uiEntrySel, true, "Up again: Monochrome UI gallery")
    t_eq(m.g3EntrySel, false, "the Glass3D entry let go")
    t_eq(m.uiEntryBg.color, "0xFFFFFFFF", "selected: solid white")
    t_eq(m.uiEntryLabel.color, "0x000000FF", "selected: black label")
    t_eq(m.g3EntryBg.color, "0xFFFFFF12", "Glass3D entry at rest")
    t_ug_key("up")
    t_eq(m.uiEntrySel, true, "Up on the entry stays")
    t_ug_key("right")
    t_eq(m.uiEntrySel, true, "other keys on the entry do nothing")
    t_eq(m.first, 0, "and don't scroll")
    t_ug_key("down")
    t_eq(m.uiEntrySel, false, "Down leaves the entry")
    t_eq(m.g3EntrySel, true, "back to the Glass3D entry")
    t_eq(m.uiEntryBg.color, "0xFFFFFF12", "rest: faint fill")
    t_ug_key("down")
    t_eq(m.g3EntrySel, false, "Down again: the list")
    t_eq(m.first, 0, "no scroll on the way down")
    t_eq(m.scrolls, 2, "only the two Ups that scrolled")
end sub

sub t_ug_open()
    t_ug_page(0, true)
    t_ug_key("up")
    t_ug_key("up")
    t_ug_key("OK")
    g = m.uiGallery
    t_ok(g <> invalid, "the gallery was created")
    if g = invalid then return
    t_eq(g.subtype(), "UiGallery", "a UiGallery node")
    t_ok(m.top.getChild(m.top.getChildCount() - 1).isSameNode(g), "over Diagnostics (its top child)")
    t_eq(g.hasFocus(), true, "the gallery has the focus")
    t_eq(m.keys.hasFocus(), false, "Diagnostics' keys lost it")
    t_ok(m.g3Gallery = invalid, "not the Glass3D gallery")
    t_eq(m.facts + m.asks, 0, "OK on the entry doesn't read the log again")
    t_eq(g.findNode("items").getChildCount(), UiKit_galleryComponents().count(), "one row per component")
    t_eq(g.findNode("bg").color, "0x000000FF", "on black")
end sub

sub t_ug_twice()
    t_ug_page(0, true)
    openUiGallery()
    first = m.uiGallery
    n = m.top.getChildCount()
    openUiGallery()
    t_ok(m.uiGallery.isSameNode(first), "the same gallery")
    t_eq(m.top.getChildCount(), n, "not added twice")
end sub

sub t_ug_back()
    t_ug_page(0, true)
    t_ug_key("up")
    t_ug_key("up")
    n = m.top.getChildCount()
    t_ug_key("OK")
    m.uiGallery.closed = true
    onUiGalleryClosed()
    t_eq(m.uiGallery, invalid, "the gallery is released")
    t_eq(m.top.getChildCount(), n, "removed from Diagnostics")
    t_eq(m.keys.hasFocus(), true, "Diagnostics' keys have the focus again")
    t_eq(m.uiEntrySel, true, "Monochrome UI gallery still selected")
    t_eq(m.uiEntryBg.color, "0xFFFFFFFF", "and drawn selected")
    t_eq(m.first, 0, "the scroll position is kept")
    t_eq(m.top.closed, false, "Diagnostics stays open")
    onUiGalleryClosed()
    t_eq(m.top.getChildCount(), n, "a second close does nothing")
    t_ug_key("OK")
    t_ok(m.uiGallery <> invalid, "OK opens it again")
end sub

sub t_ug_existing()
    t_ug_page(0, true)
    t_ug_key("up")
    t_ug_key("down")
    t_eq(m.g3EntrySel, false, "Glass3D entry: Down back to the list")
    t_ug_key("up")
    t_ug_key("fastforward")
    t_eq(m.g3EntrySel, true, "Glass3D entry: other keys hold")
    t_ug_page(5, true)
    t_ug_key("down")
    t_eq(m.first, 6, "Down scrolls")
    t_ug_key("OK")
    t_eq(m.asks, 1, "OK on the list asks for the log again")
    t_ok(m.uiGallery = invalid, "no gallery from the list")
    t_ug_page(0, true)
    t_ug_key("up")
    t_ug_key("up")
    t_ug_key("back")
    t_eq(m.top.closed, true, "Back on the entry closes Diagnostics")
    t_ok(m.uiGallery = invalid, "without opening the gallery")
end sub

' The visible Posters under a node (a component's layer count in that state)
function t_ug_posters(n as object) as integer
    c = 0
    for i = 0 to n.getChildCount() - 1
        k = n.getChild(i)
        if k.visible
            if k.subtype() = "Poster" then c = c + 1
            c = c + t_ug_posters(k)
        end if
    end for
    return c
end function

' A descendant by id, searched under n only (the interpreter's findNode can answer from another instance)
function t_ug_find(n as object, id as string) as object
    for i = 0 to n.getChildCount() - 1
        k = n.getChild(i)
        if k.id = id then return k
        f = t_ug_find(k, id)
        if f <> invalid then return f
    end for
    return invalid
end function

' The gallery's row for a component and its instance for a state
function t_ug_item(name as string, state as string) as object
    names = UiKit_galleryComponents()
    states = UiKit_galleryStates(name)
    for r = 0 to names.count() - 1
        if names[r] = name
            for s = 0 to states.count() - 1
                if states[s] = state then return m.items.getChild(r).getChild(s + 1)
            end for
        end if
    end for
    return invalid
end function

sub t_ug_gallery()
    t_ug_page(0, true)
    openUiGallery()
    m.items = m.uiGallery.findNode("items")
    m.mono = Theme_mono()
end sub

' Every instance stays inside the 72 px side margins (rows wrap)
sub t_ug_on_screen(name as string)
    row = m.items.getChild(0)
    names = UiKit_galleryComponents()
    for r = 0 to names.count() - 1
        if names[r] = name then row = m.items.getChild(r)
    end for
    for i = 1 to row.getChildCount() - 1
        k = row.getChild(i)
        t_ok(k.translation[0] + k.controlWidth <= 1920 - 72 * 2, name + " " + i.toStr() + " on screen")
        t_ok(k.controlHeight > 0, name + " " + i.toStr() + " has a height")
    end for
end sub

sub t_ug_controls()
    t_ug_gallery()
    img = m.mono.images
    rest = t_ug_item("UiPill", "rest")
    t_eq(t_ug_find(rest, "fill").uri, img.capsuleRest76, "pill rest: white 7 %")
    t_eq(t_ug_find(rest, "label").color, m.mono.text, "pill rest: light label")
    t_ok(rest.controlWidth > 88 + 30, "pill: measured label + glyph")
    t_eq(rest.controlHeight, 76, "hero pill 76 high")
    t_eq(t_ug_find(t_ug_item("UiPill", "selected"), "fill").uri, img.capsuleSel76, "pill selected: white 14 %")
    foc = t_ug_item("UiPill", "focus")
    t_eq(t_ug_find(foc, "fill").uri, img.capsuleFocus76, "pill focus: white fill")
    t_eq(t_ug_find(foc, "label").color, "0x000000FF", "pill focus: black label")
    t_eq(t_ug_find(foc, "glyphImg").blendColor, "0x000000FF", "pill focus: black glyph")
    t_eq(t_ug_find(foc, "label").font.size, 28, "pill focus: the label isn't rescaled")
    off = t_ug_item("UiPill", "disabled")
    t_eq(t_ug_find(off, "fill").uri, img.capsuleRest76, "pill disabled: rest fill")
    t_ok(t_ug_find(off, "body").opacity < 0.5, "pill disabled: dimmed")
    small = t_ug_item("UiPill", "small focus")
    t_eq(small.controlHeight, 56, "small pill 56 high")
    t_eq(t_ug_find(small, "fill").uri, img.capsuleFocus56, "small focus: the 56 capsule")
    ' (the interpreter measures no text, boundingRect is 0 wide: the pill's width is checked against its own
    ' measured label; that a long label really draws wider is a device check)
    long = t_ug_item("UiPill", "long")
    ll = t_ug_find(long, "label")
    t_eq(ll.text, "Resume from 1:41:12, Extended Edition", "long label: the whole text, never cut")
    t_eq(long.controlWidth, UiKit_pillWidth(ll.width - 2, true, "pill", "hero"), "long label: the pill sized from its label")
    c = t_ug_item("UiPill", "circle")
    t_eq([c.controlWidth, c.controlHeight], [76, 76], "circle 76 x 76")
    t_eq(t_ug_find(c, "label").visible, false, "circle: no label")
    g = t_ug_find(c, "glyphImg")
    t_eq(g.translation, [23, 23], "circle: glyph centred")
    t_eq(t_ug_find(t_ug_item("UiPill", "circle focus"), "fill").uri, img.capsuleFocus76, "circle focus: white")
    t_ok(t_ug_find(t_ug_item("UiPill", "circle disabled"), "body").opacity < 0.5, "circle disabled: dimmed")
    t_ug_on_screen("UiPill")
    tb = t_ug_item("UiTab", "rest")
    t_eq(t_ug_find(tb, "fill").visible, false, "tab rest: no fill")
    t_eq(t_ug_find(tb, "label").color, m.mono.tabRest, "tab rest: 62 % label")
    t_eq(tb.controlHeight, 56, "tab 56 high")
    t_eq(t_ug_find(t_ug_item("UiTab", "selected"), "fill").uri, img.capsuleSel56, "tab selected")
    ft = t_ug_item("UiTab", "focus")
    t_eq(t_ug_find(ft, "fill").uri, img.capsuleFocus56, "tab focus: white")
    t_eq(t_ug_find(ft, "label").color, "0x000000FF", "tab focus: black label")
    t_ug_on_screen("UiTab")
    seg = t_ug_item("UiSegTabs", "rest")
    t_eq(seg.items, ["Recommended", "Browse", "Collections"], "seg tabs: the library tabs")
    t_eq(t_ug_find(seg, "labels").getChildCount(), 3, "one label per tab")
    t_eq(t_ug_find(seg, "band").uri, img.capsuleSel56, "the selected tab on white 14 %")
    t_eq(t_ug_find(seg, "cursor").visible, false, "rest: no focus capsule")
    sf = t_ug_item("UiSegTabs", "focus")
    cur = t_ug_find(sf, "cursor")
    t_eq(cur.visible, true, "focus: the white capsule")
    t_eq(cur.uri, img.capsuleFocus56, "focus: pure white")
    t_eq(t_ug_find(sf, "labels").getChild(sf.cursorIndex).color, "0x000000FF", "focused tab: black label")
    t_ug_on_screen("UiSegTabs")
end sub

sub t_ug_card_check(card as object, w as integer, h as integer, what as string)
    t_eq([card.controlWidth, card.cardHeight], [w, h], what + ": size")
    t_eq(t_ug_find(card, "mask").uri, "pkg:/images/ui/mask_r12_black.9.png", what + ": r12 corners on black")
    t_eq([t_ug_find(card, "art").width, t_ug_find(card, "art").height], [w, h], what + ": art at the card's rect")
end sub

sub t_ug_cards()
    t_ug_gallery()
    img = m.mono.images
    rest = t_ug_item("UiCard", "poster rest")
    t_ug_card_check(rest, 176, 264, "poster rest")
    t_eq(t_ug_posters(rest), 2, "poster rest: 2 Posters (art + mask)")
    t_eq(t_ug_find(rest, "title").translation, [0, 282], "caption 18 px under the art")
    t_eq(t_ug_find(rest, "title").font.size, 24, "caption 24 px")
    t_eq(t_ug_find(rest, "sub").font.size, 20, "second line 20 px")
    foc = t_ug_item("UiCard", "poster focus")
    t_eq(t_ug_posters(foc), 4, "poster focus: + shadow + outline")
    art = t_ug_find(foc, "art")
    t_eq([art.translation[0], art.translation[1], art.width, art.height], [-4, -7, 184, 278], "focus: the 1.05 whole-px lift")
    ol = t_ug_find(foc, "outline")
    t_eq(ol.uri, img.outline, "focus: the 4 px white 70 % outline")
    t_eq([ol.translation[0], ol.translation[1], ol.width, ol.height], [-4, -7, 184, 278], "outline lifts with the card")
    sh = t_ug_find(foc, "shadow")
    t_eq([sh.translation[0], sh.translation[1], sh.width, sh.height], [-44, -47, 264, 358], "shadow under the lifted card")
    t_eq(t_ug_find(foc, "title").translation, [0, 282], "the caption doesn't move or scale")
    t_eq(t_ug_find(foc, "title").font.size, 24, "focused caption keeps its size")
    pr = t_ug_item("UiCard", "poster progress")
    t_eq(t_ug_find(pr, "track").visible, true, "progress: the inset track")
    t_eq(t_ug_find(pr, "track").translation, [10, 250], "10 in, 8 up")
    t_eq(t_ug_find(pr, "fill").width, 95, "62 % of the 154 px inside the track's keyline")
    t_eq(t_ug_find(pr, "fill").translation, [11, 251], "fill 1 px inside the track")
    t_eq(t_ug_find(pr, "track").uri, img.progressTrack, "track 9-patch")
    w = t_ug_item("UiCard", "poster watched")
    t_eq(t_ug_find(w, "check").visible, true, "watched: the check")
    t_eq(t_ug_find(w, "check").uri, img.check, "watched: the green check")
    t_eq(t_ug_find(w, "check").translation, [10, 10], "check 10 in from the top-left")
    t_eq(t_ug_find(w, "badgeBg").visible, true, "badge slot")
    t_eq(t_ug_find(w, "badgeBg").uri, img.badge, "badge: the green chip")
    t_eq(t_ug_find(w, "badgeText").color, m.mono.onAccent, "badge: black text")
    full = t_ug_item("UiCard", "poster 100%")
    t_eq(t_ug_find(full, "fill").width, t_ug_find(full, "track").width - 2, "100 %: the whole track inside its keyline")
    miss = t_ug_item("UiCard", "poster missing")
    t_eq(t_ug_find(miss, "art").visible, false, "missing art: no art layer")
    t_eq(t_ug_find(miss, "ph").visible, true, "missing art: the placeholder")
    t_eq(t_ug_find(miss, "ph").color, m.mono.surfaceRaised, "placeholder: raised surface")
    t_eq(t_ug_posters(miss), 1, "missing art: 1 Poster")
    long = t_ug_item("UiCard", "poster long")
    t_eq(t_ug_find(long, "title").wrap, false, "long title: one line")
    t_eq(t_ug_find(long, "title").width, 176, "long title: truncated at the card's width")
    t_ug_card_check(t_ug_item("UiCard", "browse rest"), 260, 390, "browse")
    bf = t_ug_item("UiCard", "browse focus")
    t_eq(t_ug_find(bf, "art").width, 274, "browse focus lift")
    land = t_ug_item("UiCard", "landscape resume")
    t_ug_card_check(land, 360, 200, "landscape")
    ring = t_ug_find(land, "ring")
    t_eq(ring.visible, true, "resume: the ring")
    t_eq(ring.uri, Theme_monoRingFrame(41), "resume: the green ring frame")
    t_eq(ring.translation, [360 - 12 - 44, 200 - 8 - 6 - 6 - 44], "ring 12 in from the right, 6 px above the bar")
    lf = t_ug_item("UiCard", "landscape focus")
    t_eq(t_ug_find(lf, "art").translation, [-9, -5], "landscape focus lift")
    l100 = t_ug_item("UiCard", "landscape 100%")
    t_eq(t_ug_find(l100, "fill").width, 338, "landscape 100 %: 340 track less the keyline")
    t_eq(t_ug_posters(t_ug_item("UiCard", "landscape missing")), 1, "landscape missing: 1 Poster")
    t_ug_on_screen("UiCard")
end sub

sub t_ug_rest()
    t_ug_gallery()
    hero = t_ug_item("UiHero", "rest")
    t_eq(hero.controlWidth, 900, "hero 900 wide")
    t_eq(t_ug_find(hero, "title").font.size, 84, "84 px title")
    t_eq(t_ug_find(hero, "overview").maxLines, 3, "3-line overview")
    btns = t_ug_find(hero, "buttons")
    t_eq(btns.getChildCount(), 3, "Resume pill + two circles")
    t_eq(btns.getChild(0).text, "Resume 41:12", "the Resume pill")
    t_eq(btns.getChild(1).variant, "circle", "circle button")
    t_eq(btns.getChild(1).translation[0], btns.getChild(0).controlWidth + 18, "18 px apart")
    for i = 0 to 2
        t_eq(btns.getChild(i).focused, false, "rest: nothing focused " + i.toStr())
    end for
    dots = t_ug_find(hero, "dots")
    t_eq(dots.getChildCount(), 5, "the dots banner: one per page")
    t_ok(t_ug_find(hero, "meta").getChildCount() >= 4, "meta: year, genres, chip, rating")
    t_eq(t_ug_find(t_ug_item("UiHero", "focus pill"), "buttons").getChild(0).focused, true, "focus on the pill")
    fc = t_ug_find(t_ug_item("UiHero", "focus circle"), "buttons")
    t_eq(fc.getChild(1).focused, true, "focus on a circle")
    t_eq(fc.getChild(0).focused, false, "and not the pill")
    ' (no text metrics in the interpreter: the rows follow UiKit.heroLayout from the labels' measured heights; that
    ' a two-line title really pushes the buttons down is a device check)
    long = t_ug_item("UiHero", "long")
    lt = t_ug_find(long, "title")
    lo = t_ug_find(long, "overview")
    t_eq(lt.maxLines, 2, "long title: 2 lines at most")
    t_eq(lo.maxLines, 3, "long overview: 3 lines at most")
    hl = UiKit_heroLayout(lt.height, lo.height)
    t_eq(t_ug_find(long, "buttons").translation[1], hl.buttonsY, "long: buttons placed by heroLayout")
    t_eq(t_ug_find(long, "dots").translation[1], hl.dotsY, "long: dots placed by heroLayout")
    t_eq(long.controlHeight, hl.total, "long: the hero's height from heroLayout")
    t_eq(t_ug_find(long, "dots").getChildCount(), 5, "long: dots kept")
    t_ug_on_screen("UiHero")
    row = t_ug_item("UiRow", "rest")
    t_eq(t_ug_find(row, "title").font.size, 36, "row title 36")
    strip = t_ug_find(row, "strip")
    t_ok(strip.getChildCount() >= 4, "cards in the strip")
    t_eq(strip.getChild(1).translation[0] - strip.getChild(0).translation[0], 176 + 40, "40 px gap")
    t_eq(strip.translation[1], 64, "strip 20 px under the title")
    ' (regression) each card's onChange runs for the item's fields: caption drawn, art set, watched check shown
    c0 = strip.getChild(0)
    t_eq(t_ug_find(c0, "title").text, "Film 1", "row card: caption drawn")
    t_eq(t_ug_find(c0, "art").uri, "pkg:/images/splash_fhd.png", "row card: art set")
    t_eq(t_ug_find(strip.getChild(2), "check").visible, true, "row card: watched check")
    t_eq(t_ug_find(strip.getChild(1), "badgeBg").visible, true, "row card: NEW badge")
    rf = t_ug_item("UiRow", "focus")
    t_eq(t_ug_find(rf, "strip").getChild(rf.focusIndex).focused, true, "the row's focused card")
    lr = t_ug_item("UiRow", "landscape focus")
    t_eq(t_ug_find(lr, "strip").getChild(0).controlWidth, 360, "landscape row")
    t_ug_on_screen("UiRow")
    v = t_ug_item("UiSettingsRow", "value")
    t_eq(t_ug_find(v, "fill").blendColor, "0xFFFFFF12", "settings rest: white 7 %")
    t_eq(v.controlHeight, 94, "94 high")
    vf = t_ug_item("UiSettingsRow", "value focus")
    t_eq(t_ug_find(vf, "fill").blendColor, "0xFFFFFFFF", "settings focus: white")
    t_eq(t_ug_find(vf, "name").color, "0x000000FF", "settings focus: black label")
    tf = t_ug_item("UiSettingsRow", "toggle on focus")
    sw = t_ug_find(tf, "sw")
    t_eq(sw.visible, true, "the switch")
    t_eq(sw.on, true, "on")
    t_eq(sw.onLight, true, "on the white row: inverted")
    t_eq(t_ug_find(sw, "track").blendColor, "0x000000FF", "black track on the white row")
    for each s in ["long", "long focus"]
        r = t_ug_item("UiSettingsRow", s)
        n = t_ug_find(r, "name")
        vl = t_ug_find(r, "val")
        t_ok(n.translation[0] + n.width + 24 <= vl.translation[0], s + ": label and value disjoint")
        t_ok(vl.translation[0] + vl.width <= r.controlWidth - 28, s + ": value inside the padding")
        t_eq(n.wrap, false, s + ": label one line")
    end for
    t_ug_on_screen("UiSettingsRow")
    on = t_ug_item("UiToggle", "on")
    t_eq(t_ug_find(on, "track").blendColor, "0xFFFFFFFF", "toggle on: white")
    t_eq(t_ug_find(on, "knob").translation, [43, 5], "knob right")
    off = t_ug_item("UiToggle", "off")
    t_eq(t_ug_find(off, "knob").translation, [5, 5], "knob left")
    t_eq([on.controlWidth, on.controlHeight], [84, 46], "84 x 46")
    t_ug_on_screen("UiToggle")
end sub
