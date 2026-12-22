' (v1.10.4 UX-2) See All back after playback / a change, run by tests/scripts/v1104-components.test.js:
' onFocusChanged, reload, refreshPage, onPage, keptCard, onError, pageMore and focusedId from
' build/staging/components/seeall/SeeAllScreen.brs; the page around them is stubbed here. loadPage records each
' request as "start:limit".
sub Main()
    t_begin("seeall-refresh")
    t_case("card_120_restored")
    t_sr_card120()
    t_case("far_card_in_pages_list_kept_meanwhile")
    t_sr_far()
    t_case("near_top_one_first_page")
    t_sr_near()
    t_case("first_open_unchanged")
    t_sr_open()
    t_case("unpaged_list_one_request")
    t_sr_unpaged()
    t_case("failed_page_keeps_the_list")
    t_sr_failed()
    t_case("reorder_ahead_of_card_120")
    t_sr_reorder()
    t_case("focused_title_gone_same_place")
    t_sr_gone()
    t_case("paging_goes_on_after_a_failed_reload")
    t_sr_failed_paging()
    t_case("first_card_moved_to_1")
    t_sr_first_moved()
    t_case("no_focus_no_restore")
    t_sr_no_focus()
    t_case("filtered_and_released")
    t_sr_page(0, 0)
    reload()
    for i = 0 to 3
        e = t_sr_answer(i, 0, 0, true)
        e.d.served = 1
        e.d.pageIds = ["hidden" + i.toStr()]
        e.d.unknownTotal = true
        onPage(e)
    end for
    t_eq(m.loads.count(), 4, "three automatic follow-ups")
    t_eq(m.grid.content.getChildCount(), 0, "no hidden cards")
    onErrorChosen(t_sr_ev({id:"retry", gen:m.gen}))
    t_eq(m.loads.peek(), "4:96", "retry continues")
    e = t_sr_answer(4, 0, 1, true)
    e.d.pageIds = ["i5"]
    e.d.unknownTotal = true
    onPage(e)
    t_eq(m.grid.content.getChildCount(), 1, "later allowed card")
    e = t_sr_answer(5, 0, 1, true)
    e.d.pageIds = ["i5"]
    e.d.unknownTotal = true
    e.d.nodes.getChild(0).itemId = "i5"
    onPage(e)
    t_eq(m.grid.content.getChildCount(), 1, "repeat dropped")
    t_ok(m.nextStart >= m.total, "repeat stops")
    t_sr_page(0, 0)
    reload()
    late = t_sr_answer(0, 900, 1, true)
    m.top.released = true
    onPage(late)
    t_eq(m.loads.count(), 1, "no follow-up after pop")
    t_eq(m.grid.content.getChildCount(), 0, "late cards dropped")
    t_end()
end sub

' ---- the page around the extracted subs
function t_sr_true() as boolean
    return true
end function

function t_sr_false() as boolean
    return false
end function

sub t_sr_focus(isOn as boolean)
end sub

function t_sr_find(id as string) as object
    return m.info
end function

function t_sr_scene() as object
    return m.scene
end function

function t_sr_has(name as string) as boolean
    return name = "toast"
end function

sub t_sr_page(focused as integer, oldCards as integer)
    m.loads = []
    m.gen = 1
    m.total = 0
    m.nextStart = 0
    m.paged = true
    m.loading = false
    m.keepIndex = -1
    m.refreshHold = invalid
    m.refreshNext = 0
    m.refreshTotal = 0
    m.cols = 7
    m.scene = { hasField: t_sr_has, toast: invalid }
    m.skeleton = { active: false }
    m.status = { visible: false }
    m.errorPanel = { visible: false }
    m.top = { visible: true, stale: true, preset: { kind: "recent" }, info: { text: "" }, scene: m.scene, isInFocusChain: t_sr_true, hasFocus: t_sr_false, findNode: t_sr_find, getScene: t_sr_scene }
    old = createObject("roSGNode", "ContentNode")
    for i = 1 to oldCards
        c = old.createChild("ContentNode")
        c.addFields({ itemId: "old" + i.toStr() })
    end for
    m.grid = { content: old, itemFocused: focused, jumpToItem: -1, setFocus: t_sr_focus }
end sub

sub loadPage(startIndex as integer, limit as integer)
    m.loading = true
    m.loads.push(startIndex.toStr() + ":" + limit.toStr())
end sub

sub showPanel(text as string, icon as string, buttons as object)
end sub

sub hidePanel()
end sub

sub onFocused()
end sub

