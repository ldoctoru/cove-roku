' (v1.10.4 AP-8) Notices reading back to the mark, run by tests/scripts/v1104-components.test.js: checkNew,
' storeKey, readStore, writeEntry and noticePageSize from build/staging/components/tasks/NoticesTask.brs; the
' server is stubbed here: noticePage answers a page of m.feed (newest first) from start, or fails when start is
' in m.failAt (500, no list) or m.badAt (503 with an empty list). The saved entry lives in the mocked registry
' (Util.readJson / writeText).
sub Main()
    t_begin("notices-paging")
    t_case("burst_over_40_read_whole")
    t_np8_burst()
    t_case("paging_capped_at_5_pages")
    t_np8_cap()
    t_case("failed_page_saves_nothing")
    t_np8_failed_page()
    t_case("ties_across_a_page_boundary")
    t_np8_ties()
    t_case("baseline_reads_one_page")
    t_np8_baseline()
    t_case("six_page_catch_up_with_a_late_tie")
    t_np8_catch_up()
    t_case("catch_up_http_and_storage_refusal")
    t_np8_catch_up_failures()
    t_case("fixed_feed_tie_at_the_page_limit")
    t_np8_tie_at_limit(false)
    t_case("fixed_feed_tie_at_the_page_limit_other_order")
    t_np8_tie_at_limit(true)
    t_case("more_than_40_tied_at_the_page_limit_kept_by_tail")
    t_np8_oversize_tie()
    t_case("known_limit_more_than_120_tied_at_the_page_limit")
    t_np8_huge_tie()
    t_end()
end sub

' ---- the task and the server around the extracted subs
function noticePage(srv as object, uid as string, start as integer) as object
    m.starts.push(start.toStr())
    if m.failAt.doesExist(start.toStr()) then return { code: 500, json: invalid, error: "" }
    if m.badAt.doesExist(start.toStr()) then return { code: 503, json: { Items: [] }, error: "" }
    out = []
    for i = start to start + 39
        if i < m.feed.count() then out.push(m.feed[i])
    end for
    return { code: 200, json: { Items: out }, error: "" }
end function

function nowSecs() as integer
    return m.clockNow
end function

function followedSeries(srv as object, ids as object) as object
    return {}
end function

function t_np8_ep(id as string, created as string) as object
    return { Id: id, Type: "Episode", Name: "Ep " + id, SeriesId: "s" + id, SeriesName: "Show " + id, ParentIndexNumber: 1, IndexNumber: 1, DateCreated: created, UserData: {} }
end function

' n titles, newest first, one a second from 10:mm:ss down (all newer than 09:00)
function t_np8_new(prefix as string, n as integer) as object
    out = []
    for i = n - 1 to 0 step -1
        out.push(t_np8_ep(prefix + i.toStr(), "2026-12-01T1" + (i \ 3600).toStr() + ":" + Right("0" + ((i \ 60) mod 60).toStr(), 2) + ":" + Right("0" + (i mod 60).toStr(), 2) + "Z"))
    end for
    return out
end function

function t_np8_old() as object
    return [t_np8_ep("o1", "2026-12-01T09:00:00Z"), t_np8_ep("o2", "2026-12-01T08:00:00Z"), t_np8_ep("o3", "2026-12-01T07:00:00Z")]
end function

sub t_np8_reset()
    Util_writeText("newMedia", "")
    m.clockNow = 100000
    m.failAt = {}
    m.badAt = {}
    m.top = { server: { id: "srv1", userId: "user1", url: "http://nas:8096", token: "tok" }, mode: "all", reason: "test", result: invalid }
end sub

' One check against the current feed: { starts (StartIndex per request), out (the task's result) }
function t_np8_check() as object
    m.starts = []
    out = { op: "check", serverId: "srv1", userId: "user1", unread: 0, fresh: [], baseline: false, reason: "test" }
    checkNew(m.top.server, out)
    m.clockNow = m.clockNow + 60
    return { starts: m.starts.join(","), out: m.top.result }
end function

function t_np8_entry() as dynamic
    return Live_entryOf(readStore(), Live_noticeKey("srv1", "user1"))
end function

