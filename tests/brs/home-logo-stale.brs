' Home's hero logo, run by tests/scripts/home-look.test.js on a HomeLogoTestScreen (home-logo-screen.brs):
' loadStatus events already queued for a load the rotation retired reach the deployed callback (HomeScreen
' onHeroLogoStatus) after it, as the device can deliver them. They are told apart by the event's node, not its URI:
' a stale ready or failed (same URI as the current load) changes nothing; the current load's own event still shows.
sub Main()
    t_begin("home-logo-stale")
    t_case("queued_events_of_a_retired_same_uri_load_are_ignored")
    t_hls_same_uri()
    t_case("queued_event_after_the_logo_shown_is_ignored")
    t_hls_after_shown()
    t_end()
end sub

function t_hls_home(cards as object) as object
    h = createObject("roSGNode", "HomeLogoTestScreen")
    h.setFocus(true)
    h.callFunc("setup", cards)
    return h
end function

function t_hls_load(h as object, uri as string) as object
    hero = h.callFunc("heroNode", invalid)
    found = invalid
    for i = 0 to hero.getChildCount() - 1
        c = hero.getChild(i)
        if c.subtype() = "Poster" and c.uri = uri then found = c
    end for
    return found
end function

sub t_hls_same_uri()
    uri = "http://srv/logo/series.png"
    h = t_hls_home([{ title: "Episode 1", logo: uri }, { title: "Episode 2", logo: uri }])
    first = t_hls_load(h, uri)
    h.callFunc("rotate", invalid)
    second = t_hls_load(h, uri)
    t_ok(first <> invalid and second <> invalid, "a load per banner title")
    if first = invalid or second = invalid then return
    first.bitmapWidth = 400.0
    first.bitmapHeight = 400.0
    h.callFunc("deliver", first, "ready")
    p = h.callFunc("probe", invalid)
    t_ok(p.shown = invalid, "a queued ready of the retired load: no logo")
    t_ok(p.titleVisible, "the current load still pending: text visible")
    h.callFunc("deliver", first, "failed")
    p = h.callFunc("probe", invalid)
    t_ok(p.titleVisible, "a queued failure of the retired load: still text visible")
    t_eq(p.posters, 1, "only the current load in the hero")
    second.bitmapWidth = 280.0
    second.bitmapHeight = 80.0
    h.callFunc("deliver", second, "ready")
    p = h.callFunc("probe", invalid)
    t_ok(p.shown <> invalid, "the current load's ready shows its logo")
    if p.shown <> invalid then t_eq(p.shown.w * 1000 + p.shown.h, 280080, "its own size, not enlarged")
    t_eq(p.title, "Episode 2", "for the title on screen")
end sub

sub t_hls_after_shown()
    h = t_hls_home([{ title: "Arrival", logo: "http://srv/logo/a.png" }, { title: "Heat", logo: "" }])
    a = t_hls_load(h, "http://srv/logo/a.png")
    t_ok(a <> invalid, "a load")
    if a = invalid then return
    t_eq(a.loadWidth, 800, "bounded logo decode width")
    t_eq(a.loadHeight, 92, "bounded logo decode height")
    t_eq(a.loadDisplayMode, "scaleToFit", "preserve logo aspect ratio")
    a.bitmapWidth = 560.0
    a.bitmapHeight = 160.0
    h.callFunc("deliver", a, "ready")
    t_ok(h.callFunc("probe", invalid).shown <> invalid, "shown")
    h.callFunc("rotate", invalid)
    h.callFunc("deliver", a, "ready")
    p = h.callFunc("probe", invalid)
    t_eq(p.title, "Heat", "rotated on")
    t_ok(p.shown = invalid, "the earlier logo's late event doesn't bring it back")
    t_ok(p.titleVisible, "the text title stays")
end sub
