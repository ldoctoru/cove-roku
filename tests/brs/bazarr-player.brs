' (v1.11) The player around Subtitles (Bazarr), run by tests/scripts/v111-bazarr.test.js: onBazarrClosed and
' resumeAfterPicker from the deployed build/staging/components/player/PlayerScreen.brs, onReady from
' components/player/SubtitlePanel.brs. The panel, the focus, the video and the requests are recorded here.
sub Main()
    t_begin("bazarr-player")
    t_case("closed_plays_on_and_focuses_the_player")
    t_bp_closed_resumes()
    t_case("closed_after_a_change_reads_the_tracks")
    t_bp_closed_changed()
    t_case("user_pause_stays")
    t_bp_user_pause()
    t_case("panel_row_only_when_set_up")
    t_bp_panel_row()
    t_end()
end sub

sub bp_reset(pausedByPicker as boolean)
    m.top = { item: { id: "m1", title: "Arrival" }, server: { url: "https://media", userId: "u1" }, tracks: [], selectedId: "-1", styles: [], bazarr: false }
    m.info = { Id: "m1", Type: "Movie", Name: "Arrival" }
    m.tracks = { subs: [{ index: 3, label: "English" }], audio: [] }
    m.video = { state: "paused", control: "" }
    m.picker = { purpose: "bazarr", unobserved: false, unobserveField: bp_unobserve }
    m.pausedByPicker = pausedByPicker
    m.closing = false
    m.calls = []
    m.requests = []
end sub

function bp_unobserve(field as string) as boolean
    m.unobserved = field
    return true
end function

sub closePicker()
    m.calls.push("closePicker")
    m.picker = invalid
end sub

sub focusPlayer()
    m.calls.push("focusPlayer")
end sub

sub resumeVideo()
    m.calls.push("resume")
    m.video.control = "resume"
    m.video.state = "playing"
end sub

sub subSearchRequest(method as string, path as string, tag as object, delay as integer)
    m.requests.push({ method: method, path: path, tag: tag, delay: delay })
end sub

sub keepVisible()
end sub

sub drawAll()
end sub

function bp_ev(data as object) as object
    return { d: data, getData: bp_getData }
end function

function bp_getData() as object
    return m.d
end function

sub t_bp_closed_resumes()
    bp_reset(true)
    flow = m.picker
    onBazarrClosed(bp_ev({ changed: false, itemId: "m1" }))
    t_eq(flow.unobserved, "closed", "the flow's answer unobserved")
    t_eq(Util_join(m.calls, ","), "closePicker,focusPlayer,resume", "closed, the player focused, playing again")
    t_eq(m.video.state, "playing", "not left paused")
    t_ok(not m.pausedByPicker, "the pause given back")
    t_eq(m.requests.count(), 0, "nothing changed: no request")
end sub

sub t_bp_closed_changed()
    bp_reset(true)
    onBazarrClosed(bp_ev({ changed: true, itemId: "m1" }))
    t_eq(m.requests.count(), 1, "the tracks read again")
    t_eq(m.requests[0].path, "/Users/u1/Items/m1?Fields=MediaSources,MediaStreams", "the item's streams")
    t_eq(m.requests[0].tag, { itemId: "m1", kind: "subRefresh" }, "as the player's own search does (the new one is chosen)")
    t_eq(m.requests[0].delay, 3000, "a moment later")
    t_eq(m.subsBefore, [{ index: 3, label: "English" }], "compared with the tracks before")
    t_eq(m.subTries, 0, "tries counted from 0")
    bp_reset(true)
    onBazarrClosed(bp_ev({ changed: true, itemId: "other" }))
    t_eq(m.requests.count(), 0, "a change for another title: nothing")
    bp_reset(true)
    m.closing = true
    onBazarrClosed(bp_ev({ changed: true, itemId: "m1" }))
    t_eq(m.requests.count(), 0, "the player closing: nothing")
end sub

sub t_bp_user_pause()
    bp_reset(false)
    onBazarrClosed(bp_ev({ changed: false, itemId: "m1" }))
    t_eq(Util_join(m.calls, ","), "closePicker,focusPlayer", "paused by the user before: stays paused")
    t_eq(m.video.state, "paused", "paused")
end sub

sub t_bp_panel_row()
    bp_reset(true)
    m.top.tracks = [{ id: "-1", label: "Off" }, { id: "3", label: "English" }]
    onReady()
    last = m.left[m.left.count() - 1]
    t_eq(last.id, "search", "not set up: Search last")
    m.top.bazarr = true
    onReady()
    last = m.left[m.left.count() - 1]
    t_eq(last, { action: true, id: "bazarr", label: "Subtitles (Bazarr)..." }, "set up: Subtitles (Bazarr)... under Search")
    t_eq(m.left[m.left.count() - 2].id, "search", "after Search")
end sub
