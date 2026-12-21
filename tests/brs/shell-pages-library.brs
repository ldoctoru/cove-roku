' (review19 PR3 round 1) A library page in tests/scripts/shell-pages.test.js (component ShellTestLibrary, a library
' or Recently Added): the deployed LibraryScreen onKeyEvent, onShellLayout, relayout, applyLayout, layoutHeader,
' onFocusChanged, enterBar, leaveBar and overlayOpen run on this page; (round 3) so do the pills' renderer (drawBar,
' paintPill, shiftBar, moveBarFocus, barFocused, ...) and the count (updateInfo); (review19 PR5) and the tabs
' (setupSeg, enterSeg, paintSeg, leaveSegDown, selectSeg, showView, speakSeg, focusContent on a real UiSegTabs), the
' alphabet rail (buildRail, paintRail) and the Play key's card (playCard, shelfCard, quickAction). Faked here: the
' page's nodes, made as in LibraryScreen.xml (the full-screen backdrop group and its shade, the header, the tabs,
' the pills' group, the grid with one card, the shelves with one card, the rail, the skeleton), the text measurement
' the interpreter lacks (pillTextWidth: 14 px a character) and what those handlers call to use a pill, load the
' grid or the shelves, page the grid or show a panel (recorded).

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
    logo.translation = [80, 36]
    title = m.top.createChild("Label")
    title.id = "title"
    title.translation = [156, 34]
    info = m.top.createChild("Label")
    info.id = "info"
    info.translation = [600, 30]
    info.width = 900
    info.height = 60
    m.seg = m.top.createChild("UiSegTabs")
    m.seg.id = "seg"
    m.seg.translation = [80, 116]
    bar = m.top.createChild("Group")
    bar.id = "bar"
    bar.translation = [80, 116]
    keys = m.top.createChild("Group")
    keys.id = "barKeys"
    keys.focusable = true
    m.grid = m.top.createChild("Group")
    m.grid.id = "grid"
    m.grid.focusable = true
    m.grid.translation = [66, 256]
    m.grid.addFields({ itemSize: [298, 505], itemFocused: 0, jumpToItem: 0 })
    m.grid.addField("content", "node", false)
    root = createObject("roSGNode", "ContentNode")
    card = root.createChild("ContentNode")
    card.title = "Arrival"
    m.grid.content = root
    m.shelves = m.top.createChild("Group")
    m.shelves.id = "shelves"
    m.shelves.focusable = true
    m.shelves.visible = false
    m.shelves.addFields({ rowItemFocused: [0, 0], rowItemSelected: [0, 0], jumpToRowItem: [0, 0] })
    m.shelves.addField("content", "node", false)
    shelfRoot = createObject("roSGNode", "ContentNode")
    shelfRoot.createChild("ContentNode").createChild("ContentNode")
    m.shelves.content = shelfRoot
    m.rail = m.top.createChild("Group")
    m.rail.id = "rail"
    m.skeleton = m.top.createChild("Group")
    m.skeleton.id = "skeleton"
    m.skeleton.translation = [80, 268]
    m.skeleton.addFields({ stepY: 505, active: false })
    m.status = m.top.createChild("Label")
    m.errorPanel = m.top.createChild("Group")
    m.errorPanel.id = "errorPanel"
    m.errorPanel.visible = false
    ' (LibraryScreen.init: the full-screen layout, LibGrid.layout(false, false), as LibraryScreen.xml places the nodes)
    m.lay = LibGrid_layout(false, false)
    m.segIds = []
    m.inSeg = false
    m.view = "grid"
    m.shelvesState = ""
    m.shelfTasks = []
    m.shelfGen = 0
    m.shelfAnswers = []
    m.panelView = ""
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
    m.favorites = false
    m.show = "all"
    m.genre = ""
    m.letter = ""
    m.group = false
    m.tab = "main"
    m.isAdmin = false
    m.total = 412
    m.loading = false
    m.phCount = 0
    m.spokenKey = ""
    m.used = []
    m.reloads = 0
    m.shelfLoads = 0
    ' (round 4) LibraryScreen.init's view generation
    m.viewGen = 0
    m.gridResume = ""
    buildRail()
    m.top.observeField("focusedChild", "onFocusChanged")
    m.top.observeField("library", "onLib")
end sub

' (LibraryScreen.onLibrary, its drawing part: the tabs, the pills and the count)
sub onLib()
    setupSeg()
    drawBar()
    updateInfo()
end sub

' Interface: where the parts are and where the focus is; the pills as drawn ({ id, x, w, op, color, uri }) and the
' strip's viewport on screen (its clippingRect moved with the bar); the tabs and the view
function probe(x = invalid as dynamic) as object
    f = ""
    if m.grid.hasFocus() then f = "grid"
    if m.shelves.hasFocus() then f = "shelves"
    if m.top.findNode("barKeys").hasFocus() and m.inSeg then f = "seg"
    if m.top.findNode("barKeys").hasFocus() and not m.inSeg then f = "pills"
    if m.top.hasFocus() then f = "page"
    bd = m.top.findNode("bdGroup")
    shade = m.top.findNode("bdShade")
    b = m.top.findNode("bar")
    pills = []
    for each p in m.barNodes
        pills.push({ id: p.id, x: Int(b.translation[0]) + Int(p.g.translation[0]), w: Int(p.w), op: p.bg.opacity, color: pillColor(p), uri: p.bg.uri })
    end for
    clip = b.clippingRect
    ' (no clipping rectangle set: the interpreter's default may be empty)
    if type(clip) <> "roArray" or clip.count() <> 4 then clip = [0, 0, 0, 0]
    info = m.top.findNode("info")
    return { focus: f, inBar: m.inBar, used: m.used, pills: pills, clip: clip, viewLeft: Int(b.translation[0]) + Int(clip[0]), viewRight: Int(b.translation[0]) + Int(clip[0]) + Int(clip[2]), infoText: info.text, infoShown: info.visible, translation: m.top.translation, bdTranslation: bd.translation, shadeW: shade.width, shadeH: shade.height, header: m.top.findNode("logo").visible and m.top.findNode("title").visible, info: info.translation, infoRight: info.translation[0] + info.width, barY: b.translation[1], gridX: m.grid.translation[0], gridY: m.grid.translation[1], tileW: m.grid.itemSize[0], tileH: m.grid.itemSize[1], skeletonY: m.skeleton.translation[1], stepY: m.skeleton.stepY, hasSeg: m.seg.visible, segX: m.seg.translation[0], segY: m.seg.translation[1], segItems: m.seg.items, segIndex: m.seg.index, segCursor: m.seg.cursorIndex, segFocused: m.seg.focused, view: m.view, gridVisible: m.grid.visible, barVisible: b.visible, shelvesVisible: m.shelves.visible, shelvesY: m.shelves.translation[1], railShown: m.rail.visible, reloads: m.reloads, shelvesLoads: m.shelfLoads }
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

sub reload(restore = false as boolean)
    m.reloads = m.reloads + 1
end sub

sub loadShelves()
    m.shelfLoads = m.shelfLoads + 1
    m.shelvesState = "ready"
end sub

sub hidePanel()
end sub

sub showShelvesPanel()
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

' (review19 PR5 round 3) the backdrop isn't drawn on this page
sub bindViewBackdrop()
end sub

' (round 4) a tab switch's abandon / resume of the view's work (nothing is out on this page: no requests run)
sub abandonViewWork()
end sub

sub resumeGridWork()
end sub
