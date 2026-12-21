' (v1.10.4 AP-6) Library paging when the rating limit hides every title of a page, run by
' tests/scripts/v1104-components.test.js: onPage, realCount, pageMore and onErrorChosen from
' build/staging/components/library/LibraryScreen.brs; the page around them is stubbed here. loadPage records each
' request (StartIndex), showEmpty each empty panel.
sub Main()
    t_begin("library-paging")
    t_case("hidden_first_page_pages_on")
    t_lp_pages_on()
    t_case("auto_paging_capped_then_keep_looking")
    t_lp_capped()
    t_case("hidden_to_the_end_shows_empty")
    t_lp_to_the_end()
    t_case("empty_library_unchanged")
    t_lp_empty()
    t_case("new_load_restarts_the_count")
    t_lp_new_load()
    t_case("visible_first_page_unchanged")
    t_lp_visible()
    t_lp_page()
    e = t_lp_answer(0, 0, 36, 0)
    e.d.unknownTotal = true
    e.d.pageKey = "same"
    onPage(e)
    t_eq(t_lp_loads(), "36", "unknown total continues by served")
    e.d.startIndex = 36
    onPage(e)
    t_eq(t_lp_loads(), "36", "repeated page stops")
    t_end()
end sub

' ---- the page around the extracted subs
function t_lp_true() as boolean
    return true
end function

sub t_lp_focus(isOn as boolean)
end sub

sub t_lp_page()
    m.loads = []
    m.panels = []
    m.gen = 1
    m.total = 0
    m.nextStart = 0
    m.loading = true
    m.autoPaged = 0
    m.phCount = 0
    m.keepIndex = -1
    m.restoring = false
    m.lastFocus = 0
    m.inBar = false
    ' (review19 PR5) the Browse grid's view, the tabs without the remote
    m.view = "grid"
    m.shelvesState = ""
    m.inSeg = false
    m.tab = "all"
    m.show = "all"
    m.genre = ""
    m.letter = ""
    m.skeleton = { active: true }
    m.status = { visible: true, text: "" }
    m.top = { visible: true, isInFocusChain: t_lp_true, library: { collectionType: "movies" } }
    m.grid = { content: createObject("roSGNode", "ContentNode"), itemFocused: 0, jumpToItem: -1, setFocus: t_lp_focus }
end sub

sub loadPage(startIndex as integer, limit as integer)
    m.loading = true
    m.loads.push(startIndex)
end sub

sub showEmpty(title as string, detail as string, buttons as object)
    ids = []
    for each b in buttons
        ids.push(b.id)
    end for
    m.panels.push({ title: title, buttons: ids.join(",") })
end sub

sub hidePanel()
end sub

sub updateInfo()
end sub

' (review19 PR5) the alphabet rail follows the page; not under test here
sub paintRail()
end sub

function kindNoun() as string
    return "movies"
end function

function feed() as string
    return ""
end function

function userFiltered() as boolean
    return false
end function

sub reload()
    m.loads.push("reload")
end sub

' The answer to the page at startIndex: served titles from the server, visible of them kept
function t_lp_answer(startIndex as integer, total as integer, served as integer, visible as integer) as object
    holder = createObject("roSGNode", "ContentNode")
    for i = 1 to visible
        c = holder.createChild("ContentNode")
        c.addFields({ itemId: "i" + (startIndex + i).toStr() })
    end for
    d = { nodes: holder, total: total, served: served, startIndex: startIndex, gen: m.gen, kind: "poster" }
    return { d: d, getData: function() as object
        return m.d
    end function }
end function

function t_lp_choose(id as string) as object
    return { d: { id: id }, getData: function() as object
        return m.d
    end function }
end function

function t_lp_loads() as string
    out = []
    for each l in m.loads
        out.push(Util_toText(l))
    end for
    return out.join(",")
end function

