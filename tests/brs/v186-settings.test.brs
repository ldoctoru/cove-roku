' v1.8.6: settings and long-session fixes (review 10, S-* / R-*)

sub t186_clearReg()
    sec = createObject("roRegistrySection", "Cove")
    for each k in sec.getKeyList()
        sec.delete(k)
    end for
    sec.flush()
end sub

function t186_read(k as string) as dynamic
    sec = createObject("roRegistrySection", "Cove")
    if not sec.exists(k) then return invalid
    return sec.read(k)
end function

' Two servers: S1 (id aaaaaaaa...) with profiles A (11111111...) and B (22222222...), S2 (bbbbbbbb...) with C
function t186_servers() as string
    return formatJson([{ id: "aaaaaaaa-srv1", cur: "11111111-userA", users: [{ i: "11111111-userA", n: "A" }, { i: "22222222-userB", n: "B" }] }, { id: "bbbbbbbb-srv2", cur: "33333333-userC", users: [{ i: "33333333-userC", n: "C" }] }])
end function

' ---------------------------------------------------------------- S-1 reset keeps the other profiles' settings
sub test_s1_otherProfiles()
    o = PrefScope_otherProfiles(t186_servers(), "11111111")
    t_eq(o.count(), 2, "B and C, not A")
    t_eq(o[0].p, "22222222", "B first")
    t_eq(o[0].sid, "aaaaaaaa-srv1", "B on server 1")
    t_eq(o[1].p, "33333333", "C")
    t_eq(PrefScope_otherProfiles("", "x").count(), 0, "no servers")
    t_eq(PrefScope_otherProfiles("{bad", "x").count(), 0, "bad JSON")
    old = formatJson([{ id: "cccccccc-old", userId: "44444444-u" }])
    t_eq(PrefScope_otherProfiles(old, "").count(), 1, "a v0.8 record's single user counts")
end sub

sub test_s1_serverTagOfKey()
    t_eq(PrefScope_serverTagOfKey("homeRows:aaaaaaaa-srv1"), "aaaaaaaa", "Home rows: the server")
    t_eq(PrefScope_serverTagOfKey("libOrder:aaaaaaaa-srv1"), "aaaaaaaa", "library order")
    t_eq(PrefScope_serverTagOfKey("navtop:aaaaaaaa"), "aaaaaaaa", "menu list")
    t_eq(PrefScope_serverTagOfKey("lib:bbbbbbbb:5"), "bbbbbbbb", "a library's settings")
    t_eq(PrefScope_serverTagOfKey("lib:5"), "", "old unscoped library key: any server")
    t_eq(PrefScope_serverTagOfKey("subLang"), "", "subtitle language: any server")
end sub

sub test_s1_resetPlan()
    keep = { servers: true, pscope: true }
    others = PrefScope_otherProfiles(t186_servers(), "11111111")
    keys = ["servers", "pscope", "subLang", "subLang@22222222", "navStyle@11111111", "navStyle@33333333", "skipSeconds", "homeRows:aaaaaaaa-srv1", "homeRows:bbbbbbbb-srv2"]
    plan = PrefScope_resetPlan(keys, keep, "11111111", others)
    dels = {}
    for each k in plan.del
        dels[k] = true
    end for
    t_ok(not dels.doesExist("servers") and not dels.doesExist("pscope"), "kept keys stay")
    t_ok(dels.doesExist("navStyle@11111111"), "the active profile's own copy goes")
    t_ok(not dels.doesExist("navStyle@33333333") and not dels.doesExist("subLang@22222222"), "other profiles' copies stay")
    t_ok(dels.doesExist("skipSeconds"), "a shared non-personal setting goes")
    t_ok(dels.doesExist("subLang"), "the shared personal key goes after its copies")
    copies = {}
    for each c in plan.copy
        copies[c.to] = c.from
    end for
    t_ok(not copies.doesExist("subLang@22222222"), "B already has its own subLang: not overwritten")
    t_eq(copies["subLang@33333333"], "subLang", "C gets the shared subLang")
    t_eq(copies["homeRows:aaaaaaaa-srv1@22222222"], "homeRows:aaaaaaaa-srv1", "B (server 1) gets server 1's Home rows")
    t_ok(not copies.doesExist("homeRows:aaaaaaaa-srv1@33333333"), "C (server 2) doesn't get server 1's rows")
    t_eq(copies["homeRows:bbbbbbbb-srv2@33333333"], "homeRows:bbbbbbbb-srv2", "C gets server 2's rows")
    t_ok(not copies.doesExist("skipSeconds@22222222"), "non-personal keys are never copied")
end sub