function t_sr_ev(d as object) as object
    task = createObject("roSGNode", "ContentNode")
    task.addFields({ gen: d.gen, result: {}, error: "" })
    m.task = task
    return { d: d, n: task, getData: function() as object
        return m.d
    end function, getRoSGNode: function() as object
        return m.n
    end function }
end function

function t_sr_answer(startIndex as integer, total as integer, served as integer, paged as boolean) as object
    holder = createObject("roSGNode", "ContentNode")
    for i = 1 to served
        c = holder.createChild("ContentNode")
        c.addFields({ itemId: "i" + (startIndex + i).toStr() })
    end for
    return t_sr_ev({ nodes: holder, total: total, served: served, startIndex: startIndex, gen: m.gen, paged: paged })
end function

' Answers the reload's requests in order as the server would, until it is over
sub t_sr_serve(total as integer)
    done = 0
    while done < m.loads.count() and done < 40
        parts = m.loads[done].split(":")
        start = parts[0].toInt()
        n = parts[1].toInt()
        if start + n > total then n = total - start
        if n < 0 then n = 0
        onPage(t_sr_answer(start, total, n, true))
        done = done + 1
        if m.refreshHold = invalid then exit while
    end while
end sub

' ---- cases
sub t_sr_card120()
    ' the review's repro: Recently Added → See All, card 120, play / mark watched, Back
    t_sr_page(120, 228)
    onFocusChanged()
    t_eq(m.top.stale, false, "stale handled")
    t_eq(m.loads[0], "0:228", "one request reaching card 120's screen (was 0:36)")
    t_sr_serve(500)
    t_eq(m.grid.content.getChildCount(), 228, "228 cards")
    t_eq(m.grid.jumpToItem, 120, "back on card 120 (was 35)")
    t_eq(m.nextStart, 228, "paging goes on from there")
    t_eq(m.top.info.text, "500 titles", "the count")
end sub

sub t_sr_far()
    t_sr_page(600, 700)
    onFocusChanged()
    t_eq(m.loads[0], "0:420", "the first request at most restoreCap")
    onPage(t_sr_answer(0, 2000, 420, true))
    t_eq(m.grid.content.getChildCount(), 700, "the list on screen stays meanwhile")
    t_eq(m.grid.content.getChild(0).itemId, "old1", "old cards")
    t_eq(m.loads.count(), 2, "the next page")
    if m.loads.count() = 2 then t_eq(m.loads[1], "420:96", "96 from the server offset")
    onPage(t_sr_answer(420, 2000, 96, true))
    onPage(t_sr_answer(516, 2000, 96, true))
    t_eq(m.grid.content.getChild(0).itemId, "old1", "still the old cards at 612 of the 616 needed")
    onPage(t_sr_answer(612, 2000, 96, true))
    t_eq(m.loads.count(), 4, "until card 600's screen is in (616 cards)")
    t_eq(m.grid.jumpToItem, 600, "back on card 600")
    t_eq(m.grid.content.getChildCount(), 708, "every page shown together")
    t_eq(m.grid.content.getChild(0).itemId, "i1", "the new cards")
    t_ok(m.refreshHold = invalid, "the reload is over")
end sub

sub t_sr_near()
    t_sr_page(10, 36)
    onFocusChanged()
    t_eq(m.loads[0], "0:36", "the first page")
    onPage(t_sr_answer(0, 100, 36, true))
    t_eq(m.grid.jumpToItem, 10, "back on card 10")
    t_ok(m.refreshHold = invalid, "done in one request")
end sub

sub t_sr_open()
    t_sr_page(0, 0)
    m.top.stale = false
    reload()
    t_eq(m.loads[0], "0:36", "the first page")
    t_ok(m.refreshHold = invalid, "no reload hold")
    onPage(t_sr_answer(0, 100, 36, true))
    t_eq(m.grid.content.getChildCount(), 36, "shown at once")
    t_eq(m.grid.jumpToItem, -1, "no jump")
end sub

sub t_sr_unpaged()
    ' (a Random library row: one request of up to 100, whatever the Limit)
    t_sr_page(80, 100)
    onFocusChanged()
    onPage(t_sr_answer(0, 100, 100, false))
    t_eq(m.loads.count(), 1, "no second request")
    t_eq(m.grid.jumpToItem, 80, "back on card 80")
end sub

sub t_sr_failed()
    t_sr_page(600, 700)
    onFocusChanged()
    onPage(t_sr_answer(0, 2000, 420, true))
    failed = t_sr_ev({ gen: m.gen })
    failed.d = "Timed out."
    onError(failed)
    t_ok(m.refreshHold = invalid, "the reload dropped")
    t_eq(m.grid.content.getChildCount(), 700, "the list on screen kept")
    t_eq(m.grid.content.getChild(0).itemId, "old1", "old cards")
    t_ok(Util_isAA(m.scene.toast), "the usual failure toast")
