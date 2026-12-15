' (review19 PR3 round 1) New in tests/scripts/shell-pages.test.js (component ShellTestNotices): the deployed
' NoticesScreen onKeyEvent, onShellLayout, onFocusChanged, enterBar, leaveBar, showRows, runTask and loadList
' run on this page; faked here: the page's nodes as NoticesScreen.xml places them (readAll: (round 3) the real
' GlassButton; rows: a focusable Group standing for the RowList on its first row, one card).

sub init()
    if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get() })
    m.top.createChild("Poster").id = "logo"
    m.top.findNode("logo").translation = [96, 48]
    title = m.top.createChild("Label")
    title.id = "title"
    title.translation = [180, 40]
    ' (held: the interpreter's findNode("title") can find another page's title, e.g. Home's UiHero)
    m.titleLabel = title
    info = m.top.createChild("Label")
    info.id = "info"
    info.translation = [180, 96]
    m.readAll = m.top.createChild("GlassButton")
    m.readAll.id = "readAll"
    m.readAll.translation = [1500, 44]
    m.readAll.style = "glass"
    m.readAll.text = "Mark All as Read"
    m.readAll.height = 60
    m.readAll.textSize = 26
    m.barKeys = m.top.createChild("Group")
    m.barKeys.id = "barKeys"
    m.barKeys.focusable = true
    ' (the device's default translation; the interpreter leaves an unset one empty, which onShellLayout reads)
    m.barKeys.translation = [0, 0]
    m.rows = m.top.createChild("Group")
    m.rows.id = "rows"
    m.rows.focusable = true
    m.rows.translation = [78, 170]
    m.rows.addFields({ rowItemFocused: [0, 0], jumpToRowItem: [0, 0] })
    m.rows.addField("content", "node", false)
    root = createObject("roSGNode", "ContentNode")
    root.createChild("ContentNode").createChild("ContentNode")
    m.rows.content = root
    m.status = m.top.createChild("Label")
    m.status.id = "status"
    m.status.translation = [96, 420]
    m.status.visible = false
    hint = m.top.createChild("Label")
    hint.id = "hint"
    hint.translation = [96, 472]
    hint.visible = false
    m.readAll.visible = true
    m.inBar = false
    m.shellMoved = false
    m.gen = 0
    m.top.observeField("focusedChild", "onFocusChanged")
end sub

' Interface: Mark All as Read answered (NoticesScreen.onAnswer "read": the list empty)
function markedAll(x = invalid as dynamic) as boolean
    showRows(createObject("roSGNode", "ContentNode"))
    return true
end function

function probe(x = invalid as dynamic) as object
    f = ""
    if m.rows.hasFocus() then f = "rows"
    if m.barKeys.hasFocus() then f = "markAll"
    if m.top.hasFocus() then f = "page"
    ' (drawn focused: the GlassButton's own fill and label as painted, solid white with dark text; GlassButton.xml:
    ' body > base, iconImg, label, by position, the interpreter's findNode searching the whole tree)
    body = m.readAll.getChild(0)
    drawn = body.getChild(0).opacity = 1.0 and body.getChild(2).color = m.global.theme.onFocus
    return { focus: f, inBar: m.inBar, readAllFocused: drawn, readAllShown: m.readAll.visible, rowsShown: m.rows.visible, translation: m.top.translation, titleY: m.titleLabel.translation[1], rowsY: m.rows.translation[1], readAllY: m.readAll.translation[1] }
end function