' ---- cases
sub t_np8_burst()
    t_np8_reset()
    m.feed = t_np8_old()
    first = t_np8_check()
    t_ok(first.out.baseline, "the first look is a baseline")
    ' 95 titles added between two checks
    m.feed = t_np8_new("b", 95)
    m.feed.append(t_np8_old())
    c = t_np8_check()
    t_eq(c.starts, "0,40,80", "3 pages, down past the mark")
    t_eq(c.out.fresh.count(), 95, "all 95 announced (40 before)")
    t_eq(c.out.unread, 15, "15 unread kept")
    again = t_np8_check()
    t_eq(again.out.fresh.count(), 0, "none announced again")
    t_eq(again.starts, "0", "the next check: one page (its oldest is older than the mark)")
end sub

sub t_np8_cap()
    t_np8_reset()
    m.feed = t_np8_old()
    t_np8_check()
    m.feed = t_np8_new("c", 210)
    m.feed.append(t_np8_old())
    c = t_np8_check()
    t_eq(c.starts, "0,40,80,120,160", "5 pages at most")
    t_eq(c.out.fresh.count(), 200, "the 200 read announced")
end sub

sub t_np8_failed_page()
    t_np8_reset()
    m.feed = t_np8_old()
    t_np8_check()
    before = FormatJson(t_np8_entry())
    m.feed = t_np8_new("f", 60)
    m.feed.append(t_np8_old())
    m.failAt = { "40": true }
    c = t_np8_check()
    t_eq(c.starts, "0,40", "the second page failed")
    t_ok(Util_toText(c.out.error) <> "", "the check failed")
    t_eq(c.out.fresh.count(), 0, "nothing announced")
    t_eq(FormatJson(t_np8_entry()), before, "the mark not moved")
    m.failAt = {}
    ok = t_np8_check()
    t_eq(ok.out.fresh.count(), 60, "the next check announces all 60")
end sub

sub t_np8_ties()
    t_np8_reset()
    ' the mark at 10:00:00 with 2 titles at that second
    m.feed = [t_np8_ep("t1", "2026-12-01T10:00:00Z"), t_np8_ep("t2", "2026-12-01T10:00:00Z")]
    t_np8_check()
    ' 50 titles at the same later second (a season pack) on top of them
    m.feed = []
    for i = 1 to 50
        m.feed.push(t_np8_ep("p" + i.toStr(), "2026-12-01T11:00:00Z"))
    end for
    m.feed.push(t_np8_ep("t1", "2026-12-01T10:00:00Z"))
    m.feed.push(t_np8_ep("t2", "2026-12-01T10:00:00Z"))
    c = t_np8_check()
    t_eq(c.starts, "0,40", "2 pages")
    t_eq(c.out.fresh.count(), 50, "the 50 announced, t1 / t2 not again")
    again = t_np8_check()
    t_eq(again.starts, "0,40", "the next check reads the tie at the mark across the page")
    t_eq(again.out.fresh.count(), 0, "none announced twice")
end sub

sub t_np8_baseline()
    t_np8_reset()
    m.feed = t_np8_new("z", 100)
    c = t_np8_check()
    t_eq(c.starts, "0", "a first look: one page")
    t_ok(c.out.baseline, "a baseline")
    t_eq(c.out.fresh.count(), 0, "nothing announced")
end sub

' (round 2) The ids announced, sorted
function t_np8_fresh(c as object) as object
    ids = {}
    for each f in c.out.fresh
        ids[Util_toText(f.id)] = true
    end for
    return ids
end function

