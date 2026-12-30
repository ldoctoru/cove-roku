' (PLAYER-009) The deployed fire (and what it calls) in a page of its own; ApiTask is a plain node here
sub init()
    m.pending = []
end sub

' path sent for item → the parked requests, oldest first, as "Stopped e1 2x" (2 retries), "x" in front: dropped
function send(a as object) as string
    m.tasksHolder = m.top.findNode("tasks")
    m.session = { itemId: a.item }
    fire("POST", a.path, "{}")
    out = ""
    for i = 0 to m.tasksHolder.getChildCount() - 1
        t = m.tasksHolder.getChild(i)
        n = 0
        if t.request.retryWaits <> invalid then n = t.request.retryWaits.count()
        if t.discard then out = out + "x"
        parts = t.request.url.split("/")
        out = out + parts[parts.count() - 1] + " " + n.toStr() + ","
    end for
    return out
end function
