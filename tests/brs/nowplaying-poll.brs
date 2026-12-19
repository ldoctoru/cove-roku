' (v1.10.4 AP-3 / UX-9) Now Playing's polling, run by tests/scripts/v1104-components.test.js: refresh, onSessions,
' onLiveSessions and onReleased are taken from build/staging/components/nowplaying/NowPlayingScreen.brs; the page
' around them is stubbed here. startPoll records each request (its tag) and showSessions each list drawn.
sub Main()
    t_begin("nowplaying-poll")
    t_case("slow_answer_after_newer_dropped")
    t_np_slow_after_newer()
    t_case("answers_in_order_applied")
    t_np_in_order()
    t_case("live_push_supersedes_running_poll")
    t_np_push_supersedes()
    t_case("stale_failure_shows_nothing")
    t_np_stale_failure()
    t_case("newer_failure_keeps_list")
    t_np_newer_failure()
    t_case("released_page_stops_poll")
    t_np_released()
    t_end()
end sub

' ---- the page around the extracted subs
function t_np_true() as boolean
    return true
end function

function t_np_count() as integer
    return GetGlobalAA().npCards
end function

sub t_np_unobserve(name as string)
    m.unobserved = name
end sub

sub t_np_page()
    g = GetGlobalAA()
    g.npCards = 0
    m.polls = []
    m.drawn = []
    m.top = { server: { id: "s1", url: "http://nas:8096", userId: "u1", type: "emby", token: "tok" }, suspended: false, released: false, isInFocusChain: t_np_true }
    m.timer = { control: "" }
    m.errorPanel = createObject("roSGNode", "Group")
    m.errorPanel.addField("message", "string", false)
    m.errorPanel.visible = false
    m.status = { text: "", visible: false }
    m.grid = { content: { getChildCount: t_np_count } }
    m.task = invalid
    m.liveAt = 0
    m.liveObserved = false
    m.pollGen = 0
    m.shownGen = 0
    ' (review19 PR8) the polls still out (NowPlayingScreen.init)
    m.pollTasks = []
end sub

function startPoll(req as object) as object
    task = { request: req, control: "RUN", unobserved: "", unobserveField: t_np_unobserve }
    m.polls.push(task)
    return task
end function

sub showSessions(sessions as object, srv as object)
    names = []
    for each s in sessions
        names.push(s.UserName)
    end for
    m.drawn.push(names.join(","))
    GetGlobalAA().npCards = sessions.count()
end sub

sub wantLive(isOn as boolean)
end sub

sub observeLive(isOn as boolean)
end sub

function nowSecs() as integer
    return 1000
end function

function t_np_ev(data as object) as object
    return { data: data, getData: function() as object
        return m.data
    end function }
end function

function t_np_answer(task as object, names as object) as object
    list = []
    for each n in names
        list.push({ UserName: n, NowPlayingItem: { Id: "i" + n } })
    end for
    return t_np_ev({ code: 200, json: list, tag: task.request.tag })
end function

sub t_np_push(names as object)
    list = []
    for each n in names
        list.push({ UserName: n, NowPlayingItem: { Id: "i" + n } })
    end for
    m.global = { liveSessions: { serverId: "s1", userId: "u1", list: list } }
    onLiveSessions()
end sub

' ---- cases
sub t_np_slow_after_newer()
    t_np_page()
    refresh()
    a = m.polls[0]
    refresh()
    b = m.polls[1]
    t_eq(a.request.tag.kind, "sessions", "poll A is a sessions request")
    t_eq(a.request.tag.gen, 1, "poll A tagged 1")
    t_eq(b.request.tag.gen, 2, "poll B tagged 2")
    ' B answers first (A is slow): B's list; A's older list (Bob still playing) comes later and is dropped
    onSessions(t_np_answer(b, ["Ann"]))
    t_eq(m.drawn.count(), 1, "B drawn")
    t_eq(m.drawn[0], "Ann", "B's list")
    onSessions(t_np_answer(a, ["Ann", "Bob"]))
    t_eq(m.drawn.count(), 1, "A's late answer not drawn")
    t_eq(m.shownGen, 2, "B stays the list on screen")
    ' the next poll (3) is newer: drawn
    refresh()
    onSessions(t_np_answer(m.polls[2], ["Ann", "Cy"]))
    t_eq(m.drawn.count(), 2, "poll 3 drawn")
    t_eq(m.drawn[1], "Ann,Cy", "poll 3's list")
end sub

sub t_np_in_order()
    t_np_page()
    refresh()
    refresh()
    onSessions(t_np_answer(m.polls[0], ["Ann", "Bob"]))
    onSessions(t_np_answer(m.polls[1], ["Ann"]))
    t_eq(m.drawn.count(), 2, "both drawn in order")
    t_eq(m.drawn[1], "Ann", "newest last")
end sub

sub t_np_push_supersedes()
    t_np_page()
    refresh()
    a = m.polls[0]
    ' a live push (Bob stopped) while poll A runs
    t_np_push(["Ann"])
    t_eq(m.drawn.count(), 1, "push drawn")
    onSessions(t_np_answer(a, ["Ann", "Bob"]))
    t_eq(m.drawn.count(), 1, "poll A (sent before the push) dropped")
    ' the push went quiet for 20 s: polling again, and its answer is drawn
    m.liveAt = 0
    refresh()
    t_eq(m.polls.count(), 2, "a new poll")
    t_eq(m.polls[1].request.tag.gen, 2, "tagged 2")
    onSessions(t_np_answer(m.polls[1], ["Ann", "Dee"]))
    t_eq(m.drawn.count(), 2, "poll after the push drawn")
    t_eq(m.drawn[1], "Ann,Dee", "its list")
end sub

sub t_np_stale_failure()
    t_np_page()
    refresh()
    refresh()
    onSessions(t_np_answer(m.polls[1], []))
    m.status.text = "Nothing is playing right now."
    onSessions(t_np_ev({ code: -1, json: invalid, error: "timeout", tag: m.polls[0].request.tag }))
    t_eq(m.status.text, "Nothing is playing right now.", "an old poll's failure doesn't replace the status")
end sub

sub t_np_newer_failure()
    t_np_page()
    refresh()
    refresh()
    onSessions(t_np_ev({ code: 500, json: invalid, error: "", tag: m.polls[1].request.tag }))
    t_eq(m.errorPanel.visible, true, "no cards: the Retry panel shows")
    onSessions(t_np_answer(m.polls[0], ["Ann", "Bob"]))
    t_eq(m.drawn.count(), 0, "an answer older than the newest one seen is dropped")
end sub

sub t_np_released()
    t_np_page()
    refresh()
    task = m.task
    m.top.released = true
    onReleased()
    t_eq(task.unobserved, "response", "the running poll is unobserved")
    t_eq(task.control, "stop", "and stopped")
    t_eq(m.task, invalid, "the page keeps no poll")
    t_eq(m.timer.control, "stop", "timer stopped")
end sub
