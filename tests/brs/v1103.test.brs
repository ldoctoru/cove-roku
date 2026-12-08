' v1.10.3 "Resume point and sign-in safety" (review 18): PL-1 + JX-6, PL-2, SE-01, SE-04

function t_v1103_session() as object
    return { itemId: "i1", mediaSourceId: "ms1", playSessionId: "ps1", method: "DirectPlay" }
end function

' ---- PL-1: Back before the first frame keeps the resume point
sub test_v1103_pl1_back_before_first_frame_keeps_resume()
    ' resumed at 40:00 (Rewind on resume would start at 39:50): the Video node still reads 0
    at = Playback_stopPositionSecs(false, 0, 0, 2400)
    t_eq(at, 2400, "loading: the title's own resume point, not 0 and not the rewound start")
    body = ParseJson(Playback_reportBody(t_v1103_session(), at, false))
    t_eq(body.PositionTicks, 24000000000&, "Stopped carries 40:00 in ticks")
    t_eq(body.Failed, invalid, "Back while loading is not a failure")
end sub

sub test_v1103_pl1_not_started_after_restart_uses_last_position()
    ' a restart mid-film (audio switch at 30:00), Back while the new stream loads
    t_eq(Playback_stopPositionSecs(false, 0, 1800, 2400), 1800, "the last reported position wins over the title's start")
    t_eq(Playback_stopPositionSecs(false, 0, 0, 0), 0, "a title from the start stays at 0")
end sub

sub test_v1103_pl1_failed_start_reports_failed()
    t_ok(Playback_stopFailed(false, true), "error panel before the first frame: failed")
    t_ok(not Playback_stopFailed(false, false), "Back while loading: not failed")
    t_ok(not Playback_stopFailed(true, true), "a session that played: not failed")
    at = Playback_stopPositionSecs(false, 0, 0, 2400)
    body = ParseJson(Playback_reportBody(t_v1103_session(), at, false, -1, -1, Playback_stopFailed(false, true)))
    t_eq(body.Failed, true, "Failed: true in the Stopped body")
    t_eq(body.PositionTicks, 24000000000&, "with the original start position")
end sub

sub test_v1103_pl1_normal_stop_unchanged()
    t_eq(Playback_stopPositionSecs(true, 1234.5, 1200, 2400), 1234.5, "playing: the Video node's position")
    t_eq(Playback_stopPositionSecs(true, 0, 1200, 2400), 0, "playing at 0: unchanged (report() keeps the last position)")
    text = Playback_reportBody(t_v1103_session(), 1234.5, false, 2, 3)
    t_eq(text.instr("Failed"), -1, "no Failed key on a normal stop")
    body = ParseJson(text)
    t_eq(body.PositionTicks, 12340000000&, "position in ticks")
    t_eq(body.AudioStreamIndex, 2, "audio index kept")
    t_eq(body.SubtitleStreamIndex, 3, "subtitle index kept")
end sub

' ---- PL-2: seek keys wait for the first frame
sub test_v1103_pl2_seek_ignored_until_first_frame()
    t_ok(not Playback_seekReady(false, false), "no session yet: no seek")
    t_ok(not Playback_seekReady(true, false), "session, loading ring (no first frame): no seek")
    t_ok(Playback_seekReady(true, true), "playing: seeks work")
    t_ok(not Playback_seekReady(false, true), "no session: no seek")
end sub

sub test_v1103_pl2_voice_seek_commands()
    for each c in ["forward", "rewind", "replay", "startover", "seek"]
        t_ok(Playback_isSeekCommand(c), c + " moves the position")
    end for
    for each c in ["play", "pause", "stop", "next", "skip", ""]
        t_ok(not Playback_isSeekCommand(c), c + " is not a seek")
    end for
end sub

' ---- SE-01: a changed origin never receives a saved token
sub t_v1103_clearRegistry()
    sec = CreateObject("roRegistrySection", "Cove")
    for each k in sec.getKeyList()
        sec.delete(k)
    end for
    ' (v1.10.4 SE-04: and the keys noted for this session)
    Util_setUndoNotes({})
end sub

sub t_v1103_twoProfiles()
    Util_writeText("servers", FormatJson([{ id: "abc", name: "My NAS", url: "http://nas:8096", type: "emby", version: "4.8", cur: "u1", users: [{ i: "u1", n: "Ann", t: "tok1", a: "", p: "salthash" }, { i: "u2", n: "Bob", t: "tok2", a: "" }] }]))
