' (v1.10.4 AP-5) Live Home row updates, run by tests/scripts/v1104-components.test.js: onLiveRows, rowIndexById
' and rowIdsOf from build/staging/components/home/HomeScreen.brs and buildRows / tagRowId from
' components/tasks/HomeTask.brs; the page and the task around them are stubbed here. Two libraries with the same
' name give two "New in Movies" rows (row ids L1 and L2): a refresh of one must change only that row.
sub Main()
    t_begin("home-live-rows")
    t_case("built_rows_carry_row_id")
    t_hl_built_rows()
    t_case("same_title_first_row_refreshed_only")
    t_hl_first_only()
    t_case("same_title_second_row_refreshed_only")
    t_hl_second_only()
    t_case("same_title_emptied_row_removed_only")
    t_hl_emptied()
    t_case("missing_row_inserted_by_id")
    t_hl_insert()
    t_hl_home([t_hl_row("L1", "Movies", ["x"]), t_hl_row("L2", "Movies", ["b","x","c"])])
    m.rows.rowItemFocused = [1,1]
    onLiveRows(t_hl_answer([t_hl_row("L2", "Movies", ["a","b","x","c"])], ["L2"]))
    t_eq(m.rows.jumpToRowItem,[1,2],"insertion follows x in its original row")
    m.rows.rowItemFocused = [1,2]
    onLiveRows(t_hl_answer([], ["L2"]))
    t_eq(m.rows.jumpToRowItem,[0,0],"same item in surviving row")
    onLiveRows(t_hl_answer([], ["L1"]))
    t_ok(m.top.reload,"last row disappears")
    t_hl_home([t_hl_row("L2","Movies",["a","b","c","d","e","f","g","h","i","j"])])
    m.rows.rowItemFocused = [0,8]
    m.visits = { L2: {first:2,slot:6,item:"i",leading:"c"} }
    onLiveRows(t_hl_answer([t_hl_row("L2","Movies",["new","a","b","c","d","e","f","g","h","i","j"])],["L2"]))
    t_eq(m.rows.jumpToRowItem,[0,9],"moved selection")
    t_eq(m.visits.L2.first,3,"visible window follows insertion")
    t_eq(m.visits.L2.slot,6,"same slot")
    t_eq(m.visits.L2.leading,"c","same neighbor")
    t_end()
end sub

' ---- HomeTask around buildRows
sub addRow(root as object, title as string, list as object, isLandscape as boolean, preset = invalid as dynamic)
    if list.count() = 0 then return
    row = root.createChild("ContentNode")
    row.title = title
    for each id in list
        c = row.createChild("ContentNode")
        c.addFields({ itemId: id })
    end for
end sub

sub addUpcomingRow(root as object, list as object, preset = invalid as dynamic)
    addRow(root, "Upcoming", list, true)
end sub

sub addMyMediaRow(root as object, views as object)
    addRow(root, "My Media", views, false)
end sub

function t_hl_pending(rowId as string, title as string, list as object) as object
    return { title: title, list: list, landscape: false, upcoming: false, fetchLate: false, spec: invalid, preset: invalid, sectionKind: "", ms: 0, rowId: rowId }
end function

' ---- HomeScreen around onLiveRows
sub sizeRows(content as object)
end sub

function t_hl_same(other as dynamic) as boolean
    return other <> invalid and other.tid = m.tid
end function

function t_hl_row(rowId as string, title as string, ids as object) as object
    row = createObject("roSGNode", "ContentNode")
    row.title = title
    if rowId <> "" then row.addFields({ rowId: rowId })
    for each id in ids
        c = row.createChild("ContentNode")
        c.addFields({ itemId: id })
    end for
    return row
end function

' Home with Continue Watching, New in Movies (L1, library 1) and New in Movies (L2, library 2), focus on L2's card
sub t_hl_home(rows as object)
    content = createObject("roSGNode", "ContentNode")
    for each r in rows
        content.appendChild(r)
    end for
    m.top = { released: false, reload: false }
    m.state = "rows"
    m.rows = { content: content, rowItemFocused: [0, 0], jumpToRowItem: invalid }
    m.shownRows = [{ id: "resume", title: "Continue Watching" }, { id: "L1", title: "New in Movies" }, { id: "nextup", title: "Next Up" }, { id: "L2", title: "New in Movies" }]
end sub