sub test_s1_resetAll_twoProfiles()
    t186_clearReg()
    sec = createObject("roRegistrySection", "Cove")
    sec.write("servers", t186_servers())
    sec.write("active", "aaaaaaaa-srv1")
    sec.write("pscope", "11111111")
    ' (before v1.6: shared values every profile reads)
    sec.write("navStyle", "topbar")
    sec.write("subLang", "romanian")
    sec.write("homeRows:aaaaaaaa-srv1", "-resume")
    ' (A and B changed some since)
    sec.write("subLang@11111111", "french")
    sec.write("navStyle@22222222", "sidebar")
    sec.write("jumpSeconds", "60")
    sec.flush()
    Prefs_resetAll("")
    ' profile A (active): every setting back to its default
    t_eq(Prefs_text("navStyle", "sidebar"), "sidebar", "A: menu style default")
    t_eq(Prefs_subLang(), "english", "A: subtitle language default")
    t_eq(Prefs_jumpSeconds(), 30, "A: shared Playback setting default")
    t_eq(HomeLayout_isOn("aaaaaaaa-srv1", "resume"), true, "A: Home rows default")
    t_eq(t186_read("servers"), t186_servers(), "servers kept")
    ' profile B: keeps what it read before the reset
    sec.write("pscope", "22222222")
    t_eq(Prefs_text("navStyle", "sidebar"), "sidebar", "B: its own menu style kept")
    t_eq(Prefs_subLang(), "romanian", "B: the inherited subtitle language kept")
    t_eq(HomeLayout_isOn("aaaaaaaa-srv1", "resume"), false, "B: the inherited Home rows kept")
    ' profile C (other server): inherited language kept, server 1's rows not copied to it
    sec.write("pscope", "33333333")
    t_eq(Prefs_text("navStyle", "sidebar"), "topbar", "C: inherited menu style kept")
    t_eq(Prefs_subLang(), "romanian", "C: inherited subtitle language kept")
    t_eq(t186_read("homeRows:aaaaaaaa-srv1@33333333"), invalid, "C: no copy of server 1's rows")
    t_eq(t186_read("navStyle"), invalid, "the shared copies are gone")
end sub

' ---------------------------------------------------------------- S-2 General tab profile note
sub test_s2_generalNote()
    ' (review19 PR3: the General tab without Menu Style and Top Bar Labels)
    rows = [{ key: "background", label: "Background" }, { key: "navtop", label: "The Top Bar list" }, { key: "dimWatched", label: "Dim Watched Posters" }, { key: "themeMusic", label: "Theme Music" }]
    t_eq(PrefScope_scopeNote("Ana", rows), "The Top Bar list and Theme Music are for Ana. Background and Dim Watched Posters are for every profile.", "Theme Music listed as per profile")
    t_eq(PrefScope_scopeNote("Ana", [{ key: "subLang", label: "Language" }]), "Language is for Ana.", "one personal row")
    t_eq(PrefScope_scopeNote("Ana", [{ key: "jumpSeconds", label: "Jump" }]), "Jump is for every profile.", "one shared row")
    t_eq(PrefScope_joinLabels(["A", "B"]), "A and B", "two labels")
end sub

' ---------------------------------------------------------------- S-3 Next Up / Favorites rows per server
sub test_s3_rowsPerServer()
    t186_clearReg()
    libs = []
    t_ok(HomeLayout_isOn("srvA", "nextup") and HomeLayout_isOn("srvB", "favorites"), "on by default")
    HomeLayout_setOn("srvA", libs, "nextup", false)
    HomeLayout_setOn("srvA", libs, "favorites", false)
    t_ok(not HomeLayout_isOn("srvA", "nextup") and not HomeLayout_isOn("srvA", "favorites"), "off on server A")
    t_ok(HomeLayout_isOn("srvB", "nextup") and HomeLayout_isOn("srvB", "favorites"), "server B keeps them on")
    t_eq(t186_read("showUpNextRow"), invalid, "the old shared key isn't written any more")
    HomeLayout_resetOrder("srvA")
    t_ok(not HomeLayout_isOn("srvA", "nextup") and not HomeLayout_isOn("srvA", "favorites"), "Default Order keeps the switches")
    t_eq(HomeLayout_orderedIds("srvA", libs)[1], "nextup", "and the default order")
end sub

sub test_s3_legacyFallback()
    t186_clearReg()
    libs = []
    ' (v1.8.5 and before: one switch for every server)
    Prefs_setFlag("showUpNextRow", false)
    Prefs_setFlag("homeFavorites", false)
    t_ok(not HomeLayout_isOn("srvA", "nextup") and not HomeLayout_isOn("srvB", "nextup"), "the old Next Up switch counts on every server")
    t_ok(not HomeLayout_isOn("srvA", "favorites") and not HomeLayout_isOn("srvB", "favorites"), "the old Favorites switch counts on every server")
    HomeLayout_setOn("srvB", libs, "nextup", true)
    t_ok(HomeLayout_isOn("srvB", "nextup"), "switched on for server B")
    t_ok(not HomeLayout_isOn("srvA", "nextup"), "server A still has the old value")
    t_eq(HomeLayout_legacyKey("recent"), "", "no old key for the other rows")
end sub

