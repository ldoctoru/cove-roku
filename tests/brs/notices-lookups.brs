' (v1.10.4 AP-8, round 3) Notices when a series lookup fails, run by tests/scripts/v1104-components.test.js:
' checkNew, ratedFresh, followedSeries and the store subs from build/staging/components/tasks/NoticesTask.brs.
' The server is stubbed here: noticePage answers one page of m.feed; noticeGet answers the series-rating lookup
' (m.ratings), the My Shows lookup (m.shows) and the per-series played / in-progress counts (m.countCode,
' m.played). A failed lookup must fail the check (mark and entry unchanged, nothing announced); the next healthy
' check announces the titles; an empty but good answer is not a failure.
sub Main()
    t_begin("notices-lookups")
    t_case("rating_lookup_fails_then_recovers")
    t_nl_ratings()
    t_case("my_shows_lookup_fails_then_recovers")
    t_nl_shows()
    t_case("empty_answers_are_not_failures")
    t_nl_empty()
    t_case("malformed_count_then_recovers")
    t_nl_malformed_count()
    t_case("record_count_shapes")
    t_nl_record_count()
    t_case("over_60_unrated_series_all_looked_up")
    t_nl_many_series()
    t_end()
end sub

' ---- the task and the server around the extracted subs
function noticePage(srv as object, uid as string, start as integer) as object
    out = []
    for i = start to start + 39
        if i < m.feed.count() then out.push(m.feed[i])
    end for
    return { code: 200, json: { Items: out }, error: "" }
end function

function nowSecs() as integer
    return m.clockNow
end function

function t_nl_between(s as string, a as string, b as string) as string
    at = Instr(1, s, a)
    if at = 0 then return ""
    rest = Mid(s, at + Len(a))
    upTo = Instr(1, rest, b)
    if upTo = 0 then return rest
    return Left(rest, upTo - 1)
end function

' (a stand-in for m.global's node methods)
function t_nl_hasField(n as string) as boolean
    return m.doesExist(n)
end function

sub t_nl_addFields(f as object)
    m.append(f)
end sub

function noticeGet(srv as object, url as string) as object
    m.asked.push(url)
    if Instr(1, url, "Fields=OfficialRating") > 0
        ' (v1.10.6) m.rateAll: each series asked has that rating; m.rateFailAt: that rating request (1, 2...) fails
        if m.rateAll = invalid then return m.ratings
        m.rateAsked = m.rateAsked + 1
        if m.rateAsked = m.rateFailAt then return { code: 500, json: invalid, error: "" }
        items = []
        for each sid in t_nl_between(url, "Ids=", "&").split(",")
            items.push({ Id: sid, OfficialRating: m.rateAll })
        end for
        return t_nl_ok(items)
    end if
    if Instr(1, url, "Fields=UserData") > 0 then return m.shows
    if Instr(1, url, "ParentId=") > 0
        if m.countCode <> 200 then return { code: m.countCode, json: invalid, error: "" }
        ' (round 4) a 200 with a malformed body
        if m.countBody <> invalid then return { code: 200, json: m.countBody, error: "" }
        sid = t_nl_between(url, "ParentId=", "&")
        filt = t_nl_between(url, "Filters=", "&")
        n = 0
        if filt = "IsPlayed" and m.played.doesExist(sid) then n = 1
        return { code: 200, json: { Items: [], TotalRecordCount: n }, error: "" }
    end if
    return { code: 404, json: invalid, error: "" }
end function

function t_nl_ep(id as string, created as string, series as string) as object
    return { Id: id, Type: "Episode", Name: "Ep " + id, SeriesId: series, SeriesName: "Show " + series, ParentIndexNumber: 1, IndexNumber: 1, DateCreated: created, OfficialRating: "", UserData: {} }
end function

function t_nl_old() as object
    return [t_nl_ep("o1", "2026-12-01T09:00:00Z", "s0"), t_nl_ep("o2", "2026-12-01T08:00:00Z", "s0")]
end function

' three new unrated episodes of s1, s2, s3 on top of the old ones
function t_nl_feed() as object
    out = [t_nl_ep("e1", "2026-12-01T10:00:03Z", "s1"), t_nl_ep("e2", "2026-12-01T10:00:02Z", "s2"), t_nl_ep("e3", "2026-12-01T10:00:01Z", "s3")]
    out.append(t_nl_old())
    return out
end function

function t_nl_ok(items as object) as object
    return { code: 200, json: { Items: items }, error: "" }
end function

sub t_nl_reset(server as object, mode as string)
    Util_writeText("newMedia", "")
    ' (the session's series ratings: m.global.seriesRatings in a Task)
    m.global = { seriesRatings: {}, hasField: t_nl_hasField, addFields: t_nl_addFields }
    m.seriesMemo = invalid
    m.clockNow = 100000
    m.ratings = t_nl_ok([])
    m.shows = t_nl_ok([])
    m.countCode = 200
    m.countBody = invalid
    m.played = {}
    m.rateAll = invalid
    m.rateAsked = 0
    m.rateFailAt = 0
    m.top = { server: server, mode: mode, reason: "test", result: invalid }
    m.feed = t_nl_old()
    t_nl_check()
