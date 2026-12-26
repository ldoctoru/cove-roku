' Monochrome tvOS-style tokens (Theme.mono: review19 build plan section 2 and the mockup's tokens page)

sub test_mono_colours()
    mo = Theme_mono()
    t_eq(mo.bg, "0x000000FF", "background black")
    t_eq(mo.surface, "0x0A0A0AFF", "surface 0A0A0A")
    t_eq(mo.surfaceVariant, "0x0E0F12FF", "surface variant 0E0F12")
    t_eq(mo.surfaceRaised, "0x15171CFF", "raised surface 15171C")
    t_eq(mo.text, "0xEDEDEDFF", "text EDEDED")
    t_eq(mo.text2, "0xEDEDED99", "secondary text EDEDED at 60 %")
    t_eq(mo.captionRest, "0xEDEDED73", "Home card title at rest EDEDED at 45 %")
    t_eq(mo.captionSubRest, "0xEDEDED52", "Home card second line at rest EDEDED at 32 %")
    navy = Theme_palette("navy")
    t_eq([navy.captionRest, navy.captionSubRest], [navy.text, navy.text2], "Navy keeps its own caption shades")
    t_eq(mo.tabRest, "0xFFFFFF9E", "resting tab label white 62 %")
    t_eq(mo.hairline, "0xFFFFFF1F", "hairline white 12 %")
    t_eq(mo.hairlineDetails, "0xFFFFFF14", "details hairline white 8 %")
    t_eq(mo.error, "0xFF6961FF", "error")
    t_eq(mo.warning, "0xF4C869FF", "warning")
    t_eq(mo.signOut, "0xFF453AE6", "sign out red at 90 %")
end sub

sub test_mono_chrome_and_focus_fills()
    c = Theme_mono().chrome
    t_eq(c.rest, "0xFFFFFF12", "resting chrome white 7 %")
    t_eq(c.restBorder, "0xFFFFFF17", "resting border white 9 %")
    t_eq(c.selected, "0xFFFFFF24", "selected chrome white 14 %")
    t_eq(c.selectedBorder, "0xFFFFFF1A", "selected border white 10 %")
    t_eq(c.round, "0xFFFFFF1A", "round button at rest white 10 %")
    t_eq(c.focus, "0xFFFFFFFF", "focused pill pure white")
    t_eq(c.onFocus, "0x000000FF", "black content on the focused pill")
    t_eq(c.focusSoft, "0xEDEDEDFF", "Sort pill focus EDEDED")
end sub

sub test_mono_status_palette()
    mo = Theme_mono()
    t_eq(mo.selection, "0xFFFFFFFF", "white selection")
    t_eq(mo.chrome.focus, "0xFFFFFFFF", "white status art")
    t_eq(mo.chrome.onFocus, "0x000000FF", "black badge text")
    for each k in mo
        v = mo[k]
        if type(v) = "roString" or type(v) = "String"
            t_ok(left(v, 8) <> "0x52B54B", k + " is not the accent (no exceptions)")
        end if
    end for
    for each k in mo.chrome
        t_ok(left(mo.chrome[k], 8) <> "0x52B54B", "chrome." + k + " is monochrome")
    end for
end sub

sub test_mono_radii_and_cards()
    mo = Theme_mono()
    t_eq(mo.radius.card, 12, "card radius 12")
    t_eq(mo.radius.still, 18, "detail episode stills 18")
    t_eq(mo.radius.badge, 6, "badge radius 6")
    t_eq(mo.radius.panel, 22, "panel radius 22")
    t_eq(mo.radius.flyout, 18, "library flyout 18")
    t_eq(mo.poster.w, 176, "poster 176 wide")
    t_eq(mo.poster.h, 264, "poster 264 high")
    t_eq(mo.posterBrowse.w, 270, "Browse poster 270")
    t_eq(mo.posterBrowse.h, 405, "Browse poster 405")
    t_eq(mo.posterLibrary, { w: 260, h: 390 }, "library poster 260 x 390")
    t_eq(mo.posterSearch.w, 240, "Search poster 240")
    t_eq(mo.posterSearch.h, 360, "Search poster 360")
    t_eq(mo.landscape.w, 360, "landscape 360")
    t_eq(mo.landscape.h, 200, "landscape 200")
    t_eq(mo.cardGap, 40, "card gap 40")
    t_eq(mo.rowGap, 10, "row gap 10")
    t_eq(mo.stripPad, 14, "strip padding 14")
