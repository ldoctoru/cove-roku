' (review19 PR2 round 1, fix 1) UiCard: the resume ring and the inset progress bar never touch, at rest and focused,
' at every card size, and the bar's dark keyline stays visible at 100 % on bright art. Rendered geometry of real
' UiCard nodes (the deployed components/ui/UiCard), run by tests/scripts/ui-round1.test.js.
sub Main()
    t_begin("ui-r1-card")
    t_case("ring_clears_the_bar_every_size_rest_and_focus")
    t_r1c_gap()
    t_case("keyline_visible_at_100_percent_and_partial")
    t_r1c_keyline()
    t_case("ring_without_progress_keeps_its_corner")
    t_r1c_ring_alone()
    t_case("gallery_focused_bright_100_resume_fixture")
    t_r1c_fixture()
    t_end()
end sub

' A descendant by id, searched under n only
function t_r1c_find(n as object, id as string) as object
    for i = 0 to n.getChildCount() - 1
        k = n.getChild(i)
        if k.id = id then return k
        f = t_r1c_find(k, id)
        if f <> invalid then return f
    end for
    return invalid
end function

function t_r1c_posters(n as object) as integer
    c = 0
    for i = 0 to n.getChildCount() - 1
        k = n.getChild(i)
        if k.visible
            if k.subtype() = "Poster" then c = c + 1
            c = c + t_r1c_posters(k)
        end if
    end for
    return c
end function

function t_r1c_card(kind as string, focused as boolean, progress as float, resume as float) as object
    c = createObject("roSGNode", "UiCard")
    c.kind = kind
    c.uri = "pkg:/images/ui/mono_fixture_bright.png"
    c.title = "Arrival"
    c.progress = progress
    c.resume = resume
    c.focused = focused
    return c
end function

function t_r1c_what(kind as string, focused as boolean) as string
    if focused then return kind + " focus"
    return kind + " rest"
end function

' The ring sits inside the art, 12 px in from the right, and at least 6 px above the bar's top edge
sub t_r1c_check_gap(c as object, what as string)
    art = t_r1c_find(c, "art")
    track = t_r1c_find(c, "track")
    ring = t_r1c_find(c, "ring")
    t_eq(track.visible, true, what + ": bar shown")
    t_eq(ring.visible, true, what + ": ring shown")
    ringTop = ring.translation[1]
    ringBottom = ringTop + ring.height
    barTop = track.translation[1]
    t_ok(ringBottom + 6 <= barTop, what + ": ring bottom " + ringBottom.toStr() + " at least 6 px above the bar top " + barTop.toStr())
    t_ok(ringTop >= art.translation[1] + 12, what + ": ring inside the art")
    t_eq(ring.translation[0] + ring.width, art.translation[0] + art.width - 12, what + ": ring 12 px in from the right")
    t_eq(barTop + track.height, art.translation[1] + art.height - 8, what + ": bar still 8 px up from the foot")
end sub

sub t_r1c_gap()
    for each kind in ["poster", "browse", "library", "landscape"]
        for each f in [false, true]
            for each p in [41, 100]
                c = t_r1c_card(kind, f, p, p)
                t_r1c_check_gap(c, t_r1c_what(kind, f) + " " + p.toStr() + "%")
            end for
        end for
    end for
    ' (the reviewer's case: landscape rest, bar y 186-191, the ring must end above it)
    l = t_r1c_card("landscape", false, 41, 41)
    t_eq(t_r1c_find(l, "track").translation, [10, 186], "landscape bar at y 186")
    t_eq(t_r1c_find(l, "ring").translation, [304, 136], "landscape ring lifted to y 136 (ends at 180, 6 clear)")
end sub

' The fill sits 1 px inside the track on every side, so the track's dark edge shows around it, even at 100 %
sub t_r1c_check_keyline(c as object, what as string)
    track = t_r1c_find(c, "track")
    fill = t_r1c_find(c, "fill")
    t_eq(fill.visible, true, what + ": fill shown")
    t_eq(fill.translation[0], track.translation[0] + 1, what + ": 1 px keyline left")
    t_eq(fill.translation[1], track.translation[1] + 1, what + ": 1 px keyline top")
    t_eq(fill.height, track.height - 2, what + ": 1 px keyline top and bottom")
    t_ok(fill.translation[0] + fill.width <= track.translation[0] + track.width - 1, what + ": keyline right")
end sub

sub t_r1c_keyline()
    for each kind in ["poster", "browse", "library", "landscape"]
        for each f in [false, true]
            what = t_r1c_what(kind, f)
            full = t_r1c_card(kind, f, 100, 100)
            t_r1c_check_keyline(full, what + " 100%")
            t_eq(t_r1c_find(full, "fill").width, t_r1c_find(full, "track").width - 2, what + " 100%: the whole inner track")
            t_r1c_check_keyline(t_r1c_card(kind, f, 41, -1), what + " 41%")
            t_r1c_check_keyline(t_r1c_card(kind, f, 1, -1), what + " 1%")
        end for
    end for
    t_eq(t_r1c_find(t_r1c_card("landscape", false, 100, -1), "fill").width, 338, "landscape 100 %: 340 track less the keyline")
    t_eq(t_r1c_find(t_r1c_card("poster", false, 62, -1), "fill").width, 95, "poster 62 %: of the 154 px inner track")
    t_eq(t_r1c_find(t_r1c_card("poster", false, 1, -1), "fill").width, 6, "any progress: at least the fill's 6 px caps")
    t_eq(t_r1c_find(t_r1c_card("poster", false, 0, -1), "fill").visible, false, "0 %: no bar")
end sub

sub t_r1c_ring_alone()
    for each kind in ["poster", "browse", "library", "landscape"]
        for each f in [false, true]
            c = t_r1c_card(kind, f, 0, 41)
            art = t_r1c_find(c, "art")
            ring = t_r1c_find(c, "ring")
            what = t_r1c_what(kind, f) + " ring only"
            t_eq(t_r1c_find(c, "track").visible, false, what + ": no bar")
            t_eq(ring.translation, [art.translation[0] + art.width - 56, art.translation[1] + art.height - 56], what + ": 12 px in from the bottom-right")
        end for
    end for
end sub

' The gallery's combined fixtures: focused, bright art, 100 % progress, resume ring
sub t_r1c_fixture()
    g = createObject("roSGNode", "UiGallery")
    items = t_r1c_find(g, "items")
    names = UiKit_galleryComponents()
    row = invalid
    for r = 0 to names.count() - 1
        if names[r] = "UiCard" then row = items.getChild(r)
    end for
    states = UiKit_galleryStates("UiCard")
    for each want in ["poster focus resume 100%", "landscape focus resume 100%"]
        idx = -1
        for s = 0 to states.count() - 1
            if states[s] = want then idx = s
        end for
        t_ok(idx >= 0, "gallery state " + want)
        if idx >= 0
            c = row.getChild(idx + 1)
            t_eq(c.subtype(), "UiCard", want + ": a card")
            t_eq(c.focused, true, want + ": focused")
            t_eq(c.uri, "pkg:/images/ui/mono_fixture_bright.png", want + ": bright art")
            t_eq(c.progress, 100.0, want + ": 100 %")
            t_eq(c.resume, 100.0, want + ": full resume ring")
            t_eq(t_r1c_find(c, "ring").uri, Theme_monoRingFrame(100), want + ": the 100 % ring frame")
            t_r1c_check_gap(c, want)
            t_r1c_check_keyline(c, want)
            t_eq(t_r1c_posters(c), 7, want + ": shadow, art, mask, track, fill, ring, outline")
        end if
    end for
end sub
