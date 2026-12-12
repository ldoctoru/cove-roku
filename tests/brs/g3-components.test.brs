' Glass3D v2 components (review17 PR2): the pure layout and state rules in source/G3.bs that the G3* components
' under components/g3/ draw from

sub test_g3c_pill_width_follows_label_and_glyph()
    t_eq(G3_pillWidth(100, false), 168, "label 100 + padX 34 each side")
    t_eq(G3_pillWidth(100, true), 100 + 68 + 30 + 12, "a leading glyph (30) and the 12 gap")
    t_eq(G3_pillWidth(0, false), 68, "an empty label is still a pill")
end sub

sub test_g3c_pill_rest_focus_disabled()
    rest = G3_pillPaint(false, true)
    t_eq(rest.fill, "pkg:/images/ui/g3_pill_accent_66.9.png", "rest: accent fill")
    t_eq(rest.ring, false, "rest: no ring")
    t_eq(rest.scale, 1.0, "rest: no zoom")
    t_eq(rest.opacity, 1.0, "rest: opaque")
    foc = G3_pillPaint(true, true)
    t_eq(foc.fill, "pkg:/images/ui/g3_pill_focus_66.9.png", "focus: pillFocus REPLACES the accent fill")
    t_ok(foc.fill <> "pkg:/images/ui/g3_fog_pill_66.9.png", "focus: never the legacy fog pill")
    t_eq(foc.ring, true, "focus: ring + glow")
    t_eq(foc.scale, 1.06, "focus: zoom 1.06")
    off = G3_pillPaint(true, false)
    t_eq(off.fill, "pkg:/images/ui/g3_pill_accent_66.9.png", "disabled: accent fill even when focused")
    t_eq(off.ring, false, "disabled: no ring")
    t_eq(off.scale, 1.0, "disabled: no zoom")
    t_ok(off.opacity < 0.5, "disabled: dimmed")
end sub

sub test_g3c_focus_frame_and_centered_zoom()
    f = G3_focusFrame(200, 66)
    t_eq(f, { x: -40, y: -40, w: 280, h: 146 }, "ring grown by focusOutset on every side")
    t_eq(G3_zoomCenter(200, 66), [100, 33], "zoom about the centre")
    t_eq(G3_zoomCenter(221, 330), [110, 165], "odd widths round down")
end sub

sub test_g3c_circle_paint()
    r = G3_circlePaint(false)
    t_eq(r.fog, false, "rest: no fog")
    t_eq(r.ring, false, "rest: no ring")
    t_eq(r.scale, 1.0, "rest: no zoom")
    f = G3_circlePaint(true)
    t_eq(f.fog, true, "focus: fog circle")
    t_eq(f.ring, true, "focus: ring")
    t_eq(f.scale, 1.06, "focus: zoom")
end sub

sub test_g3c_chip_and_badge()
    t_eq(G3_chipWidth(40), 58, "text + chipPadX 9 each side")
    t_eq(G3_chipWidth(0), 18, "empty text")
    t_eq(G3_badgeImage("badge"), "pkg:/images/ui/g3_badge_r8.9.png", "4K / NEW: badge 9-patch")
    t_eq(G3_badgeImage("chip"), "pkg:/images/ui/g3_chip_r6.9.png", "rating: chip 9-patch")
    t_eq(G3_badgeImage("other"), "pkg:/images/ui/g3_chip_r6.9.png", "unknown kind: chip")
end sub

sub test_g3c_picker()
    t_eq(G3_pickerLabel("Audio"), "AUDIO", "small caps label")
    t_eq(G3_pickerLabel(""), "", "no label")
    t_eq(G3_pickerWidth(100, 150), 250, "min width 250")
    t_eq(G3_pickerWidth(300, 150), 348, "the wider text + padding 24 each side")
end sub

sub test_g3c_card_sizes()
    t_eq(G3_cardSize("poster"), { w: 220, h: 330 }, "poster 220 x 330 (FHD = mockup px)")
    t_eq(G3_cardSize("still"), { w: 400, h: 225 }, "still 400 x 225")
    t_eq(G3_cardSize("x"), { w: 220, h: 330 }, "unknown: poster")
end sub

sub test_g3c_card_layers_low_count()
    plain = G3_cardLayers({})
    t_eq(plain, ["art", "edge"], "a plain card: art + edge Posters only")
    full = G3_cardLayers({ ring: true, check: true, badge: true, focused: true })
    t_eq(full, ["art", "edge", "ring", "check", "badge", "focus"], "every adornment")
    t_eq(G3_cardLayers({ progress: 40 }), ["art", "edge"], "the progress bar is Rectangles, no Poster")
    t_eq(G3_cardLayers({ focused: true }).count(), 3, "focus adds one ring Poster")
end sub

sub test_g3c_progress()
    t_eq(G3_progressWidth(400, 50), 200, "half")
    t_eq(G3_progressWidth(400, -5), 0, "clamped low")
    t_eq(G3_progressWidth(400, 150), 400, "clamped high")
    t_eq(G3_progressWidth(220, 1), 3, "any progress shows a sliver")
end sub

