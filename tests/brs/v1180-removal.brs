sub Main()
    t_begin("removal")
    t_case("hide_then_decline")
    m.top = {isInFocusChain:t_clear_true, createChild:t_clear_picker, released:false, suspended:false}
    m.sent = []
    step1 = {method:"POST",path:"/hide",body:""}
    step2 = {method:"POST",path:"/position",body:"clear"}
    tag = {name:"Title",at:0,steps:[step1,step2]}
    unresumeStep(tag)
    t_eq(m.sent.count(),1,"hide needs no clear")
    onUnresume({code:405,tag:tag})
    t_eq(m.sent.count(),1,"no automatic fallback")
    t_eq(m.picker.options[0].id,"cancel","safe default")
    onClearChoice({getData:t_clear_cancel,getRoSGNode:t_clear_node})
    t_eq(m.sent.count(),1,"cancelled")
    t_case("direct_clear")
    unresumeStep(tag)
    t_eq(m.sent.count(),1,"waiting")
    onClearChoice({getData:t_clear_yes,getRoSGNode:t_clear_node})
    t_eq(m.sent.count(),2,"confirmed")
    t_eq(m.sent[1],"clear","fixture only")
    t_end()
end sub

function t_clear_picker(kind as string) as object
    return {observeField:t_clear_observe,setFocus:t_clear_focus,isSameNode:t_clear_same}
end function

sub t_clear_observe(field as string, callback as string)
end sub

sub t_clear_focus(f as boolean)
end sub

function t_clear_true() as boolean
    return true
end function

function t_clear_same(other as dynamic) as boolean
    return true
end function

function t_clear_node() as object
    return {isSameNode:t_clear_same}
end function

function t_clear_cancel() as object
    return {id:"cancel"}
end function

function t_clear_yes() as object
    return {id:"clear"}
end function

sub send(method as string, path as string, tag as object, body as string)
    m.sent.push(body)
end sub

sub closeItemMenu()
    m.picker = invalid
    m.clearRequest = invalid
end sub
