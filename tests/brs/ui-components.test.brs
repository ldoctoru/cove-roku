' (review19 PR2) The monochrome Ui* components: the pure layout and state rules in source/UiKit.bs that the
' components under components/ui/ draw from (tokens: Theme.mono, PR1)

sub test_uic_pill_sizes_and_width()
    t_eq(UiKit_pillSize("hero"), { h: 76, padX: 44, text: 28, weight: "semibold" }, "hero pill: 76 high, 44 each side, 28 px label")
    t_eq(UiKit_pillSize("small"), { h: 56, padX: 28, text: 24, weight: "semibold" }, "small pill: 56 high, 28 each side, 24 px label")
    t_eq(UiKit_pillSize("compact"), { h: 52, padX: 28, text: 24, weight: "medium" }, "a library's buttons: 52 high, Medium 24")
    t_eq(UiKit_pillSize("other"), UiKit_pillSize("hero"), "unknown size: hero")
    t_eq(UiKit_pillWidth(100, false, "pill", "hero"), 188, "label + padX each side")
    t_eq(UiKit_pillWidth(100, true, "pill", "hero"), 100 + 88 + 30 + 12, "a leading 30 px glyph and a 12 px gap")
    t_eq(UiKit_pillWidth(100, false, "pill", "small"), 156, "small: 28 each side")
    t_eq(UiKit_pillWidth(0, false, "pill", "hero"), 88, "an empty label is still a pill")
    t_eq(UiKit_pillWidth(300, true, "circle", "hero"), 76, "circle: as wide as high, whatever the label")
    t_eq(UiKit_pillWidth(0, true, "circle", "small"), 56, "small circle: 56")
end sub

sub test_uic_pill_paint_states()
    mono = Theme_mono()
    rest = UiKit_pillPaint(false, false, true, "hero")
    t_eq(rest.fill, mono.images.capsuleRest76, "rest: white 7 % + 9 % border")
    t_eq(rest.text, mono.text, "rest: light text")
    t_eq(rest.opacity, 1.0, "rest: opaque")
    sel = UiKit_pillPaint(false, true, true, "hero")
    t_eq(sel.fill, mono.images.capsuleSel76, "selected: white 14 % + 10 % border")
    foc = UiKit_pillPaint(true, false, true, "hero")
    t_eq(foc.fill, mono.images.capsuleFocus76, "focus: pure white fill")
    t_eq(foc.text, "0x000000FF", "focus: black text")
    t_eq(foc.glyph, "0x000000FF", "focus: black glyph")
    t_eq(UiKit_pillPaint(true, true, true, "hero").fill, mono.images.capsuleFocus76, "focus wins over selected")
    off = UiKit_pillPaint(true, false, false, "hero")
    t_eq(off.fill, mono.images.capsuleRest76, "disabled: never the focus fill")
    t_eq(off.text, mono.text, "disabled: never black text")
    t_ok(off.opacity < 0.5, "disabled: dimmed")
    t_eq(UiKit_pillPaint(false, false, true, "small").fill, mono.images.capsuleRest56, "small: the 56 capsule")
    t_eq(UiKit_pillPaint(true, false, true, "small").fill, mono.images.capsuleFocus56, "small focus: the 56 capsule")
    t_eq(UiKit_pillPaint(false, false, true, "compact").fill, mono.images.capsuleRest52, "compact: the 52 capsule")
    t_eq(UiKit_pillPaint(true, false, true, "compact").fill, mono.images.capsuleFocus52, "compact focus: the 52 capsule")
    for each p in [rest, sel, foc, off]
        t_eq(p.scale, 1.0, "pills never scale (whole-pixel rule)")
    end for
    ' (regression) a boxed roString is refused by a Poster's string uri field: the capsule is a plain string
    for each st in ["rest", "sel", "focus"]
        t_eq(type(UiKit_capsule(52, st)), "String", "capsule 52 " + st + ": a plain string")
        t_eq(type(UiKit_capsule(56, st)), "String", "capsule 56 " + st + ": a plain string")
        t_eq(type(UiKit_capsule(76, st)), "String", "capsule 76 " + st + ": a plain string")
    end for
    t_eq(type(rest.fill), "String", "pill fill: a plain string")
