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
    t_case("old_player_task_late_keeps_new_player_file")
    t_sr_cross_player()
    t_case("old_player_task_discarded_on_close")
    t_sr_discarded_on_close()
    t_case("repeated_reloads_delete_superseded_files")
    t_sr_repeated_reloads()
    t_end()
end sub

' ---- the player around the extracted subs
sub t_sr_player(keepGlobal = false as boolean)
    ' (another player of the same session keeps m.global: the subtitle cache and its files are the session's)
    if not keepGlobal or m.global = invalid
        m.global = CreateObject("roSGNode", "Node")
        ' (a new session: tmp:/ starts empty, as after Cove exits; the file count on m.global starts again)
        for each f in t_sr_files()
            DeleteFile(f)
        end for
    end if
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

' (the ApiTask: its request, and discard as the player sets it)
sub runSubTask(req as object)
    m.reqs.push(req)
    m.pending.push({ request: req, discard: false, state: "run", isSameNode: t_sr_sameNode, unobserveField: t_sr_unobserve })
end sub

sub t_sr_unobserve(name as string)
end sub

function t_sr_sameNode(other as dynamic) as boolean
    return false
end function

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
' (the file written there, as ApiTask's saveCached writes it)
function t_sr_answer(i as integer, text as string) as object
    req = m.reqs[i]
    saved = ""
    if req.cacheTo <> invalid and req.tag.part = "whole"
        saved = req.cacheTo
        WriteAsciiFile(saved, text)
    end if
    return { code: 200, cues: [{ s: 1.0, e: 2.0, t: text }], tag: req.tag, savedTo: saved }
end function

' The session's subtitle files in tmp:/
function t_sr_files() as object
    out = []
    for each f in ListDir("tmp:/")
        if f.startsWith("cove-sub-") then out.push("tmp:/" + f)
    end for
    return out
end function

function t_sr_has(list as object, path as string) as boolean
    for each p in list
        if p = path then return true
    end for
    return false
end function

' The ApiTask's own save (deployed saveCached) of a whole-track answer, with the discard flag its player set
function t_sr_task_save(task as object, text as string) as object
    r = { code: 200, cues: [{ s: 1.0, e: 2.0, t: text }], text: text, tag: task.request.tag }
    player = m.top
    m.top = { discard: task.discard }
    saveCached(task.request, r)
    m.top = player
    r.text = invalid
    return r
end function

function t_sr_evData() as object
    return m.d
end function

function t_sr_evNode() as object
    return m.n
end function

' A player loaded, picked the track again, its piece answered and the reload's whole track asked (request 3)
sub t_sr_reloaded_whole_asked(keepGlobal as boolean)
    t_sr_player(keepGlobal)
    loadTextSub()
    onSubProbe(t_sr_answer(0, "old piece"))
    m.subReload = true
    loadTextSub()
    if m.reqs.count() > 2 then onSubProbe(t_sr_answer(2, "new piece"))
    t_eq(m.reqs.count(), 4, "loaded, reloaded and the reload's whole track asked")
end sub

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

' ---- (v1.10.5 CQ-01 round 2) output files of their own across players, superseded ones deleted

