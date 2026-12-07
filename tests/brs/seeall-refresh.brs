' (v1.10.4 UX-2) See All back after playback / a change, run by tests/scripts/v1104-components.test.js:
' onFocusChanged, reload, refreshPage, onPage, onError and pageMore from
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
    m.top = { stale: true, preset: { kind: "recent" }, info: { text: "" }, scene: m.scene, isInFocusChain: t_sr_true, hasFocus: t_sr_false, findNode: t_sr_find, getScene: t_sr_scene }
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
    task.addFields({ gen: d.gen })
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