end sub

sub test_mono_insets_and_bar()
    mo = Theme_mono()
    t_eq(mo.inset.bar, 88, "top bar inset 88")
    t_eq(mo.inset.hero, 88, "hero inset 88")
    t_eq(mo.inset.rows, 80, "row header inset 80")
    t_eq(mo.inset.browse, 80, "Browse inset 80")
    t_eq(mo.inset.details, 100, "detail inset 100")
    b = mo.bar
    t_eq(b.top, 56, "bar 56 from the top")
    t_eq(b.height, 64, "bar 64 high")
    t_eq(b.tabHeight, 56, "tabs 56 high")
    t_eq(b.tabPadX, 29, "tab side padding 29")
    t_eq(b.tabGap, 8, "tabs 8 apart")
    t_eq(b.tabText, 26, "tab label 26")
    t_eq(b.tabWeight, "semibold", "tab label SemiBold")
    t_eq(b.circle, 58, "Search circle 58")
    t_eq(b.avatar, 58, "avatar 58")
    t_eq(b.avatarFocus, 60, "focused avatar 60")
    t_eq(b.avatarRing, 3, "avatar focus ring 3")
    t_eq(b.wordmark, 96, "wordmark slot 96 wide")
    t_eq(b.dimOpacity, 0.7, "bar dims to 70 % in content")
    t_eq(b.dimTime, 0.2, "over 0.2 s")
end sub

sub test_mono_focus_lift_and_outline()
    f = Theme_mono().focus
    t_eq(f.scale, 1.05, "card lift 1.05")
    t_eq(f.outline, 4, "outline 4 px")
    t_eq(f.outlineColor, "0xFFFFFFB3", "outline white 70 %")
    t_eq(f.shadowAlpha, 0.5, "shadow black 50 %")
    t_eq(f.shadowBlur, 20, "shadow radius 20")
    t_eq(f.shadowDy, 10, "shadow 10 px lower")
    t_eq(f.shadowOut, 40, "shadow PNG reaches 40 px past the card")
end sub

sub test_mono_lift_is_whole_pixels()
    t_eq(Theme_monoLift(176), 4, "176: 8.8 px growth, 4 px each side")
    t_eq(Theme_monoLift(264), 7, "264: 13.2 px growth, 6.6 -> 7 px each side")
    t_eq(Theme_monoLift(360), 9, "360: 18 px growth, 9 px each side")
    t_eq(Theme_monoLift(200), 5, "200: 10 px growth, 5 px each side")
    t_eq(Theme_monoLift(0), 0, "nothing to lift")
end sub

sub test_mono_progress_capsule()
    p = Theme_mono().progress
    t_eq(p.height, 6, "capsule 6 px")
    t_eq(p.insetX, 10, "10 px in from the sides")
    t_eq(p.insetBottom, 8, "8 px up from the foot")
    t_eq(p.track, "0x0000008C", "track black 55 %")
    t_eq(p.keyline, "0x00000059", "keyline black 35 %")
    t_eq(p.fill, "0xEDEDEDFF", "fill EDEDED")
    t_eq(p.overlayLift, 16, "overlay bottom row 16 px up on a card with progress")
end sub