' ---------------------------------------------------------------- S-4 Subtitles → Language shows the language in use
sub test_s4_settingsLangFrom()
    t_eq(Subs_settingsLangFrom("french", false, true, "romanian"), "french", "chosen in Settings: that one")
    t_eq(Subs_settingsLangFrom("", false, true, "romanian"), "romanian", "never chosen, Roku captions On: the Roku's language")
    t_eq(Subs_settingsLangFrom("", false, false, "romanian"), "english", "Roku captions Off: English")
    t_eq(Subs_settingsLangFrom("", true, true, "romanian"), "english", "Always Load on (details: English, from Settings)")
    t_eq(Subs_settingsLangFrom("", false, true, ""), "english", "no Roku language: English")
end sub

' ---------------------------------------------------------------- S-5 Preferred Audio shows the effective value
sub test_s5_offeredOr()
    ac = [{ id: "auto", label: "Automatic" }, { id: "aac", label: "AAC" }]
    t_eq(Prefs_offeredOr(ac, "ac3", "auto"), "auto", "AC3 no longer offered: Automatic")
    t_eq(Prefs_offeredOr(ac, "aac", "auto"), "aac", "AAC offered: kept")
    ac.push({ id: "ac3", label: "Dolby Digital (AC3)" })
    t_eq(Prefs_offeredOr(ac, "ac3", "auto"), "ac3", "AC3 offered again: shown")
end sub

' ---------------------------------------------------------------- S-6 the old libOrder reaches every profile
sub test_s6_libOrderEveryProfile()
    t186_clearReg()
    sec = createObject("roRegistrySection", "Cove")
    sec.write("pscope", "11111111")
    sec.write("libOrder", "3,1,2")
    t_eq(Prefs_libOrderKey("srv1"), "libOrder:srv1", "the server's key")
    t_eq(Util_readText("libOrder:srv1"), "3,1,2", "profile A reads the moved order")
    t_eq(t186_read("libOrder"), invalid, "the old key is gone")
    t_eq(t186_read("libOrder:srv1@11111111"), invalid, "not only in A's copy")
    sec.write("pscope", "22222222")
    t_eq(Util_readText("libOrder:srv1"), "3,1,2", "profile B reads it too")
    ' (a server that already has an order keeps it)
    sec.write("libOrder", "9")
    Prefs_libOrderKey("srv1")
    t_eq(Util_readText("libOrder:srv1"), "3,1,2", "an existing order isn't replaced")
end sub

' ---------------------------------------------------------------- R-1 registry budget: caps by profile count
sub test_r1_listCap()
    t_eq(Prefs_listCap(40, 10, 1), 40, "one profile: the base")
    t_eq(Prefs_listCap(40, 10, 2), 20, "two profiles: half")
    t_eq(Prefs_listCap(40, 10, 3), 13, "three: a third")
    t_eq(Prefs_listCap(40, 10, 8), 10, "never under the floor")
    t_eq(Prefs_listCap(20, 6, 0), 20, "no profile counts as one")
end sub

sub test_r1_capsFollowProfiles()
    t186_clearReg()
    t_eq(Prefs_seriesLangsCap(), 40, "no servers: 40 series")
    t_eq(Prefs_libFiltersCap(), 20, "no servers: 20 libraries")
    sec = createObject("roRegistrySection", "Cove")
    sec.write("servers", t186_servers())
    t_eq(Prefs_profileCount(), 3, "three profiles on two servers")
    t_eq(Prefs_seriesLangsCap(), 13, "three profiles: 13 series each")
    t_eq(Prefs_libFiltersCap(), 6, "three profiles: 6 libraries each")
end sub

sub test_r1_lruKeepsNewest()
    t186_clearReg()
    sec = createObject("roRegistrySection", "Cove")
    sec.write("servers", t186_servers())
    sec.write("active", "aaaaaaaa-srv1")
    sec.write("pscope", "11111111")
    for i = 1 to 20
        Prefs_setSeriesSubLang("series" + i.toStr(), "ron")
    end for
    list = Prefs_seriesLangList()
    t_eq(list.count(), 13, "capped at 13 with three profiles")
    t_eq(Prefs_seriesSubLang("series20"), "ron", "the newest kept")
    t_eq(Prefs_seriesSubLang("series8"), "ron", "the 13th newest kept")
    t_eq(Prefs_seriesSubLang("series7"), "", "the oldest dropped")
    t_ok(t186_read("seriesLangs@11111111") <> invalid, "in the profile's own copy")
    for i = 1 to 10
        Prefs_setLibFilters("lib" + i.toStr(), { s: "latest" })
    end for
    t_eq(Prefs_libFilterList().count(), 6, "library filters capped at 6")
    t_ok(Prefs_libFilters("lib10") <> invalid and Prefs_libFilters("lib4") = invalid, "newest kept, oldest dropped")
end sub

sub test_r1_storageFullQuietOffScreen()
    ' (no screen here: only the log line, no crash)
    Util_storageFull()
    t_ok(true, "no scene: nothing shown")
end sub