sub test_g3c_seg_tabs()
    s = G3_segLayout([60, 100])
    t_eq(s.xs, [5, 121], "pad 5, item = text + 26 each side, gap 4")
    t_eq(s.widths, [112, 152], "item widths")
    t_eq(s.total, 278, "container width")
    t_eq(G3_segStep(0, -1, 3), 0, "stops at the first")
    t_eq(G3_segStep(1, 1, 3), 2, "next")
    t_eq(G3_segStep(2, 1, 3), 2, "stops at the last")
    t_eq(G3_segStep(0, 1, 0), 0, "empty")
end sub

sub test_g3c_toggle()
    on = G3_togglePaint(true)
    t_eq(on.knobX, 42, "on: knob right")
    t_eq(on.track, "0x52B54BFF", "on: green")
    off = G3_togglePaint(false)
    t_eq(off.knobX, 4, "off: knob left")
    t_eq(off.track, "0xFFFFFF33", "off: white 20 %")
end sub

sub test_g3c_diagnostics_entry_keys()
    t_eq(G3_entryKey("up", false, 0), "select", "Up at the top of the list selects the entry")
    t_eq(G3_entryKey("up", false, 3), "", "Up lower down: the list's own scroll")
    t_eq(G3_entryKey("down", false, 0), "", "Down on the list: its own scroll")
    t_eq(G3_entryKey("OK", false, 0), "", "OK on the list: reads the log again (unchanged)")
    t_eq(G3_entryKey("back", false, 0), "", "Back on the list: closes (unchanged)")
    t_eq(G3_entryKey("OK", true, 0), "open", "OK on the entry opens the gallery")
    t_eq(G3_entryKey("down", true, 0), "leave", "Down from the entry back to the list")
    t_eq(G3_entryKey("back", true, 0), "", "Back on the entry: closes Diagnostics (unchanged)")
    t_eq(G3_entryKey("fastforward", true, 0), "hold", "other keys on the entry do nothing")
    t_eq(G3_entryKey("up", true, 0), "hold", "Up on the entry stays")
end sub

' (round 2) The gallery entry is sideload-only: roAppInfo.IsDev() (brs-mocks "isDev" switch)
sub test_g3c_gallery_only_on_a_sideload()
    s = createObject("roRegistrySection", "__mockFail")
    s.write("isDev", "1")
    t_eq(G3_galleryOn(), true, "sideloaded (IsDev): the gallery is reachable")
    t_eq(G3_diagHint(true), "Up / Down scroll, Rewind / Fast Forward page, OK reads the log again, Back closes. Up at the top: Glass3D gallery", "sideload hint names the route")
    s.write("isDev", "0")
    t_eq(G3_galleryOn(), false, "channel-store install: no gallery")
    t_eq(G3_diagHint(false), "Up / Down scroll, Rewind / Fast Forward page, OK reads the log again, Back closes", "production hint as before PR2")
    s.write("isDev", "1")
end sub

' (round 2) A value row's label and value: disjoint, 24 px apart, inside the row's padding
sub test_g3c_settings_row_widths()
    ' (w 520, padX 32: 456 inside, 432 for the two Labels after the gap)
    a = G3_settingsRowWidths(520, 32)
    t_eq(a, { nameX: 32, nameW: 260, valX: 316, valW: 172 }, "fixed: the label 3/5, the value 2/5")
    b = G3_settingsRowWidths(1000, 32)
    t_eq(b, { nameX: 32, nameW: 548, valX: 604, valW: 364 }, "scales with the row")
    for each r in [a, b]
        t_ok(r.nameX + r.nameW + 24 <= r.valX, "disjoint with the gap")
    end for
    t_eq(a.valX + a.valW, 520 - 32, "value right-aligned to the padding")
    t_eq(b.valX + b.valW, 1000 - 32, "value right-aligned to the padding")
    e = G3_settingsRowWidths(100, 32)
    t_ok(e.nameW >= 0 and e.valW >= 0, "a too-narrow row never goes negative")
end sub

' (round 2) The gallery's art per card state: bright fixture, missing (placeholder), else the splash
sub test_g3c_gallery_art()
    t_eq(G3_galleryArt("bright"), "pkg:/images/ui/g3_fixture_bright.png", "bright: the generated bright fixture")
    t_eq(G3_galleryArt("missing"), "", "missing: no art, the placeholder shows")
    t_eq(G3_galleryArt("rest"), "pkg:/images/splash_fhd.png", "other states: the splash art")
    for each n in ["G3PosterCard", "G3StillCard"]
        t_eq(G3_galleryStates(n), ["rest", "focus", "progress", "watched", "bright", "missing"], n + " states")
    end for
end sub

sub test_g3c_gallery_lists_every_component()
    names = G3_galleryComponents()
    want = ["G3Pill", "G3Circle", "G3Chip", "G3Badge", "G3Picker", "G3PosterCard", "G3StillCard", "G3SegTabs", "G3Toggle", "G3SettingsRow"]
    t_eq(names, want, "every PR2 component, in order")
    t_eq(G3_galleryStates("G3Pill"), ["rest", "focus", "disabled"], "pill states")
    for each n in names
        t_ok(G3_galleryStates(n).count() >= 2, n + " shows at least two states")
    end for
end sub
