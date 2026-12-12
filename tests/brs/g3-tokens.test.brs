' Glass3D v2 tokens (Theme.glass3d, review17 mockup CSS + Cove for Mac Glass3DTokens.swift)

sub test_g3_colours_and_greys()
    g = Theme_glass3d()
    t_eq(g.accent, "0x52B54BFF", "accent 52B54B")
    t_eq(g.grey1, "0xFFFFFFEB", "primary grey: white 92 %")
    t_eq(g.grey2, "0xFFFFFF9E", "secondary grey: white 62 %")
    t_eq(g.grey3, "0xFFFFFF6B", "tertiary grey: white 42 %")
    t_eq(g.page, "0x0B0D0CFF", "page background from the mockup")
end sub

sub test_g3_radii()
    r = Theme_glass3d().radius
    t_eq(r.small, 12, "small radius 12")
    t_eq(r.card, 14, "card radius 14 (posters, stills, light edge)")
    t_eq(r.panel, 22, "panel radius 22 (glass cards)")
end sub

sub test_g3_text_floor()
    g = Theme_glass3d()
    t_eq(g.textMin, 24, "TV text floor 24 px")
    t_ok(g.type.count() >= 10, "type scale has the mockup roles")
    for each k in g.type
        t_ok(g.type[k] >= g.textMin, "type." + k + " = " + g.type[k].toStr() + " is under the 24 px floor")
    end for
    t_eq(g.type.badge, 24, "badge 19 px in the mockup is bumped to 24")
    t_eq(g.type.eyebrow, 24, "eyebrow 22 px in the mockup is bumped to 24")
    t_eq(g.type.button, 28, "pill label 28")
    t_eq(g.type.hero, 92, "hero title 92")
end sub

sub test_g3_focus_and_motion()
    g = Theme_glass3d()
    t_eq(g.focusZoom, 1.06, "focus zoom 1.06")
    t_eq(g.motion.fast, 0.15, "fast 0.15 s")
    t_eq(g.motion.standard, 0.22, "standard 0.22 s")
    t_eq(g.motion.slow, 0.30, "slow 0.30 s")
    t_eq(g.focusOutset, 40, "focus ring PNGs reach 40 px past the control")
end sub

sub test_g3_control_metrics()
    g = Theme_glass3d()
    t_eq(g.pill.height, 66, "pill height 66")
    t_eq(g.pill.padX, 34, "pill side padding 34")
    t_eq(g.circle, 66, "round glass button 66")
    t_eq(g.ring, 44, "resume ring 44")
    t_eq(g.check, 36, "watched check 36")
end sub

sub test_g3_images_are_glass3d_pngs()
    imgs = Theme_glass3d().images
    t_ok(imgs.count() >= 11, "image table lists the new assets")
    for each k in imgs
        t_ok(left(imgs[k], 18) = "pkg:/images/ui/g3_", k + " points at a g3_ asset: " + imgs[k])
    end for
    t_eq(imgs.pillFocus, "pkg:/images/ui/g3_pill_focus_66.9.png", "focused pill: its own neutral asset")
    t_eq(imgs.fogPill, "pkg:/images/ui/g3_fog_pill_66.9.png", "legacy fogPill key kept (not used by the focused pill)")
    t_ok(imgs.pillFocus <> imgs.fogPill, "the focused pill is its own asset, not the fog")
    t_eq(imgs.fogCircle, "pkg:/images/ui/g3_fog_circle_66.png", "round buttons keep their fog")
end sub

sub test_g3_ring_frame()
    t_eq(Theme_g3RingFrame(0), "pkg:/images/ui/g3_ring_44_000.png", "0 % is the empty track")
    t_eq(Theme_g3RingFrame(-3), "pkg:/images/ui/g3_ring_44_000.png", "negative clamps to 0")
    t_eq(Theme_g3RingFrame(1), "pkg:/images/ui/g3_ring_44_005.png", "any progress shows at least 5 %")
    t_eq(Theme_g3RingFrame(62), "pkg:/images/ui/g3_ring_44_060.png", "rounds to the nearest 5 %")
    t_eq(Theme_g3RingFrame(63), "pkg:/images/ui/g3_ring_44_065.png", "rounds to the nearest 5 % (up)")
    t_eq(Theme_g3RingFrame(97.5), "pkg:/images/ui/g3_ring_44_100.png", "a half step rounds up")
    t_eq(Theme_g3RingFrame(100), "pkg:/images/ui/g3_ring_44_100.png", "100 %")
    t_eq(Theme_g3RingFrame(140), "pkg:/images/ui/g3_ring_44_100.png", "over 100 clamps")
end sub

sub test_get_keeps_existing_keys_and_adds_g3()
    t = Theme_get()
    t_eq(t.accent, "0xFFFFFFFF", "existing flat accent unchanged")
    t_eq(t.text1, "0xFFFFFFEB", "existing text1")
    t_eq(t.animFast, 0.15, "existing animFast")
    t_eq(t.animSlow, 0.3, "existing animSlow")
    t_eq(t.animStandard, 0.22, "new animStandard")
    t_eq(t.radius.poster, 12, "existing radius table")
    t_eq(t.typeSizes.meta, 24, "existing type scale")
    t_eq(t.maskPoster, "pkg:/images/ui/mask_r12_black.9.png", "existing mask path")
    t_eq(t.g3, Theme_glass3d(), "g3 table on the global theme")
end sub
