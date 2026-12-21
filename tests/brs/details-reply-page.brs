' (review19 PR6) A details page for tests/brs/details-look.brs (component DetailsReplyPage): the deployed DetailsScreen
' onResponse (with listOf and episodesAnswerWanted: which answers reach the page), onReleased / dropPending, the
' rows (buildRowsContent, cardRef, addRowSpec, newRow, shownEpisodes, canFilterWatched: one row per episode),
' OK and Play on them (onRowSelected, playKey, episodeOpenAction) and the buttons with the resume line
' (buildButtons, playTarget, seriesTarget, boxTarget, targetPending, showProgress) run in this component, and (fix
' round) another title loaded on the page: load, get, beginItem, clearHeader (with drawInfoRow, the skeletons,
' clearLogo, closeListName) and askAccount. Faked here: the RowList (a Group with its fields), what the answers lead
' to (recorded in m.log; the item's answer draws its name and asks for the account as showItem) and drawing.

sub init()
    if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get() })
    m.rows = m.top.createChild("Group")
    m.rows.focusable = true
    m.rows.addFields({ rowItemFocused: [], rowItemSelected: [0, 0], jumpToRowItem: [], rowItemSize: [], rowHeights: [], showRowLabel: [], rowSpacings: [], itemSize: [1840, 364] })
    m.rows.addField("content", "node", false)
    m.rows.visible = false
    m.seasonBar = m.top.createChild("Group")
    m.seasonBar.visible = false
    pr = m.top.createChild("Group")
    pr.id = "progressRow"
    pr.visible = false
    for each id in ["progFill", "progText"]
        n = pr.createChild("Label")
        n.id = id
    end for
    m.rowsTimer = m.top.createChild("Timer")
    m.seasonWait = m.top.createChild("Timer")
    m.kbTimer = m.top.createChild("Timer")
    headerNodes()
    m.wideArt = false
    m.compact = false
    m.moreW = 0
    m.lines = 0
    m.lower = m.top.createChild("Group")
    m.top.findNode("ovMore").translation = [0, 0]
    m.btnGroup.translation = [0, 0]
    m.pending = []
    m.sent = []
    m.loadedId = ""
    m.previewShown = false
    m.previewFor = ""
    m.previewSig = ""
    m.userAudioAsked = false
    m.userAudioDone = false
    m.kbDialog = invalid
    m.kbSeen = invalid
    m.textPanel = invalid
    m.hasMedia = true
    m.ovMore = true
    m.isFav = true
    m.isAdmin = false
    m.btnY = 300
    m.pageGen = 3
    m.isReleased = false
    m.itemTimed = true
    m.item = { Id: "ser1", Type: "Series", Name: "Station Eleven Nine" }
    m.seasonList = [{ Id: "sA", Name: "Season 1" }, { Id: "sB", Name: "Season 2" }]
    m.seasonIndex = 1
    m.seasonGen = 4
    m.nextUpGen = 1
    m.streamsFor = "ep2"
    m.rowWait = {}
    m.episodeList = []
    m.shownEps = []
    m.showAllEps = false
    m.epNodeById = {}
    m.epState = "ok"
    m.epDesc = invalid
    m.rowNodes = {}
    m.rowGens = {}
    m.rowGen = 0
    m.rowsSig = ""
    m.rowBuilds = 0
    m.jumpToEpisodes = false
    m.focusEpisodes = false
    m.state = "buttons"
    m.castList = []
    m.extrasList = []
    m.boxList = []
    m.includedList = []
    m.similarList = []
    m.trailers = []
    m.nextUp = invalid
    m.nextUpPending = false
    m.seasonsAnswered = true
    m.firstEpisode = invalid
    m.firstEpDone = true
    m.boxAnswered = true
    m.btns = []
    m.btn = 0
    m.focusPlay = true
    m.log = []
end sub

sub rec(what as string)
    m.log.push(what)
end sub

