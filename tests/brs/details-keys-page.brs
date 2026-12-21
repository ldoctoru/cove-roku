' (review19 PR6) A details page for tests/brs/details-look.brs (component DetailsKeysPage): the deployed DetailsScreen
' onKeyEvent, stopsHave and goStop (the page's stops and keys), and openPicker, pickerAnchor, onPicked,
' onPickerCancelled, closePicker, isPickerEvent, onPickerCancelEvent and pickerChoiceFits (the choice lists, now the monochrome DetailsMenu: a real one, so its look,
' caption and checked row are the deployed component's) run in this component. (round 3) The title's ⋯ More menu
' too: openMenu, closeMenu, leaveMenu, onMenuChosen, onMenuCancelled and useMore. Faked here: the focus stops' enter
' subs and the actions keys and choices lead to, recorded in m.log instead of drawing or playing.

sub init()
    if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get() })
    m.btnKeys = m.top.createChild("Group")
    m.btnKeys.focusable = true
    m.rows = m.top.createChild("Group")
    m.rows.focusable = true
    m.rows.addFields({ rowItemFocused: [0, 0], rowItemSelected: [0, 0], jumpToRowItem: [] })
    m.rows.addField("content", "node", false)
    m.lower = m.top.createChild("Group")
    m.lower.translation = [80, 640]
    m.seasonBar = m.top.createChild("Group")
    m.btnGroup = m.top.createChild("Group")
    m.state = "buttons"
    m.ovMore = false
    m.hasMedia = false
    m.mediaPills = []
    m.mediaIdx = 0
    m.hasAbout = false
    m.picker = invalid
    m.menu = invalid
    m.textPanel = invalid
    m.pageGen = 1
    m.seasonIndex = 0
    m.seasonGen = 5
    m.isReleased = false
    m.pickerStamp = invalid
    m.menuGen = -1
    m.menuBack = ""
    m.item = { Id: "sr1", Type: "Series", Name: "Harbour Lights", UserData: { Played: false } }
    m.spokenKey = ""
    m.btns = [{ id: "play", label: "Play" }, { id: "watched" }, { id: "more" }]
    m.btn = 0
    m.btnY = 300
    m.colX = 456
    m.menuEp = { Id: "ep7", Type: "Episode", Name: "Static", UserData: { PlaybackPositionTicks: 0 } }
    m.episodeList = [{ Id: "ep6", Name: "Signal" }, m.menuEp]
    m.trailers = []
    m.nextUp = invalid
    m.log = []
    m.covered = false
    m.barUp = false
    m.barCueOff = false
    m.errorPanel = m.top.createChild("Group")
    m.errorPanel.visible = false
end sub

' { ovMore, media, season, rows, about, state }: what the page has, and the stop that has the focus
function setup(a as object) as object
    m.inlineMedia = a.inlineMedia = true
    m.ovMore = a.ovMore = true
    m.hasMedia = a.media = true
    m.mediaPills = []
    if m.hasMedia then m.mediaPills = [{ id: "audio" }, { id: "subs" }]
    m.seasonBar.visible = a.season = true
    m.rows.visible = a.rows = true
    m.hasAbout = a.about = true
    m.state = a.state
    m.log = []
    return {}
end function

function press(a as object) as object
    m.log = []
    used = onKeyEvent(a.key, true)
    return { used: used, state: m.state, log: Util_join(m.log, ",") }
end function

function openList(a as object) as object
    m.state = a.state
    openPicker(a.purpose, a.title, a.options, a.selected)
    return pickerInfo(invalid)
end function

' The open list: its subtype, look, caption, panel width and options, or { open: false }
function pickerInfo(a as dynamic) as object
    if m.picker = invalid then return { open: false }
    p = m.picker
    return { open: true, subtype: p.subtype(), look: p.look, caption: p.caption, purpose: p.purpose, width: p.panelWidth, options: p.options, anchor: p.anchor, focused: p.hasFocus() }
end function

' The user picks a row (the menu's chosen field: its observer, onPicked, runs as on the device)
function choose(a as object) as object
    m.log = []
    if m.picker <> invalid then m.picker.chosen = { id: a.id, purpose: m.picker.purpose }
    return { log: Util_join(m.log, ","), open: m.picker <> invalid, state: m.state }
end function

' Another title (pageGen) or season request (seasonGen: another season, or the same one loaded again, seasonIndex
' unchanged) on the page while the list is open; ep: the episode menu's episode (menuEp) now another one; gone: its
' episode no longer in the season's list; back: the episode and the list as at the start
function bump(a as object) as object
    if a.page = true then m.pageGen = m.pageGen + 1
    if a.season = true then m.seasonGen = m.seasonGen + 1
    if a.seasonIndex <> invalid then m.seasonIndex = a.seasonIndex
    if a.ep <> invalid then m.menuEp = { Id: a.ep, Type: "Episode", Name: "Other", UserData: {} }
    if a.gone = true then m.episodeList = [{ Id: "ep6", Name: "Signal" }]
    if a.back = true
        m.menuEp = { Id: "ep7", Type: "Episode", Name: "Static", UserData: { PlaybackPositionTicks: 0 } }
        m.episodeList = [{ Id: "ep6", Name: "Signal" }, m.menuEp]
    end if
    return { seasonIndex: m.seasonIndex, seasonGen: m.seasonGen }
end function

' (review19 PR6) The open list's node, kept by the test to replay its events after it was replaced
function pickerNode(a as dynamic) as object
    return { node: m.picker }
