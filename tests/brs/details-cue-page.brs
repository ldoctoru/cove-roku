' (review19 PR6) A details page for tests/brs/details-look.brs (component DetailsCuePage) whose focus really moves: its
' focusedChild observer runs the deployed DetailsScreen onFocusChanged as on the device. The deployed onKeyEvent,
' stopsHave, goStop, onShellDown, the buttons (drawButtons, buildButtonNodes: real UiPill capsules), MORE's capsule
' (drawOverviewFocus), enterButtons, enterOverview and focusPlayButton run here. (round 3) The stops' enter subs
' (enterMedia, enterSeason, enterRows, enterAbout), animate, hideAbout and fadeAbout too: the header's fade and
' About's on Group stand-ins (no Animation playback in the interpreter) that settle steps to their end after each
' key, as the device's 0.3 s animation. Faked: the season bar's and the pills' drawing (their cue by the same
' rule), the theme song, the actions (recorded in m.log).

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
    m.guide = m.top.createChild("Label")
    m.guide.visible = false
    m.seasonBar = m.top.createChild("Group")
    m.seasonBar.visible = false
    m.rows = m.top.createChild("Group")
    m.rows.focusable = true
    m.rows.visible = false
    ' (as DetailsScreen.xml: the header, the small title, the rows' backdrop, the lower part, About, the animations)
    for each id in ["header", "miniTitle", "rowsBg"]
        g = m.top.createChild("Group")
        g.id = id
    end for
    m.lower = m.top.createChild("Group")
    m.lower.id = "lower"
    m.about = m.top.createChild("Group")
    m.about.id = "about"
    m.about.addField("focusIndex", "integer", false)
    for each id in ["slide", "aboutAnim"]
        a = m.top.createChild("Group")
        a.id = id
        a.addField("control", "string", false)
    end for
    m.slide = m.top.findNode("slide")
    for each id in ["rowsMove", "headerFade", "miniFade", "bgFade", "aboutFade"]
        ip = m.top.createChild("Group")
        ip.id = id
        ip.addField("keyValue", "array", false)
    end for
    m.restY = 640
    m.mediaIdx = 0
    m.tagIdx = 0
    m.tags = []
    m.spokenRow = -1
    m.seasonCue = false
    m.mediaCue = false
    rest()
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

' { ovMore }: whether the description is cut (MORE above the buttons). (round 3) stops: { media, season, rows,
' about }: what the page has below the buttons; Play focused, the header at rest
function setup(a as object) as object
    m.inlineMedia = a.inlineMedia = true
    m.ovMore = a.ovMore = true
    if a.stops <> invalid
        m.hasMedia = a.stops.media = true
        m.mediaPills = []
        if m.hasMedia then m.mediaPills = [{ id: "audio", speech: "Audio" }]
        m.seasonBar.visible = a.stops.season = true
        m.rows.visible = a.stops.rows = true
        m.hasAbout = a.stops.about = true
        rest()
        m.btn = 0
        enterButtons(false)
    end if
    return {}
end function

' The header shown, the rows at rest, About hidden (as DetailsScreen.xml)
sub rest()
    m.top.findNode("header").opacity = 1.0
    m.top.findNode("miniTitle").opacity = 0.0
    m.top.findNode("rowsBg").opacity = 0.0
    m.lower.translation = [0, m.restY]
    m.about.opacity = 0.0
    m.about.focusIndex = -1
end sub

' The animations the last key started, run to their end (the device's 0.3 s before the next key)
sub settle()
    if m.slide.control = "start"
        m.lower.translation = m.top.findNode("rowsMove").keyValue[1]
        m.top.findNode("header").opacity = m.top.findNode("headerFade").keyValue[1]
        m.top.findNode("miniTitle").opacity = m.top.findNode("miniFade").keyValue[1]
        m.top.findNode("rowsBg").opacity = m.top.findNode("bgFade").keyValue[1]
        m.slide.control = "stop"
    end if
    a = m.top.findNode("aboutAnim")
    if a.control = "start"
        m.about.opacity = m.top.findNode("aboutFade").keyValue[1]
        a.control = "stop"
    end if
end sub

function press(a as object) as object
    m.log = []
    used = onKeyEvent(a.key, true)
    settle()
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
    more = m.top.findNode("ovFocus").visible
    ' (round 3) the header's fade, the rows' place, About, and every cue the page draws (n: how many)
    rowsCue = m.rows.isInFocusChain()
    aboutCue = m.about.focusIndex >= 0 and m.about.opacity > 0
    n = lit.count()
    for each on in [more, m.seasonCue, m.mediaCue, rowsCue, aboutCue]
        if on then n = n + 1
    end for
    return { lit: Util_join(lit, ","), more: more, state: m.state, btn: m.btns[m.btn].id, log: Util_join(m.log, ","),
        head: m.top.findNode("header").opacity, headTo: m.top.findNode("headerFade").keyValue[1], mini: m.top.findNode("miniTitle").opacity,
        guide: m.guide.visible, bg: m.top.findNode("rowsBg").opacity, rowsY: m.lower.translation[1], about: m.about.opacity,
        season: m.seasonCue, media: m.mediaCue, rows: rowsCue, aboutCue: aboutCue, n: n }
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

' (the season tabs' and the pills' cue, by DetailsScreen's rule)
sub drawSeasonBar()
    m.seasonCue = m.state = "season" and m.picker = invalid and m.menu = invalid
end sub

sub paintMedia()
    m.mediaCue = m.state = "media" and m.picker = invalid and m.menu = invalid and not m.barCueOff
end sub

sub onRowFocusedSpeak()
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
    if m.state = "about" then m.about.focusIndex = m.tagIdx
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
