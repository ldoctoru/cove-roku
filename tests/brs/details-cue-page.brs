' (review19 PR6) A details page for tests/brs/details-look.brs (component DetailsCuePage) whose focus really moves: its
' focusedChild observer runs the deployed DetailsScreen onFocusChanged as on the device. The deployed onKeyEvent,
' stopsHave, goStop, onShellDown, the buttons (drawButtons, buildButtonNodes: real UiPill capsules), MORE's capsule
' (drawOverviewFocus), enterButtons, enterOverview and focusPlayButton run here. Faked: the other stops, the theme
' song, the actions (recorded in m.log).

sub init()
    if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get() })
    m.btnKeys = m.top.createChild("Group")
    m.btnKeys.focusable = true
    m.btnGroup = m.top.createChild("Group")
    more = m.top.createChild("Label")
    more.id = "ovMore"
    hl = m.top.createChild("Poster")
    hl.id = "ovFocus"
    hl.visible = false
    m.seasonBar = m.top.createChild("Group")
    m.seasonBar.visible = false
    m.rows = m.top.createChild("Group")
    m.rows.visible = false
    m.errorPanel = m.top.createChild("Group")
    m.errorPanel.visible = false
    m.item = { Id: "mv1", Type: "Movie", Name: "Northern Lights", UserData: { Played: false } }
    m.isFav = false
    m.btns = [{ id: "play", label: "Play" }, { id: "watched" }, { id: "more" }]
    m.btn = 0
    m.btnSig = ""
    m.btnY = 300
    m.colW = 1264
    m.focusPlay = true
    m.state = "buttons"
    m.ovMore = false
    m.hasMedia = false
    m.mediaPills = []
    m.hasAbout = false
    m.picker = invalid
    m.menu = invalid
    m.textPanel = invalid
    m.spokenKey = ""
    m.covered = false
    m.barUp = false
    m.barCueOff = false
    m.log = []
    m.top.observeField("focusedChild", "onFocusChanged")
end sub

sub rec(what as string)
    m.log.push(what)
end sub

' { ovMore }: whether the description is cut (MORE above the buttons)
function setup(a as object) as object
    m.ovMore = a.ovMore = true
    return {}
end function

function press(a as object) as object
    m.log = []
    used = onKeyEvent(a.key, true)
    out = cues(invalid)
    out.used = used
    out.log = Util_join(m.log, ",")
    return out
end function

' What is drawn focused: the buttons' ids lit, MORE's capsule, and the page's stop
function cues(a as dynamic) as object
    lit = []
    for i = 0 to m.btnGroup.getChildCount() - 1
        if m.btnGroup.getChild(i).focused then lit.push(m.btns[i].id)
    end for
    return { lit: Util_join(lit, ","), more: m.top.findNode("ovFocus").visible, state: m.state, btn: m.btns[m.btn].id, log: Util_join(m.log, ",") }
end function

' ---- fakes

sub stopThemeSong(why as string)
    rec("theme:" + why)
end sub

sub queueThemeSong()
end sub

sub refreshEndsAt()
end sub

sub onRefresh()
    rec("refresh")
end sub

sub closePicker()
end sub

sub closeMenu()
end sub

sub hideAbout()
end sub

sub animate(rowsY as integer, headerOp as float, miniOp as float, bgOp as float)
end sub

sub drawSeasonBar()
end sub

sub paintMedia()
end sub

sub speakButton()
end sub

sub drawButtonSkeleton()
end sub

sub useButton()
    rec("use:" + m.btns[m.btn].id)
end sub

sub openFullText()
    rec("fullText")
end sub

sub playKey()
    rec("playKey")
end sub

function tagGroupStart(dirn as integer) as integer
    return -1
end function

sub drawTags(queued = false as boolean)
end sub

sub openTag()
end sub

sub openTrackList(id as string)
end sub

sub seasonMenu()
end sub

sub seasonBarKey(key as string)
end sub

sub episodeMenu()
end sub

sub pageRow(forward as boolean)
end sub

sub enterMedia()
    m.state = "media"
end sub

sub enterSeason()
    m.state = "season"
end sub

sub enterRows()
    m.state = "rows"
end sub

sub enterAbout()
    m.state = "about"
end sub