sub test_mono_controls_and_type()
    mo = Theme_mono()
    t_eq(mo.pill.height, 76, "hero pill 76")
    t_eq(mo.pill.padX, 44, "hero pill padding 44")
    t_eq(mo.pill.smallHeight, 56, "small pill 56")
    t_eq(mo.pill.smallPadX, 28, "small pill padding 28")
    t_eq(mo.round, 76, "round button 76")
    t_eq(mo.ring.size, 44, "resume ring 44")
    t_eq(mo.ring.inset, 12, "ring 12 px in")
    t_eq(mo.check.size, 30, "watched check 30")
    t_eq(mo.check.inset, 10, "check 10 px in")
    t_eq(mo.badge.height, 24, "badge 24 high")
    t_eq(mo.badge.padX, 8, "badge padding 8")
    ty = mo.type
    t_eq(ty.hero, 84, "hero title 84")
    t_eq(ty.rowTitle, 36, "row title 36")
    t_eq(ty.cardTitle, 24, "card title 24")
    t_eq(ty.cardSub, 20, "card second line 20")
    t_eq(ty.meta, 20, "meta 20")
    t_eq(ty.body, 28, "body 28")
    t_eq(ty.tab, 26, "tab 26")
    t_eq(ty.badge, 15, "badge 15")
    t_eq(ty.detailTitle, 84, "detail title 84")
    t_eq(ty.section, 36, "section 36")
end sub

sub test_mono_font_uris()
    t_eq(Theme_monoFontUri("regular"), "pkg:/fonts/Inter-Regular.ttf", "Regular")
    t_eq(Theme_monoFontUri("medium"), "pkg:/fonts/Inter-Medium.ttf", "Medium")
    t_eq(Theme_monoFontUri("semibold"), "pkg:/fonts/Inter-SemiBold.ttf", "SemiBold")
    t_eq(Theme_monoFontUri("bold"), "pkg:/fonts/Inter-Bold.ttf", "Bold")
    t_eq(Theme_monoFontUri("heavy"), "pkg:/fonts/Inter-Bold.ttf", "Heavy falls back to Bold")
    t_eq(Theme_monoFontUri("black"), "pkg:/fonts/Inter-Bold.ttf", "Black falls back to Bold")
    t_eq(Theme_monoFontUri("SemiBold"), "pkg:/fonts/Inter-SemiBold.ttf", "case-insensitive")
    t_eq(Theme_monoFontUri("nope"), "pkg:/fonts/Inter-Regular.ttf", "unknown weight: Regular")
    f = Theme_mono().fonts
    t_eq(f.count(), 4, "four weights")
    t_eq(f.semibold, "pkg:/fonts/Inter-SemiBold.ttf", "fonts table")
end sub

sub test_mono_images()
    imgs = Theme_mono().images
    for each k in imgs
        t_ok(left(imgs[k], 20) = "pkg:/images/ui/mono_", k + " points at a mono_ asset: " + imgs[k])
    end for
    t_eq(imgs.outline, "pkg:/images/ui/mono_outline_r12.9.png", "card outline ring")
    t_eq(imgs.shadow, "pkg:/images/ui/mono_shadow_r12.9.png", "card shadow")
    t_eq(imgs.capsuleRest52, "pkg:/images/ui/mono_capsule_rest_52.9.png", "resting capsule 52")
    t_eq(imgs.capsuleSel52, "pkg:/images/ui/mono_capsule_sel_52.9.png", "selected capsule 52")
    t_eq(imgs.capsuleFocus52, "pkg:/images/ui/mono_capsule_focus_52.9.png", "focused capsule 52")
    t_eq(imgs.capsuleRest56, "pkg:/images/ui/mono_capsule_rest_56.9.png", "resting capsule 56")
    t_eq(imgs.capsuleSel56, "pkg:/images/ui/mono_capsule_sel_56.9.png", "selected capsule 56")
    t_eq(imgs.capsuleFocus56, "pkg:/images/ui/mono_capsule_focus_56.9.png", "focused capsule 56")
    t_eq(imgs.capsuleRest76, "pkg:/images/ui/mono_capsule_rest_76.9.png", "resting capsule 76")
    t_eq(imgs.capsuleSel76, "pkg:/images/ui/mono_capsule_sel_76.9.png", "selected capsule 76")
    t_eq(imgs.capsuleFocus76, "pkg:/images/ui/mono_capsule_focus_76.9.png", "focused capsule 76")
    t_eq(imgs.progressTrack, "pkg:/images/ui/mono_progress_track_6.9.png", "progress track")
    t_eq(imgs.progressFill, "pkg:/images/ui/mono_progress_fill_6.9.png", "progress fill")
    t_eq(imgs.badge, "pkg:/images/ui/mono_badge_r6.9.png", "white badge chip")
    t_eq(imgs.check, "pkg:/images/ui/mono_check_30.png", "white check circle")