end function

' A late chosen / cancelled event of list a.node (one the device had already queued): the page's observer runs
' with that list as the event's node
function lateEvent(a as object) as object
    m.log = []
    ev = { n: a.node, d: { id: a.id, purpose: a.node.purpose }, getRoSGNode: function() as object
            return m.n
        end function, getData: function() as object
            return m.d
        end function }
    if a.cancel = true
        onPickerCancelEvent(ev)
    else
        onPicked(ev)
    end if
    return { log: Util_join(m.log, ","), state: m.state }
end function

' (round 3) The title's ⋯ More menu (the deployed openMenu, a real DetailsMenu): Favourite and Watched
function openMore(a as dynamic) as object
    if m.state = "media" and m.inlineMedia
        m.menuBack = "media"
        openMenu("subs", "Subtitles", [{ id: "off", label: "Off" }], "off", [850, 400], invalid, 560)
        return menuInfo(invalid)
    end if
    m.menuBack = "buttons"
    openMenu("more", "More", [{ id: "fav", label: "Add to Favourites" }, { id: "watched", label: "Mark Watched" }], "", [456, 400], invalid, 560)
    return menuInfo(invalid)
end function

function menuInfo(a as dynamic) as object
    if m.menu = invalid then return { open: false, state: m.state }
    return { open: true, node: m.menu, focused: m.menu.hasFocus(), state: m.state }
end function

' The user picks a row / presses Back on the open menu (its observers run as on the device)
function chooseMenu(a as object) as object
    m.log = []
    if m.menu <> invalid
        if a.cancel = true
            m.menu.cancelled = true
        else
            m.menu.chosen = { id: a.id, purpose: m.menu.purpose }
        end if
    end if
    out = menuInfo(invalid)
    out.log = Util_join(m.log, ",")
    return out
end function

' A late chosen / cancelled event of menu a.node, already replaced (one the device had queued): the page's own
' observer, attached to that menu again, runs with it as the event's node
function lateMenu(a as object) as object
    m.log = []
    if a.cancel = true
        a.node.observeField("cancelled", "onMenuCancelled")
        a.node.cancelled = true
    else
        a.node.observeField("chosen", "onMenuChosen")
        a.node.chosen = { id: a.id, purpose: a.node.purpose }
    end if
    out = menuInfo(invalid)
    out.log = Util_join(m.log, ",")
    return out
end function

sub toggleFavourite()
    rec("fav")
end sub

sub toggleWatched()
    rec("watched")
end sub

sub rec(what as string)
    m.log.push(what)
end sub

' (review19 PR6) The page's focus observer by hand (no focusedChild observer here): after the scene's bar took the
' focus ("left") or gave it back through shellDown ("back"); covered: the page was hidden under another one
function shell(a as object) as object
    m.log = []
    if a.covered = true then m.top.visible = false
    onFocusChanged()
    m.top.visible = true
    return { state: m.state, log: Util_join(m.log, ","), focused: m.top.isInFocusChain() }
end function

sub refreshEndsAt()
end sub

sub onRefresh()
    rec("refresh")
end sub

sub queueThemeSong()
    rec("theme:queue")
end sub

sub enterOverview()
    m.state = "overview"
    rec("overview")
end sub

sub enterButtons(slideBack = true as boolean)
    m.state = "buttons"
    m.btnKeys.setFocus(true)
    rec("buttons")
end sub

sub enterMedia()
    m.state = "media"
    rec("media")
end sub

sub enterSeason()
    m.state = "season"
    rec("season")
end sub

sub enterRows()
    m.state = "rows"
    rec("rows")
end sub

sub enterAbout()
    m.state = "about"
    rec("about")
end sub

sub focusPlayButton()
    m.btn = 0
    enterButtons(false)
end sub

sub playKey()
    rec("playKey")
end sub

sub useButton()
    rec("use:" + m.btns[m.btn].id)
end sub

sub openFullText()
    rec("fullText")
end sub

sub seasonBarKey(key as string)
    rec("bar:" + key)
end sub

sub seasonMenu()
    rec("seasonMenu")
end sub

sub episodeMenu()
    rec("episodeMenu")
end sub

sub pageRow(forward as boolean)
    rec("page")
end sub

sub openTrackList(id as string)
    rec("track:" + id)
end sub

sub openTag()
    rec("tag")
end sub

sub stopThemeSong(why as string)
    rec("theme:" + why)
end sub

function tagGroupStart(dirn as integer) as integer
    return -1
end function

sub drawButtons()
end sub

sub drawSeasonBar()
end sub

sub drawOverviewFocus()
end sub

sub paintMedia()
end sub

sub drawTags(queued = false as boolean)
end sub

sub requestPlay(e as object, start as float)
    rec("play:" + Util_toText(e.Id) + "@" + Util_toText(Int(start)))
end sub

sub markPlayed(itemId as string, played as boolean, name = "" as string)
    rec("mark:" + itemId + ":" + Util_toText(played))
end sub

sub playTrailer(i as integer)
    rec("trailer:" + i.toStr())
end sub

sub loadSeriesPlay(mode as string)
    rec("series:" + mode)
end sub

sub useSeasonMenu(id as string)
    rec("season:" + id)
end sub

function subPrefKey() as string
    return "ser1"
end function

' The key harness isolates menu routing from stream selection.
sub updateSeriesSummary()
end sub