end sub

sub test_uic_tab_paint_and_width()
    mono = Theme_mono()
    r = UiKit_tabPaint(false, false)
    t_eq(r.fill, "", "tab rest: no fill")
    t_eq(r.text, mono.tabRest, "tab rest: white 62 %")
    s = UiKit_tabPaint(false, true)
    t_eq(s.fill, mono.images.capsuleSel56, "tab selected: white 14 %")
    t_eq(s.text, "0xFFFFFFFF", "tab selected: white")
    f = UiKit_tabPaint(true, true)
    t_eq(f.fill, mono.images.capsuleFocus56, "tab focused: white fill")
    t_eq(f.text, "0x000000FF", "tab focused: black text")
    t_eq(UiKit_tabWidth(80), 80 + 58, "tab: 29 px each side")
end sub

sub test_uic_seg_layout_and_step()
    s = UiKit_segLayout([100, 60, 140])
    t_eq(s.widths, [156, 116, 196], "each tab: its text + 28 each side")
    t_eq(s.xs, [0, 164, 288], "8 px apart")
    t_eq(s.total, 484, "the whole strip")
    e = UiKit_segLayout([])
    t_eq(e.total, 0, "no tabs")
    t_eq(UiKit_stepIndex(0, -1, 3), 0, "stops at the first")
    t_eq(UiKit_stepIndex(1, 1, 3), 2, "moves right")
    t_eq(UiKit_stepIndex(2, 1, 3), 2, "stops at the last")
    t_eq(UiKit_stepIndex(5, 0, 3), 2, "clamps an index past the end")
    t_eq(UiKit_stepIndex(0, 1, 0), 0, "no items: 0")
end sub

sub test_uic_card_sizes()
    t_eq(UiKit_cardSize("poster"), { w: 176, h: 264 }, "row poster 176 x 264")
    t_eq(UiKit_cardSize("browse"), { w: 270, h: 405 }, "browse poster 270 x 405")
    t_eq(UiKit_cardSize("search"), { w: 240, h: 360 }, "Search's poster 240 x 360")
    t_eq(UiKit_cardSize("library"), { w: 260, h: 390 }, "library poster 260 x 390")
    t_eq(UiKit_rowCaptionGap("library"), 16, "its caption 16 px under it")
    t_eq(UiKit_cardSize("landscape"), { w: 360, h: 200 }, "landscape 360 x 200")
    t_eq(UiKit_cardSize(""), { w: 176, h: 264 }, "unknown: row poster")
end sub

sub test_uic_card_lift_is_whole_pixel()
    r = UiKit_cardRect(176, 264, false)
    t_eq(r, { x: 0, y: 0, w: 176, h: 264 }, "rest: the card's own rect")
    f = UiKit_cardRect(176, 264, true)
    t_eq(f, { x: -4, y: -7, w: 184, h: 278 }, "poster focus: 1.05 lift, whole px each side")
    b = UiKit_cardRect(270, 405, true)
    t_eq(b, { x: -7, y: -10, w: 284, h: 425 }, "generic lifted rectangle")
    l = UiKit_cardRect(360, 200, true)
    t_eq(l, { x: -9, y: -5, w: 378, h: 210 }, "landscape focus")
    for each c in [{ r: f, w: 176, h: 264 }, { r: b, w: 270, h: 405 }, { r: l, w: 360, h: 200 }]
        t_eq(c.r.w, c.w - c.r.x * 2, "centred: the same whole px on the left and right")
        t_eq(c.r.h, c.h - c.r.y * 2, "centred: the same whole px top and bottom")
        t_eq(-c.r.x, Theme_monoLift(c.w), "the lift is Theme.monoLift")
    end for
    s = UiKit_shadowRect(f)
    t_eq(s, { x: -44, y: -47, w: 264, h: 358 }, "shadow: shadowOut 40 past the lifted card")
end sub