end sub

sub test_v1103_se01_addressMovePlan()
    t_eq(Servers_addressMovePlan("http://nas:8096", "http://nas:8096/", true), "same", "same origin (trailing slash): no move")
    t_eq(Servers_addressMovePlan("http://nas:8096", "https://nas:8096", true), "ask", "scheme changed: ask")
    t_eq(Servers_addressMovePlan("http://nas:8096", "http://nas:8920", true), "ask", "port changed: ask")
    t_eq(Servers_addressMovePlan("http://nas:8096", "http://nas2:8096", true), "ask", "host changed: ask")
end sub

sub test_v1103_se01_addressMoveResult()
    t_eq(Servers_addressMoveResult("abc", "", 200), "reject", "an answer without a server Id is rejected")
    t_eq(Servers_addressMoveResult("abc", "xyz", 200), "reject", "another server's Id is rejected")
    t_eq(Servers_addressMoveResult("", "", 200), "reject", "no saved Id: rejected")
    t_eq(Servers_addressMoveResult("abc", "abc", 200), "signin", "same Id at a changed origin: a fresh sign-in")
    t_eq(Servers_addressMoveResult("abc", "abc", 401), "unverified", "refused: nothing changes")
    t_eq(Servers_addressMoveResult("abc", "abc", -1), "unverified", "no answer: nothing changes")
    t_eq(Servers_addressMoveResult("abc", "abc", 500), "unverified", "server error: nothing changes")
    t_eq(Servers_addressMoveResult("abc", "abc", 404), "unverified", "not found: nothing changes")
end sub

sub test_v1103_se01_identity_check_carries_no_token()
    t_v1103_clearRegistry()
    t_v1103_twoProfiles()
    prev = Servers_find("abc")
    t_eq(prev.token, "tok1", "saved sign-in at the old address")
    ' the probed server at the new address, even as a copy of the saved record with its token on top
    target = {}
    target.append(prev)
    target.url = "https://nas.example.com"
    for each kind in ["emby", "jellyfin"]
        target.type = kind
        rq = Servers_moveIdentityRequest(target)
        t_eq(rq.path, "/System/Info/Public", kind + ": the public endpoint")
        t_ok(not rq.withToken, kind + ": asked without a token")
        t_eq(rq.server.url, "https://nas.example.com", kind + ": at the new address")
        t_eq(Util_toText(rq.server.token), "", kind + ": no token in the request's server")
        t_eq(Util_toText(rq.server.userId), "", kind + ": no user either")
        for each withToken in [rq.withToken, true]
            h = Api_headers(rq.server, withToken)
            text = FormatJson(h)
            t_eq(text.instr("tok1"), -1, kind + ": no saved token in any header")
            t_eq(text.instr("Token="), -1, kind + ": no Token= field")
            t_ok(not h.doesExist("X-Emby-Token"), kind + ": no X-Emby-Token")
        end for
    end for
    t_v1103_clearRegistry()
end sub

sub test_v1103_se01_move_needs_fresh_signin()
    t_v1103_clearRegistry()
    t_v1103_twoProfiles()
    probed = { id: "abc", name: "My NAS", url: "https://nas.example.com", type: "emby", version: "4.9", userId: "u1", token: "tok1" }
    rec = Servers_movedRecord(probed)
    t_eq(rec.token, "", "the moved record carries no token")
    t_eq(rec.userId, "", "and no active user")
    t_ok(Servers_upsert(rec), "saved")
    s = Servers_find("abc")
    t_eq(s.url, "https://nas.example.com", "new address saved")
    t_eq(s.name, "My NAS", "the user's own name kept")
    t_eq(s.token, "", "no active token at the new address")
    t_eq(Servers_sessions(s).count(), 0, "no profile keeps a token at the new origin")
    t_eq(Servers_profiles(s).count(), 2, "both profiles stay, to sign in again")
    t_ok(Servers_profiles(s)[0].hasPin, "a profile's PIN stays")
    text = Util_readText("servers")
    t_eq(text.instr("tok1"), -1, "old token 1 gone from storage")
    t_eq(text.instr("tok2"), -1, "old token 2 gone from storage")
    t_v1103_clearRegistry()
end sub

