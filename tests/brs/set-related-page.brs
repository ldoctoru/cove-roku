' Keep the task alive and reattach its observer to simulate a callback already queued at replacement.
function captureActivity(a as object) as object
    if a.keep = true
        m.oldActivity = m.task
    else
        m.oldActivity.observeField("result", "onActivity")
        m.oldActivity.result = { itemId: "x", code: 500, error: "obsolete" }
    end if
    return { pending: m.task <> invalid, label: m.list.rows[0].label }
end function

function noticeProbe(a as object) as object
    if not m.global.hasField("noticesCount") then m.global.addFields({ noticesCount: 7 })
    if a.mark = true then markRead("x")
    if a.reload = true then loadList()
    return { count: m.global.noticesCount, status: m.status.text, busy: m.status.busy }
end function