sub test_uic_progress_capsule()
    p = UiKit_progressRect(176, 264, 50)
    t_eq(p.visible, true, "50 %: shown")
    t_eq(p.x, 10, "10 px in from the side")
    t_eq(p.y, 264 - 8 - 6, "8 px up from the foot, 6 high")
    t_eq(p.trackW, 156, "track between the insets")
    t_eq([p.fillX, p.fillY, p.fillH], [11, 264 - 8 - 6 + 1, 4], "fill 1 px inside the track (its dark keyline shows)")
    t_eq(p.fillW, 77, "half the 154 px inside the keyline")
    t_eq(UiKit_progressRect(176, 264, 0).visible, false, "0 %: no capsule")
    t_eq(UiKit_progressRect(176, 264, -1).visible, false, "no progress: no capsule")
    full = UiKit_progressRect(360, 200, 100)
    t_eq(full.fillW, full.trackW - 2, "100 %: the whole track, keyline still showing")
    t_eq(UiKit_progressRect(360, 200, 140).fillW, 338, "over 100 %: the whole track")
    t_eq(UiKit_progressRect(176, 264, 1).fillW, 6, "any progress at least the fill's 6 px caps")
end sub

sub test_uic_ring_clears_the_bar()
    for each s in [{ w: 176, h: 264 }, { w: 270, h: 405 }, { w: 360, h: 200 }, { w: 184, h: 278 }, { w: 274, h: 410 }, { w: 378, h: 210 }]
        what = s.w.toStr() + " x " + s.h.toStr()
        bar = UiKit_progressRect(s.w, s.h, 100)
        r = UiKit_ringRect(s.w, s.h, true)
        t_eq(r.x, s.w - 12 - 44, what + ": 12 px in from the right")
        t_eq(r.y + r.size + UiKit_ringGap(), bar.y, what + ": ringGap above the bar")
        t_ok(r.y >= 12, what + ": inside the art")
        alone = UiKit_ringRect(s.w, s.h, false)
        t_eq([alone.x, alone.y], [s.w - 56, s.h - 56], what + ": no bar, 12 px in from the bottom-right")
    end for
    t_eq(UiKit_ringGap(), 6, "6 px clear")
    t_eq(UiKit_ringRect(360, 200, true), { x: 304, y: 136, size: 44 }, "landscape: ring 136-179, bar 186-191")
end sub

sub test_uic_card_layers()
    t_eq(UiKit_cardLayers({ art: true }), ["art", "mask"], "rest: art + corner mask")
    t_eq(UiKit_cardLayers({ art: false }), ["mask"], "missing art: the mask over the placeholder")
    t_eq(UiKit_cardLayers({ art: true, focused: true }), ["shadow", "art", "mask", "outline"], "focus: + shadow + outline")
    all = UiKit_cardLayers({ art: true, progress: true, badge: true, watched: true, resume: true, focused: true })
    t_eq(all, ["shadow", "art", "mask", "track", "fill", "badge", "check", "ring", "outline"], "every adornment")
    t_eq(all.count(), 9, "9 Posters at most")
    ' (review19 PR4) Home's Card Text On Picture: the scrim right over the art, under the corner mask
    t_eq(UiKit_cardLayers({ art: true, scrim: true }), ["art", "scrim", "mask"], "caption on the art: + scrim")
end sub

sub test_uic_caption_and_badge()
    c = UiKit_captionLayout(264)
    t_eq(c.titleY, 264 + 18, "title 18 px under the art")
    t_eq(c.subY, 264 + 18 + 30 + 4, "second line 4 px under the title")
    t_eq(c.total, 264 + 18 + 30 + 4 + 26, "card height with both lines")
    t_eq(UiKit_rowCaptionGap("poster"), 22, "Home's rows: 22 px under a poster")
    t_eq(UiKit_rowCaptionGap("dense"), 22, "and a dense one")
    t_eq(UiKit_rowCaptionGap("landscape"), 14, "14 px under a wide card")
    r = UiKit_captionLayout(200, 14)
    t_eq(r, { titleY: 214, subY: 248, total: 274 }, "the lines keep their heights")
    t_eq(UiKit_badgeWidth(30), 46, "badge: text + 8 each side")
    t_eq(UiKit_badgeWidth(0), 0, "no badge text: no badge")
end sub

