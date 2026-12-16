' (review19 PR5) A series page for tests/brs/ok-cards.brs (component OkDetails): the deployed DetailsScreen
' onRowSelected (OK on a card of the rows under the header) and playKey (the Play key) run on this page. Faked here:
' the page's rows as a Group with the RowList fields (each row node carries rowKind, as newRow makes them), the
' lists those rows were built from (episodes with a resume point, extras, cast, collection, More Like This), and the
' play requests (requestPlay, playExtra), recorded instead of reaching the player.

sub init()
    m.rows = m.top.createChild("Group")
    m.rows.focusable = true
    m.rows.addFields({ rowItemSelected: [0, 0], rowItemFocused: [0, 0] })
    m.rows.addField("content", "node", false)
    m.item = { Id: "ser1", Type: "Series", Name: "Harbour" }
    m.state = "rows"
    m.epState = "ready"
    m.shownEps = [
        { Id: "ep1", Type: "Episode", Name: "Arrival", SeriesId: "ser1", SeriesName: "Harbour", ParentIndexNumber: 1, IndexNumber: 1, UserData: { Played: false } },
        { Id: "ep2", Type: "Episode", Name: "The Tide", SeriesId: "ser1", SeriesName: "Harbour", ParentIndexNumber: 1, IndexNumber: 2, RunTimeTicks: 30000000000, UserData: { PlaybackPositionTicks: 12000000000 } }
    ]
    m.extrasList = [{ Id: "x1", Type: "Trailer", Name: "Official Trailer" }]
    m.castList = [{ Id: "p1", Name: "Ana Lind" }]
    m.boxList = [{ Id: "bx1", Type: "BoxSet", Name: "Harbour Collection" }]
    m.includedList = []
    m.similarList = [{ Id: "sim1", Type: "Movie", Name: "Heat" }]
    m.kinds = ["episodes", "extras", "cast", "box", "similar"]
    root = createObject("roSGNode", "ContentNode")
    for each k in m.kinds
        row = root.createChild("ContentNode")
        row.addFields({ rowKind: k })
        n = 1
        if k = "episodes" then n = 2
        for i = 1 to n
            row.createChild("ContentNode")
        end for
    end for
    m.rows.content = root
    m.playedLog = ""
end sub

function okd_row(kind as string) as integer
    for i = 0 to m.kinds.count() - 1
        if m.kinds[i] = kind then return i
    end for
    return -1
end function

function okd_result() as object
    o = m.top.openItem
    if not Util_isAA(o) or o.id = invalid then o = invalid
    return { open: o, played: m.playedLog }
end function

function choose(a as object) as object
    m.top.openItem = {}
    m.playedLog = ""
    m.rows.rowItemSelected = [okd_row(a.row), a.at]
    onRowSelected()
    return okd_result()
end function

function press(a as object) as object
    m.top.openItem = {}
    m.playedLog = ""
    m.rows.rowItemFocused = [okd_row(a.row), a.at]
    playKey()
    return okd_result()
end function

sub requestPlay(e as object, start as dynamic)
    m.playedLog = Util_toText(e.Id) + "@" + Util_toText(Int(start))
end sub

sub playExtra(i as integer)
    m.playedLog = "extra" + Util_toText(i)
end sub

sub retryEpisodes()
end sub

sub requestCollectionPlay(target as object, start as dynamic)
end sub

function playTarget() as dynamic
    return invalid
end function
