sub Main()
    t_begin("live-owner")
    t_case("same_profile_reconnect")
    m.global = {liveSessions:{}, hasField:hasLive}
    m.server = {id:"s", userId:"u"}
    m.srv = m.server
    m.top = {}
    m.counts = {}
    m.sessionsSig = "initial"
    old = createObject("roSGNode", "ContentNode")
    m.liveTask = createObject("roSGNode", "ContentNode")
    m.liveIds = {}
    m.liveLater = true
    m.accepted = 0
    data = {serverId:"s", userId:"u", kind:"userData", ids:["a"]}
    onLiveEvent(eventFor(m.liveTask, data))
    onLiveEvent(eventFor(old, data))
    t_eq(m.accepted, 1, "one current update")
    onText({}, formatJson({MessageType:"Sessions", Data:[]}))
    t_ok(m.global.liveSessions.list = invalid, "task never writes directly")
    onLiveEvent(eventFor(m.liveTask, m.top.event))
    t_ok(type(m.global.liveSessions.list) = "roArray", "current sessions")
    onLiveEvent(eventFor(old, {kind:"sessions", serverId:"s",userId:"u",list:["late"]}))
    if type(m.global.liveSessions.list) = "roArray" then t_eq(m.global.liveSessions.list.count(), 0, "old sessions dropped")
    t_case("task_exits")
    for each mode in ["close","unsupported","exception"]
        m.top = {command:mode, count:0, observeFieldScoped:addLive, unobserveFieldScoped:dropLive}
        m.global = {count:2, observeFieldScoped:addLive, unobserveFieldScoped:dropLive, hasField:hasLive}
        m.devInfo = invalid
        m.link = {enabled:false, enableLinkStatusEvent:toggleLink}
        work()
        t_eq(m.top.count, 0, "command retired " + mode)
        t_eq(m.global.count, 2, "other subscriptions untouched " + mode)
        t_ok(not m.link.enabled and m.devInfo = invalid, "link retired " + mode)
        t_ok(m.port = invalid, "port released " + mode)
        if mode = "exception" then t_eq(m.top.liveState, "failed", "exception reported")
    end for
    t_end()
end sub

function eventFor(node as object, data as dynamic) as object
    return {node:node, data:data, getData:function()
        return m.data
    end function, getRoSGNode:function()
        return m.node
    end function}
end function

function nowSecs() as integer
    return 1
end function

sub liveKeepUserData(d as object)
    m.accepted = m.accepted + 1
end sub

function hasLive(name as string) as boolean
    return true
end function

sub addLive(name as string, port as object)
    m.count = m.count + 1
end sub

sub dropLive(name as string)
    m.count = m.count - 1
end sub

sub toggleLink(enabled as boolean)
    m.enabled = enabled
end sub

sub socketLoop()
    m.port = {}
    observeLive()
    if closeAsked() then return
    m.devInfo = m.link
    m.devInfo.enableLinkStatusEvent(true)
    if m.top.command = "exception" then throw "socket error"
    m.top.liveState = "unsupported"
end sub
