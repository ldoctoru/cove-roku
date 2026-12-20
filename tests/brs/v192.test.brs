' v1.9.2: picture (texture) memory diagnostics, recovery and leak fixes

' ---- 1: diagnostics
sub test_v192_levelOf()
    t_eq(PicMem_levelOf(50, ""), "normal", "half the limit")
    t_eq(PicMem_levelOf(80, ""), "low", "the first warning")
    t_eq(PicMem_levelOf(89, ""), "low", "below 90")
    t_eq(PicMem_levelOf(90, ""), "critical", "90 %")
    t_eq(PicMem_levelOf(95, ""), "critical", "95 %")
    t_eq(PicMem_levelOf(invalid, ""), "normal", "no percentage")
    t_eq(PicMem_levelOf(invalid, "LOW"), "low", "the device's level wins")
    t_eq(PicMem_levelOf(95, "normal"), "normal", "device says normal")
    t_eq(PicMem_levelOf(10, "critical"), "critical", "device critical")
    t_eq(PicMem_levelOf(85, "odd"), "low", "unknown device level: the percentage")
    t_ok(PicMem_isLow("low") and PicMem_isLow("critical") and not PicMem_isLow("normal"), "isLow")
end sub

sub test_v192_kindOfId()
    t_eq(PicMem_kindOfId("bdA"), "backdrop", "home / library backdrop A")
    t_eq(PicMem_kindOfId("bdB"), "backdrop", "backdrop B")
    t_eq(PicMem_kindOfId("backdrop"), "backdrop", "details")
    t_eq(PicMem_kindOfId("heroLogo"), "logo", "banner logo")
    t_eq(PicMem_kindOfId("logo"), "logo", "details logo")
    t_eq(PicMem_kindOfId("image"), "card", "card picture")
    t_eq(PicMem_kindOfId(""), "picture", "no id")
    t_eq(PicMem_kindOfId("somethingElse"), "somethingelse", "other ids as they are")
end sub

sub test_v192_failGate()
    st = {}
    logged = 0
    for i = 1 to 8
        g = PicMem_failGate(st, 1000)
        if g.log then logged = logged + 1
        t_eq(g.flushed, 0, "nothing flushed inside the first minute " + i.toStr())
    end for
    t_eq(logged, 5, "first 5 logged")
    t_eq(st.more, 3, "3 counted")
    g = PicMem_failGate(st, 1030)
    t_ok(not g.log, "same minute: still held")
    g = PicMem_failGate(st, 1060)
    t_ok(g.log, "a new minute logs again")
    t_eq(g.flushed, 4, "the held-back count of the minute before")
    g = PicMem_failGate(st, 1200)
    t_eq(g.flushed, 0, "nothing held in the second window")
end sub

sub test_v192_lines()
    t_eq(PicMem_failLine("home", "card", 264.0, 396.0, "failed"), "Cove: image failed home card 264x396 status failed", "image failed line")
    t_eq(PicMem_memLine(51234, "normal", invalid, 3, invalid, "every 5 min"), "Cove: memory channel avail 51234 level normal textures ? screens 3 (every 5 min)", "memory line, no percentage")
    t_eq(PicMem_memLine(812, "critical", 42, 7, 93, "warning"), "Cove: memory channel avail 812 level critical textures 42 screens 7 used 93% (warning)", "memory line with all parts")
    t_eq(PicMem_memLine(invalid, "low", invalid, 1, invalid, ""), "Cove: memory channel avail ? level low textures ? screens 1", "unknown available memory")
    t_ok(PicMem_failLine("details", "backdrop", 1920, 1080, "failed").instr("http") < 0, "no url in the line")
end sub

' ---- 2: recovery decisions
sub test_v192_throttles()
    t_ok(PicMem_isDue(0, 100, 60), "never done: due")
    t_ok(not PicMem_isDue(100, 130, 60), "30 s later: held")
    t_ok(PicMem_isDue(100, 160, 60), "60 s later: due")
    t_ok(not PicMem_reloadOnResume(1800), "30 min exactly: no")
    t_ok(PicMem_reloadOnResume(1801), "over 30 min: reload")
    t_ok(not PicMem_reloadOnResume(60), "a minute: no")
end sub

sub test_v192_reloadOnFailures()
    t_ok(not PicMem_reloadOnFailures(1001, 1, 0, 1000), "future warning after clock rollback")
    t_ok(not PicMem_reloadOnFailures(400, 1, 0, 1000), "ten minute warning expired")
    t_ok(PicMem_reloadOnFailures(401, 1, 0, 1000), "inside recovery window")
    t_ok(not PicMem_reloadOnFailures(0, 5, 0, 1000), "no warning yet: no reload")
    t_ok(not PicMem_reloadOnFailures(900, 0, 0, 1000), "no failures since the warning")
    t_ok(PicMem_reloadOnFailures(900, 1, 0, 1000), "failure after a warning: reload")
    t_ok(not PicMem_reloadOnFailures(900, 3, 950, 1000), "already reloaded after this warning")
    t_ok(not PicMem_reloadOnFailures(1000, 3, 700, 1100), "a new warning but the last reload is under 10 min old")
    t_ok(PicMem_reloadOnFailures(2000, 3, 700, 2010), "a new warning, the last reload long ago")
end sub

sub test_v192_needsRetry()
    t_ok(PicMem_needsRetry("http://a/1", "http://a/1", "failed"), "same url, failed: retry")
    t_ok(not PicMem_needsRetry("http://a/1", "http://a/1", "ready"), "loaded: nothing")
    t_ok(not PicMem_needsRetry("http://a/1", "http://a/2", "failed"), "another url loads anyway")
    t_ok(not PicMem_needsRetry("", "", "failed"), "no picture")
end sub

sub test_v192_listTypes()
    t_ok(PicMem_isListType("RowList"), "RowList")
    t_ok(PicMem_isListType("MarkupGrid"), "MarkupGrid")
    t_ok(PicMem_isListType("PosterGrid"), "PosterGrid")
    t_ok(not PicMem_isListType("Poster"), "a Poster is not a list")
    t_ok(not PicMem_isListType("Group"), "Group")
end sub

' ---- 3: leak fixes
sub test_v192_keepsPictures()
    t_eq(PicMem_keptPages(), 1, "only the visible page retains card pictures")
    for n = 1 to 12
        for i = 0 to n - 1
            t_eq(PicMem_keepsPictures(i, n), i = n - 1, "only the top page keeps cards")
        end for
    end for
end sub

sub test_v192_isRemote()
    t_ok(PicMem_isRemote("http://10.0.0.2:8096/Items/1/Images/Primary?maxWidth=264"), "http")
    t_ok(PicMem_isRemote("HTTPS://emby.example/x"), "https, any case")
    t_ok(not PicMem_isRemote("pkg:/images/ui/icon_home_28.png"), "packaged icon")
    t_ok(not PicMem_isRemote(""), "empty")
    t_ok(not PicMem_isRemote("tmp:/cove_th1_2.jpg"), "a trickplay frame file")
end sub
