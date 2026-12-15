' (review19 PR3 round 1) A library page in tests/scripts/shell-pages.test.js (component ShellTestLibrary, a library
' or Recently Added): the deployed LibraryScreen onKeyEvent, onShellLayout, applyLayout, layoutHeader,
' onFocusChanged, enterBar, leaveBar and overlayOpen run on this page; faked here: the page's nodes, made as in
' LibraryScreen.xml (the full-screen backdrop group and its shade, the header, the pills' group, the grid with one
' card, the skeleton), and what those handlers call to draw the pills, use them or page the grid.

sub init()
    bd = m.top.createChild("Group")
    bd.id = "bdGroup"
    ' (the device's default translation; the interpreter leaves an unset one empty)
    bd.translation = [0, 0]
    shade = bd.createChild("Rectangle")
    shade.id = "bdShade"
    shade.width = 1920
    shade.height = 1080
    logo = m.top.createChild("Poster")
    logo.id = "logo"
    logo.translation = [96, 36]
    title = m.top.createChild("Label")
    title.id = "title"
    title.translation = [172, 34]
    info = m.top.createChild("Label")
    info.id = "info"
    info.translation = [600, 30]
    info.width = 900
    info.height = 60
    bar = m.top.createChild("Group")
    bar.id = "bar"
    bar.translation = [96, 116]
    keys = m.top.createChild("Group")
    keys.id = "barKeys"
    keys.focusable = true
    m.grid = m.top.createChild("Group")
    m.grid.id = "grid"
    m.grid.focusable = true
    m.grid.translation = [78, 168]
    m.grid.addFields({ itemSize: [232, 432], itemFocused: 0 })
    m.grid.addField("content", "node", false)
    root = createObject("roSGNode", "ContentNode")
    root.createChild("ContentNode")
    m.grid.content = root
    m.skeleton = m.top.createChild("Group")
    m.skeleton.id = "skeleton"
    m.skeleton.translation = [96, 186]
    m.skeleton.addFields({ stepY: 432 })
    m.errorPanel = m.top.createChild("Group")
    m.errorPanel.id = "errorPanel"
    m.errorPanel.visible = false
    ' (LibraryScreen.init: the full-screen layout, LibGrid.layout(false), as LibraryScreen.xml places the nodes)
    m.lay = { header: true, barY: 116, gridY: 168, tileH: 432, skeletonY: 186, barRoom: 1728, infoX: 600, infoW: 900 }
    m.inBar = false
    m.menu = invalid
    m.filterPanel = invalid
    m.wasShown = false
    m.barIdx = 0
    m.barIds = ["shuffle", "sort", "filters", "more"]
    m.spokenKey = ""
    m.draws = 0
    m.used = []
    m.top.observeField("focusedChild", "onFocusChanged")
end sub

' Interface: where the parts are and where the focus is
function probe(x = invalid as dynamic) as object
    f = ""
    if m.grid.hasFocus() then f = "grid"
    if m.top.findNode("barKeys").hasFocus() then f = "pills"
    if m.top.hasFocus() then f = "page"
    bd = m.top.findNode("bdGroup")
    shade = m.top.findNode("bdShade")
    return { focus: f, inBar: m.inBar, used: m.used, draws: m.draws, translation: m.top.translation, bdTranslation: bd.translation, shadeW: shade.width, shadeH: shade.height, header: m.top.findNode("logo").visible and m.top.findNode("title").visible, info: m.top.findNode("info").translation, infoRight: m.top.findNode("info").translation[0] + m.top.findNode("info").width, barY: m.top.findNode("bar").translation[1], gridY: m.grid.translation[1], tileH: m.grid.itemSize[1], skeletonY: m.skeleton.translation[1], stepY: m.skeleton.stepY }
end function

sub drawBar()
    m.draws = m.draws + 1
end sub

sub moveBarFocus(newIdx as integer)
    m.barIdx = newIdx
end sub

sub useBar()
    m.used.push(m.barIds[m.barIdx])
end sub

sub pageJump(forward as boolean)
end sub

sub rememberPosition()
end sub

sub onRefresh()
end sub

sub onFocused()
end sub
