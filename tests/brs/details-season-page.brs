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
    meas.id = "tabMeasure"
    ' (one season: Right from the tabs goes straight to the pills)
    m.seasonList = [{ Id: "s1", Name: "Season 1", UserData: { UnplayedItemCount: 2 } }]
    m.seasonIndex = 0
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
    drawSeasonBar()
    return bar(invalid)
end function

' A key on the season bar
function press(a as object) as object
    m.log = []
    seasonBarKey(a.key)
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
    return { ids: Util_join(m.barIds, ","), at: m.barIds[m.barIdx], tabsOn: m.seasonTabs.focused, lit: lit }
end function

' ---- fakes

sub markPlayed(itemId as string, played as boolean, name = "" as string)
    rec("mark:" + itemId + ":" + Util_toText(played))
end sub

sub rebuildRowsNow()
    rec("rows")
end sub

sub selectSeason(i as integer, byUser as boolean)
    m.seasonIndex = i
    rec("select:" + i.toStr())
end sub

sub openPicker(purpose as string, title as string, options as object, selectedId as string, width = 620 as integer)
    rec("list:" + purpose)
end sub

function subPrefLabel() as string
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
