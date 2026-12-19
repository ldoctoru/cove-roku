function watch(page as object) as boolean
    m.stack = []
    m.server = {}
    page.observeField("play", "onPlay")
    push(page)
    return true
end function

sub push(page as object)
    m.top.appendChild(page)
    m.stack.push(page)
    page.focusable = true
    page.setFocus(true)
end sub

sub onPlayerDone()
end sub
