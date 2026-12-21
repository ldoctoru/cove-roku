' (review19 PR6) A series page's season bar for tests/brs/details-look.brs (component DetailsSeasonPage): the deployed
' DetailsScreen drawSeasonBar (with measureTabs, seasonNameOf, unwatchedIn, canFilterWatched, seasonName),
' seasonBarKey, useBar and useSeasonMenu run in this component, with the real UiSegTabs and UiPill pills. Faked here:
' what a pill leads to (markPlayed, the rows' rebuild, the subtitles list), recorded in m.log.

sub init()
    if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get() })
    m.seasonBar = m.top.createChild("Group")
    clip = m.seasonBar.createChild("Group")
    clip.id = "tabsClip"
    clip.addFields({ clippingRect: [] })
    m.seasonTabs = clip.createChild("UiSegTabs")
    m.barPills = m.seasonBar.createChild("Group")
    meas = m.top.createChild("Label")
    m.guide = m.top.createChild("Label")
    meas.font = Theme_monoFont("semibold", 24)
    meas.id = "tabMeasure"
    ' (one season: Right from the tabs goes straight to the pills)
    m.seasonList = [{ Id: "s1", Name: "Season 1", UserData: { UnplayedItemCount: 2 } }]
    m.seasonIndex = 0
    m.seasonGen = 0
    m.rowGen = 0
    m.rowGens = {}
    m.status = { text: "" }
    m.episodeStatus = {}
    m.rows = { opacity: 1, visible: true }
    m.elapsed = 0
    m.seasonTimer = { duration: 0.3 }
    m.epState = "ok"
    m.episodesSeason = 0
    m.epFetched = 3
    m.epTotal = 3
    m.showAllEps = false
    m.subLangs = []
    m.barIds = []
    m.barIdx = 0
    m.barId = "tabs"
    m.tabSig = ""
    m.pillSig = ""
    m.tabXs = []
    m.tabWs = []
    m.tabsViewW = 1000
    m.state = "season"
    m.picker = invalid
    m.menu = invalid
    m.spokenKey = ""
    m.log = []
    episodes({ played: [true, false, false] })
end sub

sub rec(what as string)
    m.log.push(what)
end sub

' The season's episodes as an answer leaves them: played flags in order; subs: the series' subtitle languages
function episodes(a as object) as object
    m.episodeList = []
    for i = 0 to a.played.count() - 1
        m.episodeList.push({ Id: "e" + i.toStr(), Name: "Episode " + (i + 1).toStr(), UserData: { Played: a.played[i] } })
    end for
    m.epFetched = m.episodeList.count()
    m.epTotal = m.episodeList.count()
    if a.subs = true then m.subLangs = [{ code: "ro", label: "Romanian" }]
    if a.subs = false then m.subLangs = []
    return {}
end function

' The bar drawn again (an answer redraws it); its controls and the focused one
function redraw(a as dynamic) as object
    if a <> invalid
        if a.remaining <> invalid then m.seasonList.push({ Id: "s2", Name: "Season 2", UserData: { UnplayedItemCount: a.remaining } })
        if a.multi = true
            m.tabsViewW = 260
            m.seasonList.push({ Id: "s2", Name: "Season 2" })
            m.seasonList.push({ Id: "s3", Name: "Season 3" })
        end if
        if a.selected <> invalid
            m.seasonIndex = a.selected
            m.episodesSeason = a.selected
            m.seasonList[a.selected].Name = "A very long season name that needs truncation"
            m.tabsViewW = 1000
            m.longSubs = true
        end if
        if a.special = true
            m.seasonList.unshift({ Id: "s0", Name: "Specials", IndexNumber: 0 })
            m.seasonIndex = 1
            m.episodesSeason = 1
        end if
        if a.state <> invalid then m.state = a.state
        if a.countReply = true
            updated = { Id: "s2", Name: "Season 2", UserData: { UnplayedItemCount: 7 } }
            onSeasonCounts({ Items: [m.seasonList[0], updated, m.seasonList[2]] })
            return bar(invalid)
        end if
    end if
    drawSeasonBar()
    return bar(invalid)
end function