' 230 titles between two checks: 5 pages (200) announced, the mark kept; the next check reads what was added on
' top (one at the very second of the band's top), then goes on below the band from where it stopped: page six
' isn't lost, nothing is announced twice
sub t_np8_catch_up()
    t_np8_reset()
    m.feed = t_np8_old()
    t_np8_check()
    burst = t_np8_new("c", 230)
    m.feed = []
    m.feed.append(burst)
    m.feed.append(t_np8_old())
    c = t_np8_check()
    t_eq(c.starts, "0,40,80,120,160", "5 pages")
    t_eq(c.out.fresh.count(), 200, "the 200 read announced")
    e = t_np8_entry()
    t_eq(e.n, "2026-12-01T09:00:00", "the mark kept (the scan didn't reach it)")
    t_ok(Util_isAA(e.r), "the band read noted")
    if Util_isAA(e.r) then t_eq(e.r.i, 200, "stopped at 200")
    ' 3 newer titles and one at the band's top second (10:03:49, c229's)
    m.feed = [t_np8_ep("a1", "2026-12-01T12:00:00Z"), t_np8_ep("a2", "2026-12-01T12:00:00Z"), t_np8_ep("a3", "2026-12-01T11:59:00Z"), t_np8_ep("late", "2026-12-01T10:03:49Z")]
    m.feed.append(burst)
    m.feed.append(t_np8_old())
    c = t_np8_check()
    t_eq(c.starts, "0,164,204", "the new ones on top, then below the band (one page back)")
    ids = t_np8_fresh(c)
    t_eq(c.out.fresh.count(), 34, "34 announced: 4 added + the 30 of page six on")
    t_ok(ids.doesExist("a1") and ids.doesExist("a3"), "the newer ones")
    t_ok(ids.doesExist("late"), "the late one at the band's top second")
    t_ok(ids.doesExist("c29") and ids.doesExist("c0"), "page six down to the mark")
    t_ok(not ids.doesExist("c30") and not ids.doesExist("c229"), "none of the 200 again")
    e = t_np8_entry()
    t_eq(e.n, "2026-12-01T12:00:00", "the mark moves once the scan reached it")
    t_eq(e.r, invalid, "no band left")
    again = t_np8_check()
    t_eq(again.starts, "0", "then one page")
    t_eq(again.out.fresh.count(), 0, "none announced twice")
end sub

' During a catch-up: a failed page (500, or an HTTP error with a list) fails the check and saves nothing; a
' refused save of the entry fails the check (nothing announced); then the check goes through
sub t_np8_catch_up_failures()
    t_np8_reset()
    m.feed = t_np8_old()
    t_np8_check()
    m.feed = t_np8_new("c", 230)
    m.feed.append(t_np8_old())
    t_np8_check()
    before = FormatJson(t_np8_entry())
    m.failAt = { "200": true }
    c = t_np8_check()
    t_eq(c.starts, "0,160,200", "the page below the band failed")
    t_ok(Util_toText(c.out.error) <> "", "the check failed")
    t_eq(c.out.fresh.count(), 0, "nothing announced")
    t_eq(FormatJson(t_np8_entry()), before, "nothing saved")
    m.failAt = {}
    m.badAt = { "0": true }
    c = t_np8_check()
    t_eq(c.starts, "0", "an HTTP error with an empty list")
    t_ok(Util_toText(c.out.error) <> "", "is a failure, not an empty page")
    t_eq(FormatJson(t_np8_entry()), before, "nothing saved")
    m.badAt = {}
    CreateObject("roRegistrySection", "__mockFail").write("writes", "1")
    c = t_np8_check()
    CreateObject("roRegistrySection", "__mockFail").write("writes", "0")
    t_ok(Util_toText(c.out.error) <> "", "a refused save fails the check")
    t_eq(c.out.fresh.count(), 0, "nothing announced")
    t_eq(FormatJson(t_np8_entry()), before, "the entry as before")
    c = t_np8_check()
    t_eq(Util_toText(c.out.error), "", "then the check goes through")
    t_eq(c.out.fresh.count(), 30, "the 30 below the band announced")
    t_eq(t_np8_entry().n, "2026-12-01T10:03:49", "the mark at the newest")
end sub

' (v1.10.5 AP-8) A fixed feed (nothing added between checks): 185 newer titles, then 25 at one second (09:30:00),
' then the mark. The 5 pages stop inside that second (15 of the 25 read): check 1 announces the 200 read, check 2
' exactly the other 10 of that second, check 3 nothing. otherOrder: the server lists that second's titles in
' another order on the later checks (no stable order within one second): the same result.
sub t_np8_tie_at_limit(otherOrder as boolean)
    t_np8_reset()
    m.feed = t_np8_old()
    t_np8_check()
    tied = []
    for i = 24 to 0 step -1
        tied.push(t_np8_ep("t" + Right("0" + i.toStr(), 2), "2026-12-01T09:30:00Z"))
    end for
    m.feed = t_np8_new("n", 185)
    m.feed.append(tied)
    m.feed.append(t_np8_old())
    seen = {}
    c = t_np8_check()
    t_eq(c.starts, "0,40,80,120,160", "check 1: 5 pages")
    t_eq(c.out.fresh.count(), 200, "check 1: the 200 read announced")
    for each f in c.out.fresh
        seen[Util_toText(f.id)] = 1
    end for
    t_ok(seen.doesExist("n184") and seen.doesExist("n0"), "check 1: all 185 newer ones")
    t_ok(seen.doesExist("t24") and seen.doesExist("t10") and not seen.doesExist("t09"), "check 1: the first 15 of the tie")
    e = t_np8_entry()
    t_eq(e.n, "2026-12-01T09:00:00", "check 1: the mark kept")
    if Util_isAA(e.r)
        t_eq(e.r.o, "2026-12-01T09:30:00", "check 1: the band ends inside the tie")
        t_eq(Live_listOrEmpty(e.r.os).count(), 15, "check 1: exactly the 15 tied ids read kept, not *")
        t_ok(not Live_tieHas(e.r.os, "t09"), "check 1: an unread tied id is not in the band")
    else
        t_ok(false, "check 1: the band read noted")
    end if
    if otherOrder
        ' (the tie in reverse order now: the 10 not yet announced come first within the second)
        rev = []
        for i = tied.count() - 1 to 0 step -1
            rev.push(tied[i])
        end for
        m.feed = t_np8_new("n", 185)
        m.feed.append(rev)
        m.feed.append(t_np8_old())
    end if
    c = t_np8_check()
    t_eq(c.starts, "0,160,200", "check 2: the top, then one page back from where it stopped, then on")
    ids = t_np8_fresh(c)
    t_eq(c.out.fresh.count(), 10, "check 2: exactly the remaining 10")
    dupes = 0
    for each id in ids
        if seen.doesExist(id) then dupes = dupes + 1
        seen[id] = 1
    end for
    t_eq(dupes, 0, "check 2: none announced twice")
    t_ok(ids.doesExist("t00") and ids.doesExist("t09"), "check 2: the tied titles the first check didn't read")
    t_eq(seen.count(), 210, "after check 2: all 210 announced, each once")
    e = t_np8_entry()
    t_eq(e.n, "2026-12-01T10:03:04", "check 2: the mark moves to the newest")
    t_eq(e.r, invalid, "check 2: no band left")
    c = t_np8_check()
    t_eq(c.starts, "0", "check 3: one page")
    t_eq(c.out.fresh.count(), 0, "check 3: nothing announced")
end sub

' (v1.10.6 AP-8) A Jellyfin-like id: 24 equal characters, then 8 that differ (a prefix can't tell them apart)
function t_np8_longId(tag as string, i as integer) as string
    return String(24, "f") + tag + Right("0000000" + i.toStr(), 7)