end sub

' ---- (round 2) back on the same title, by id

' The list on screen: ids "i1".."i<n>" (as the server's first answers), focus on card focused
sub t_sr_pageIds(focused as integer, n as integer)
    t_sr_page(focused, n)
    for i = 0 to n - 1
        m.grid.content.getChild(i).itemId = "i" + (i + 1).toStr()
    end for
end sub

' Answers the reload's requests from the ids of the list on the server now, until it is over
sub t_sr_serveIds(ids as object)
    done = 0
    while done < m.loads.count() and done < 40
        parts = m.loads[done].split(":")
        start = parts[0].toInt()
        n = parts[1].toInt()
        holder = createObject("roSGNode", "ContentNode")
        served = 0
        for i = start to start + n - 1
            if i < ids.count()
                c = holder.createChild("ContentNode")
                c.addFields({ itemId: ids[i] })
                served = served + 1
            end if
        end for
        onPage(t_sr_ev({ nodes: holder, total: ids.count(), served: served, startIndex: start, gen: m.gen, paged: true }))
        done = done + 1
        if m.refreshHold = invalid then exit while
    end while
end sub

function t_sr_ids(n as integer) as object
    out = []
    for i = 1 to n
        out.push("i" + i.toStr())
    end for
    return out
end function

sub t_sr_reorder()
    ' card 120 is "i121"; two titles added ahead of it meanwhile
    t_sr_pageIds(120, 228)
    ids = ["n1", "n2"]
    ids.append(t_sr_ids(498))
    onFocusChanged()
    t_sr_serveIds(ids)
    t_eq(m.grid.content.getChild(122).itemId, "i121", "(the title now at 122)")
    t_eq(m.grid.jumpToItem, 122, "back on the same title, not on card 120")
    ' and one gone ahead of it
    t_sr_pageIds(120, 228)
    ids = t_sr_ids(500)
    ids.delete(3)
    onFocusChanged()
    t_sr_serveIds(ids)
    t_eq(m.grid.jumpToItem, 119, "the same title, one place up")
end sub

sub t_sr_gone()
    ' the focused title itself left the list (watched, out of Continue Watching): the same place
    t_sr_pageIds(120, 228)
    ids = t_sr_ids(500)
    ids.delete(120)
    onFocusChanged()
    t_sr_serveIds(ids)
    t_eq(m.grid.jumpToItem, 120, "card 120 (the next title)")
    t_eq(m.grid.content.getChild(120).itemId, "i122", "(i122 there now)")
end sub

sub t_sr_failed_paging()
    ' 700 of 2000 on screen; the reload's second page fails: the list and its paging stay
    t_sr_page(600, 700)
    m.total = 2000
    m.nextStart = 700
    onFocusChanged()
    onPage(t_sr_answer(0, 2000, 420, true))
    failed = t_sr_ev({ gen: m.gen })
    failed.d = "Timed out."
    onError(failed)
    t_eq(m.grid.content.getChild(0).itemId, "old1", "the old cards")
    t_eq(m.total, 2000, "their total")
    t_eq(m.nextStart, 700, "and where their paging was")
    ' (scrolling near the end of the 700: the next page of the list on screen)
    m.grid.itemFocused = 695
    pageMore(700)
    t_eq(m.loads[m.loads.count() - 1], "700:" + SeeAll_nextPage().toStr(), "paging goes on")
end sub

' ---- (round 3) the first card is a card to come back on too; -1 is none

sub t_sr_first_moved()
    ' card 0 is "i1"; a title added ahead of it meanwhile (Continue Watching after another title was played)
    t_sr_pageIds(0, 36)
    ids = ["n1"]
    ids.append(t_sr_ids(99))
    onFocusChanged()
    t_sr_serveIds(ids)
    t_eq(m.grid.content.getChild(1).itemId, "i1", "(the title now at 1)")
    t_eq(m.grid.jumpToItem, 1, "back on the same title at card 1, not on card 0")
    t_eq(m.keepIndex, -1, "nothing more to come back on")
end sub

sub t_sr_no_focus()
    ' a stale list without a focused card (-1): reloaded, no jump
    t_sr_page(-1, 0)
    onFocusChanged()
    t_eq(m.keepIndex, -1, "nothing to come back on")
    onPage(t_sr_answer(0, 100, 36, true))
    t_eq(m.grid.content.getChildCount(), 36, "the list shown")
    t_eq(m.grid.jumpToItem, -1, "no jump")
end sub