sub test_uic_place_and_dots()
    t_eq(UiKit_rowPlace([10, 20, 30], 16), { xs: [0, 26, 62], total: 92 }, "left to right with a gap")
    t_eq(UiKit_rowPlace([], 16), { xs: [], total: 0 }, "nothing")
    d = UiKit_dotsLayout(4, 1)
    t_eq(d.count(), 4, "one dot per page")
    t_eq(d[0], { x: 0, w: 10, on: false }, "rest dot 10")
    t_eq(d[1], { x: 20, w: 28, on: true }, "current dot 30 wide")
    t_eq(d[2], { x: 58, w: 10, on: false }, "10 apart")
    t_eq(UiKit_dotsLayout(3, 9)[2].on, true, "an index past the end: the last")
    t_eq(UiKit_dotsLayout(0, 0).count(), 0, "no pages: no dots")
end sub

sub test_uic_hero_meta_and_layout()
    parts = UiKit_heroMetaParts("2016", ["Sci-Fi", "Drama"], ["PG-13", "4K"], "7.9")
    t_eq(parts, [{ kind: "text", text: "2016" }, { kind: "text", text: "Sci-Fi · Drama" }, { kind: "chip", text: "PG-13" }, { kind: "chip", text: "4K" }, { kind: "rating", text: "7.9" }], "year, genres, chips, rating (star glyph drawn by the hero)")
    t_eq(UiKit_heroMetaParts("", [], [], ""), [], "empty meta")
    t_eq(UiKit_heroMetaParts("2020", invalid, invalid, "").count(), 1, "missing lists")
    l = UiKit_heroLayout(84)
    t_eq(l.titleY + 202, 249, "title")
    t_eq(l.logoY + 202, 241, "logo")
    t_eq(l.metaY + 202, 352, "metadata")
    t_eq(l.overviewY + 202, 403, "overview")
    t_eq(l.buttonsY + 202, 504, "actions")
    t_eq(l.dotsY + 202, 628, "dots")
    t_eq(UiKit_heroLayout(118).buttonsY, l.buttonsY, "fixed actions")
end sub

sub test_uic_strip_offset()
    t_eq(UiKit_stripOffset(0, 176, 40, 1760), 0, "first card: no scroll")
    t_eq(UiKit_stripOffset(7, 176, 40, 1760), 0, "still on screen")
    t_eq(UiKit_stripOffset(8, 176, 40, 1760), 1760 - (9 * 216 - 40), "past the edge: scroll it in")
    t_eq(UiKit_stripOffset(-1, 176, 40, 1760), 0, "no focus: no scroll")
    t_eq(UiKit_rowLayout("landscape"), { titleH: 44, stripY: 64, step: 400, cardH: 200 }, "row: 36 px title, 20 gap, 40 between cards")
end sub

sub test_uic_toggle_white_never_green()
    on = UiKit_togglePaint(true, false)
    t_eq(on, { track: "0xFFFFFFFF", knob: "0x000000FF", knobX: 43 }, "on: white track, black knob right")
    off = UiKit_togglePaint(false, false)
    t_eq(off, { track: "0xFFFFFF33", knob: "0xFFFFFFB3", knobX: 5 }, "off: white 20 % track, knob left")
    lon = UiKit_togglePaint(true, true)
    t_eq(lon, { track: "0x000000FF", knob: "0xFFFFFFFF", knobX: 43 }, "on, on a focused (white) row: inverted")
    loff = UiKit_togglePaint(false, true)
    t_eq(loff, { track: "0x00000033", knob: "0x00000099", knobX: 5 }, "off, on a focused row")
    green = "0x52B54BFF"
    for each p in [on, off, lon, loff]
        t_ok(p.track <> green and p.knob <> green, "no green on the switch")
    end for
end sub

