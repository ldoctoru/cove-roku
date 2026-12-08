' (v1.10.5 CQ-01) An explicit subtitle reload (the same track picked again in the Subtitles menu) and the whole-track
' download on its way from before it, run by tests/scripts/v1105-components.test.js: loadTextSub, reuseSubLoad,
' staleSubLoads, subKeyFor, clearSubs, startSubLoad, startSubDownload, requestSubPart, onSubProbe, subCachePath,
' rememberSubCache and forgetSubCache are taken from build/staging/components/player/PlayerScreen.brs; the player
' around them is stubbed here. runSubTask records each request (the ApiTask), the test hands the answers to
' onSubProbe in the order it chooses, and showCues records what would be drawn.
sub Main()
    t_begin("subtitle-reload")
    t_case("old_whole_after_reload_dropped")
    t_sr_old_after_new_piece()
    t_case("old_whole_after_new_whole_dropped")
    t_sr_old_after_new_whole()
    t_case("restart_still_reuses_whole_in_flight")
    t_sr_restart_reuse()
    t_end()
end sub

' ---- the player around the extracted subs
sub t_sr_player()
    m.global = CreateObject("roSGNode", "Node")
    m.top = { server: { id: "srv1", url: "http://nas:8096", type: "emby", token: "tok", userId: "u1" }, item: { id: "item1" } }
    m.session = { mediaSourceId: "src1" }
    m.tracks = { subs: [{ index: 3, isText: true, language: "eng", label: "English" }], audio: [] }
    m.opts = { sub: 3, burn: false }
    m.replaySub = -1
    m.subLayer = { visible: true, cues: [], delay: 0, lift: 0 }
    m.subTimer = { control: "" }
    m.video = { position: 600.0, state: "playing" }
    m.started = true
    m.startAt = 0.0
    m.closing = false
    m.pending = []
    m.subGen = 0
    m.subFetching = false
    m.subUpTo = -1.0
    m.subsOn = false
    m.subCacheKey = ""
    m.subLoadReplay = false
    m.subWhole = {}
    m.subFresh = 0
    m.subFailed = false
    m.subAutoRetried = false
    m.subReload = false
    m.subIndex = -1
    m.subLoadClock = invalid
    m.reqs = []
    m.drawn = ""
end sub

sub runSubTask(req as object)
    m.reqs.push(req)
end sub

sub showCues(cues as object)
    m.drawn = cues[0].t
    m.subsOn = true
end sub

sub updateSubNote()
end sub

sub restartAt(at as float)
end sub

' ---- helpers
' The answer to request i: cues with text (one cue, before the piece's end), saved in its cache file if it had one
function t_sr_answer(i as integer, text as string) as object
    req = m.reqs[i]
    saved = ""
    if req.cacheTo <> invalid and req.tag.part = "whole" then saved = req.cacheTo
    return { code: 200, cues: [{ s: 1.0, e: 2.0, t: text }], tag: req.tag, savedTo: saved }
end function

function t_sr_wholes() as integer
    n = 0
    for each r in m.reqs
        if r.tag.part = "whole" then n = n + 1
    end for
    return n
end function

function t_sr_key() as string
    return subKeyFor(3)
end function

' The track loaded, its whole download on its way (request 1), then picked again: a new piece (request 2)
sub t_sr_loaded_then_reloaded()
    t_sr_player()
    loadTextSub()
    t_eq(m.reqs.count(), 1, "the piece asked")
    onSubProbe(t_sr_answer(0, "old piece"))
    t_eq(m.drawn, "old piece", "the first piece drawn")
    t_eq(m.reqs.count(), 2, "then the whole track asked")
    if m.reqs.count() = 2 then t_eq(m.reqs[1].tag.part, "whole", "request 1 is the whole track")
    ' (the same track picked again in the Subtitles menu: the player sets subReload, then loads)
    m.subReload = true
    loadTextSub()
    t_eq(m.reqs.count(), 3, "the reload asks again, from the server")
    if m.reqs.count() = 3 then t_eq(m.reqs[2].tag.part, "piece", "a new piece first")
    t_eq(subCachePath(t_sr_key()), "", "nothing cached for the track")
end sub

' Old whole released after the reload's piece: ignored; the reload's own whole is asked and used
sub t_sr_old_after_new_piece()
    t_sr_loaded_then_reloaded()
    if m.reqs.count() < 3 then return
    onSubProbe(t_sr_answer(2, "new piece"))
    t_eq(m.drawn, "new piece", "the reload's piece drawn")
    t_eq(t_sr_wholes(), 2, "the reload asks for its own whole track (not the one from before it)")
    onSubProbe(t_sr_answer(1, "old whole"))
    t_eq(m.drawn, "new piece", "the old whole track isn't drawn")
    t_eq(subCachePath(t_sr_key()), "", "nor cached")
    if t_sr_wholes() <> 2 then return
    t_ok(m.reqs[3].cacheTo <> m.reqs[1].cacheTo, "in a file of its own")
    t_ok(m.subWhole.doesExist(t_sr_key()), "the reload's whole still counted as on its way")
    onSubProbe(t_sr_answer(3, "new whole"))
    t_eq(m.drawn, "new whole", "the reload's whole track drawn")
    t_eq(subCachePath(t_sr_key()), m.reqs[3].cacheTo, "and cached (a later read gets the new one)")
end sub

' The opposite order: the reload's whole first, then the old one: the new one stays, on screen and in the cache
sub t_sr_old_after_new_whole()
    t_sr_loaded_then_reloaded()
    if m.reqs.count() < 3 then return
    onSubProbe(t_sr_answer(2, "new piece"))
    if t_sr_wholes() <> 2
        t_ok(false, "the reload asks for its own whole track")
        return
    end if
    onSubProbe(t_sr_answer(3, "new whole"))
    t_eq(m.drawn, "new whole", "the reload's whole track drawn")
    onSubProbe(t_sr_answer(1, "old whole"))
    t_eq(m.drawn, "new whole", "the old one, late, isn't drawn")
    t_eq(subCachePath(t_sr_key()), m.reqs[3].cacheTo, "the cache keeps the new one")
    t_eq(m.reqs.count(), 4, "nothing more asked")
end sub

' An ordinary restart (another audio track: cues cleared, the same track loaded again) still waits for the whole
' track on its way instead of asking again, and uses it
sub t_sr_restart_reuse()
    t_sr_player()
    loadTextSub()
    onSubProbe(t_sr_answer(0, "piece"))
    t_eq(m.reqs.count(), 2, "the whole track on its way")
    clearSubs()
    loadTextSub()
    t_eq(m.reqs.count(), 2, "the restart asks nothing new")
    t_ok(m.subFetching, "it waits for the whole track")
    onSubProbe(t_sr_answer(1, "whole"))
    t_eq(m.drawn, "whole", "the whole track asked before the restart is used")
    t_eq(subCachePath(t_sr_key()), m.reqs[1].cacheTo, "and cached")
end sub