' The task's answer: fresh rows (each with its rowId, as refetchRows tags them) and the ids that answered
function t_hl_answer(fresh as object, okIds as object) as object
    out = createObject("roSGNode", "ContentNode")
    for each r in fresh
        out.appendChild(r)
    end for
    task = { tid: "t1", liveRowIds: okIds, isSameNode: t_hl_same }
    m.liveRowsTask = { tid: "t1" }
    return { task: task, out: out, getRoSGNode: function() as object
        return m.task
    end function, getData: function() as object
        return m.out
    end function }
end function

function t_hl_ids(row as object) as string
    out = []
    for i = 0 to row.getChildCount() - 1
        out.push(row.getChild(i).itemId)
    end for
    return out.join(",")
end function

function t_hl_order(content as object) as string
    out = []
    for i = 0 to content.getChildCount() - 1
        r = content.getChild(i)
        id = ""
        if r.hasField("rowId") then id = r.rowId
        out.push(id + "=" + t_hl_ids(r))
    end for
    return out.join(" ")
end function

' ---- cases
sub t_hl_built_rows()
    m.srv = { id: "s1" }
    m.pendingRows = [t_hl_pending("resume", "Continue Watching", ["r1"]), t_hl_pending("nextup", "Next Up", []), t_hl_pending("L1", "New in Movies", ["a1"]), t_hl_pending("L2", "New in Movies", ["b1"]), t_hl_pending("", "Because You Watched X", ["x1"])]
    m.pendingRows[4].rowId = invalid
    root = createObject("roSGNode", "ContentNode")
    buildRows(root, false)
    t_eq(root.getChildCount(), 4, "4 rows (Next Up empty)")
    t_eq(root.getChild(0).rowId, "resume", "Continue Watching row id")
    t_eq(root.getChild(1).rowId, "L1", "first New in Movies: L1")
    t_eq(root.getChild(2).rowId, "L2", "second New in Movies: L2")
    t_ok(not root.getChild(3).hasField("rowId"), "a row without an id gets none")
    ' a row node that already has the field (refetchRows: the same node tagged again)
    row = t_hl_row("old", "x", [])
    tagRowId(row, { rowId: "L9" })
    t_eq(row.rowId, "L9", "tag replaced")
end sub

sub t_hl_first_only()
    t_hl_home([t_hl_row("resume", "Continue Watching", ["r1"]), t_hl_row("L1", "New in Movies", ["a1"]), t_hl_row("L2", "New in Movies", ["b1"])])
    m.rows.rowItemFocused = [2, 0]
    onLiveRows(t_hl_answer([t_hl_row("L1", "New in Movies", ["a2", "a1"])], ["L1"]))
    t_eq(t_hl_order(m.rows.content), "resume=r1 L1=a2,a1 L2=b1", "only library 1's row changed")
    t_eq(m.rows.jumpToRowItem, invalid, "focus on L2's card stays")
end sub

sub t_hl_second_only()
    t_hl_home([t_hl_row("resume", "Continue Watching", ["r1"]), t_hl_row("L1", "New in Movies", ["a1"]), t_hl_row("L2", "New in Movies", ["b1"])])
    onLiveRows(t_hl_answer([t_hl_row("L2", "New in Movies", ["b2", "b1"])], ["L2"]))
    t_eq(t_hl_order(m.rows.content), "resume=r1 L1=a1 L2=b2,b1", "only library 2's row changed")
end sub

sub t_hl_emptied()
    t_hl_home([t_hl_row("resume", "Continue Watching", ["r1"]), t_hl_row("L1", "New in Movies", ["a1"]), t_hl_row("L2", "New in Movies", ["b1"])])
    onLiveRows(t_hl_answer([], ["L1"]))
    t_eq(t_hl_order(m.rows.content), "resume=r1 L2=b1", "library 1's emptied row went, library 2's stayed")
end sub

sub t_hl_insert()
    ' Next Up wasn't on screen (it had nothing): it goes in after L1 (before it in the last load), not after the
    ' last "New in Movies" row
    t_hl_home([t_hl_row("resume", "Continue Watching", ["r1"]), t_hl_row("L1", "New in Movies", ["a1"]), t_hl_row("L2", "New in Movies", ["b1"])])
    onLiveRows(t_hl_answer([t_hl_row("nextup", "Next Up", ["n1"])], ["nextup"]))
    t_eq(t_hl_order(m.rows.content), "resume=r1 L1=a1 nextup=n1 L2=b1", "Next Up after L1")
end sub
