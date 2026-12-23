' (v1.22.0 summaries) A details page for tests/brs/details-look.brs (component DetailsSummaryPage): the deployed
' DetailsScreen openFullText / onTextClosed (the title's whole description from MORE), openEpisodeSummary /
' onEpisodeSummaryClosed (an episode's from its Options list) and episodeMenu (the list's entries) run in this
' component with a real TextPanel. Faked here: the choice list (openPicker records its entries), the card lookup and
' the stops' enter subs (recorded in m.log).

sub init()
    if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get() })
    m.btnKeys = m.top.createChild("Group")
    m.btnKeys.focusable = true
    m.rows = m.top.createChild("Group")
    m.rows.focusable = true
    m.rows.addFields({ rowItemFocused: [0, 0] })
    m.state = "buttons"
    m.textPanel = invalid
    m.picker = invalid
    m.menu = invalid
    m.barCueOff = false
    m.spokenKey = ""
    m.item = invalid
    m.menuEp = invalid
    m.shownEps = []
    m.listEntries = []
    m.log = []
end sub

' { item, spoilers }: the title on the page; hide-spoilers on or off
function setPage(a as object) as object
    m.item = a.item
    m.spoilerClock = invalid
    Prefs_setFlag("hideSpoilers", a.spoilers = true)
    return {}
end function

' { eps }: the season's episodes in the rows
function setEpisodes(a as object) as object
    m.shownEps = a.eps
    return {}
end function

' The page's full text open (from MORE): what the panel shows and where the remote is
function openMore(a as dynamic) as object
    m.log = []
    m.state = "overview"
    openFullText()
    return info(invalid)
end function

' The Options key on episode a.index: the list's entry ids and labels
function options(a as object) as object
    m.log = []
    m.state = "rows"
    m.listEntries = []
    m.rows.rowItemFocused = [a.index, 0]
    episodeMenu()
    ids = []
    labels = []
    for each o in m.listEntries
        ids.push(o.id)
        labels.push(o.label)
    end for
    return { ids: Util_join(ids, ","), labels: Util_join(labels, ","), caption: m.listCaption }
end function

' The list's "Read Summary" entry chosen for episode a.index
function readSummary(a as object) as object
    m.log = []
    m.menuEp = m.shownEps[a.index]
    m.state = "rows"
    openEpisodeSummary(m.menuEp)
    return info(invalid)
end function

' The panel closes (Back, OK or Left on it)
function close(a as dynamic) as object
    if m.textPanel <> invalid then m.textPanel.closed = true
    return info(invalid)
end function

function info(a as dynamic) as object
    out = { open: m.textPanel <> invalid, state: m.state, log: Util_join(m.log, ","), rowsFocus: m.rows.hasFocus() or m.btnKeys.hasFocus(), panelFocus: false }
    if m.textPanel <> invalid
        out.heading = m.textPanel.heading
        out.text = m.textPanel.text
        out.tagline = m.textPanel.tagline
        out.panelFocus = m.textPanel.hasFocus()
    end if
    return out
end function

sub openPicker(purpose as string, title as string, entries as object, selectedId as string, width = 620 as integer)
    m.listEntries = entries
    m.listCaption = title
end sub

function cardRef(row as integer, col as integer) as dynamic
    return { kind: "episodes", index: row }
end function

sub enterOverview()
    m.state = "overview"
    rec("overview")
end sub

sub drawOverviewFocus()
end sub

sub rec(what as string)
    m.log.push(what)
end sub