end function

' (v1.10.6 AP-8; was the v1.10.5 known limit) More than Live.noticeBandTieMax (40) titles of one second read when the
' page limit stops inside that second: 150 newer titles, then 60 at 09:30:00 (32-character ids), then the mark.
' Check 1 reads 50 of the 60: the band keeps their tails (["*"] for an older Cove), no "not announced" line. Check 2
' announces exactly the other 10 of that second, each once; check 3 nothing.
sub t_np8_oversize_tie()
    t_np8_reset()
    m.feed = t_np8_old()
    t_np8_check()
    tied = []
    for i = 59 to 0 step -1
        tied.push(t_np8_ep(t_np8_longId("w", i), "2026-12-01T09:30:00Z"))
    end for
    m.feed = t_np8_new("n", 150)
    m.feed.append(tied)
    m.feed.append(t_np8_old())
    m.coveRing = []
    seen = {}
    c = t_np8_check()
    t_eq(c.starts, "0,40,80,120,160", "check 1: 5 pages")
    t_eq(c.out.fresh.count(), 200, "check 1: the 200 read announced (50 of the tie)")
    for each f in c.out.fresh
        seen[Util_toText(f.id)] = 1
    end for
    e = t_np8_entry()
    if Util_isAA(e.r)
        t_eq(e.r.o, "2026-12-01T09:30:00", "check 1: the band ends inside the tie")
        t_eq(FormatJson(e.r.os), "[""*""]", "check 1: an older Cove reads the wildcard")
        t_eq(Live_listOrEmpty(e.r.ost).count(), 50, "check 1: the 50 tied ids read kept by their tails")
        t_ok(not Live_tieMatch(e.r.os, e.r.ost, t_np8_longId("w", 9)), "check 1: an unread tied id is not in the band")
        t_ok(Live_tieMatch(e.r.os, e.r.ost, t_np8_longId("w", 10)), "check 1: a read tied id is")
        t_ok(FormatJson(e.r.ost).len() <= 40 * 35, "check 1: no more room than 40 full ids")
    else
        t_ok(false, "check 1: the band read noted")
    end if
    lostLine = false
    keptLine = false
    for each line in m.coveRing
        if Instr(1, line, "the rest of that second is not announced") > 0 then lostLine = true
        if Instr(1, line, "notices stopped inside 50 titles of one second: kept by their last 8 characters") > 0 then keptLine = true
    end for
    t_ok(not lostLine, "check 1: nothing given up")
    t_ok(keptLine, "check 1: the tails logged")
    m.coveRing = invalid
    c = t_np8_check()
    t_eq(c.starts, "0,160,200", "check 2: the top, then one page back from where it stopped, then on")
    ids = t_np8_fresh(c)
    t_eq(c.out.fresh.count(), 10, "check 2: exactly the 10 unread titles of that second")
    dupes = 0
    for each id in ids
        if seen.doesExist(id) then dupes = dupes + 1
        seen[id] = 1
    end for
    t_eq(dupes, 0, "check 2: none announced twice")
    t_ok(ids.doesExist(t_np8_longId("w", 9)) and ids.doesExist(t_np8_longId("w", 0)), "check 2: w00-w09 announced")
    t_eq(seen.count(), 210, "after check 2: all 210 announced, each once")
    t_eq(t_np8_entry().r, invalid, "check 2: no band left")
    c = t_np8_check()
    t_eq(c.out.fresh.count(), 0, "check 3: nothing announced")
