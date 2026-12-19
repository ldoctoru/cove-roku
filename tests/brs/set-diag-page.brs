' (review19 PR9) Diagnostics for tests/brs/set-diag.brs (component SetDiag): EVERY deployed DiagnosticsScreen sub runs
' here in the deployed XML's interface and children; the log ring's copy (m.global.coveLog, main.bs's answer to
' logAsk) is delivered by the SetGlobal helper when the test chooses.

' (the interpreter has no roAppMemoryMonitor: DiagnosticsScreen's memoryText line, as on a Roku without it)
function memoryText() as string
    return ""
end function

' Interface: a remote key pressed
function press(a as object) as object
    onKeyEvent(a.key, true)
    return sd_probe()
end function

' Interface: the page leaves (MainScene.detachScreen or its Settings page: released)
function release(a = invalid as dynamic) as object
    if m.top.hasField("released") then m.top.released = true
    return sd_probe()
end function

function sd_probe(a = invalid as dynamic) as object
    logs = 0
    lastLog = ""
    for each r in m.rowsAll
        if r.kind = "log"
            logs = logs + 1
            lastLog = Util_toText(r.v)
        end if
    end for
    return { rows: m.rowsAll.count(), logs: logs, lastLog: lastLog, closed: m.top.closed = true, asked: m.global.logAsks, title: m.top.findNode("title").text }
end function
