' (review19 PR2 round 1, fix 2) UiPill, UiTab, UiSegTabs, UiSettingsRow: parent-owned focus and keys. None takes the
' Roku focus (focusable false); the parent sets "focused" and forwards each key press with
' node.callFunc("handleKey", key), which returns true when the control used the key (false: the parent moves on).
' Standalone nodes and the gallery's own instances (the deployed components), run by tests/scripts/ui-round1.test.js.
sub Main()
    t_begin("ui-r1-keys")
    t_case("never_native_focus")
    t_r1k_focusable()
    t_case("pill_ok_enabled_disabled_unfocused")
    t_r1k_pill()
    t_case("tab_ok")
    t_r1k_tab()
    t_case("segtabs_left_right_ok")
    t_r1k_seg()
    t_case("settings_row_ok_value_and_toggle")
    t_r1k_settings()
    t_case("gallery_instances_take_keys_from_their_parent")
    t_r1k_gallery()
    t_end()
end sub

function t_r1k_find(n as object, id as string) as object
    for i = 0 to n.getChildCount() - 1
        k = n.getChild(i)
        if k.id = id then return k
        f = t_r1k_find(k, id)
        if f <> invalid then return f
    end for
    return invalid
end function

' The parent's forward: true only for a boolean true answer
function t_r1k_key(n as object, key as string) as boolean
    r = n.callFunc("handleKey", key)
    return type(r) = "Boolean" and r = true
end function

sub t_r1k_focusable()
    for each name in ["UiPill", "UiTab", "UiSegTabs", "UiSettingsRow"]
        n = createObject("roSGNode", name)
        t_eq(n.focusable, false, name + ": never takes the Roku focus")
        n.focused = true
        t_eq(n.focusable, false, name + ": not even when focused")
        t_eq(type(n.callFunc("handleKey", "OK")), "Boolean", name + ": handleKey answers true / false")
    end for
end sub

sub t_r1k_pill()
    p = createObject("roSGNode", "UiPill")
    p.text = "Resume 41:12"
    p.focused = true
    p.pressed = false
    t_eq(t_r1k_key(p, "OK"), true, "focused, enabled: OK used")
    t_eq(p.pressed, true, "focused, enabled: pressed fires")
    for each k in ["left", "right", "up", "down", "back"]
        t_eq(t_r1k_key(p, k), false, k + ": left to the parent")
    end for
    p.pressed = false
    p.enabled = false
    t_eq(t_r1k_key(p, "OK"), false, "disabled: OK not used")
    t_eq(p.pressed, false, "disabled: no pressed")
    t_eq(t_r1k_find(p, "fill").uri, Theme_mono().images.capsuleRest76, "disabled: never painted focused")
    p.enabled = true
    p.focused = false
    t_eq(t_r1k_key(p, "OK"), false, "unfocused: OK not used")
    t_eq(p.pressed, false, "unfocused: no pressed")
end sub

sub t_r1k_tab()
    t = createObject("roSGNode", "UiTab")
    t.text = "Movies"
    t.pressed = false
    t_eq(t_r1k_key(t, "OK"), false, "unfocused tab: OK not used")
    t_eq(t.pressed, false, "unfocused tab: no pressed")
    t.focused = true
    t_eq(t_r1k_key(t, "OK"), true, "focused tab: OK used")
    t_eq(t.pressed, true, "focused tab: pressed")
    t_eq(t_r1k_key(t, "right"), false, "Right: the parent moves to the next tab")
end sub

sub t_r1k_seg()
    s = createObject("roSGNode", "UiSegTabs")
    s.items = ["Recommended", "Browse", "Collections"]
    labels = t_r1k_find(s, "labels")
    cursor = t_r1k_find(s, "cursor")
    band = t_r1k_find(s, "band")
    t_eq(t_r1k_key(s, "right"), false, "unfocused: Right not used")
    t_eq(s.cursorIndex, 0, "unfocused: cursor stays")
    s.focused = true
    t_eq(t_r1k_key(s, "left"), false, "Left at the first: left to the parent")
    t_eq(t_r1k_key(s, "right"), true, "Right used")
    t_eq(s.cursorIndex, 1, "cursor on Browse")
    t_eq(cursor.translation[0], band.translation[0] + band.width + 8, "the white capsule on the second tab")
    t_eq(labels.getChild(1).color, "0x000000FF", "Browse: black label")
    t_eq(t_r1k_key(s, "right"), true, "Right again")
    t_eq(t_r1k_key(s, "right"), false, "Right at the last: left to the parent")
    t_eq(s.cursorIndex, 2, "cursor stays on the last")
    t_eq(t_r1k_key(s, "left"), true, "Left used")
    t_eq(s.cursorIndex, 1, "back on Browse")
    s.pressed = false
    t_eq(t_r1k_key(s, "OK"), true, "OK used")
    t_eq(s.index, 1, "OK selects the cursor tab")
    t_eq(s.pressed, true, "OK fires pressed")
    t_eq(band.translation[0], cursor.translation[0], "the selected band moves to it")
    t_eq(t_r1k_key(s, "up"), false, "Up: the parent's")
    e = createObject("roSGNode", "UiSegTabs")
    e.focused = true
    e.pressed = false
    t_eq(t_r1k_key(e, "OK"), false, "no tabs: OK not used")
    t_eq(e.pressed, false, "no tabs: no pressed")
    t_eq(t_r1k_key(e, "right"), false, "no tabs: Right not used")