sub test_v1103_se01_same_origin_keeps_signins()
    t_v1103_clearRegistry()
    t_v1103_twoProfiles()
    prev = Servers_find("abc")
    prev.url = "http://nas:8096/"
    t_ok(Servers_upsert(prev), "saved")
    t_eq(Servers_sessions(Servers_find("abc")).count(), 2, "same origin: both profiles stay signed in")
    t_v1103_clearRegistry()
end sub

' ---- SE-04: a refused registry write is reported, nothing looks done
sub t_v1103_failWrites(isOn as boolean)
    v = "0"
    if isOn then v = "1"
    CreateObject("roRegistrySection", "__mockFail").write("writes", v)
end sub

sub test_v1103_se04_mock_switch()
    t_v1103_clearRegistry()
    t_v1103_failWrites(true)
    t_ok(not Util_writeText("probe", "x"), "the switch makes writes fail")
    t_v1103_failWrites(false)
    t_ok(Util_writeText("probe", "x"), "and off again")
    t_v1103_clearRegistry()
end sub

sub test_v1103_se04_signout_failure_keeps_profile()
    t_v1103_clearRegistry()
    t_v1103_twoProfiles()
    t_v1103_failWrites(true)
    t_ok(not Servers_removeUser("abc", "u2"), "sign out of an inactive profile: failure reported")
    t_ok(not Servers_removeUser("abc", "u1"), "sign out of the active profile: failure reported")
    t_v1103_failWrites(false)
    s = Servers_find("abc")
    t_eq(Servers_profiles(s).count(), 2, "both profiles still saved")
    t_eq(Servers_sessions(s).count(), 2, "both still signed in (no partial state)")
    t_eq(s.userId, "u1", "the active profile unchanged")
    t_v1103_clearRegistry()
end sub

sub test_v1103_se04_signout_success()
    t_v1103_clearRegistry()
    t_v1103_twoProfiles()
    t_ok(Servers_removeUser("abc", "u1"), "local sign out saved (no server needed)")
    s = Servers_find("abc")
    t_eq(Servers_profiles(s).count(), 1, "one profile left")
    t_eq(s.userId, "", "no active profile")
    t_v1103_clearRegistry()
end sub

sub test_v1103_se04_server_removal_failure_keeps_everything()
    t_v1103_clearRegistry()
    t_v1103_twoProfiles()
    Util_writeText("active", "abc")
    Util_writeText("homeRows:abc", "[1]")
    t_v1103_failWrites(true)
    t_ok(not Servers_remove("abc"), "removal failure reported")
    t_v1103_failWrites(false)
    t_ok(Servers_find("abc") <> invalid, "the server is still saved")
    t_eq(Util_readText("active"), "abc", "still the active server")
    t_eq(Util_readText("homeRows:abc"), "[1]", "its settings were not forgotten")
    t_v1103_clearRegistry()
end sub

sub test_v1103_se04_server_removal_success()
    t_v1103_clearRegistry()
    t_v1103_twoProfiles()
    Util_writeText("active", "abc")
    Util_writeText("homeRows:abc", "[1]")
    t_ok(Servers_remove("abc"), "removed (offline: nothing waits for the server)")
    t_eq(Servers_find("abc"), invalid, "gone")
    t_eq(Util_readText("active"), "", "no active server")
    t_eq(Util_readText("homeRows:abc"), "", "its settings forgotten")
    t_v1103_clearRegistry()
end sub

sub test_v1103_se04_pin_write_failure()
    t_v1103_clearRegistry()
    t_v1103_twoProfiles()
    t_v1103_failWrites(true)
    t_ok(not Servers_setUserField("abc", "u2", "p", "newhash"), "PIN write failure reported")
    t_ok(not Servers_setUserField("abc", "u2", "r", "PG"), "rating limit write failure reported")
    t_ok(not Servers_setUserField("abc", "u1", "p", ""), "PIN removal failure reported")
    t_v1103_failWrites(false)
    s = Servers_find("abc")
    t_eq(Servers_pinOf(s, "u2"), "", "no PIN saved for Bob")
    t_eq(Servers_pinOf(s, "u1"), "salthash", "Ann's PIN still there")
    t_eq(Util_toText(Servers_userOf(s, "u2").r), "", "no limit saved")
    t_ok(Servers_setUserField("abc", "u2", "p", "newhash"), "a saved PIN reports success")
    t_eq(Servers_pinOf(Servers_find("abc"), "u2"), "newhash", "and is stored")
    t_ok(not Servers_setUserField("abc", "nobody", "p", "x"), "an unknown profile: not saved")
    t_ok(not Servers_setUserField("zzz", "u1", "p", "x"), "an unknown server: not saved")
    t_eq(Servers_saveFailedNote(), "Couldn't save the change. Try again.", "the message shown")
    t_v1103_clearRegistry()