end sub

sub test_mono_ring_frames()
    t_eq(Theme_monoRingFrame(0), "pkg:/images/ui/mono_ring_44_000.png", "0 % is the empty track")
    t_eq(Theme_monoRingFrame(-3), "pkg:/images/ui/mono_ring_44_000.png", "negative clamps to 0")
    t_eq(Theme_monoRingFrame(1), "pkg:/images/ui/mono_ring_44_005.png", "any progress shows at least 5 %")
    t_eq(Theme_monoRingFrame(62), "pkg:/images/ui/mono_ring_44_060.png", "rounds to the nearest 5 %")
    t_eq(Theme_monoRingFrame(63), "pkg:/images/ui/mono_ring_44_065.png", "rounds to the nearest 5 % (up)")
    t_eq(Theme_monoRingFrame(97.5), "pkg:/images/ui/mono_ring_44_100.png", "a half step rounds up")
    t_eq(Theme_monoRingFrame(100), "pkg:/images/ui/mono_ring_44_100.png", "100 %")
    t_eq(Theme_monoRingFrame(140), "pkg:/images/ui/mono_ring_44_100.png", "over 100 clamps")
end sub

sub test_get_shared_colours()
    t = Theme_get()
    mo = Theme_mono()
    t_eq(t.focusFill, "0xFFFFFFFF", "existing focusFill")
    t_eq([t.text, t.text1, t.text2], [mo.text, mo.text, mo.text2], "shared text: the mono tokens")
    t_eq([t.onFocus, t.controlFill], [mo.chrome.onFocus, mo.hairline], "shared controls: the mono tokens")
    t_eq([t.error, t.placeholder], ["0xFF6961FF", "0x262626FF"], "the one error colour; the placeholder")
end sub

' Every shade in the default look is grey (red, green and blue within 8 of each other), so nothing typed as a
' token brings a colour back
sub test_tones_are_neutral()
    tn = Theme_toneSet("mono")
    for each k in tn
        r = val(tn[k].mid(2, 2), 16)
        g = val(tn[k].mid(4, 2), 16)
        b = val(tn[k].mid(6, 2), 16)
        t_ok(tn[k].len() = 10 and abs(r - g) <= 8 and abs(g - b) <= 8 and abs(r - b) <= 8, k + " is neutral: " + tn[k])
    end for
    t_eq([tn.title, tn.body, tn.second, tn.soft], ["0xEDEDEDFF", "0xEDEDEDFF", "0xEDEDED99", "0xFFFFFFCC"], "text roles")
end sub

' The shades Navy's screens had before the default look moved to the mono text colours
sub test_navy_tones()
    d = Theme_toneSet("mono")
    n = Theme_toneSet("navy")
    t_eq(n.count(), d.count(), "the same roles")
    t_eq([n.title, n.plain, n.plain2, n.body, n.note], ["0xFFFFFFFF", "0xEDEDEDFF", "0xEDEDED99", "0xFFFFFFEB", "0xFFFFFFE6"], "lead text")
    t_eq([n.series, n.panelHead, n.panelValue], ["0xFFFFFFD9", "0xFFFFFFCE", "0xFFFFFFDD"], "player panels")
    t_eq([n.second, n.dim, n.heading, n.label], ["0xFFFFFF9E", "0xFFFFFF99", "0xFFFFFF8C", "0xFFFFFF80"], "second lines")
    t_eq([n.menu, n.filter, n.sidePlayer, n.badgeBed], ["0x1C1C1EFF", "0x202024FF", "0x122133F5", "0x151518F5"], "panels")
    t_eq([n.still, n.tile, n.profile, n.log, n.onPill], ["0x2A2C33FF", "0x333333FF", "0x48484AFF", "0xEDEDEDDD", "0x111111FF"], "beds and rows")
    t_eq([n.soft, n.detail, n.solid, n.panel], [d.soft, d.detail, d.solid, d.panel], "shared by both looks")
