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