end sub

' ---- SE-04: a write that succeeded but whose flush failed is undone
sub t_v1103_failFlushes(isOn as boolean)
    v = "0"
    if isOn then v = "1"
    CreateObject("roRegistrySection", "__mockFail").write("flushes", v)
end sub

sub test_v1103_se04_flush_failure_restores_value()
    t_v1103_clearRegistry()
    t_ok(Util_writeText("probe", "old"), "saved before")
    t_v1103_failFlushes(true)
    t_ok(not Util_writeText("probe", "new"), "a failed flush is reported")
    t_eq(Util_readText("probe"), "old", "the previous value is read back")
    t_ok(not Util_writeText("fresh", "x"), "a new key: failure reported")
    t_ok(not CreateObject("roRegistrySection", "Cove").exists("fresh"), "and the key still doesn't exist")
    t_eq(Util_readText("fresh"), "", "nothing read back")
    t_v1103_failFlushes(false)
    t_ok(Util_writeText("probe", "new"), "flush working again: saved")
    t_eq(Util_readText("probe"), "new", "and read back")
    t_v1103_clearRegistry()
end sub

sub test_v1103_se04_flush_failure_keeps_profiles()
    t_v1103_clearRegistry()
    t_v1103_twoProfiles()
    Util_writeText("active", "abc")
    before = Util_readText("servers")
    t_v1103_failFlushes(true)
    t_ok(not Servers_setUserField("abc", "u2", "p", "newhash"), "PIN change: failure reported")
    t_ok(not Servers_setUserField("abc", "u1", "p", ""), "PIN removal: failure reported")
    t_ok(not Servers_removeUser("abc", "u2"), "sign out: failure reported")
    t_ok(not Servers_remove("abc"), "server removal: failure reported")
    t_eq(Util_readText("servers"), before, "the stored servers are unchanged")
    s = Servers_find("abc")
    t_ok(s <> invalid, "the server is still saved")
    t_eq(Servers_pinOf(s, "u2"), "", "no new PIN for Bob")
    t_eq(Servers_pinOf(s, "u1"), "salthash", "Ann's PIN still there")
    t_eq(Servers_profiles(s).count(), 2, "both profiles still saved")
    t_eq(Servers_sessions(s).count(), 2, "both still signed in")
    t_eq(Util_readText("active"), "abc", "still the active server")
    t_v1103_failFlushes(false)
    t_v1103_clearRegistry()
end sub

' ---- SE-04: per operation (brs-mocks: writePlan / flushPlan / deletePlan, and the operation log)
sub t_v1103_plan(op as string, outcomes as string)
    CreateObject("roRegistrySection", "__mockFail").write(op + "Plan", outcomes)
end sub

sub t_v1103_noPlans()
    for each op in ["write", "flush", "delete"]
        t_v1103_plan(op, "")
    end for
end sub

function t_v1103_log() as string
    return CreateObject("roRegistrySection", "__mockFail").read("log")
end function

sub t_v1103_clearLog()
    CreateObject("roRegistrySection", "__mockFail").write("log", "")
end sub

' "ok,ok,...,fail": the nth operation fails
function t_v1103_nth(n as integer) as string
    out = ""
    for i = 1 to n - 1
        out = out + "ok,"
    end for
    return out + "fail"
end function

sub test_v1103_se04_write_ok_flush_fail_undone()
    t_v1103_clearRegistry()
    t_ok(Util_writeText("probe", "old"), "saved before")
    t_v1103_clearLog()
    t_v1103_plan("flush", "fail")
    t_ok(not Util_writeText("probe", "new"), "a failed flush is reported")
    t_eq(t_v1103_log(), "write:probe:ok flush:fail write:probe:ok flush:ok", "the write, its failed flush, the undo and its flush")
    t_eq(Util_readText("probe"), "old", "the previous value is read back")
    t_v1103_noPlans()
    t_v1103_clearRegistry()
end sub

