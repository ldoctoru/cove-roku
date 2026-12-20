' (v1.10.4 UX-1) Library refresh after playback / a change, run by tests/scripts/v1104-components.test.js:
' onRefresh, refreshPage, onPage, onError, realCount, removePlaceholders and pageMore from build/staging/components/library/LibraryScreen.brs;
' the page around them is stubbed here. loadPage records each request as "start:limit".
sub Main()
    t_begin("library-refresh")
    t_case("far_focus_reloaded_in_pages")
    t_lr_far()
    t_case("near_focus_one_request")
    t_lr_near()
    t_case("capped_far_focus_lands_near")
    t_lr_capped()
    t_case("hidden_titles_counted_as_shown")
    t_lr_hidden()
    t_case("failed_page_keeps_the_grid")
    t_lr_failed()
    t_end()
end sub

' ---- the page around the extracted subs
function t_lr_true() as boolean
    return true
end function

sub t_lr_focus(isOn as boolean)
end sub

function t_lr_scene() as object
    return m.scene
end function

function t_lr_has(name as string) as boolean
    return name = "toast"
end function

sub t_lr_page(focused as integer, oldCards as integer)
    m.loads = []
    m.gen = 1
    m.total = 0
    m.nextStart = 0
    m.loading = false
    m.autoPaged = 0
    m.phCount = 0
    m.keepIndex = -1
    m.restoring = false
    m.refreshHold = invalid
    m.refreshNext = 0
    m.refreshTotal = 0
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
    m.scene = { hasField: t_lr_has, toast: invalid }
    m.skeleton = { active: false }
    m.status = { visible: false, text: "" }
    m.top = { visible: true, scene: m.scene, isInFocusChain: t_lr_true, getScene: t_lr_scene, library: { collectionType: "movies" }, server: { userId: "u" } }
    old = createObject("roSGNode", "ContentNode")
    for i = 1 to oldCards
        c = old.createChild("ContentNode")
        c.addFields({ itemId: "old" + i.toStr() })
    end for
    m.grid = { content: old, itemFocused: focused, jumpToItem: -1, setFocus: t_lr_focus }
end sub

sub loadPage(startIndex as integer, limit as integer)
    m.loading = true
    m.loads.push(startIndex.toStr() + ":" + limit.toStr())
end sub

sub addPlaceholders()
end sub

sub showEmpty(title as string, detail as string, buttons as object)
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

function restoredIndex(count as integer) as integer
    return -1
end function

' The answer to the page at startIndex: served titles from the server, visible of them kept
function t_lr_answer(startIndex as integer, total as integer, served as integer, visible as integer) as object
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

' Answers every request of the refresh as the server would (visible of each 100 served kept), until it is over
' (a normal page asked for after it is left unanswered)
sub t_lr_serve(total as integer, visiblePer100 as integer, answered as integer)
    done = answered
    while done < m.loads.count() and done < 40 and m.refreshHold <> invalid
        parts = m.loads[done].split(":")
        start = parts[0].toInt()
        n = parts[1].toInt()
        if start + n > total then n = total - start
        if n < 0 then n = 0
        onPage(t_lr_answer(start, total, n, Int(n * visiblePer100 / 100)))
        done = done + 1
    end while
end sub

function t_lr_maxLimit() as integer
    most = 0
    for each l in m.loads
        n = l.split(":")[1].toInt()
        if n > most then most = n
    end for
    return most
end function

' ---- cases
sub t_lr_far()
    t_lr_page(1500, 1600)
    onRefresh()
    t_eq(m.loads[0], "0:420", "the first request at most restoreCap (was Limit=1560)")
    onPage(t_lr_answer(0, 2000, 420, 420))
    t_eq(m.loads.count(), 2, "the next page asked for")
    if m.loads.count() = 2 then t_eq(m.loads[1], "420:96", "96 from the server offset")
    t_eq(m.grid.content.getChildCount(), 1600, "the old grid stays on screen meanwhile")
    t_eq(m.grid.content.getChild(0).itemId, "old1", "old cards still shown")
    t_lr_serve(2000, 100, 1)
    t_eq(m.loads.count(), 13, "420 + 12 x 96 requests to reach card 1500's screen")
    t_eq(t_lr_maxLimit(), 420, "no request larger than 420")
    t_eq(m.loads[12], "1476:96", "the last page")
    t_eq(m.grid.content.getChildCount(), 1572, "every collected card shown at once")
    t_eq(m.grid.content.getChild(0).itemId, "i1", "the new cards")
    t_eq(m.grid.jumpToItem, 1500, "focus back on card 1500")
    t_eq(m.nextStart, 1572, "normal paging goes on from the server offset")
    t_eq(m.total, 2000, "the total")
    t_ok(m.refreshHold = invalid, "the refresh is over")
    t_ok(m.scene.toast = invalid, "no toast")