' The header's parts clearHeader / clearLogo reach (DetailsScreen.xml's ids)
sub headerNodes()
    for each id in ["title", "miniTitle", "epLine", "tagline", "ov0", "ov1", "ov2", "creditKey", "creditName", "ovMore"]
        l = m.top.createChild("Label")
        l.id = id
    end for
    for each id in ["ov", "credit", "infoRow", "ovSkel", "mediaRow", "header", "rowsBg"]
        g = m.top.createChild("Group")
        g.id = id
    end for
    hl = m.top.createChild("Poster")
    hl.id = "ovFocus"
    m.status = m.top.createChild("Label")
    m.episodeStatus = m.top.createChild("Label")
    m.btnGroup = m.top.createChild("Group")
    m.btnKeys = m.top.createChild("Group")
    m.btnKeys.focusable = true
    m.errorPanel = m.top.createChild("Group")
    m.errorPanel.visible = false
    m.about = m.top.createChild("Group")
    m.about.addFields({ focusIndex: -1 })
    m.slide = m.top.createChild("Group")
    m.slide.addFields({ control: "" })
    anim = m.top.createChild("Group")
    anim.id = "aboutAnim"
    anim.addFields({ control: "" })
    m.logo = m.top.createChild("Poster")
    m.logoNext = m.top.createChild("Poster")
    m.backdrop = ""
end sub

' (fix round) Title a.id on the page (MainScene's itemId; a.preview: the card's, if any; fresh: the page's first,
' nothing shown yet): the deployed load
function openTitle(a as object) as object
    m.log = []
    if a.fresh = true then m.item = invalid
    if a.preview <> invalid then m.top.preview = a.preview
    m.top.itemId = a.id
    load()
    return snap(invalid)
end function

' Title A drawn in full as showItem leaves it, its full text open with the remote (the page focused first)
function dress(a as dynamic) as object
    for each id in ["title", "miniTitle", "epLine", "tagline", "ov0", "ov1", "ov2", "creditKey", "creditName"]
        m.top.findNode(id).text = "A " + id
    end for
    m.top.findNode("infoRow").createChild("Label").text = "2025"
    m.top.findNode("mediaRow").createChild("Group")
    m.top.findNode("ovMore").visible = true
    m.top.findNode("ovFocus").visible = true
    m.top.findNode("progressRow").visible = true
    m.top.findNode("header").opacity = 0.0
    m.about.opacity = 1.0
    m.about.focusIndex = 1
    m.hasAbout = true
    m.btnGroup.createChild("Group")
    m.btnGroup.createChild("Group")
    m.backdrop = "http://srv/A/backdrop"
    m.logo.uri = "http://srv/A/logo"
    m.logo.visible = true
    m.logoReady = true
    m.status.text = ""
    p = m.top.createChild("Group")
    p.focusable = true
    p.addFields({ closed: false })
    m.textPanel = p
    m.top.setFocus(true)
    p.setFocus(true)
    ' (and the name keyboard of ⋯ More → New Collection, asked for A)
    kb = createObject("roSGNode", "Group")
    kb.addFields({ close: false, buttonSelected: -1, wasClosed: false })
    m.kbDialog = kb
    m.kbSeen = kb
    return snap(invalid)
end function

' What the page shows and what it sent: { texts: every header text joined, ... }
function snap(a as dynamic) as object
    texts = []
    for each id in ["title", "miniTitle", "epLine", "tagline", "ov0", "ov1", "ov2", "creditKey", "creditName"]
        texts.push(m.top.findNode(id).text)
    end for
    sent = []
    for each tag in m.sent
        sent.push(Util_toText(tag.kind) + ":" + Util_toText(tag.pg))
    end for
    return {
        texts: Util_join(texts, ""), info: m.top.findNode("infoRow").getChildCount(), media: m.top.findNode("mediaRow").getChildCount(),
        buttons: m.btnGroup.getChildCount(), more: m.top.findNode("ovMore").visible, moreFocus: m.top.findNode("ovFocus").visible,
        progress: m.top.findNode("progressRow").visible, header: m.top.findNode("header").opacity, about: m.about.opacity,
        hasAbout: m.hasAbout, backdrop: m.backdrop, logo: Util_toText(m.logo.uri), logoShown: m.logo.visible,
        panel: m.textPanel <> invalid, keysFocused: m.btnKeys.hasFocus(),
        status: m.status.text, title: m.top.findNode("title").text, sent: Util_join(sent, ","), pageGen: m.pageGen,
        log: Util_join(m.log, ","), isFav: m.isFav, kbOpen: m.kbDialog <> invalid, kbClosed: m.kbSeen <> invalid and m.kbSeen.close = true
    }
end function

' An ApiTask answer reaches the page: { kind, pg, code, json, ...tag fields }
function answer(a as object) as object
    m.log = []
    tag = { kind: a.kind }
    for each k in ["pg", "gen", "seasonId", "start", "epId", "itemId"]
        if a[k] <> invalid then tag[k] = a[k]
    end for
    code = 200
    if a.code <> invalid then code = a.code
    r = { tag: tag, code: code, json: a.json }
    ev = { r: r, getRoSGNode: function() as object
            return invalid
        end function, getData: function() as object
            return m.r
        end function }
    onResponse(ev)
    return { log: Util_join(m.log, ",") }
end function

function setPage(a as object) as object
    if a.pageGen <> invalid then m.pageGen = a.pageGen
    if a.seasonIndex <> invalid then m.seasonIndex = a.seasonIndex
    if a.seasonGen <> invalid then m.seasonGen = a.seasonGen
    if a.item <> invalid then m.item = a.item
    if a.nextUp <> invalid then m.nextUp = a.nextUp
    if a.state <> invalid then m.state = a.state
    return {}
end function

function release(a as dynamic) as object
    m.top.released = true
    onReleased()
    return { released: m.isReleased }
end function

' The lists the rows are built from: { episodes: [items], cast: [items], similar: [items], extras: [items] }
function lists(a as object) as object
    srv = m.top.server
    m.episodeList = []
    m.epNodeById = {}
    if a.episodes <> invalid
        m.episodeList = a.episodes
        m.epDesc = Prefs_showEpisodeDescription()
        appendEpisodeNodes(a.episodes)
    end if
    m.castList = []
    m.similarList = []
    m.extrasList = []
    m.rowNodes = {}
    for each k in ["cast", "similar", "extras"]
        list = a[k]
        if list = invalid then list = []
        nodes = []
        for each x in list
            if k = "cast"
                nodes.push(Items_personNode(srv, x))
            else
                nodes.push(Items_node(srv, x, k = "extras"))
            end if
        end for
        m.rowNodes[k] = nodes
        m.rowGen = m.rowGen + 1
        m.rowGens[k] = m.rowGen
        if k = "cast" then m.castList = list
        if k = "similar" then m.similarList = list
        if k = "extras" then m.extrasList = list
    end for
    return {}
end function

function build(a as dynamic) as object
    m.log = []
    buildRowsContent()
    out = { visible: m.rows.visible, rows: 0, kinds: [], children: [], epIndex: [], sizes: m.rows.rowItemSize, labels: m.rows.showRowLabel, jump: m.rows.jumpToRowItem, log: Util_join(m.log, ",") }
    c = m.rows.content
    if c <> invalid and m.rows.visible
        out.rows = c.getChildCount()
        for i = 0 to c.getChildCount() - 1
            row = c.getChild(i)
            out.kinds.push(row.rowKind)
            out.children.push(row.getChildCount())
            if row.hasField("epIndex")
                out.epIndex.push(row.epIndex)
            else
                out.epIndex.push(-1)
            end if
        end for
    end if
    return out
end function

function focusAt(a as object) as object
    m.rows.rowItemFocused = [a.row, a.col]
    return {}
end function

function ref(a as object) as object
    r = cardRef(a.row, a.col)
    if r = invalid then return { found: false }
    out = { found: true, kind: r.kind, index: r.index }
    if r.node.hasField("epSub") then out.caption = r.node.epSub
    if r.node.hasField("epBadge") then out.badge = r.node.epBadge
    return out
end function

function choose(a as object) as object
    m.log = []
    m.top.openItem = {}
    m.state = "rows"
    m.rows.rowItemSelected = [a.row, a.col]
    onRowSelected()
    o = m.top.openItem
    if not Util_isAA(o) or o.id = invalid then o = invalid
    return { open: o, log: Util_join(m.log, ",") }
end function

function playOn(a as object) as object
    m.log = []
    m.top.openItem = {}
    m.state = "rows"
    m.rows.rowItemFocused = [a.row, a.col]
    playKey()
    return { log: Util_join(m.log, ",") }
end function

' The header buttons for the title (setPage item / nextUp first): their ids, the focused one, the resume line
function buttons(a as dynamic) as object
    m.btns = []
    m.btn = 0
    m.focusPlay = true
    buildButtons()
    ids = []
    for each b in m.btns
        ids.push(Util_toText(b.id))
    end for
    pr = m.top.findNode("progressRow")
    return { ids: Util_join(ids, ","), focused: Util_toText(m.btns[m.btn].id), label: Util_toText(m.btns[0].label), progress: pr.visible, remain: m.top.findNode("progText").text }
end function

' ---- fakes

sub detailsMark(what as string)
end sub

sub setRowNodes(kind as string, list as object)
    rec("rows:" + kind + ":" + list.count().toStr())
end sub

sub rowAnswered(kind as string)
    rec("answered:" + kind)
end sub

sub onEpisodes(json as object, startIndex = 0 as integer)
    rec("episodes:" + Util_toText(listOf(json).count()))
end sub

sub onEpisodesFailed(r as object)
    rec("episodesFailed")
end sub

sub onEpisodeStreams(json as object)
    rec("streams")
end sub

sub onSeasons(json as object)
    rec("seasons")
end sub

sub onSeasonCounts(json as dynamic)
    rec("counts")
end sub

sub onNextUp(json as dynamic)
    rec("nextUp")
end sub

' (as showItem: the title's name drawn, the account's settings asked for once per page)
sub onItemRated(it as object)
    rec("item:" + Util_toText(it.Id))
    m.item = it
    m.top.findNode("title").text = Util_toText(it.Name)
    askAccount()
end sub

sub showLoadError(text as string)
    rec("loadError")
end sub

sub onFavourite(r as object)
    rec("fav")
end sub

sub onWatched(r as object)
    rec("watched")
end sub

sub onTrailers(r as object)
    rec("trailers")
end sub

sub onExtras(r as object)
    rec("extras")
end sub

sub onSeriesPlay(r as object)
    rec("seriesPlay")
end sub

sub takeFirstEpisode(list as object)
    rec("firstEp")
end sub

sub onUserAudio(r as object)
    rec("userAudio")
end sub

sub onLists(r as object)
    rec("lists")
end sub

sub onListAdd(r as object)
    rec("listAdd")
end sub

sub onRefreshMeta(r as object)
    rec("refreshMeta")
end sub

sub onThemeSongs(r as object)
    rec("themeSongs")
end sub

sub send(method as string, path as string, tag as object)
    if tag.pg = invalid then tag.pg = m.pageGen
    m.sent.push(tag)
    rec("send:" + Util_toText(tag.kind))
end sub

sub showPreview(p as object)
    rec("preview")
    m.previewShown = true
end sub

function itemPath() as string
    return "/Users/u1/Items/" + m.top.itemId
end function

sub renderHeaderArt()
end sub

sub setBackdrop(sourceUrl as string)
    m.backdrop = sourceUrl
end sub

sub applyAdmin(isAdminUser as boolean)
    m.isAdmin = isAdminUser
end sub

sub stopThemeSong(why as string)
end sub

sub closeMenu()
end sub

sub closePicker()
end sub

sub drawButtons()
end sub

function panelFit(kind as string) as object
    a = DetailsLook_art(kind)
    m.logoH = a.logoH
    m.colW = a.colW
    m.wideArt = a.wide
    m.inlineMedia = true
    m.compact = true
    m.logoReady = false
    m.state = "rows"
    m.moreW = 90
    m.lines = 3
    m.top.findNode("epLine").text = "Episode"
    m.top.findNode("tagline").text = "Tagline"
    drawInfoRow([{ kind: "text", text: string(200, "W") }])
    setCredit("Director: " + string(200, "W"))
    m.top.findNode("progressRow").visible = true
    m.mediaPills = [{ x: 0, w: 56 }]
    btn = m.btnGroup.createChild("UiPill")
    btn.translation = [0, 0]
    layoutHeader()
    first = m.top.findNode("infoRow")
    meta = first.getChild(0)
    name = m.top.findNode("creditName")
    if a.wide then first = m.top.findNode("epLine")
    edge = m.top.findNode("progressRow").translation[1] + 28
    result = { gap: first.translation[1] - a.logoH, x: a.colX,
        bounded: meta.width = a.colW and name.width + name.translation[0] = a.colW,
        clear: DetailsLook_top() + edge < m.restY, bottom: edge - m.btnY }
    m.mediaPills = []
    m.lines = 0
    drawInfoRow([])
    m.top.findNode("epLine").text = ""
    m.top.findNode("tagline").text = ""
    m.top.findNode("creditKey").text = ""
    m.top.findNode("progressRow").visible = false
    layoutHeader()
    result.inset = m.btnY - a.logoH
    result.sparse = m.restY
    return result
end function

sub drawSeasonBar()
end sub

sub enterButtons(slideBack = true as boolean)
    m.state = "buttons"
    rec("enterButtons")
end sub

sub enterRows()
    rec("enterRows")
end sub

function rowsMayTakeFocus() as boolean
    return m.allowFocus = true
end function

sub buildEpisodeNodes()
end sub

sub loadEpisodes(index as integer)
end sub

function episodeStatusNode() as object
    n = createObject("roSGNode", "ContentNode")
    n.addFields({ epRow: true, statusCard: true })
    return n
end function

sub retryEpisodes()
    rec("retry")
end sub

sub requestPlay(e as object, start as float)
    rec("play:" + Util_toText(e.Id) + "@" + Util_toText(Int(start)))
end sub

sub playExtra(i as integer)
    rec("extra:" + i.toStr())
end sub

sub requestCollectionPlay(target as object, start as float)
    rec("collection:" + Util_toText(target.Id))
end sub

function episodeFocus(a as object) as object
    openTitle({ id: "A", fresh: true })
    m.focusEpisodes = true
    m.jumpToEpisodes = true
    if a.replace then openTitle({ id: "B" })
    m.item = { Id: m.top.itemId, Type: "Series" }
    m.allowFocus = true
    if a.tabs = true
        m.focusEpisodes = false
        m.jumpToEpisodes = false
        m.state = "season"
        if a.left = true then m.state = "buttons"
        m.barIdx = 0
        m.tabDown = true
        m.seasonIndex = 1
        m.episodesSeason = 1
    end if
    m.epState = "ok"
    lists(a)
    out = build(invalid)
    out.pending = m.focusEpisodes or m.jumpToEpisodes or m.tabDown = true
    return out
end function

function versionCount() as integer
    return 2
end function

sub openMenu(purpose, title, options, selected, anchor, extra, width)
    m.choice = { title: title, options: options, selected: selected, x: anchor[0] }
end sub

function mediaFit(kind as string) as object
    m.actionHint = m.top.createChild("Label")
    m.mediaHint = m.top.createChild("Label")
    m.item = { Type: kind }
    m.tracks = { audio: [{ index: 2, label: "English descriptive audio surround 7.1" }], subs: [{ index: 4, label: "French" }] }
    m.opts = { audio: 2, sub: 4, maxBitrate: 10000000, sourceId: "a" }
    m.versions = [{ id: "a", label: "Director cut" }, { id: "b", label: "Other" }]
    m.compact = true
    m.inlineMedia = true
    m.hasMedia = true
    m.isFav = false
    m.btns = []
    for each id in DetailsHead_headerButtonIds(kind, true, true, 1)
        m.btns.push({ id: id, label: "Resume" })
    end for
    buildButtonNodes(false)
    m.colX = 100
    m.colW = DetailsLook_art(kind).colW
    m.mediaPills = []
    row = m.top.findNode("mediaRow")
    row.translation = [0, 400]
    row.removeChildrenIndex(row.getChildCount(), 0)
    w = mediaParts(row, 16)
    m.state = "media"
    m.mediaIdx = 1
    paintMedia()
    result = { hint: m.mediaHint.text, fits: w <= m.colW, controls: [], version: m.mediaPills[3].lbl.text, arrow: m.mediaPills[3].chev.uri }
    for i = 0 to 2
        p = m.mediaPills[i]
        group = row.getChild(i)
        glyph = group.getChild(1)
        openTrackList(p.id)
        result.controls.push({ count: group.getChildCount(), uri: glyph.uri, tint: glyph.blendColor, bg: p.bg.uri, w: p.w, h: p.bg.height, speech: p.speech, menu: m.choice, x: p.x })
    end for
    m.versions[0].label = string(120, "W")
    m.mediaIdx = 3
    m.state = "rows"
    m.logoH = 150
    m.moreW = 90
    m.logoReady = false
    buildMediaRow()
    layoutHeader()
    last = m.btnGroup.getChild(5)
    v = m.mediaPills[3]
    result.fits = result.fits and row.translation[0] + v.x + v.w <= m.colW and row.translation[0] > last.translation[0] + last.controlWidth
    result.centered = row.translation[1] = m.btnY + 10 and last.translation[1] = 10
    result.divider = row.getChildCount() = 5
    result.summary = m.mediaHint.text
    m.state = "buttons"
    m.btn = 1
    m.btns[1] = { id: "fav" }
    paintMedia()
    result.action = m.actionHint.text
    m.state = "rows"
    m.opts.sub = -1
    buildMediaRow()
    result.changed = m.mediaHint.text
    result.hidden = not m.actionHint.visible
    m.tracks.audio = []
    m.tracks.subs = []
    buildMediaRow()
    result.kept = m.mediaPills[m.mediaIdx].id
    m.hasMedia = false
    buildMediaRow()
    result.empty = row.getChildCount() = 0 and not m.mediaHint.visible
    m.item = { Type: "Series", Id: "series" }
    m.nextUp = { Id: "next", Type: "Episode" }
    m.opts.maxBitrate = 0
    m.seriesStreams = { Id: "next", MediaStreams: [{ Type: "Audio", Index: 1, DisplayTitle: "English 5.1", Language: "eng" }, { Type: "Video", Width: 1920, Height: 1080 }] }
    updateSeriesSummary()
    result.series = m.summary
    m.nextUp = { Id: "another" }
    updateSeriesSummary()
    result.other = m.summary
    return result
end function
