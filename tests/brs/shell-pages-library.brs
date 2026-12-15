' (review19 PR3 round 1) A library page in tests/scripts/shell-pages.test.js (component ShellTestLibrary, a library
' or Recently Added): the deployed LibraryScreen onKeyEvent, onShellLayout, applyLayout, layoutHeader,
' onFocusChanged, enterBar, leaveBar and overlayOpen run on this page; (round 3) so do the pills' renderer (drawBar,
' paintPill, shiftBar, moveBarFocus, barFocused, ...) and the count (updateInfo). Faked here: the page's nodes, made
' as in LibraryScreen.xml (the full-screen backdrop group and its shade, the header, the pills' group, the grid with
' one card, the skeleton), the text measurement the interpreter lacks (pillTextWidth: 14 px a character) and what
' those handlers call to use a pill or page the grid.

sub init()
    if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get() })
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
    m.lay = LibGrid_layout(false)
    m.inBar = false
    m.menu = invalid
    m.filterPanel = invalid
    m.wasShown = false
    m.barIdx = 0
    m.barIds = []
    m.barTexts = []
    m.barNodes = []
    m.barLit = false
    m.barFont = invalid
    m.sumFont = invalid
    m.sort = "name"
    m.order = ""
    m.defSort = "name"
    m.show = "all"
    m.genre = ""
    m.letter = ""
    m.group = false
    m.tab = "main"
    m.isAdmin = false
    m.total = 412
    m.spokenKey = ""
    m.used = []
    m.top.observeField("focusedChild", "onFocusChanged")
    m.top.observeField("library", "onLib")
end sub

' (LibraryScreen.onLibrary, its drawing part: the pills and the count)
sub onLib()
    drawBar()
    updateInfo()
end sub

' Interface: where the parts are and where the focus is; the pills as drawn ({ id, x, w, op, color }) and the
' strip's viewport on screen (its clippingRect moved with the bar)
function probe(x = invalid as dynamic) as object
    f = ""
    if m.grid.hasFocus() then f = "grid"
    if m.top.findNode("barKeys").hasFocus() then f = "pills"
    if m.top.hasFocus() then f = "page"
    bd = m.top.findNode("bdGroup")
    shade = m.top.findNode("bdShade")
    b = m.top.findNode("bar")
    pills = []
    for each p in m.barNodes
        pills.push({ id: p.id, x: Int(b.translation[0]) + Int(p.g.translation[0]), w: Int(p.w), op: p.bg.opacity, color: pillColor(p) })
    end for
    clip = b.clippingRect
    ' (no clipping rectangle set: the interpreter's default may be empty)
    if type(clip) <> "roArray" or clip.count() <> 4 then clip = [0, 0, 0, 0]
    info = m.top.findNode("info")
    return { focus: f, inBar: m.inBar, used: m.used, pills: pills, clip: clip, viewLeft: Int(b.translation[0]) + Int(clip[0]), viewRight: Int(b.translation[0]) + Int(clip[0]) + Int(clip[2]), infoText: info.text, translation: m.top.translation, bdTranslation: bd.translation, shadeW: shade.width, shadeH: shade.height, header: m.top.findNode("logo").visible and m.top.findNode("title").visible, info: info.translation, infoRight: info.translation[0] + info.width, barY: b.translation[1], gridY: m.grid.translation[1], tileH: m.grid.itemSize[1], skeletonY: m.skeleton.translation[1], stepY: m.skeleton.stepY }
end function

' A pill's foreground as painted (the label; the ••• pill's icon)
function pillColor(p as object) as string
    if p.ic <> invalid then return p.ic.blendColor
    return p.lab.color
end function

function pillTextWidth(lab as object) as integer
    return Len(lab.text) * 14
end function

sub useBar()
    m.used.push(m.barIds[m.barIdx])
end sub

sub loadGenres()
end sub

sub pageJump(forward as boolean)
end sub

sub rememberPosition()
end sub

sub onRefresh()
end sub

sub onFocused()
end sub
