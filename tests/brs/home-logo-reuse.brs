' Home's hero logo between the expanded layout (the hero) and the lowered one (the rows up, the focused card's
' details above them), run by tests/scripts/home-look.test.js on a HomeLogoTestScreen (home-logo-screen.brs: the
' deployed HomeScreen hero subs on a real UiHero). The banner title's logo, once loaded, is one Poster: above the rows
' it is that same loaded Poster (no second Poster asking for the URI, so nothing loads again and nothing is blank
' while it would), back in the hero the same one again at its hero size. A logo still loading (the text title above
' the rows until it lands, then the same Poster there), a failed one, one retired by other banner titles (its late
' event changes nothing) and no logo keep the text title.
sub Main()
    t_begin("home-logo-reuse")
    t_case("lowered_shows_the_very_loaded_hero_poster_and_back")
    t_hlr_round_trip()
    t_case("another_card_and_back_keeps_the_one_poster")
    t_hlr_other_card()
    t_case("delayed_logo_lands_lowered_as_the_same_poster")
    t_hlr_delayed()
    t_case("failed_logo_lowered_keeps_the_text_title")
    t_hlr_failed()
    t_case("stale_logo_retired_while_lowered_changes_nothing")
    t_hlr_stale()
    t_case("no_logo_lowered_text_title_no_poster")
    t_hlr_none()
    t_case("banner_emptied_while_lowered_retires_the_loaded_logo")
    t_hlr_emptied_loaded()
    t_case("banner_emptied_while_loading_retires_the_pending_logo")
    t_hlr_emptied_pending()
    t_end()
end sub

function t_hlr_uri() as string
    return "http://srv/logo/tracker.png"
end function

function t_hlr_home(cards as object) as object
    h = createObject("roSGNode", "HomeLogoTestScreen")
    h.setFocus(true)
    h.callFunc("setup", cards)
    return h
end function

function t_hlr_tracker() as object
    return { title: "Tracker", logo: t_hlr_uri(), episode: "S2:E7 - The Lighthouse", overview: "Colter takes a job on the coast." }
end function

' The newest Poster in the hero asking for uri (invalid when none)
function t_hlr_load(h as object, uri as string) as object
    hero = h.callFunc("heroNode", invalid)
    found = invalid
    for i = 0 to hero.getChildCount() - 1
        c = hero.getChild(i)
        if c.subtype() = "Poster" and c.uri = uri then found = c
    end for
    return found
end function

sub t_hlr_finish(p as object, status as string, bw as float, bh as float)
    t_ok(p <> invalid, "a logo Poster loading in the hero")
    if p = invalid then return
    p.bitmapWidth = bw
    p.bitmapHeight = bh
    p.loadStatus = status
end sub

function t_hlr_same(a as dynamic, b as dynamic) as boolean
    return a <> invalid and b <> invalid and a.isSameNode(b)
end function

' Lowered on the banner title's card: the logo above the rows is the hero's loaded Poster itself
sub t_hlr_lowered_ok(h as object, first as object, w as integer, ht as integer, what as string)
    p = h.callFunc("probe", invalid)
    t_eq(p.state, "rows", what + ": lowered")
    t_ok(t_hlr_same(h.callFunc("infoLogoNode", invalid), first), what + ": above the rows, the very Poster loaded in the hero")
    t_eq(h.callFunc("logoCount", t_hlr_uri()), 1, what + ": one Poster asks for the logo (no load again)")
    t_ok(not p.info.titleVisible, what + ": no text title under the logo")
    t_eq(p.info.title, "Tracker", what + ": the title text kept (fallback)")
    t_ok(not p.titleVisible, what + ": the hero shows no text title as it fades")
    if p.info.logo = invalid then return
    t_eq(p.info.logo.status, "ready", what + ": already loaded (not blank)")
    t_eq(p.info.logo.w * 1000 + p.info.logo.h, w * 1000 + ht, what + ": fitted into the 84 px title line")
    t_eq(p.info.logo.x, 0, what + ": at the title's x")
    t_eq(p.info.logo.y + p.info.logo.h, 84, what + ": bottom-anchored on the title line")
end sub

' Expanded: the same Poster back in the hero at its hero size
sub t_hlr_expanded_ok(h as object, first as object, w as integer, ht as integer, heroH as integer, what as string)
    p = h.callFunc("probe", invalid)
    t_eq(p.state, "hero", what + ": expanded")
    t_ok(t_hlr_same(t_hlr_load(h, t_hlr_uri()), first), what + ": the very Poster in the hero")
    t_eq(h.callFunc("logoCount", t_hlr_uri()), 1, what + ": one Poster asks for the logo")
    t_ok(p.shown <> invalid and not p.titleVisible, what + ": the logo shows, no text title")
    if p.shown <> invalid then t_eq(p.shown.w * 1000 + p.shown.h, w * 1000 + ht, what + ": its hero size")
    t_ok(p.info.logo = invalid, what + ": nothing left above the rows")
    t_eq(p.heroH, heroH, what + ": the hero's height as before")
    t_ok(p.heroY + p.heroH <= p.rowsY, what + ": the hero above the first row")
end sub

sub t_hlr_round_trip()
    h = t_hlr_home([t_hlr_tracker()])
    first = t_hlr_load(h, t_hlr_uri())
    t_hlr_finish(first, "ready", 800.0, 200.0)
    heroH = h.callFunc("probe", invalid).heroH
    rowsTop = h.callFunc("probe", invalid).rowsTop
    h.callFunc("toRows", invalid)
    t_hlr_lowered_ok(h, first, 336, 84, "Down")
    t_eq(h.callFunc("probe", invalid).heroH, heroH, "Down: the fading hero keeps its height (no jump)")
    h.callFunc("toHero", invalid)
    t_hlr_expanded_ok(h, first, 368, 92, heroH, "Up")
    t_eq(h.callFunc("probe", invalid).rowsTop, rowsTop, "Up: the rows' place as before")
    h.callFunc("toRows", invalid)
    t_hlr_lowered_ok(h, first, 336, 84, "Down again")
    ' (the same titles again while lowered: still that Poster above the rows)
    h.callFunc("reapply", invalid)
    h.callFunc("focusCard", 0)
    t_hlr_lowered_ok(h, first, 336, 84, "reloaded lowered")
    ' (Up with the slide: the Poster back in the hero as it fades in)
    h.callFunc("upAnimated", invalid)
    t_ok(t_hlr_same(t_hlr_load(h, t_hlr_uri()), first), "Up animated: the very Poster in the hero from the slide's start")
    t_eq(h.callFunc("probe", invalid).rowsTop, rowsTop, "Up animated: the slide goes to the rows' place as before")
    h.callFunc("slideEnd", invalid)
    t_hlr_expanded_ok(h, first, 368, 92, heroH, "Up animated, slide end")
    t_eq(h.callFunc("probe", invalid).rowsY, rowsTop, "slide end: the rows at their place")
end sub

sub t_hlr_other_card()
    h = createObject("roSGNode", "HomeLogoTestScreen")
    h.setFocus(true)
    h.callFunc("setupRow", { cards: [t_hlr_tracker()], extra: [{ title: "Heat", logo: "http://srv/logo/heat.png" }] })
    first = t_hlr_load(h, t_hlr_uri())
    t_hlr_finish(first, "ready", 800.0, 200.0)
    h.callFunc("toRows", invalid)
    t_hlr_lowered_ok(h, first, 336, 84, "banner card")
    h.callFunc("focusCard", 1)
    p = h.callFunc("probe", invalid)
    t_ok(p.info.titleVisible and p.info.logo = invalid, "another title: its text title")
    t_eq(h.callFunc("logoCount", "http://srv/logo/heat.png"), 0, "another title: its own logo isn't loaded")
    t_eq(h.callFunc("logoCount", t_hlr_uri()), 1, "another title: the banner's Poster kept (one)")
    t_ok(t_hlr_same(t_hlr_load(h, t_hlr_uri()), first), "another title: the banner's Poster back in the hero")
    h.callFunc("focusCard", 0)
    t_hlr_lowered_ok(h, first, 336, 84, "back on the banner card")
    h.callFunc("toHero", invalid)
    t_hlr_expanded_ok(h, first, 368, 92, h.callFunc("probe", invalid).heroH, "Up")
end sub

sub t_hlr_delayed()
    h = t_hlr_home([t_hlr_tracker()])
    loading = t_hlr_load(h, t_hlr_uri())
    h.callFunc("toRows", invalid)
    p = h.callFunc("probe", invalid)
    t_ok(p.info.logo = invalid, "loading: no logo above the rows yet")
    t_ok(p.info.titleVisible, "loading: the text title above the rows (not blank)")
    t_eq(h.callFunc("logoCount", t_hlr_uri()), 1, "loading: one load")
    t_hlr_finish(loading, "ready", 560.0, 160.0)
    t_eq(h.callFunc("probe", invalid).focus, "rows", "landed: the rows keep the remote")
    t_hlr_lowered_ok(h, loading, 294, 84, "landed lowered")
    h.callFunc("toHero", invalid)
    p = h.callFunc("probe", invalid)
    t_ok(t_hlr_same(t_hlr_load(h, t_hlr_uri()), loading), "Up: the Poster that loaded")
    t_ok(p.shown <> invalid and not p.titleVisible, "Up: the logo, no text title")
    if p.shown <> invalid then t_eq(p.shown.w * 1000 + p.shown.h, 322092, "Up: its hero size")
end sub

sub t_hlr_failed()
    h = t_hlr_home([t_hlr_tracker()])
    h.callFunc("toRows", invalid)
    t_hlr_finish(t_hlr_load(h, t_hlr_uri()), "failed", 0.0, 0.0)
    p = h.callFunc("probe", invalid)
    t_ok(p.info.titleVisible and p.info.logo = invalid, "failed: the text title above the rows")
    t_eq(h.callFunc("logoCount", t_hlr_uri()), 0, "failed: nothing asks for the logo")
    h.callFunc("toHero", invalid)
    p = h.callFunc("probe", invalid)
    t_ok(p.titleVisible and p.shown = invalid, "failed, Up: the hero's text title")
    t_eq(p.posters, 0, "failed, Up: no Poster")
end sub

sub t_hlr_stale()
    h = t_hlr_home([t_hlr_tracker()])
    first = t_hlr_load(h, t_hlr_uri())
    t_hlr_finish(first, "ready", 800.0, 200.0)
    h.callFunc("toRows", invalid)
    t_hlr_lowered_ok(h, first, 336, 84, "lowered")
    ' (a reload whose banner no longer has the title: the logo retired, wherever it is)
    h.callFunc("replace", [{ title: "Heat", logo: "" }])
    h.callFunc("focusCard", 0)
    p = h.callFunc("probe", invalid)
    t_eq(h.callFunc("logoCount", t_hlr_uri()), 0, "retired: the old Poster gone from Home")
    t_ok(p.info.titleVisible and p.info.logo = invalid, "retired: the new card's text title above the rows")
    t_eq(p.info.title, "Heat", "retired: the new card")
    ' (its queued event, delivered late: nothing changes)
    h.callFunc("deliver", first, "ready")
    p = h.callFunc("probe", invalid)
    t_ok(p.info.titleVisible and p.info.logo = invalid, "a late event of the retired load: still the text title")
    t_eq(p.posters, 0, "a late event of the retired load: no Poster comes back")
    h.callFunc("toHero", invalid)
    p = h.callFunc("probe", invalid)
    t_eq(p.title, "Heat", "Up: the new banner title")
    t_ok(p.titleVisible and p.shown = invalid, "Up: its text title")
end sub

' After the banner emptied: no logo Poster anywhere on Home, the focused previous banner card's text title above
' the rows, the hero's text title back (not blank)
sub t_hlr_emptied_ok(h as object, what as string)
    p = h.callFunc("probe", invalid)
    t_eq(h.callFunc("logoCount", t_hlr_uri()), 0, what + ": the old logo Poster gone from Home")
    t_eq(p.posters, 0, what + ": no Poster in the hero or above the rows")
    t_ok(h.callFunc("infoLogoNode", invalid) = invalid, what + ": no logo above the rows")
    t_ok(p.info.titleVisible, what + ": the text title above the rows")
    t_eq(p.info.title, "Tracker", what + ": the previous banner title's card, by its text")
    t_ok(p.titleVisible, what + ": the hero's text title restored (not left blank)")
    t_eq(p.focus, "rows", what + ": the rows keep the remote")
end sub

' The banner title's logo loaded and lent above the rows on its card; a refresh empties the banner while the rows
' still hold that card: the logo retired, the text title back; a late event of the retired load changes nothing
sub t_hlr_emptied_loaded()
    h = t_hlr_home([t_hlr_tracker()])
    first = t_hlr_load(h, t_hlr_uri())
    t_hlr_finish(first, "ready", 800.0, 200.0)
    h.callFunc("toRows", invalid)
    t_hlr_lowered_ok(h, first, 336, 84, "before the refresh")
    h.callFunc("emptyBanner", invalid)
    t_hlr_emptied_ok(h, "banner emptied")
    h.callFunc("focusCard", 0)
    t_hlr_emptied_ok(h, "banner emptied, the previous banner card focused again")
    h.callFunc("deliver", first, "ready")
    t_hlr_emptied_ok(h, "a late event of the retired load")
    first.loadStatus = "ready"
    h.callFunc("focusCard", 0)
    t_hlr_emptied_ok(h, "its loadStatus set again")
end sub

' The logo still loading when the banner empties (the hero had the remote: the rows take it): its late "ready"
' (the Poster's own observer, or a queued event) shows nothing and the text title stays
sub t_hlr_emptied_pending()
    h = t_hlr_home([t_hlr_tracker()])
    loading = t_hlr_load(h, t_hlr_uri())
    t_ok(h.callFunc("probe", invalid).titleVisible, "loading: the hero's title text visible meanwhile")
    h.callFunc("emptyBanner", invalid)
    t_eq(h.callFunc("probe", invalid).state, "rows", "banner emptied on the hero: the rows")
    t_hlr_emptied_ok(h, "banner emptied while loading")
    t_hlr_finish(loading, "ready", 560.0, 160.0)
    t_hlr_emptied_ok(h, "the pending load lands late")
    h.callFunc("deliver", loading, "ready")
    h.callFunc("focusCard", 0)
    t_hlr_emptied_ok(h, "its queued event, the previous banner card focused")
end sub

sub t_hlr_none()
    h = t_hlr_home([{ title: "Plain", logo: "" }])
    h.callFunc("toRows", invalid)
    p = h.callFunc("probe", invalid)
    t_ok(p.info.titleVisible and p.info.logo = invalid, "no logo: the text title above the rows")
    t_eq(p.posters, 0, "no logo: no Poster")
    h.callFunc("toHero", invalid)
    p = h.callFunc("probe", invalid)
    t_ok(p.titleVisible and p.posters = 0, "no logo, Up: the hero's text title")
end sub
