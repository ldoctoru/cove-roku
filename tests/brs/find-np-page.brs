' (review19 PR8) A Now Playing page for tests/brs/find-np.brs (component FindNowPlaying): the deployed
' NowPlayingScreen polling (refresh, startPoll, onSessions), the cards (showSessions, fillCard), OK (onSelected) and
' onReleased run on this page with the stand-in ApiTask (tests/brs/find-task.brs: the test answers each poll when it
' chooses). Faked here: the grid (a focusable Group with the MarkupGrid fields: a new content puts its focus on the
' first card, jumpToItem moves it) and the poll timer (a Node).

sub init()
    m.grid = m.top.createChild("Group")
    m.grid.focusable = true
    m.grid.addField("itemFocused", "integer", true)
    m.grid.addField("itemSelected", "integer", true)
    m.grid.addField("jumpToItem", "integer", true)
    m.grid.addField("content", "node", false)
    m.grid.content = createObject("roSGNode", "ContentNode")
    m.grid.observeField("content", "fn_gridReset")
    m.grid.observeField("jumpToItem", "fn_gridJump")
    m.grid.observeField("itemSelected", "onSelected")
    m.errorPanel = m.top.createChild("Group")
    m.errorPanel.visible = false
    m.status = m.top.createChild("Label")
    m.status.addFields({ busy: true })
    m.status.text = "Loading..."
    cnt = m.top.createChild("Label")
    cnt.id = "count"
    m.timer = m.top.createChild("Node")
    m.timer.addFields({ control: "" })
    ' (NowPlayingScreen.init's state)
    m.task = invalid
    m.spokenKey = ""
    m.liveAt = 0
    m.liveObserved = false
    m.cardKeys = ""
    m.cardSigs = []
    m.posterLogged = {}
    m.pollGen = 0
    m.shownGen = 0
    m.pollTasks = []
    m.allPolls = []
end sub

sub fn_gridReset()
    m.grid.itemFocused = 0
end sub

sub fn_gridJump()
    m.grid.itemFocused = m.grid.jumpToItem
end sub

function fn_session(user as string) as object
    return { Id: "sid-" + user, UserName: user, DeviceName: "TV", Client: "Cove", NowPlayingItem: { Id: "i-" + user, Name: "Film of " + user, Type: "Movie", ProductionYear: 2024, RunTimeTicks: 60000000000 }, PlayState: { PositionTicks: 15000000000, IsPaused: user = "bob", PlayMethod: "DirectPlay" } }
end function

' Interface: the timer fires (or the page is shown): a poll goes out; its generation
function poll(a = invalid as dynamic) as integer
    if m.top.server = invalid then m.top.server = { id: "s1", url: "http://nas:8096", userId: "u1", type: "emby", token: "tok" }
    refresh()
    if m.task <> invalid
        known = false
        for each t in m.allPolls
            if t.isSameNode(m.task) then known = true
        end for
        if not known then m.allPolls.push(m.task)
    end if
    return m.pollGen
end function

' Interface: { gen, users } poll gen answers with a session per user
function answer(a as object) as object
    for each t in m.allPolls
        if Util_toNumber(t.request.tag.gen) = a.gen
            list = []
            for each u in a.users
                list.push(fn_session(u))
            end for
            t.response = { code: 200, json: list, tag: t.request.tag }
        end if
    end for
    return probe()
end function

' Interface: { gen, list: [{ id, user, item, name }] } poll gen answers with these sessions, in this order (id
' "": a session without an Id; name: the playing item's, an episode's when given with series)
function answerList(a as object) as object
    list = []
    for each o in a.list
        s = fn_session(o.user)
        s.Id = o.id
        s.NowPlayingItem.Id = o.item
        if o.series <> invalid
            s.NowPlayingItem.Type = "Episode"
            s.NowPlayingItem.SeriesName = o.series
            s.NowPlayingItem.Name = o.name
            s.NowPlayingItem.ParentIndexNumber = 1
            s.NowPlayingItem.IndexNumber = o.episode
        end if
        list.push(s)
    end for
    for each t in m.allPolls
        if Util_toNumber(t.request.tag.gen) = a.gen then t.response = { code: 200, json: list, tag: t.request.tag }
    end for
    return probe()
end function

function focusCard(a as object) as object
    m.grid.setFocus(true)
    m.grid.itemFocused = a.i
    return probe()
end function

function choose(a as object) as dynamic
    m.top.action = {}
    m.grid.itemSelected = a.i
    act = m.top.action
    if not Util_isAA(act) or act.id = invalid then return { id: "", itemId: "", itemType: "" }
    return act
end function

function release(a = invalid as dynamic) as object
    m.top.released = true
    return probe()
end function

function probe(a = invalid as dynamic) as object
    who = []
    items = []
    keys = []
    c = m.grid.content
    if c <> invalid
        for i = 0 to c.getChildCount() - 1
            who.push(c.getChild(i).who)
            items.push(c.getChild(i).itemId)
            keys.push(c.getChild(i).sessionKey)
        end for
    end if
    observed = 0
    for each t in m.pollTasks
        observed = observed + 1
    end for
    return { cards: Util_join(who, ","), items: Util_join(items, ","), keys: Util_join(keys, ","), content: c, at: m.grid.itemFocused, status: m.status.text, statusShown: m.status.visible, busy: m.status.busy, count: m.top.findNode("count").text, pending: observed, shownGen: m.shownGen }
end function
