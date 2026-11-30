' v1.8 ADMIN: Now Playing posters (Items.sessionPoster), Manage Server and Watch Activity rules (Admin.bs)

function v18a_srv() as object
    return { url: "http://srv:8096", id: "s1", userId: "u1" }
end function

sub test_sessionPosterEmbyEpisode()
    ' Emby BaseItemInfo of an episode: the series poster from SeriesId + SeriesPrimaryImageTag
    it = { Id: "ep1", Type: "Episode", SeriesId: "ser1", SeriesPrimaryImageTag: "st", PrimaryImageItemId: "ep1", PrimaryImageTag: "et" }
    p = Items_sessionPoster(v18a_srv(), it, 160)
    t_eq(p.url, "http://srv:8096/Items/ser1/Images/Primary?maxWidth=160&quality=85&tag=st", "episode: series poster")
    t_eq(p.source, "series", "source series")
    t_eq(p.id, "ser1", "series id")
end sub

sub test_sessionPosterEmbyFilm()
    it = { Id: "f1", Type: "Movie", PrimaryImageItemId: "f1", PrimaryImageTag: "pt" }
    p = Items_sessionPoster(v18a_srv(), it, 160)
    t_eq(p.url, "http://srv:8096/Items/f1/Images/Primary?maxWidth=160&quality=85&tag=pt", "Emby film: PrimaryImageItemId + PrimaryImageTag")
    t_eq(p.source, "primary", "source primary")
end sub

sub test_sessionPosterJellyfin()
    ' Jellyfin BaseItemDto: ImageTags.Primary on the item itself
    it = { Id: "f2", Type: "Movie", ImageTags: { Primary: "jt" } }
    t_eq(Items_sessionPoster(v18a_srv(), it, 160).url, "http://srv:8096/Items/f2/Images/Primary?maxWidth=160&quality=85&tag=jt", "Jellyfin film: Id + ImageTags.Primary")
    ' Jellyfin episode without a series tag: the episode's own picture
    ep = { Id: "e2", Type: "Episode", SeriesId: "s2", ImageTags: { Primary: "et" } }
    p = Items_sessionPoster(v18a_srv(), ep, 160)
    t_eq(p.id, "e2", "episode without series tag: its own Primary")
    ' Jellyfin episode with the series tag
    ep.SeriesPrimaryImageTag = "sp"
    t_eq(Items_sessionPoster(v18a_srv(), ep, 160).id, "s2", "Jellyfin episode: the series poster first")
end sub

sub test_sessionPosterFallbacks()
    it = { Id: "e3", Type: "Episode", SeriesId: "s3", ParentThumbItemId: "s3", ParentThumbImageTag: "tt" }
    p = Items_sessionPoster(v18a_srv(), it, 160)
    t_eq(p.url, "http://srv:8096/Items/s3/Images/Thumb?maxWidth=160&quality=85&tag=tt", "series thumb")
    it = { Id: "e4", Type: "Episode", ParentBackdropItemId: "s4", ParentBackdropImageTags: ["bt"] }
    p = Items_sessionPoster(v18a_srv(), it, 160)
    t_eq(p.url, "http://srv:8096/Items/s4/Images/Backdrop/0?maxWidth=160&quality=85&tag=bt", "series backdrop")
    t_eq(p.source, "backdrop", "source backdrop")
end sub

sub test_sessionPosterNoTag()
    p = Items_sessionPoster(v18a_srv(), { Id: "x1", Type: "Movie" }, 160)
    t_eq(p.url, "http://srv:8096/Items/x1/Images/Primary?maxWidth=160&quality=85", "no tag at all: the tagless URL")
    t_eq(p.source, "untagged", "source untagged")
    p = Items_sessionPoster(v18a_srv(), { Id: "x2", Type: "Episode", SeriesId: "s9" }, 160)
    t_eq(p.id, "s9", "episode without tags: the series id")
    t_eq(Items_sessionPoster(v18a_srv(), {}, 160).url, "", "no id: nothing")
    t_eq(Items_sessionPoster(v18a_srv(), invalid, 160).url, "", "no item: nothing")
end sub

' ---------------------------------------------------------------- Manage Server

sub test_adminCacheAndClock()
    t_eq(Admin_cacheKey("http://srv", "u1"), MissingArt_adminKey("http://srv", "u1"), "same key as the library pages")
    t_eq(Admin_cachedFlag({ "a|b": true }, "a|b"), true, "cached admin")
    t_eq(Admin_cachedFlag({ "a|b": false }, "a|b"), false, "cached non-admin")
    t_eq(Admin_cachedFlag({}, "a|b"), invalid, "not asked yet")
    t_eq(Admin_cachedFlag(invalid, "a|b"), invalid, "no cache")
    t_eq(Admin_clockText(4324), "1:12:04", "hours")
    t_eq(Admin_clockText(724), "12:04", "minutes")
    t_eq(Admin_clockText(-5), "0:00", "negative")
end sub