' Player A reloads and closes with its whole track still on its way; player B (same session) reloads the same
' track. A's task finishes after B published its own file: it can't have written into B's file, its answer is
' neither cached nor drawn, and its file is deleted.
sub t_sr_cross_player()
    t_sr_reloaded_whole_asked(false)
    if m.reqs.count() < 4 then return
    aReqs = m.reqs
    aTask = m.pending.peek()
    ' (Back: the player closes; its answers from now on go to onResponse's closing branch)
    m.closing = true
    t_sr_reloaded_whole_asked(true)
    if m.reqs.count() < 4 then return
    for each a in aReqs
        for each b in m.reqs
            if a.cacheTo <> invalid and b.cacheTo <> invalid then t_ok(a.cacheTo <> b.cacheTo, "A's output " + a.cacheTo + " isn't B's")
        end for
    end for
    onSubProbe(t_sr_answer(3, "B whole"))
    t_eq(m.drawn, "B whole", "B's whole track drawn")
    bPath = m.reqs[3].cacheTo
    t_eq(subCachePath(t_sr_key()), bPath, "B's file cached")
    ' (A's task ends now: its write lands before its player sees the answer, closed)
    late = { code: 200, cues: [{ s: 1.0, e: 2.0, t: "A whole" }], tag: aReqs[3].tag, savedTo: aReqs[3].cacheTo }
    WriteAsciiFile(aReqs[3].cacheTo, "A whole")
    b = { closing: m.closing, pending: m.pending }
    m.closing = true
    m.pending = [aTask]
    onResponse({ d: late, n: aTask, getData: t_sr_evData, getRoSGNode: t_sr_evNode })
    m.closing = b.closing
    m.pending = b.pending
    t_eq(m.drawn, "B whole", "A's late answer isn't drawn")
    t_eq(subCachePath(t_sr_key()), bPath, "the cache keeps B's file")
    t_eq(ReadAsciiFile(bPath), "B whole", "B's file holds B's track")
    files = t_sr_files()
    t_ok(not t_sr_has(files, aReqs[3].cacheTo) or aReqs[3].cacheTo = bPath, "A's late file deleted")
    t_ok(t_sr_has(files, bPath), "B's file kept")
end sub

' A task still on its way when its player closes is told to discard: its whole track isn't saved at all
sub t_sr_discarded_on_close()
    t_sr_reloaded_whole_asked(false)
    if m.reqs.count() < 4 then return
    task = m.pending.peek()
    before = t_sr_files().count()
    discardPending()
    t_ok(task.discard = true, "the whole track's task told to discard")
    r = t_sr_task_save(task, "A whole")
    t_eq(Util_toText(r.savedTo), "", "nothing saved")
    t_eq(t_sr_files().count(), before, "no file left in tmp:/")
    ' (a task its player still wants saves as before)
    keep = { request: task.request, discard: false }
    r = t_sr_task_save(keep, "kept")
    t_eq(Util_toText(r.savedTo), task.request.cacheTo, "a wanted task saves its file")
    DeleteFile(task.request.cacheTo)
end sub

' The track picked again ten times, each reload's whole track answered: every superseded file is deleted, one
' file is left for the track and the eviction list stays within 8
sub t_sr_repeated_reloads()
    t_sr_player()
    before = t_sr_files()
    loadTextSub()
    onSubProbe(t_sr_answer(0, "piece 0"))
    onSubProbe(t_sr_answer(1, "whole 0"))
    prev = subCachePath(t_sr_key())
    t_eq(prev, m.reqs[1].cacheTo, "the first whole track cached")
    for i = 1 to 10
        n = m.reqs.count()
        m.subReload = true
        loadTextSub()
        if m.reqs.count() <> n + 1 then exit for
        onSubProbe(t_sr_answer(n, "piece " + i.toStr()))
        if m.reqs.count() <> n + 2 then exit for
        onSubProbe(t_sr_answer(n + 1, "whole " + i.toStr()))
        cur = subCachePath(t_sr_key())
        t_eq(cur, m.reqs[n + 1].cacheTo, "reload " + i.toStr() + ": its whole track cached")
        t_eq(m.drawn, "whole " + i.toStr(), "reload " + i.toStr() + ": drawn")
        files = t_sr_files()
        t_ok(not t_sr_has(files, prev), "reload " + i.toStr() + ": the superseded file deleted")
        t_eq(files.count() - before.count(), 1, "reload " + i.toStr() + ": one file left for the track")
        prev = cur
    end for
    t_eq(m.reqs.count(), 22, "ten reloads, each a piece and a whole track")
    t_ok(m.global.subCacheOrder.count() <= 8, "the eviction list within 8")
    DeleteFile(prev)
end sub