end sub

function t_nl_check() as object
    m.asked = []
    out = { op: "check", serverId: "srv1", userId: "user1", unread: 0, fresh: [], baseline: false, reason: "test" }
    checkNew(m.top.server, out)
    m.clockNow = m.clockNow + 60
    return m.top.result
end function

function t_nl_entry() as string
    return FormatJson(Live_entryOf(readStore(), Live_noticeKey("srv1", "user1")))
end function

function t_nl_ids(res as object) as string
    ids = []
    for each f in res.fresh
        ids.push(Util_toText(f.id))
    end for
    ids.sort()
    return ids.join(",")
end function

sub t_nl_fails(res as object, before as string, what as string)
    t_ok(Util_toText(res.error) <> "", what + ": the check failed")
    t_eq(res.fresh.count(), 0, what + ": nothing announced")
    t_eq(t_nl_entry(), before, what + ": the mark and the entry unchanged")
end sub

function t_nl_limited() as object
    return { id: "srv1", userId: "user1", url: "http://nas:8096", token: "tok", maxRating: "TV-14" }
end function

' ---- cases
sub t_nl_ratings()
    t_nl_reset(t_nl_limited(), "all")
    before = t_nl_entry()
    m.feed = t_nl_feed()
    for each bad in [{ code: 500, json: invalid, error: "" }, { code: 503, json: { Items: [] }, error: "" }, { code: 200, json: invalid, error: "" }]
        m.ratings = bad
        res = t_nl_check()
        t_eq(m.asked.count(), 1, "the series ratings asked (" + bad.code.toStr() + ")")
        t_nl_fails(res, before, "rating lookup " + bad.code.toStr())
    end for
    m.ratings = t_nl_ok([{ Id: "s1", OfficialRating: "TV-PG" }, { Id: "s2", OfficialRating: "TV-14" }, { Id: "s3", OfficialRating: "TV-MA" }])
    res = t_nl_check()
    t_eq(Util_toText(res.error), "", "healthy: the check goes through")
    t_eq(t_nl_ids(res), "e1,e2", "the two within the limit announced (s3 above it)")
    t_ok(t_nl_entry() <> before, "the mark moves")
    again = t_nl_check()
    t_eq(again.fresh.count(), 0, "none announced twice")
end sub

sub t_nl_shows()
    t_nl_reset({ id: "srv1", userId: "user1", url: "http://nas:8096", token: "tok" }, "shows")
    before = t_nl_entry()
    m.feed = t_nl_feed()
    m.shows = { code: 500, json: invalid, error: "" }
    t_nl_fails(t_nl_check(), before, "My Shows lookup 500")
    m.shows = { code: 401, json: { Items: [] }, error: "" }
    t_nl_fails(t_nl_check(), before, "My Shows lookup 401 with a list")
    ' (s1 a favourite; s2 and s3 unsure: their played / in-progress count fails)
    m.shows = t_nl_ok([{ Id: "s1", UserData: { IsFavorite: true } }, { Id: "s2", UserData: {} }, { Id: "s3", UserData: {} }])
    m.countCode = 500
    t_nl_fails(t_nl_check(), before, "a series' played count fails")
    m.countCode = 200
    m.played = { s2: true }
    res = t_nl_check()
    t_eq(Util_toText(res.error), "", "healthy: the check goes through")
    t_eq(t_nl_ids(res), "e1,e2", "the followed series' episodes announced (s3 not followed)")
    t_ok(t_nl_entry() <> before, "the mark moves")
    again = t_nl_check()
    t_eq(again.fresh.count(), 0, "none announced twice")
end sub

sub t_nl_empty()
    ' a rating lookup answering no series (none visible to this profile): hidden, as before; not a failure
    t_nl_reset(t_nl_limited(), "all")
    before = t_nl_entry()
    m.feed = t_nl_feed()
    res = t_nl_check()
    t_eq(Util_toText(res.error), "", "an empty rating answer: the check goes through")
    t_eq(res.fresh.count(), 0, "nothing announced (the series aren't visible)")
    t_ok(t_nl_entry() <> before, "the mark moves")
    ' My Shows answering none: nothing followed; not a failure
    t_nl_reset({ id: "srv1", userId: "user1", url: "http://nas:8096", token: "tok" }, "shows")
    before = t_nl_entry()
    m.feed = t_nl_feed()
    res = t_nl_check()
    t_eq(Util_toText(res.error), "", "an empty My Shows answer: the check goes through")
    t_eq(res.fresh.count(), 0, "nothing followed, nothing announced")
    t_ok(t_nl_entry() <> before, "the mark moves")
end sub

