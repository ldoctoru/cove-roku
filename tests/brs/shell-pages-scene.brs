' (review19 PR3 round 1) The scene of tests/scripts/shell-pages.test.js (component ShellTestScene): MainScene's shell
' routing taken from the deployed components/MainScene.brs (initTopBar, syncTopBar, topBarKey, onKeyEvent,
' focusTopBar, leaveTopBar, onTopBarChosen, markBarPage, ...) with the real UiTopBar and UiAvatarMenu as children,
' as in MainScene.xml. Faked here: the stack (push / pop / dropTop as MainScene's, without the cap, backdrops and
' Settings rebuild) and Home opening an entry (barOpen pushes the page node registered for it, as
' HomeScreen.openNavPage -> MainScene.onHomeAction would).

sub init()
    m.screens = m.top.createChild("Group")
    m.screens.id = "screens"
    m.top.createChild("UiTopBar").id = "topBar"
    m.top.createChild("UiAvatarMenu").id = "avatarMenu"
    m.stack = []
    m.pages = {}
    m.opened = []
    m.pops = 0
    m.homeStale = false
    m.server = { userName: "Liviu", name: "Kongflix" }
    initTopBar()
end sub

' Interface: Home at the bottom of the stack, Home's entries, the page node each entry opens ({ id: node })
function start(args as object) as boolean
    m.pages = args.pages
    push(args.home)
    homeItems(args.items)
    return true
end function

' Interface: Home's entries again (HomeScreen.navItems -> MainScene.onHomeNavItems)
function homeItems(items as object) as boolean
    m.barRaw = items
    syncTopBar()
    return true
end function

' Interface: a page pushed from a page's content (not from the bar): no shell
function pushPage(page as object) as boolean
    push(page)
    return true
end function

' Interface: { kinds, opened, pops }
function state(x = invalid as dynamic) as object
    kinds = []
    for each s in m.stack
        kinds.push(s.screenId)
    end for
    return { kinds: kinds.join(","), opened: m.opened, pops: m.pops }
end function

sub push(s as object)
    if m.stack.count() > 0 then m.stack.peek().visible = false
    m.screens.appendChild(s)
    m.stack.push(s)
    markBarPage(s)
    s.setFocus(true)
    syncTopBar()
end sub

sub pop()
    s = m.stack.pop()
    m.screens.removeChild(s)
    forgetBarPage(s)
    t = m.stack.peek()
    t.visible = true
    restoreCaller(s, t)
    m.pops = m.pops + 1
    syncTopBar()
end sub

sub dropTop()
    s = m.stack.pop()
    if s = invalid then return
    m.screens.removeChild(s)
    forgetBarPage(s)
end sub

sub stopQuickConnect()
end sub

sub barOpen(h as object, id as string)
    m.opened.push(id)
    push(m.pages[id])
end sub

sub openSettings()
end sub

sub showWho(server as dynamic, note as string, overHome as boolean)
end sub

sub guardedAct(server as dynamic, act as object)
end sub