end sub

' (v1.10.6 AP-8, KNOWN LIMIT) More than Live.noticeBandTieTailMax (120) titles of one second read when the page limit
' stops inside it: 30 newer titles, then 180 at 09:30:00, then the mark. Check 1 reads 170 of the tie: the band keeps
' ["*"] alone and logs it; check 2 doesn't announce the other 10. This pins the remaining limit; not a guarantee.
sub t_np8_huge_tie()
    t_np8_reset()
    m.feed = t_np8_old()
    t_np8_check()
    tied = []
    for i = 179 to 0 step -1
        tied.push(t_np8_ep(t_np8_longId("h", i), "2026-12-01T09:30:00Z"))
    end for
    m.feed = t_np8_new("n", 30)
    m.feed.append(tied)
    m.feed.append(t_np8_old())
    m.coveRing = []
    c = t_np8_check()
    t_eq(c.out.fresh.count(), 200, "check 1: the 200 read announced (170 of the tie)")
    e = t_np8_entry()
    if Util_isAA(e.r)
        t_eq(FormatJson(e.r.os), "[""*""]", "check 1: more than 120 tied ids read: the wildcard")
        t_eq(Live_listOrEmpty(e.r.ost).count(), 0, "check 1: no tails")
    else
        t_ok(false, "check 1: the band read noted")
    end if
    logged = false
    for each line in m.coveRing
        if Instr(1, line, "notices stopped inside more than 120 titles of one second") > 0 then logged = true
    end for
    t_ok(logged, "check 1: the wildcard fallback is logged")
    m.coveRing = invalid
    c = t_np8_check()
    t_eq(c.out.fresh.count(), 0, "check 2 (known limit): the 10 unread titles of that second are not announced")
    t_eq(t_np8_entry().r, invalid, "check 2: no band left")
end sub
