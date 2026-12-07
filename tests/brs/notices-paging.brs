' (v1.10.4 AP-8) Notices reading back to the mark, run by tests/scripts/v1104-components.test.js: checkNew,
' storeKey, readStore, writeEntry and noticePageSize from build/staging/components/tasks/NoticesTask.brs; the
' server is stubbed here: noticePage answers a page of m.feed (newest first) from start, or fails when start is
' in m.failAt. The saved entry lives in the mocked registry (Util.readJson / writeText).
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
    t_end()
end sub

' ---- the task and the server around the extracted subs
function noticePage(srv as object, uid as string, start as integer) as object
    m.starts.push(start.toStr())
    if m.failAt.doesExist(start.toStr()) then return { code: 500, json: invalid, error: "" }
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
