' The library's two panels as drawn: real FilterPanel and DetailsMenu nodes (the deployed components), run by
' tests/scripts/browse-look.test.js. Filters: centred, 680 wide, title 34, rows 56 px apart, a long choice list
' scrolling inside 680 px. Sort: rows 57 px apart. The details page's and other menus keep their own rows.
sub Main()
    t_begin("library-panels")
    t_case("filter_panel_centred_with_its_title_and_rows")
    t_lp_filter()
    t_case("filter_choices_scroll_inside_the_panel")
    t_lp_choices()
    t_case("filter_section_and_clear_row")
    t_lp_sections()
    t_case("sort_panel_rows")
    t_lp_sort()
    t_case("other_menus_unchanged")
    t_lp_others()
    t_end()
end sub

function t_lp_rows() as object
    letters = []
    for i = 0 to 27
        letters.push({ id: "l" + i.toStr(), label: "Letter " + i.toStr() })
    end for
    return [
        { id: "hfilter", kind: "head", label: "Filter" }
        { id: "show", kind: "value", label: "Show", value: "All", choices: [{ id: "all", label: "All" }, { id: "watched", label: "Watched" }], current: "all" }
        { id: "letter", kind: "value", label: "Letter", value: "All", choices: letters, current: "l0" }
        { id: "hcoll", kind: "head", label: "Collections" }
        { id: "group", kind: "toggle", label: "Group Into Collections", value: "Off" }
        { id: "clear", kind: "action", label: "Clear All Filters", dimmed: true }
    ]
end function

function t_lp_panel(focusId = "show" as string) as object
    p = createObject("roSGNode", "FilterPanel")
    p.focusId = focusId
    p.rows = t_lp_rows()
    return p
end function

' { x, y, w, h, rows } of a FilterPanel (rows: the drawn nodes)
function t_lp_place(p as object) as object
    g = p.getChild(1)
    return { x: g.translation[0], y: g.translation[1], w: g.getChild(0).width, h: g.getChild(0).height, rows: g.getChild(1) }
end function

sub t_lp_centred(a as object, what as string)
    t_eq(a.w, 680, what + ": 680 wide")
    t_eq(a.x, 620, what + ": centred across")
    t_ok(Abs(a.y * 2 + a.h - 1080) <= 1, what + ": centred down")
    t_ok(a.h <= 680, what + ": at most 680 high (" + a.h.toStr() + ")")
end sub

sub t_lp_filter()
    a = t_lp_place(t_lp_panel())
    t_lp_centred(a, "rows")
    head = a.rows.getChild(0)
    t_eq(head.text, "Filter", "its title as written")
    t_eq([head.font.uri, head.font.size], [Theme_monoFontUri("semibold"), 34], "Inter SemiBold 34")
    show = a.rows.getChild(1)
    letter = a.rows.getChild(2)
    t_eq(letter.translation[1] - show.translation[1], 56, "rows 56 px apart")
    fill = show.getChild(0)
    t_eq([fill.uri, fill.height, fill.width], [UiKit_capsule(52, "focus"), 52, 652], "the focused row's white capsule")
    t_eq(show.getChild(1).color, Theme_mono().chrome.onFocus, "with dark text")
    t_eq(letter.getChild(0).font.uri, Theme_monoFontUri("medium"), "rows in Inter Medium")
end sub

sub t_lp_choices()
    p = t_lp_panel("letter")
    p.callFunc("okRows")
    a = t_lp_place(p)
    t_lp_centred(a, "choices")
    head = a.rows.getChild(0)
    t_eq([head.text, head.font.size], ["Letter", 34], "the row's name as the title")
    n = a.rows.getChildCount() - 1
    t_eq(n, 9, "nine choices at once")
    last = a.rows.getChild(n)
    t_ok(last.translation[1] + 56 <= a.h, "the last one inside")
    t_eq(p.getChild(1).getChild(3).visible, true, "more below")
end sub

sub t_lp_sections()
    a = t_lp_place(t_lp_panel())
    coll = a.rows.getChild(3)
    t_eq([coll.text, coll.font.size], ["COLLECTIONS", 20], "a later section keeps its small heading")
    group = a.rows.getChild(4)
    clear = a.rows.getChild(5)
    t_eq(clear.translation[1] - group.translation[1], 56 + 16, "Clear All Filters a little apart")
    t_ok(clear.translation[1] + 56 <= a.h, "and inside the panel")
end sub

function t_lp_menu(look as string, width as integer) as object
    d = createObject("roSGNode", "DetailsMenu")
    d.look = look
    d.caption = "Sort by"
    d.panelWidth = width
    d.selectedId = "added"
    d.anchor = [240, 308]
    d.options = [{ id: "name", label: "Name", checked: true }, { id: "added", label: "Date Added" }, { id: "year", label: "Year" }]
    return d
end function

sub t_lp_sort()
    g = t_lp_menu("library", 460).getChild(0)
    t_eq(g.translation, [240, 308], "under its button")
    t_eq(g.getChild(0).width, 460, "460 wide")
    t_eq(g.getChild(0).blendColor, Theme_mono().surfaceRaised, "the raised surface")
    rows = g.getChild(3)
    t_eq([rows.getChild(0).translation[1], rows.getChild(1).translation[1], rows.getChild(2).translation[1]], [0, 57, 114], "rows 57 px apart")
    fill = rows.getChild(1).getChild(0)
    t_eq([fill.uri, fill.height], [UiKit_capsule(52, "focus"), 52], "the focused row's white capsule")
    t_eq(rows.getChild(1).getChild(1).color, Theme_mono().chrome.onFocus, "with dark text")
    t_eq(rows.getChild(0).getChild(0).font.uri, Theme_monoFontUri("medium"), "Inter")
    t_eq(rows.getChild(0).getChild(1).uri, "pkg:/images/ui/icon_check_28.png", "the current sort checked")
end sub

sub t_lp_others()
    mono = t_lp_menu("mono", 560).getChild(0).getChild(3)
    t_eq(mono.getChild(1).translation[1], 60, "the details page's menu: 60")
    t_eq(mono.getChild(1).getChild(0).uri, UiKit_capsule(56, "focus"), "its 56 px capsule")
    flat = t_lp_menu("", 560).getChild(0).getChild(3)
    t_eq(flat.getChild(1).translation[1], 62, "Items without Poster's menu: 62")
end sub
