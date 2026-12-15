' Home's hero logo, run by tests/scripts/home-look.test.js on a HomeLogoTestScreen (home-logo-screen.brs:
' the deployed HomeScreen hero subs on a real UiHero). A banner title with a logo blanks its 84 px title while the
' logo loads (an isolated Poster per load), then shows the logo 88 px in, bottom-anchored 18 px above the meta
' line, fitted into 560 x 160 keeping its proportions and never enlarged; no logo or a failed one keeps the title
' text. The rotation changes the logo with the title; a load retired by the rotation (even for the same URI) can't
' show; the rows keep the remote while a logo arrives and the hero takes it back on return.
sub Main()
    t_begin("home-logo")
    t_case("logo_pending_blanks_title_then_shows_fitted_and_anchored")
    t_hlg_success()
    t_case("logo_fit_keeps_aspect_never_upscales")
    t_hlg_fit()
    t_case("failed_logo_falls_back_to_the_text_title")
    t_hlg_failed()
    t_case("no_logo_text_title_unchanged")
    t_hlg_none()
    t_case("rotation_with_and_without_logo")
    t_hlg_rotation()
    t_case("stale_load_same_uri_never_shows")
    t_hlg_stale_same_uri()
    t_case("rows_keep_focus_while_logo_arrives_and_return_to_hero")
    t_hlg_rows()
    t_case("logo_landing_mid_slide_up_retargets_the_rows")
    t_hlg_slide_retarget()
    t_case("logo_landing_mid_slide_up_same_place_keeps_the_slide")
    t_hlg_slide_same()
    t_case("short_logo_keeps_a_visible_title_focus_cue")
    t_hlg_short_cue()
    t_end()
end sub

function t_hlg_home(cards as object) as object
    h = createObject("roSGNode", "HomeLogoTestScreen")
    h.setFocus(true)
    h.callFunc("setup", cards)
    return h
end function

' The newest Poster in the hero loading uri (invalid when none)
function t_hlg_load(h as object, uri as string) as object
    hero = h.callFunc("heroNode", invalid)
    found = invalid
    for i = 0 to hero.getChildCount() - 1
        c = hero.getChild(i)
        if c.subtype() = "Poster" and c.uri = uri then found = c
    end for
    return found
end function

' The device finishes a load: its bitmap size, then its loadStatus (the observer fires)
sub t_hlg_finish(p as object, status as string, bw as float, bh as float, what as string)
    t_ok(p <> invalid, what + ": a logo Poster loading in the hero")
    if p = invalid then return
    p.bitmapWidth = bw
    p.bitmapHeight = bh
    p.loadStatus = status
end sub

' The text title as UiHero lays it out (84 px line): the meta line under it
function t_hlg_textMetaY() as integer
    return UiKit_heroLayout(84, 36).metaY
end function

sub t_hlg_success()
    h = t_hlg_home([{ title: "Arrival", logo: "http://srv/logo/arrival.png" }])
    p = h.callFunc("probe", invalid)
    t_eq(p.title, "Arrival", "pending: the title text kept (Audio Guide, fallback)")
    t_ok(not p.titleVisible, "pending: the title is blank")
    t_ok(p.shown = invalid, "pending: no logo drawn yet")
    t_eq(p.posters, 1, "pending: one isolated load")
    t_eq(p.metaY, t_hlg_textMetaY(), "pending: laid out as the text title (no jump on failure)")
    lp = t_hlg_load(h, "http://srv/logo/arrival.png")
    t_hlg_finish(lp, "ready", 1200.0, 300.0, "arrival")
    p = h.callFunc("probe", invalid)
    t_ok(p.shown <> invalid, "ready: the logo shows")
    t_ok(not p.titleVisible, "ready: no title text beside it")
    if p.shown = invalid then return
    t_eq(p.shown.uri, "http://srv/logo/arrival.png", "the banner title's logo")
    t_eq(p.shown.w, 560, "fitted to 560 wide")
    t_eq(p.shown.h, 140, "aspect kept: 1200 x 300 -> 560 x 140")
    t_eq(p.heroX + p.shown.x, 88, "88 px in")
    t_eq(p.shown.y + p.shown.h + 18, p.metaY, "bottom-anchored 18 px above the meta line")
    t_eq(p.metaY, UiKit_heroLayout(140, 36).metaY, "the meta line moves with the logo height")
    t_ok(p.heroY >= HomeLook_contentTop(), "under the top bar")
    t_ok(p.heroY + p.heroH <= p.rowsY, "the hero above the first row")
    t_eq(p.rowsY, p.rowsTop, "the rows placed under the hero")
    t_eq(p.focus, "hero", "the hero keeps the remote")
end sub

' Fit into 560 x 160: wide, square, small (never enlarged) and very wide
sub t_hlg_fit()
    sizes = [[400.0, 400.0, 160, 160], [300.0, 100.0, 300, 100], [2000.0, 160.0, 560, 45], [700.0, 1000.0, 112, 160]]
    for each s in sizes
        uri = "http://srv/logo/" + Int(s[0]).toStr() + "x" + Int(s[1]).toStr() + ".png"
        h = t_hlg_home([{ title: "Arrival", logo: uri }])
        t_hlg_finish(t_hlg_load(h, uri), "ready", s[0], s[1], uri)
        p = h.callFunc("probe", invalid)
        t_ok(p.shown <> invalid, uri + " shows")
        if p.shown <> invalid
            t_eq(p.shown.w, s[2], uri + " fitted width")
            t_eq(p.shown.h, s[3], uri + " fitted height")
            t_ok(p.shown.w <= 560 and p.shown.h <= 160, uri + " inside 560 x 160")
            t_eq(p.shown.y + p.shown.h + 18, p.metaY, uri + " anchored above the meta line")
        end if
    end for
end sub

sub t_hlg_failed()
    h = t_hlg_home([{ title: "Arrival", logo: "http://srv/logo/missing.png" }])
    t_ok(not h.callFunc("probe", invalid).titleVisible, "pending: blank")
    t_hlg_finish(t_hlg_load(h, "http://srv/logo/missing.png"), "failed", 0.0, 0.0, "missing")
    p = h.callFunc("probe", invalid)
    t_ok(p.titleVisible, "failed: the title text shows")
    t_eq(p.title, "Arrival", "failed: the same title")
    t_ok(p.shown = invalid, "failed: no logo")
    t_eq(p.posters, 0, "failed: the load retired")
    t_eq(p.metaY, t_hlg_textMetaY(), "failed: the 84 px text title layout")
    t_ok(p.heroY + p.heroH <= p.rowsY, "the hero above the first row")
    ' (ready with no bitmap size: as failed)
    h = t_hlg_home([{ title: "Heat", logo: "http://srv/logo/empty.png" }])
    t_hlg_finish(t_hlg_load(h, "http://srv/logo/empty.png"), "ready", 0.0, 0.0, "empty")
    p = h.callFunc("probe", invalid)
    t_ok(p.titleVisible, "an empty bitmap: the title text shows")
    t_ok(p.shown = invalid, "an empty bitmap: no logo")
end sub

sub t_hlg_none()
    h = t_hlg_home([{ title: "Arrival", logo: "" }])
    p = h.callFunc("probe", invalid)
    t_ok(p.titleVisible, "no logo: the title text at once")
    t_eq(p.posters, 0, "no logo: nothing loads")
    t_eq(p.metaY, t_hlg_textMetaY(), "the 84 px text title layout")
end sub

sub t_hlg_rotation()
    h = t_hlg_home([{ title: "Arrival", logo: "http://srv/logo/a.png" }, { title: "Heat", logo: "" }, { title: "Alien", logo: "http://srv/logo/c.png" }])
    t_hlg_finish(t_hlg_load(h, "http://srv/logo/a.png"), "ready", 600.0, 200.0, "a")
    p = h.callFunc("probe", invalid)
    t_ok(p.shown <> invalid and not p.titleVisible, "first title: its logo")
    h.callFunc("rotate", invalid)
    p = h.callFunc("probe", invalid)
    t_eq(p.title, "Heat", "rotated to the second title")
    t_ok(p.titleVisible, "no logo: its title text")
    t_ok(p.shown = invalid, "the first title's logo gone")
    t_eq(p.posters, 0, "the first title's logo retired")
    t_eq(p.metaY, t_hlg_textMetaY(), "the text title layout")
    h.callFunc("rotate", invalid)
    p = h.callFunc("probe", invalid)
    t_eq(p.title, "Alien", "rotated to the third title")
    t_ok(not p.titleVisible and p.shown = invalid, "its logo loading: blank")
    t_hlg_finish(t_hlg_load(h, "http://srv/logo/c.png"), "ready", 500.0, 100.0, "c")
    p = h.callFunc("probe", invalid)
    t_ok(p.shown <> invalid, "its logo")
    if p.shown <> invalid then t_eq(p.shown.uri, "http://srv/logo/c.png", "the third title's logo")
    h.callFunc("rotate", invalid)
    p = h.callFunc("probe", invalid)
    t_eq(p.title, "Arrival", "wrapped to the first title")
    t_ok(not p.titleVisible and p.shown = invalid, "its logo loads again: blank")
    t_eq(p.posters, 1, "one load at a time")
end sub

' Two banner titles with the same logo (episodes of one series): the first one's load, retired by the rotation,
' finishes after it and must not show for the second
sub t_hlg_stale_same_uri()
    uri = "http://srv/logo/series.png"
    h = t_hlg_home([{ title: "Episode 1", logo: uri }, { title: "Episode 2", logo: uri }, { title: "Heat", logo: "http://srv/logo/heat.png" }])
    first = t_hlg_load(h, uri)
    h.callFunc("rotate", invalid)
    second = t_hlg_load(h, uri)
    t_ok(first <> invalid and second <> invalid and not first.isSameNode(second), "a new isolated Poster for the same URI")
    t_eq(h.callFunc("probe", invalid).posters, 1, "the retired load removed from the hero")
    if first <> invalid
        first.bitmapWidth = 400.0
        first.bitmapHeight = 400.0
        first.loadStatus = "ready"
    end if
    p = h.callFunc("probe", invalid)
    t_eq(p.title, "Episode 2", "the second title on screen")
    t_ok(p.shown = invalid, "the retired load's result ignored")
    t_ok(not p.titleVisible, "still pending: blank")
    t_hlg_finish(second, "ready", 1120.0, 160.0, "second")
    p = h.callFunc("probe", invalid)
    t_ok(p.shown <> invalid, "the current load shows")
    if p.shown <> invalid then t_eq(p.shown.w * 1000 + p.shown.h, 560080, "with its own size (560 x 80)")
    h.callFunc("rotate", invalid)
    if second <> invalid then second.loadStatus = "failed"
    p = h.callFunc("probe", invalid)
    t_eq(p.title, "Heat", "the third title")
    t_ok(not p.titleVisible, "a late failure of the retired logo doesn't bring the text back over a pending load")
    t_eq(p.posters, 1, "only the current load")
end sub

sub t_hlg_rows()
    h = t_hlg_home([{ title: "Arrival", logo: "http://srv/logo/a.png" }])
    p = h.callFunc("probe", invalid)
    t_eq(p.focus, "hero", "the hero has the remote")
    h.callFunc("toRows", invalid)
    p = h.callFunc("probe", invalid)
    t_eq(p.state, "rows", "down into the rows")
    t_eq(p.focus, "rows", "the rows have the remote")
    calls = p.focusedCalls
    t_hlg_finish(t_hlg_load(h, "http://srv/logo/a.png"), "ready", 600.0, 300.0, "a")
    p = h.callFunc("probe", invalid)
    t_eq(p.state, "rows", "the logo arriving keeps the rows")
    t_eq(p.focus, "rows", "the rows keep the remote")
    t_eq(p.rowsY, 400, "the rows stay up")
    t_eq(p.focusedCalls, calls, "the focused card untouched")
    h.callFunc("toHero", invalid)
    p = h.callFunc("probe", invalid)
    t_eq(p.state, "hero", "back up to the hero")
    t_eq(p.focus, "hero", "the hero has the remote again")
    t_ok(p.shown <> invalid and not p.titleVisible, "its logo shows (not loaded again)")
    if p.shown <> invalid then t_eq(p.shown.w * 1000 + p.shown.h, 320160, "fitted 600 x 300 -> 320 x 160")
    t_eq(p.rowsY, p.rowsTop, "the rows back under the hero")
    t_ok(p.heroY + p.heroH <= p.rowsY, "the hero above them")
    h.callFunc("toRows", invalid)
    h.callFunc("toHero", invalid)
    p = h.callFunc("probe", invalid)
    t_eq(p.focus, "hero", "a second round trip: the hero")
    t_eq(p.posters, 1, "the same logo, no new load")
end sub

' Down into the rows with a logo still loading (a one-line title kept blank, a 3-line overview) over a poster row,
' then Up with the slide animated: the slide runs to where the rows go under the text-title hero
function t_hlg_upPending(uri as string) as object
    h = t_hlg_home([{ title: "Arrival", logo: uri, overview: "Three lines of overview: a linguist is recruited to talk with visitors whose ships have landed around the world, as tension grows." }])
    h.callFunc("rowTiles", false)
    h.callFunc("toRows", invalid)
    h.callFunc("upAnimated", invalid)
    return h
end function

' The logo lands while the slide Up runs and moves the rows' place: the slide ends there, not at the old place
' (no interpolator left writing the stale target), and the banner title keeps the focus
sub t_hlg_slide_retarget()
    uri = "http://srv/logo/tall.png"
    h = t_hlg_upPending(uri)
    p = h.callFunc("probe", invalid)
    t_eq(p.slide, "running", "Up: the slide runs")
    t_eq(p.titleFocused, true, "Up: the banner title focused")
    before = p.rowsTop
    starts = p.slideStarts
    h.callFunc("slideAt", 0.5)
    mid = h.callFunc("probe", invalid).rowsY
    t_hlg_finish(t_hlg_load(h, uri), "ready", 560.0, 160.0, "tall")
    p = h.callFunc("probe", invalid)
    t_ok(p.shown <> invalid and p.shown.h = 160, "the 160 px logo shows")
    t_eq(before, 648, "pending: the rows' place under the text-title hero")
    t_eq(p.rowsTop, 686, "the 160 px logo pushes the rows' place down")
    t_eq(p.state, "hero", "mid slide: still the hero")
    t_eq(p.focus, "hero", "mid slide: the hero keeps the remote")
    t_eq(p.titleFocused, true, "mid slide: the banner title keeps the focus")
    t_eq(p.btn, -1, "mid slide: no button focused")
    t_eq(p.slideStarts, starts + 1, "the slide retargeted once")
    t_eq(p.rowsY, mid, "the retargeted slide starts where the rows were (no jump)")
    h.callFunc("slideEnd", invalid)
    p = h.callFunc("probe", invalid)
    t_eq(p.rowsY, p.rowsTop, "slide end: the rows at the new place")
    t_ok(p.heroY + p.heroH <= p.rowsY, "slide end: the hero (with its logo) above the first row")
    t_eq(p.heroOpacity, 1.0, "slide end: the hero fully shown")
    t_eq(p.focus, "hero", "slide end: the hero has the remote")
    t_eq(p.titleFocused, true, "slide end: the banner title focused")
    t_eq(p.btn, -1, "slide end: no button focused")
    t_eq(p.focusedCalls, 1, "the rows' focused card not called again")
end sub

' A logo the height of the text title lands mid slide: the rows' place is the same, so the slide runs on untouched
sub t_hlg_slide_same()
    uri = "http://srv/logo/line.png"
    h = t_hlg_upPending(uri)
    p = h.callFunc("probe", invalid)
    before = p.rowsTop
    starts = p.slideStarts
    h.callFunc("slideAt", 0.5)
    mid = h.callFunc("probe", invalid).rowsY
    t_hlg_finish(t_hlg_load(h, uri), "ready", 560.0, 84.0, "line")
    p = h.callFunc("probe", invalid)
    t_ok(p.shown <> invalid and p.shown.h = 84, "the 84 px logo shows")
    t_eq(p.rowsTop, before, "the rows' place unchanged")
    t_eq(p.slideStarts, starts, "the slide not restarted")
    t_eq(p.slide, "running", "the slide still runs")
    t_eq(p.rowsY, mid, "the rows left where the slide has them")
    h.callFunc("slideEnd", invalid)
    p = h.callFunc("probe", invalid)
    t_eq(p.rowsY, p.rowsTop, "slide end: the rows at their place")
    t_eq(p.titleFocused, true, "slide end: the banner title focused")
end sub

' A logo 16 px high or less: back from the rows, the banner title's focus cue still shows (positive height, beside
' the logo), and the logo keeps its size and place (not enlarged, still 18 px above the meta line)
sub t_hlg_short_cue()
    for each bh in [16.0, 10.0, 1.0, 24.0, 40.0]
        uri = "http://srv/logo/short" + Int(bh).toStr() + ".png"
        h = t_hlg_home([{ title: "Arrival", logo: uri }])
        h.callFunc("toRows", invalid)
        t_hlg_finish(t_hlg_load(h, uri), "ready", 560.0, bh, uri)
        h.callFunc("toHero", invalid)
        p = h.callFunc("probe", invalid)
        what = Int(bh).toStr() + " px logo: "
        t_eq(p.focus, "hero", what + "the hero has the remote")
        t_eq(p.titleFocused, true, what + "the banner title focused")
        t_ok(p.cueVisible, what + "the focus cue shows")
        t_ok(p.cueH >= 16, what + "the focus cue at least 16 px high (" + p.cueH.toStr() + ")")
        t_ok(p.shown <> invalid, what + "shows")
        if p.shown <> invalid
            t_eq(p.shown.h, Int(bh), what + "not enlarged")
            t_eq(p.shown.y + p.shown.h + 18, p.metaY, what + "still anchored above the meta line")
            t_ok(Abs((p.cueY * 2 + p.cueH) - (p.shown.y * 2 + p.shown.h)) <= 1, what + "the cue centred on the logo (to the px)")
        end if
    end for
    ' (a text title: the cue 8 px in from its lines, as before)
    h = t_hlg_home([{ title: "Arrival", logo: "" }])
    p = h.callFunc("probe", invalid)
    t_eq(p.cueH, 84 - 16, "text title: the cue 8 px in from top and bottom")
    t_eq(p.cueY, UiKit_heroLayout(84, 36).titleY + 8, "text title: the cue 8 px below its top")
end sub