sub test_uic_settings_row()
    r = UiKit_settingsPaint(false)
    t_eq(r, { fill: "0xFFFFFF12", text: "0xEDEDEDFF", sub: "0xFFFFFF66" }, "rest: white 7 %")
    f = UiKit_settingsPaint(true)
    t_eq(f, { fill: "0xFFFFFFFF", text: "0x000000FF", sub: "0x00000099" }, "focus: white fill, black text")
    w = UiKit_settingsRowWidths(860, 28, "value")
    t_eq(w.nameX, 28, "label at the padding")
    t_ok(w.nameX + w.nameW + 24 <= w.valX, "label and value 24 apart")
    t_eq(w.valX + w.valW, 860 - 28, "value right at the padding")
    t_eq(w.valW, Int((860 - 56 - 24) * 2 / 5), "value 2/5 of the room")
    s = UiKit_settingsRowWidths(860, 28, "toggle")
    t_eq(s.valX, 860 - 28 - 84, "toggle: the 84 px switch at the right")
    t_eq(s.valW, 84, "toggle width")
    t_eq(s.nameW, 860 - 28 - 84 - 24 - 28, "label up to the switch")
    t_eq(UiKit_settingsRowWidths(20, 28, "value").nameW, 0, "too narrow: nothing negative")
end sub

sub test_uic_diag_entry_keys()
    t_eq(UiKit_entryKey("up", false, true), "select", "Up on the log list selects Monochrome UI gallery")
    t_eq(UiKit_entryKey("up", false, false), "", "Up elsewhere: unchanged")
    t_eq(UiKit_entryKey("OK", false, true), "", "OK on the log list: refreshes the log")
    t_eq(UiKit_entryKey("down", false, true), "", "Down on the log list: unchanged")
    t_eq(UiKit_entryKey("OK", true, false), "open", "OK on the entry opens the gallery")
    t_eq(UiKit_entryKey("down", true, false), "leave", "Down back to the log list")
    t_eq(UiKit_entryKey("up", true, false), "hold", "Up on the entry stays")
    t_eq(UiKit_entryKey("left", true, false), "hold", "other keys on the entry do nothing")
    t_eq(UiKit_entryKey("back", true, false), "", "Back on the entry: closes Diagnostics (unchanged)")
    t_eq(UiKit_entryKey("back", false, true), "", "Back on the log list: unchanged")
end sub

sub test_uic_gallery_lists()
    names = UiKit_galleryComponents()
    t_eq(names, ["UiPill", "UiTab", "UiSegTabs", "UiCard", "UiHero", "UiRow", "UiSettingsRow", "UiToggle", "UiTopBar", "UiAvatarMenu"], "every component, in order (review19 PR3: the bar and its menu)")
    for each n in names
        t_ok(UiKit_galleryStates(n).count() >= 2, n + ": at least two states")
    end for
    pill = UiKit_galleryStates("UiPill")
    for each s in ["rest", "selected", "focus", "disabled", "circle", "circle focus", "small", "long"]
        t_ok(t_uic_has(pill, s), "pill state " + s)
    end for
    card = UiKit_galleryStates("UiCard")
    for each s in ["poster rest", "poster focus", "poster 100%", "poster missing", "poster long", "browse rest", "browse focus", "landscape resume", "landscape focus", "landscape 100%", "landscape missing"]
        t_ok(t_uic_has(card, s), "card state " + s)
    end for
    t_eq(UiKit_galleryStates("UiTopBar"), ["rest", "dimmed", "focus", "focus avatar"], "top bar states")
    t_eq(UiKit_galleryStates("UiAvatarMenu"), ["rest", "focus sign out"], "avatar menu states")
    t_eq(UiKit_galleryArt("bright"), "pkg:/images/ui/mono_fixture_bright.png", "bright art")
    t_eq(UiKit_galleryArt("missing"), "", "missing art")
    t_eq(UiKit_galleryArt("rest"), "pkg:/images/splash_fhd.png", "sample art")
end sub

function t_uic_has(list as object, s as string) as boolean
    for each x in list
        if x = s then return true
    end for
    return false
end function

sub test_banner_movie_meta()
    movie = { Type: "Movie", ProductionYear: 2025, Genres: ["Drama"], RunTimeTicks: 76800000000.0 }
    t_eq(Items_heroMeta(movie), "Movie  ·  2025  ·  Drama  ·  2h 08m", "year, genre, duration")
    t_eq(Items_heroMeta({ Type: "Movie" }), "Movie", "no empty fields")
end sub