end sub

sub t_r1k_settings()
    v = createObject("roSGNode", "UiSettingsRow")
    v.label = "Audio Language"
    v.value = "English"
    v.pressed = false
    t_eq(t_r1k_key(v, "OK"), false, "unfocused row: OK not used")
    v.focused = true
    t_eq(t_r1k_key(v, "OK"), true, "value row: OK used")
    t_eq(v.pressed, true, "value row: pressed")
    t_eq(v.on, false, "value row: nothing flips")
    t_eq(t_r1k_key(v, "down"), false, "Down: the parent's list")
    tg = createObject("roSGNode", "UiSettingsRow")
    tg.kind = "toggle"
    tg.label = "Dim Watched"
    tg.focused = true
    t_eq(t_r1k_key(tg, "OK"), true, "toggle row: OK used")
    t_eq(tg.on, true, "toggle row: flips on")
    sw = t_r1k_find(tg, "sw")
    t_eq(sw.on, true, "the switch shows it")
    t_eq(t_r1k_find(sw, "track").blendColor, "0x000000FF", "on, on the white row")
    t_eq(t_r1k_key(tg, "OK"), true, "OK again")
    t_eq(tg.on, false, "flips off")
end sub

function t_r1k_item(g as object, name as string, state as string) as object
    names = UiKit_galleryComponents()
    states = UiKit_galleryStates(name)
    items = t_r1k_find(g, "items")
    for r = 0 to names.count() - 1
        if names[r] = name
            for s = 0 to states.count() - 1
                if states[s] = state then return items.getChild(r).getChild(s + 1)
            end for
        end if
    end for
    return invalid
end function

sub t_r1k_gallery()
    g = createObject("roSGNode", "UiGallery")
    p = t_r1k_item(g, "UiPill", "focus")
    p.pressed = false
    t_eq(t_r1k_key(p, "OK"), true, "gallery pill focus: OK used")
    t_eq(p.pressed, true, "gallery pill focus: pressed")
    for each st in ["disabled", "circle disabled"]
        d = t_r1k_item(g, "UiPill", st)
        d.focused = true
        d.pressed = false
        t_eq(t_r1k_key(d, "OK"), false, "gallery pill " + st + ": OK not used, even focused")
        t_eq(d.pressed, false, "gallery pill " + st + ": no pressed")
    end for
    r = t_r1k_item(g, "UiPill", "rest")
    t_eq(t_r1k_key(r, "OK"), false, "gallery pill rest: not focused, OK not used")
    tb = t_r1k_item(g, "UiTab", "focus")
    tb.pressed = false
    t_eq(t_r1k_key(tb, "OK"), true, "gallery tab focus: OK used")
    t_eq(tb.pressed, true, "gallery tab focus: pressed")
    s = t_r1k_item(g, "UiSegTabs", "focus")
    t_eq(s.cursorIndex, 1, "gallery seg focus: cursor on Browse")
    t_eq(t_r1k_key(s, "right"), true, "gallery seg: Right")
    t_eq(s.cursorIndex, 2, "gallery seg: Collections")
    t_eq(t_r1k_key(s, "right"), false, "gallery seg: Right at the end")
    t_eq(t_r1k_key(s, "left"), true, "gallery seg: Left")
    t_eq(t_r1k_key(s, "OK"), true, "gallery seg: OK")
    t_eq(s.index, 1, "gallery seg: Browse selected")
    t_eq(t_r1k_key(t_r1k_item(g, "UiSegTabs", "rest"), "right"), false, "gallery seg rest: not focused")
    row = t_r1k_item(g, "UiSettingsRow", "toggle on focus")
    t_eq(t_r1k_key(row, "OK"), true, "gallery toggle row: OK")
    t_eq(row.on, false, "gallery toggle row: flips off")
    t_eq(t_r1k_find(t_r1k_find(row, "sw"), "knob").translation, [5, 5], "the knob moves left")
    t_eq(t_r1k_key(t_r1k_item(g, "UiSettingsRow", "value"), "OK"), false, "gallery value row rest: not focused")
end sub