' (round 4) The probe: My Shows, s2's played count answers HTTP 200 with TotalRecordCount {} (and other malformed
' shapes): the check fails (mark unchanged, nothing announced), not "s2 has nothing played"; a healthy retry
' announces e1 (favourite) and e2 (the played series) exactly once
sub t_nl_malformed_count()
    t_nl_reset({ id: "srv1", userId: "user1", url: "http://nas:8096", token: "tok" }, "shows")
    before = t_nl_entry()
    m.feed = t_nl_feed()
    m.shows = t_nl_ok([{ Id: "s1", UserData: { IsFavorite: true } }, { Id: "s2", UserData: {} }, { Id: "s3", UserData: {} }])
    m.played = { s2: true }
    bodies = [{ Items: [], TotalRecordCount: {} }, { Items: [], TotalRecordCount: "1" }, { Items: [], TotalRecordCount: -1 }, { Items: [] }, { Items: [], TotalRecordCount: [] }, { Items: [], TotalRecordCount: 0.5 }]
    names = ["{}", "a string", "negative", "missing", "an array", "a fraction"]
    for i = 0 to bodies.count() - 1
        m.countBody = bodies[i]
        t_nl_fails(t_nl_check(), before, "count " + names[i])
    end for
    m.countBody = invalid
    res = t_nl_check()
    t_eq(Util_toText(res.error), "", "healthy: the check goes through")
    t_eq(t_nl_ids(res), "e1,e2", "healthy: the favourite's and the played series' episodes")
    t_ok(t_nl_entry() <> before, "healthy: the mark moves")
    again = t_nl_check()
    t_eq(again.fresh.count(), 0, "none announced twice")
end sub

sub t_nl_record_count()
    t_eq(recordCount(0), 0, "0")
    t_eq(recordCount(3), 3, "3")
    big& = 5000000000&
    t_eq(recordCount(big&), big&, "a LongInteger")
    t_eq(recordCount(2.0), 2, "an integral Float")
    t_eq(recordCount(2#), 2, "an integral Double")
    t_eq(recordCount(ParseJson("{""n"":7}").n), 7, "a parsed JSON integer")
    t_eq(recordCount(ParseJson("{""n"":4.0}").n), 4, "a parsed JSON 4.0")
    t_eq(recordCount(-1), -1, "negative")
    t_eq(recordCount(-2.0), -1, "negative Float")
    t_eq(recordCount(0.5), -1, "a fraction")
    t_eq(recordCount("3"), -1, "a string")
    t_eq(recordCount({}), -1, "an object")
    t_eq(recordCount([]), -1, "an array")
    t_eq(recordCount(invalid), -1, "invalid")
    t_eq(recordCount(true), -1, "a boolean")
    t_eq(recordCount(1e12), -1, "a Float past an Integer")
end sub

' (v1.10.6 AP-8) 70 new unrated episodes of 70 series on a limited profile: every series' rating is looked up (60,
' then 10), all 70 within the limit are announced (was: the first 60 asked, the other 10 hidden and passed for
' good). The second request failing fails the whole check (nothing saved), and the next healthy check announces all.
function t_nl_many() as object
    out = []
    for i = 69 to 0 step -1
        out.push(t_nl_ep("m" + i.toStr(), "2026-12-01T10:0" + (i \ 60).toStr() + ":" + Right("0" + (i mod 60).toStr(), 2) + "Z", "z" + i.toStr()))
    end for
    out.append(t_nl_old())
    return out
end function

function t_nl_rateRequests() as integer
    n = 0
    for each u in m.asked
        if Instr(1, u, "Fields=OfficialRating") > 0 then n = n + 1
    end for
    return n
end function

sub t_nl_many_series()
    t_nl_reset(t_nl_limited(), "all")
    before = t_nl_entry()
    m.feed = t_nl_many()
    m.rateAll = "TV-PG"
    m.rateFailAt = 2
    res = t_nl_check()
    t_eq(t_nl_rateRequests(), 2, "the second ratings request asked")
    t_nl_fails(res, before, "the second ratings request fails")
    ' (a new session: nothing cached)
    m.global.seriesRatings = {}
    m.seriesMemo = invalid
    m.rateAsked = 0
    m.rateFailAt = 0
    res = t_nl_check()
    t_eq(Util_toText(res.error), "", "healthy: the check goes through")
    t_eq(t_nl_rateRequests(), 2, "two ratings requests")
    if m.asked.count() >= 2
        t_eq(t_nl_between(m.asked[0], "Ids=", "&").split(",").count(), 60, "the first asks 60 series")
        t_eq(t_nl_between(m.asked[1], "Ids=", "&").split(",").count(), 10, "the second the other 10")
    end if
    t_eq(res.fresh.count(), 70, "all 70 announced")
    ids = "," + t_nl_ids(res) + ","
    t_ok(Instr(1, ids, ",m0,") > 0 and Instr(1, ids, ",m69,") > 0, "the newest and the oldest of them")
    again = t_nl_check()
    t_eq(again.fresh.count(), 0, "none announced twice")
end sub