end sub

sub t_lr_near()
    t_lr_page(10, 40)
    onRefresh()
    t_eq(m.loads[0], "0:36", "one first page")
    onPage(t_lr_answer(0, 100, 36, 36))
    t_eq(m.grid.content.getChildCount(), 36, "shown")
    t_eq(m.grid.jumpToItem, 10, "focus kept")
    ' (then the usual next page, the focus being near the end)
    t_eq(m.loads.count(), 2, "the usual pageMore")
    if m.loads.count() = 2 then t_eq(m.loads[1], "36:96", "normal page")
    t_ok(m.refreshHold = invalid, "the refresh is over")
end sub

sub t_lr_capped()
    t_lr_page(3000, 3100)
    onRefresh()
    t_lr_serve(5000, 100, 0)
    t_eq(m.loads.count(), 18, "420 + 16 more pages, then the usual next page")
    if m.loads.count() = 18
        t_eq(m.loads[16], "1860:96", "stops at refreshCap")
        t_eq(m.loads[17], "1956:96", "the usual paging from there")
    end if
    t_eq(t_lr_maxLimit(), 420, "no request larger than 420")
    t_eq(m.grid.content.getChildCount(), 1956, "1,956 cards")
    t_eq(m.grid.jumpToItem, 1955, "the last loaded card")
    t_ok(Util_isAA(m.scene.toast), "Back near where you were")
    if Util_isAA(m.scene.toast) then t_eq(m.scene.toast.text, "Back near where you were", "toast text")
end sub

sub t_lr_hidden()
    ' a kids profile: half of each page hidden; focus on the 300th SHOWN card
    t_lr_page(300, 320)
    onRefresh()
    t_lr_serve(5000, 50, 0)
    t_eq(m.loads[0], "0:324", "first: restoreLimit for card 300")
    ' (review19 PR5) 5 across: card 300 of 354 shown is more than 8 rows (40 cards) from the end, so no next page yet
    t_eq(m.loads.count(), 5, "pages until 315 shown cards are in")
    if m.loads.count() = 5 then t_eq(m.loads[4], "612:96", "the refresh's last page")
    t_ok(not LibGrid_needsMore(300, 354, LibGrid_cols()), "the usual next page waits for the focus to near the end")
    t_eq(m.grid.content.getChildCount(), 354, "324 + 4 x 96 served, half shown")
    t_eq(m.grid.jumpToItem, 300, "focus kept")
    t_eq(m.nextStart, 708, "the server offset, not the shown count")
end sub

sub t_lr_failed()
    t_lr_page(800, 900)
    onRefresh()
    onPage(t_lr_answer(0, 2000, 420, 420))
    failed = createObject("roSGNode", "ContentNode")
    failed.addFields({ gen: m.gen })
    onError({ n: failed, getRoSGNode: function() as object
        return m.n
    end function, getData: function() as object
        return "Timed out."
    end function })
    t_ok(m.refreshHold = invalid, "the refresh dropped")
    t_eq(m.grid.content.getChildCount(), 900, "the old grid kept")
    t_eq(m.grid.content.getChild(0).itemId, "old1", "old cards")
    t_eq(m.keepIndex, -1, "no focus to restore")
    t_ok(Util_isAA(m.scene.toast), "the usual failure toast")
    ' (a late page of the dropped refresh changes nothing)
    late = t_lr_answer(420, 2000, 96, 96)
    m.gen = m.gen + 1
    onPage(late)
    t_eq(m.grid.content.getChildCount(), 900, "still the old grid")
end sub