' ---- cases
sub t_lp_pages_on()
    t_lp_page()
    ' a kids profile: the first 36 of 100 are all above its limit
    onPage(t_lp_answer(0, 100, 36, 0))
    t_eq(t_lp_loads(), "36", "the next page asked for at the server offset 36")
    t_eq(m.panels.count(), 0, "no empty panel")
    t_eq(m.skeleton.active, true, "still loading")
    t_eq(m.autoPaged, 1, "one page in a row")
    onErrorChosen(t_lp_choose("retryPage"))
    t_eq(t_lp_loads(), "36,36", "retry stays at the failed server offset")
    onPage(t_lp_answer(36, 100, 64, 2))
    t_eq(m.grid.content.getChildCount(), 2, "the 2 visible titles shown")
    t_eq(m.panels.count(), 0, "still no empty panel")
    t_eq(t_lp_loads(), "36,36", "the end reached: nothing more")
end sub

sub t_lp_capped()
    t_lp_page()
    onPage(t_lp_answer(0, 1000, 36, 0))
    onPage(t_lp_answer(36, 1000, 96, 0))
    onPage(t_lp_answer(132, 1000, 96, 0))
    t_eq(t_lp_loads(), "36,132,228", "3 pages on their own")
    onPage(t_lp_answer(228, 1000, 96, 0))
    t_eq(t_lp_loads(), "36,132,228", "then it stops (autoPageMax)")
    t_eq(m.panels.count(), 1, "a panel")
    if m.panels.count() = 1
        t_eq(m.panels[0].title, "Nothing to show yet", "not the empty-library panel")
        t_eq(m.panels[0].buttons, "more,retry", "Keep Looking first")
    end if
    onErrorChosen(t_lp_choose("more"))
    t_eq(t_lp_loads(), "36,132,228,324", "Keep Looking: the next page")
    onPage(t_lp_answer(324, 1000, 96, 0))
    t_eq(t_lp_loads(), "36,132,228,324,420", "and up to 3 more on their own")
end sub

sub t_lp_to_the_end()
    t_lp_page()
    onPage(t_lp_answer(0, 50, 36, 0))
    onPage(t_lp_answer(36, 50, 14, 0))
    t_eq(t_lp_loads(), "36", "the server total reached: no more requests")
    t_eq(m.panels.count(), 1, "the empty panel")
    if m.panels.count() = 1 then t_eq(m.panels[0].title, "Nothing here yet", "the usual one")
end sub

sub t_lp_empty()
    t_lp_page()
    onPage(t_lp_answer(0, 0, 0, 0))
    t_eq(t_lp_loads(), "", "no request")
    t_eq(m.panels.count(), 1, "the empty panel")
    if m.panels.count() = 1 then t_eq(m.panels[0].buttons, "retry", "Try Again")
end sub

sub t_lp_new_load()
    t_lp_page()
    m.autoPaged = 3
    ' (a new sort / filter: its first page starts a new count)
    onPage(t_lp_answer(0, 500, 36, 0))
    t_eq(t_lp_loads(), "36", "pages on again")
end sub

sub t_lp_visible()
    t_lp_page()
    onPage(t_lp_answer(0, 100, 36, 30))
    t_eq(m.grid.content.getChildCount(), 30, "30 shown")
    t_eq(m.panels.count(), 0, "no panel")
    ' (focus on the first card, 30 loaded: within 8 rows of the end, so the usual next page)
    t_eq(t_lp_loads(), "36", "the usual pageMore")
    t_eq(m.autoPaged, 0, "not an automatic page")
    m.top.visible = false
    root = m.grid.content
    root.picturesHidden = true
    onPage(t_lp_answer(36, 100, 36, 36))
    t_ok(root.isSameNode(m.grid.content), "late page appends to covered grid")
    t_eq(root.getChildCount(), 66, "late cards retained")
    t_ok(root.picturesHidden, "append remains covered")
    onPage(t_lp_answer(0, 100, 36, 12))
    t_ok(not root.isSameNode(m.grid.content), "refresh replaces old root")
    t_ok(m.grid.content.picturesHidden, "replacement covered before warning")
    t_eq(m.grid.content.getChildCount(), 12, "replacement retained")
end sub