sub test_adminAgo()
    now = Dates_utcSecsOf("2026-11-30T12:00:00Z")
    t_eq(Admin_agoText(now - 30, now, 0), "just now", "seconds")
    t_eq(Admin_agoText(now - 300, now, 0), "5 min ago", "minutes")
    t_eq(Admin_agoText(now - 7200, now, 0), "2 h ago", "hours")
    t_eq(Admin_agoText(now - 3 * 86400, now, 0), "3 d ago", "days")
    t_eq(Admin_agoText(Dates_utcSecsOf("2026-03-12T10:00:00Z"), now, 0), "Mar 12", "this year: month and day")
    t_eq(Admin_agoText(Dates_utcSecsOf("2025-03-12T10:00:00Z"), now, 0), "Mar 12, 2025", "another year")
    t_eq(Admin_agoText(invalid, now, 0), "", "never")
    t_eq(Admin_secsOf("0001-01-01T00:00:00.0000000Z"), invalid, "Emby's never")
    t_eq(Admin_secsOf(""), invalid, "empty")
end sub

sub test_adminInfoLine()
    t_eq(Admin_infoLine({ ServerName: "Home", Version: "4.8.10.0", OperatingSystemDisplayName: "Linux", ProductName: "Emby Server" }, false), "Emby 4.8.10.0  ·  Linux", "Emby")
    t_eq(Admin_infoLine({ Version: "10.10.3", OperatingSystem: "Linux", ProductName: "Jellyfin Server" }, false), "Jellyfin 10.10.3  ·  Linux", "Jellyfin from ProductName")
    t_eq(Admin_infoLine({ Version: "10.9.0" }, true), "Jellyfin 10.9.0", "no product name, no OS: the server kind")
    t_eq(Admin_infoLine(invalid, false), "Emby", "no answer")
    t_eq(Admin_streamCount([{ NowPlayingItem: { Id: "1" } }, { UserName: "idle" }, { NowPlayingItem: { Id: "2" } }]), 2, "only playing sessions")
    t_eq(Admin_streamCount(invalid), -1, "no list")
    t_eq(Admin_streamsText(1), "1 active stream", "one")
    t_eq(Admin_streamsText(3), "3 active streams", "several")
    t_eq(Admin_streamsText(-1), "Active streams unknown", "unknown")
    t_eq(Admin_restartWarning(0), "No one is watching right now.", "nobody")
    t_eq(Admin_restartWarning(2), "2 streams are playing right now.", "two")
end sub

sub test_adminRestartStep()
    t_eq(Admin_restartStep(false, true, 3), "wait", "still up right after the restart: wait")
    t_eq(Admin_restartStep(true, false, 9), "wait", "down: wait")
    t_eq(Admin_restartStep(true, true, 12), "back", "seen down, now up: back")
    t_eq(Admin_restartStep(false, true, 21), "back", "never seen down but 20 s passed: back")
    t_eq(Admin_restartStep(true, false, 180), "timeout", "3 min: give up")
end sub

function v18a_tasks() as object
    return [
        { Id: "t1", Name: "Scan media library", Category: "Library", State: "Running", CurrentProgressPercentage: 42.6, LastExecutionResult: { Status: "Completed", EndTimeUtc: "2026-11-30T10:00:00Z" } },
        { Id: "t2", Name: "Clean Cache Directory", Category: "Maintenance", State: "Idle", LastExecutionResult: { Status: "Failed", EndTimeUtc: "2026-11-30T11:59:30.1234567Z" } },
        { Id: "t3", Name: "Backup", Category: "Application", State: "Idle" },
        { Id: "t4", Name: "Refresh People", Category: "Library", State: "Idle", LastExecutionResult: { Status: "Completed", EndTimeUtc: "2026-11-30T10:00:00Z" } },
        { Id: "t5", Name: "Hidden one", Category: "Library", State: "Idle", IsHidden: true },
        { Name: "no id" },
        { Id: "t6", Name: "Activity log cleanup", Category: "maintenance", State: "Cancelling" }
    ]
end function

sub test_adminTasks()
    list = Admin_tasksOf(v18a_tasks())
    t_eq(list.count(), 5, "hidden and id-less tasks dropped")
    t_eq(list[0].state, "running", "State Running")
    t_eq(list[0].pct, 42, "progress percent (Int)")
    now = Dates_utcSecsOf("2026-11-30T12:00:00Z")
    t_eq(Admin_taskLine(list[0], now, 0), "Running 42%", "running line")
    t_eq(Admin_taskLine(list[1], now, 0), "Idle  ·  Last: Failed just now", "failed: plain Failed")
    t_eq(Admin_taskLine(list[2], now, 0), "Idle  ·  Never run", "never run")
    t_eq(Admin_taskLine(list[3], now, 0), "Idle  ·  Last: Completed 2 h ago", "completed 2 h ago")
    t_eq(Admin_taskLine(list[4], now, 0), "Stopping...", "cancelling")
    t_eq(Admin_tasksOf(invalid).count(), 0, "no list")
    t_eq(Admin_pollSecs(list), 3, "something runs: 3 s")
    t_eq(Admin_pollSecs([list[1], list[2]]), 15, "all idle: 15 s")
end sub

sub test_adminTaskSections()
    secs = Admin_taskSections(Admin_tasksOf(v18a_tasks()))
    titles = []
    for each s in secs
        titles.push(s.title)
    end for
    t_eq(Util_join(titles, ","), "Common,Application,Maintenance", "Common first, then categories A-Z (case-insensitive merge)")
    t_eq(secs[0].tasks[0].name, "Scan media library", "Common in the Mac's order: scan first")
    t_eq(secs[0].tasks[1].name, "Refresh People", "then refresh people")
    t_eq(secs[2].tasks.count(), 2, "maintenance and Maintenance together")
    t_eq(secs[2].tasks[0].name, "Activity log cleanup", "by name inside a category")
end sub