' A key on the season bar
function press(a as object) as object
    m.log = []
    if a.at <> invalid then m.elapsed = a.at
    if a.page <> invalid
        m.top.server = { maxRating: "PG" }
        m.rowWait = {}
        if episodesAnswerWanted(a.page) then onEpisodes(a.page, a.page.start)
        out = bar(invalid)
        out.offset = m.offset
        out.empty = m.episodeStatus.visible
        out.state = m.epState
        return out
    end if
    if a.nextUp = true
        m.top.server = {}
        m.seasonByUser = false
        m.seasonWaiting = false
        if a.third = true then onNextUp({ Items: [{ Id: "e3", SeasonId: "s3" }] }) else onNextUp({ Items: [{ Id: "e2", SeasonId: "s2" }] })
    else if a.ms <> invalid
        m.elapsed = a.ms
        onSeasonTimer()
    else
        handled = onKeyEvent(a.key, true)
    end if
    out = bar(invalid)
    out.log = Util_join(m.log, ",")
    return out
end function

' { ids: "tabs,filter,...", at: the focused control's id, tabsOn, lit: the pill drawn focused ("" none) }
function bar(a as dynamic) as object
    lit = ""
    for i = 0 to m.barPills.getChildCount() - 1
        if m.barPills.getChild(i).focused then lit = m.barIds[i + 1]
    end for
    tabs = m.seasonTabs
    cursor = tabs.findNode("cursor")
    band = tabs.findNode("band")
    labels = tabs.findNode("labels")
    last = m.barPills.getChild(m.barPills.getChildCount() - 1)
    episode = ""
    if m.episodeList.count() > 0 then episode = m.episodeList[0].Id
    return {
        edge: m.barPills.translation[0] + last.translation[0] + last.controlWidth
        action: m.barPills.getChild(0).text
        hidden: m.rows.opacity = 0 or not m.rows.visible, waiting: m.tabDown = true
        label: tabs.items[0], guide: m.guide.text, selected: m.seasonIndex, episode: episode
        cur: tabs.cursorIndex, band: band.visible, bandX: band.translation[0]
        cursor: cursor.visible, x: cursor.translation[0], shift: tabs.translation[0]
        rightEdge: cursor.translation[0] + cursor.width + tabs.translation[0]
        firstRest: labels.getChild(0).color = Theme_mono().tabRest
        ids: Util_join(m.barIds, ","), at: m.barIds[m.barIdx], tabsOn: m.seasonTabs.focused, lit: lit
    }
end function

' ---- fakes

sub markPlayed(itemId as string, played as boolean, name = "" as string)
    rec("mark:" + itemId + ":" + Util_toText(played))
end sub

sub rebuildRowsNow()
    rec("rows")
end sub

sub getEpisodePage(seasonId as string, startIndex as integer)
    m.offset = startIndex
    rec("load:" + seasonId)
end sub

sub rebuildRows()
    drawSeasonBar()
end sub

sub openPicker(purpose as string, title as string, options as object, selectedId as string, width = 620 as integer)
    rec("list:" + purpose)
end sub

function subPrefLabel() as string
    if m.longSubs = true then return "Romanian - SUBRIP extended subtitle description"
    return "Romanian"
end function

function subPrefKey() as string
    return "ser1"
end function

function lateSeason(confirm as boolean) as object
    m.top.server = {}
    m.seasonByUser = false
    m.seasonWaiting = false
    m.seasonList.push({ Id: "s2", Name: "Season 2" })
    drawSeasonBar()
    if confirm then seasonBarKey("OK")
    reloads = m.log.count()
    onNextUp({ Items: [{ Id: "e2", SeasonId: "s2" }] })
    return { selected: m.seasonIndex, reloads: reloads }
end function

sub buildButtons()
end sub

function seasonClockMs() as integer
    return m.elapsed
end function

function rowsMayTakeFocus() as boolean
    return true
end function

sub enterButtons(restore as boolean)
    m.state = "buttons"
end sub

sub buildEpisodeNodes()
end sub

sub appendEpisodeNodes(items as object)
end sub

function seriesTarget() as dynamic
    return invalid
end function

sub ensureFirstEpisode()
end sub

function seasonReply(a as object) as object
    m.pending = []
    m.pageGen = 1
    m.isReleased = false
    m.top.server = {}
    m.seasonList = []
    m.seasonIndex = -1
    m.nextUpPending = false
    m.seasonByUser = false
    m.rowsTimed = false
    m.rowWait = {seasons:true}
    m.seasonsAnswered = false
    m.firstEpDone = false
    ev = {reply:{tag:{kind:"seasons",pg:1},code:200,json:a.json}, getRoSGNode:function() as dynamic
        return invalid
    end function, getData:function() as object
        return m.reply
    end function}
    onResponse(ev)
    for each refresh in a.refreshes
        onSeasonCounts(refresh)
    end for
    return {size:m.seasonList.count(), selected:m.seasonIndex, settled:m.seasonsAnswered and m.firstEpDone and m.rowWait.count() = 0, log:Util_join(m.log,","), state:m.state, seasons:m.seasonList}
end function