sub test_v1103_se04_undo_write_refused_not_flushed()
    t_v1103_clearRegistry()
    t_ok(Util_writeText("probe", "old"), "saved before")
    t_v1103_clearLog()
    t_v1103_plan("write", "ok,fail")
    t_v1103_plan("flush", "fail")
    t_ok(not Util_writeText("probe", "new"), "failure reported")
    t_eq(t_v1103_log(), "write:probe:ok flush:fail write:probe:fail", "the refused undo isn't flushed (that would save the change reported as failed)")
    t_v1103_noPlans()
    t_v1103_clearRegistry()
end sub

sub test_v1103_se04_undo_delete_refused_not_flushed()
    t_v1103_clearRegistry()
    t_v1103_clearLog()
    t_v1103_plan("flush", "fail")
    t_v1103_plan("delete", "fail")
    t_ok(not Util_writeText("fresh", "x"), "a new key: failure reported")
    t_eq(t_v1103_log(), "write:fresh:ok flush:fail delete:fresh:fail", "the refused delete isn't flushed")
    t_v1103_noPlans()
    t_v1103_clearRegistry()
end sub

sub test_v1103_se04_undo_flush_fails_reported()
    t_v1103_clearRegistry()
    t_ok(Util_writeText("probe", "old"), "saved before")
    t_v1103_clearLog()
    t_v1103_plan("flush", "fail,fail")
    t_ok(not Util_writeText("probe", "new"), "failure reported")
    t_eq(t_v1103_log(), "write:probe:ok flush:fail write:probe:ok flush:fail", "the undo is tried once, not reported as saved")
    t_eq(Util_readText("probe"), "old", "the previous value is what reads back")
    t_v1103_noPlans()
    t_v1103_clearRegistry()
end sub

' Any one write or flush of a removal refused: reported done only with the server gone and not active,
' reported failed only with the server, its settings and its active mark kept
sub t_v1103_removalOutcome(op as string, n as integer)
    t_v1103_clearRegistry()
    t_v1103_twoProfiles()
    Util_writeText("active", "abc")
    Util_writeText("homeRows:abc", "[1]")
    t_v1103_plan(op, t_v1103_nth(n))
    removed = Servers_remove("abc")
    t_v1103_noPlans()
    what = op + " " + n.toStr() + " refused"
    s = Servers_find("abc")
    if removed
        t_ok(s = invalid, what + ": reported removed: gone")
        t_eq(Util_readText("active"), "", what + ": reported removed: not the active server")
    else
        t_ok(s <> invalid, what + ": reported not removed: still saved")
        if s <> invalid then t_eq(Servers_sessions(s).count(), 2, what + ": reported not removed: still signed in")
        t_eq(Util_readText("active"), "abc", what + ": reported not removed: still the active server")
        t_eq(Util_readText("homeRows:abc"), "[1]", what + ": reported not removed: its settings kept")
    end if
end sub

sub test_v1103_se04_removal_cleanup_write_refused()
    for n = 1 to 4
        t_v1103_removalOutcome("write", n)
    end for
    t_v1103_clearRegistry()
end sub

sub test_v1103_se04_removal_cleanup_flush_refused()
    for n = 1 to 5
        t_v1103_removalOutcome("flush", n)
    end for
    t_v1103_clearRegistry()
end sub

sub test_v1103_se04_removal_active_restore_refused()
    t_v1103_clearRegistry()
    t_v1103_twoProfiles()
    Util_writeText("active", "abc")
    ' (the active mark let go, the removal refused, putting the mark back refused too)
    t_v1103_plan("write", "ok,fail,fail")
    t_ok(not Servers_remove("abc"), "failure reported")
    t_v1103_noPlans()
    t_ok(Servers_find("abc") <> invalid, "the server is still saved")
    t_eq(Servers_sessions(Servers_find("abc")).count(), 2, "still signed in")
    t_v1103_clearRegistry()
end sub

sub test_v1103_se04_move_note_reads_state_back()
    t_v1103_clearRegistry()
    t_v1103_twoProfiles()
    t_eq(Servers_moveFailedNote("abc", "http://nas:8096", "My NAS"), "Couldn't save the new address of My NAS. The saved address was kept.", "still at the old address: kept")
    t_eq(Servers_moveFailedNote("abc", "https://nas.example.com", "My NAS"), "Couldn't save the change. Try again.", "not at the old address: not claimed kept")
    t_eq(Servers_moveFailedNote("zzz", "http://nas:8096", "My NAS"), "Couldn't save the change. Try again.", "not saved: not claimed kept")
    t_v1103_clearRegistry()
end sub