end sub

' The shared rules under Navy: only the colours Navy names change
sub test_navy_controls()
    m.global = createObject("roSGNode", "Node")
    m.global.addFields({ theme: { uiTheme: "navy" } })
    t_eq(UiKit_togglePaint(true, false), { track: "0x76EBD3FF", knob: "0x08121FFF", knobX: 43 }, "on: the teal accent")
    t_eq(UiKit_togglePaint(false, false), { track: "0xFFFFFF33", knob: "0xFFFFFFB3", knobX: 5 }, "off: as in the default look")
    t_eq(UiKit_togglePaint(false, true), { track: "0x00000033", knob: "0x00000099", knobX: 5 }, "off, on a focused row")
    t_eq(UiKit_settingsPaint(false), { fill: "0x233245FF", text: "0xF7FAFCFF", sub: "0xB7C7D7FF" }, "a row at rest")
    t_eq(SettingsLook_panelColors(), { panel: "0x122133FF", title: "0xB7C7D7FF", shade: "0x000000B3" }, "a choice list")
    t_eq(Theme_tones().title, "0xFFFFFFFF", "tones follow the theme in use")
end sub

sub test_with_alpha()
    t_eq(Theme_withAlpha("0x000000FF", "B3"), "0x000000B3", "the same colour, another opacity")
end sub

sub test_navy_theme()
    n = Theme_palette("navy")
    t_eq([n.bg, n.text, n.text2], ["0x08121FFF", "0xF7FAFCFF", "0xB7C7D7FF"], "Navy base")
    t_eq([n.chrome.rest, n.chrome.selected, n.surfaceRaised], ["0x233245FF", "0x193C47FF", "0x122133FF"], "Navy controls")
    t_eq([n.selection, n.progress.fill, n.chrome.focus, n.chrome.onFocus], ["0x76EBD3FF", "0x76EBD3FF", "0xFFFFFFFF", n.bg], "selection and focus")
    t_eq(n.posterBrowse, Theme_palette("").posterBrowse, "geometry unchanged")
    t_eq(Theme_palette("unknown").bg, "0x000000FF", "unknown preference falls back")
    t_eq([n.images.capsuleRest52, n.images.capsuleSel52], ["pkg:/images/ui/navy_capsule_rest_52.9.png", "pkg:/images/ui/navy_capsule_sel_52.9.png"], "Navy's own 52 px capsules")
    t_eq(n.images.check, "pkg:/images/ui/navy_check_30.png", "watched art")
end sub

' Roku's own dialogs take the same shades as the app's panels
sub test_dialog_colours()
    d = Theme_dialogColors()
    t_eq([d["DialogBackgroundColor"], d["DialogTextColor"], d["DialogSecondaryTextColor"]], ["0x1C1C1CFF", "0xEDEDEDFF", "0xEDEDED99"], "panel and text")
    t_eq([d["DialogItemColor"], d["DialogSecondaryItemColor"]], ["0xFFFFFFFF", "0xFFFFFF1F"], "items")
    t_eq([d["DialogFocusColor"], d["DialogFocusItemColor"]], ["0xFFFFFFFF", "0x000000FF"], "focus: black on white")
    t_eq([d["DialogFootprintColor"], d.count()], ["0xFFFFFF33", 8], "where the focus was")
end sub
