' (review19 PR2 round 1, fix 3) UiRow: focusIndex always names a built card. When items or maxCards shrink (or a
' screen sets an index past the end) it is pulled back to the last card before the row paints, scrolls or takes OK;
' an empty row never selects. Keys through handleKey (the same path as the row's onKeyEvent). Real UiRow / UiCard
' nodes (the deployed components), run by tests/scripts/ui-round1.test.js.
sub Main()
    t_begin("ui-r1-row")
    t_case("navigation_scroll_and_ok")
    t_r1r_nav()
    t_case("items_shrink_to_3_from_index_7")
    t_r1r_shrink_items()
    t_case("maxcards_shrink_to_3_from_index_7")
    t_r1r_shrink_max()
    t_case("index_past_the_end_set_by_a_screen")
    t_r1r_past_end()
    t_case("empty_row_never_selects")
    t_r1r_empty()
    t_case("unfocused_row_leaves_keys_to_the_screen")
    t_r1r_unfocused()
    t_end()
end sub

' A descendant by id, searched under n only (the interpreter's findNode can answer from another instance)
function t_r1r_find(n as object, id as string) as object
    for i = 0 to n.getChildCount() - 1
        k = n.getChild(i)
        if k.id = id then return k
        f = t_r1r_find(k, id)
        if f <> invalid then return f
    end for
    return invalid
end function

function t_r1r_items(n as integer) as object
    out = []
    for i = 1 to n
        out.push({ title: "Film " + i.toStr(), sub: "2016", uri: "pkg:/images/splash_fhd.png" })
    end for
    return out
end function

function t_r1r_row(n as integer) as object
    r = createObject("roSGNode", "UiRow")
    r.viewWidth = 1000
    r.items = t_r1r_items(n)
    r.focused = true
    r.itemFocused = -99
    r.itemSelected = -99
    return r
end function

function t_r1r_key(r as object, key as string) as boolean
    v = r.callFunc("handleKey", key)
    return type(v) = "Boolean" and v = true
end function

' Exactly the card at want is focused (want -1: none) and the strip is scrolled for it
sub t_r1r_painted(r as object, want as integer, what as string)
    strip = t_r1r_find(r, "strip")
    on = []
    for i = 0 to strip.getChildCount() - 1
        if strip.getChild(i).focused then on.push(i)
    end for
    if want < 0
        t_eq(on, [], what + ": no card focused")
    else
        t_eq(on, [want], what + ": card " + want.toStr() + " focused")
    end if
    off = 0
    if want >= 0 then off = UiKit_stripOffset(want, 176, 40, r.viewWidth)
    t_eq(strip.translation, [off, 64], what + ": strip scrolled for it")
end sub

sub t_r1r_nav()
    r = t_r1r_row(8)
    t_eq(t_r1r_find(r, "strip").getChildCount(), 8, "8 cards")
    t_r1r_painted(r, 0, "start")
    t_eq(t_r1r_key(r, "left"), false, "Left at the first: the screen's")
    for i = 1 to 7
        t_eq(t_r1r_key(r, "right"), true, "Right " + i.toStr())
        t_eq(r.itemFocused, i, "itemFocused " + i.toStr())
    end for
    t_eq(r.focusIndex, 7, "on the last card")
    t_r1r_painted(r, 7, "last card")
    t_eq(t_r1r_find(r, "strip").translation[0], 1000 - (8 * 216 - 40), "scrolled so the last card is in view")
    t_eq(t_r1r_key(r, "right"), false, "Right at the last: the screen's")
    t_eq(t_r1r_key(r, "left"), true, "Left")
    t_eq(r.focusIndex, 6, "card 6")
    t_eq(t_r1r_key(r, "OK"), true, "OK used")
    t_eq(r.itemSelected, 6, "OK selects card 6")
    t_eq(t_r1r_key(r, "up"), false, "Up: the screen's")
end sub

sub t_r1r_after_shrink(r as object, what as string)
    t_eq(t_r1r_find(r, "strip").getChildCount(), 3, what + ": 3 cards built")
    t_eq(r.focusIndex, 2, what + ": focus pulled back to the last card")
    t_eq(r.itemFocused, 2, what + ": the screen is told")
    t_r1r_painted(r, 2, what)
    t_eq(t_r1r_key(r, "OK"), true, what + ": OK used")
    t_eq(r.itemSelected, 2, what + ": OK selects a built card")
    t_eq(t_r1r_key(r, "right"), false, what + ": Right at the last")
    t_eq(t_r1r_key(r, "left"), true, what + ": Left")
    t_eq(r.focusIndex, 1, what + ": card 1")
    t_r1r_painted(r, 1, what + " after Left")
end sub

sub t_r1r_shrink_items()
    r = t_r1r_row(8)
    r.focusIndex = 7
    t_r1r_painted(r, 7, "before")
    r.itemFocused = -99
    r.items = t_r1r_items(3)
    t_r1r_after_shrink(r, "items 8 -> 3")
end sub

sub t_r1r_shrink_max()
    r = t_r1r_row(8)
    r.focusIndex = 7
    r.itemFocused = -99
    r.maxCards = 3
    t_r1r_after_shrink(r, "maxCards 8 -> 3")
end sub

sub t_r1r_past_end()
    r = t_r1r_row(3)
    r.focusIndex = 10
    t_eq(r.focusIndex, 2, "index 10 of 3: the last card")
    t_r1r_painted(r, 2, "index 10 of 3")
    r.focusIndex = -4
    t_eq(r.focusIndex, 0, "negative: the first card")
    t_r1r_painted(r, 0, "negative")
end sub

sub t_r1r_empty()
    r = t_r1r_row(8)
    r.focusIndex = 7
    r.itemFocused = -99
    r.items = []
    t_eq(t_r1r_find(r, "strip").getChildCount(), 0, "no cards")
    t_eq(r.focusIndex, 0, "focus back to 0")
    t_eq(r.itemFocused, -99, "no card to tell the screen about")
    t_r1r_painted(r, -1, "empty")
    for each k in ["OK", "left", "right"]
        t_eq(t_r1r_key(r, k), false, "empty: " + k + " not used")
    end for
    t_eq(r.itemSelected, -99, "empty: never selects")
    e = createObject("roSGNode", "UiRow")
    e.focused = true
    e.itemSelected = -99
    t_eq(t_r1r_key(e, "OK"), false, "never filled: OK not used")
    t_eq(e.itemSelected, -99, "never filled: never selects")
    m8 = t_r1r_row(8)
    m8.maxCards = 0
    t_eq(t_r1r_key(m8, "OK"), false, "maxCards 0: OK not used")
    t_eq(m8.itemSelected, -99, "maxCards 0: never selects")
end sub

sub t_r1r_unfocused()
    r = t_r1r_row(8)
    r.focused = false
    t_eq(t_r1r_key(r, "right"), false, "unfocused: Right not used")
    t_eq(r.focusIndex, 0, "unfocused: index stays")
    t_eq(t_r1r_key(r, "OK"), false, "unfocused: OK not used")
    t_eq(r.itemSelected, -99, "unfocused: no selection")
    t_r1r_painted(r, -1, "unfocused")
end sub
