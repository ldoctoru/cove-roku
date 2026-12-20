sub init()
    m.top.id = "testPlayer"
end sub

function reply(body as object) as string
    m.waitItem = true
    m.watchdog = {}
    m.errorBox = { visible: false }
    m.started = false
    m.video = { state: "none" }
    m.retried = false
    m.pending = []
    m.visitGen = 1
    m.closing = false
    m.waitUser = false
    m.waitIntros = false
    m.startAt = 0
    m.result = "waiting"
    requestInfo()
    if body.timeout = true
        onWatchdog()
        return m.result
    end if
    ev = { data: { code: 200, json: body, tag: m.tag } }
    ev.getRoSGNode = function()
        return invalid
    end function
    ev.getData = function()
        return m.data
    end function
    onResponse(ev)
    return m.result
end function

sub get(path as string, tag as object)
    m.tag = tag
    boxed = createObject("roInt")
    boxed.setInt(tag.gen)
    m.tag.gen = boxed
end sub

sub playerMark(stepName as string)
end sub

sub onInfo(r as object)
    m.result = "ready"
end sub

sub showPlayError(message as string, atSec as float, why as string)
    m.result = why
end sub

sub retryConverted(atSec as float, why as string)
    m.result = "converted"
end sub
