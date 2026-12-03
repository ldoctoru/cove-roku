' v1.9.0 ACCOUNT (review 11): account defaults from the Jellyfin / Emby user settings

sub v190_clear()
    sec = createObject("roRegistrySection", "Cove")
    for each k in sec.getKeyList()
        sec.delete(k)
    end for
    sec.flush()
    m.coveAccount = invalid
    m.coveAdmin = invalid
end sub

' The KongMax account as measured in review 11, with a subtitle language and mode set
function v190_user(subLang as string, subMode as string) as object
    return {
        Id: "abcdef0123456789",
        Configuration: {
            PlayDefaultAudioTrack: true,
            SubtitleLanguagePreference: subLang,
            SubtitleMode: subMode,
            RememberAudioSelections: true,
            RememberSubtitleSelections: true,
            EnableNextEpisodeAutoPlay: false,
            HidePlayedInLatest: true,
            LatestItemsExcludes: ["LIB2"]
        },
        Policy: { IsAdministrator: true }
    }
end function

function v190_server() as object
    return { id: "srv1", userId: "abcdef0123456789", type: "jellyfin" }
end function

' Makes srv1 / profile abcdef01 the active one (Util.readText("active"), PrefScope "pscope")
sub v190_activate()
    sec = createObject("roRegistrySection", "Cove")
    sec.write("active", "srv1")
    sec.write("pscope", "abcdef01")
    sec.flush()
end sub

' ---------------------------------------------------------------- 1. account cache

sub test_account_fromUser()
    e = Account_fromUser(v190_user("rum", "Always"))
    t_ok(e.ok, "a real answer")
    t_eq(e.subLang, "rum", "subtitle language")
    t_eq(e.subMode, "Always", "subtitle mode")
    t_eq(e.lang, "", "no audio language")
    t_ok(e.playDefault, "play default audio")
    t_ok(e.rememberAudio and e.rememberSubs, "remember selections")
    t_eq(e.autoNext, "off", "autoplay off")
    t_eq(e.hideLatest, "on", "hide played in latest")
    t_eq(e.latestExcludes.count(), 1, "one excluded library")
    t_eq(e.latestExcludes[0], "lib2", "ids lower-cased")
    t_eq(e.admin, "on", "administrator")
    bad = Account_fromUser(invalid)
    t_ok(not bad.ok, "a failed request: not ok")
    t_eq(bad.autoNext, "", "nothing known")
    orig = Account_fromUser({ Configuration: { AudioLanguagePreference: "OriginalLanguage" } })
    t_ok(orig.originalLang, "OriginalLanguage is a choice")
    t_eq(orig.lang, "", "not a language code")
    t_eq(Account_fromUser({ Configuration: {} }).autoNext, "", "missing field: unknown")
end sub

sub test_account_rememberAndRead()
    v190_clear()
    srv = v190_server()
    t_eq(Account_forServer(srv), invalid, "nothing before the sign-in")
    Account_remember(srv, v190_user("rum", "Always"))
    e = Account_forServer(srv)
    t_ok(e <> invalid, "kept for the session")
    t_eq(e.subLang, "rum", "its values")
    t_eq(Account_adminOf(srv), true, "admin known this session")
    ' a failed request later doesn't replace it
    Account_remember(srv, invalid)
    t_eq(Account_forServer(srv).subMode, "Always", "a failure keeps the good entry")
    ' another profile of the same server is separate
    other = { id: "srv1", userId: "99999999aaaa", type: "jellyfin" }
    t_eq(Account_forServer(other), invalid, "another profile: not read")
    t_eq(Account_adminOf(other), invalid, "admin unknown for it")
    ' Tracks keeps its v1.1 interface on top of it
    pref = Tracks_serverAudioPref(srv)
    t_ok(Util_isAA(pref) and pref.playDefault = true and pref.lang = "", "serverAudioPref from the account cache")
end sub

sub test_account_persistedCopy()
    v190_clear()
    srv = v190_server()
    Account_remember(srv, v190_user("rum", "Always"))
    ' a cold start: the session store is empty, the registry copy is read
    m.coveAccount = invalid
    m.coveAdmin = invalid
    e = Account_forServer(srv)
    t_ok(e <> invalid, "read back from the registry")
    t_eq(e.hideLatest, "on", "its values")
    t_eq(Account_adminOf(srv), invalid, "admin never from the registry copy")
    ' at most 4 profiles kept
    for i = 1 to 6
        Account_remember({ id: "s" + i.toStr(), userId: "user000" + i.toStr() }, v190_user("eng", "Default"))
    end for
    saved = Util_readJson("acctCache")
    t_eq(saved.order.count(), 4, "4 profiles in the registry copy")
    t_eq(saved.order[0], "s6:user0006", "newest first")
end sub

sub test_account_active()
    v190_clear()
    t_eq(Account_active(), invalid, "no active profile")
    Account_remember(v190_server(), v190_user("rum", "Smart"))
    v190_activate()
    t_eq(Account_activeKey(), "srv1:abcdef01", "active key")
    t_eq(Account_active().subMode, "Smart", "the active profile's entry")
end sub

' ---------------------------------------------------------------- 2. JA-6 admin flag from the cache
sub test_ja6_adminCacheShared()
    v190_clear()
    srv = { id: "srv1", url: "https://jf.example", userId: "abcdef0123456789" }
    t_eq(Account_adminOf(srv), invalid, "not known before the sign-in")
    Account_remember(srv, v190_user("", "Default"))
    t_eq(Account_adminKeyOf(srv), "https://jf.example|abcdef0123456789", "the key library pages and Settings use")
    t_eq(Account_adminKeyOf(srv), Admin_cacheKey("https://jf.example", "abcdef0123456789"), "same as Admin.cacheKey")
    t_eq(Account_adminOf(srv), true, "admin from the sign-in JSON")
    Account_remember(srv, { Configuration: {}, Policy: { IsAdministrator: false } })
    t_eq(Account_adminOf(srv), false, "a later answer replaces it")
    ' an answer without Policy leaves the flag alone
    Account_remember(srv, { Configuration: {} })
    t_eq(Account_adminOf(srv), false, "no Policy: unchanged")
end sub

' ---------------------------------------------------------------- 3. JF-2 subtitle language + mode
sub test_jf2_subModeOf()
    acct = Account_fromUser(v190_user("rum", "Always"))
    t_eq(Account_subModeOf("on", acct).mode, "always", "Cove on wins")
    t_eq(Account_subModeOf("off", acct).mode, "default", "Cove off wins over the account's Always")
    t_eq(Account_subModeOf("off", acct).from, "cove", "from Cove")
    t_eq(Account_subModeOf("", acct).mode, "always", "unset: the account's Always")
    t_eq(Account_subModeOf("", acct).from, "account", "from the account")
    t_eq(Account_subModeOf("", Account_fromUser(v190_user("", "OnlyForced"))).mode, "forced", "OnlyForced")
    t_eq(Account_subModeOf("", Account_fromUser(v190_user("", "None"))).mode, "none", "None")
    t_eq(Account_subModeOf("", Account_fromUser(v190_user("", "Smart"))).mode, "smart", "Smart")
    d = Account_subModeOf("", Account_fromUser(v190_user("", "Default")))
    t_eq(d.mode, "default", "Default keeps Cove's behaviour (decision 2a)")
    t_eq(d.from, "default", "and isn't shown as from the account")
    t_eq(Account_subModeOf("", invalid).mode, "default", "no account")
end sub

sub test_jf2_subPlan()
    v190_clear()
    t_eq(Prefs_subPlan().lang, "english", "nothing set: English")
    t_eq(Prefs_subPlan().mode, "default", "nothing set: forced only")
    Account_remember(v190_server(), v190_user("rum", "Always"))
    v190_activate()
    plan = Prefs_subPlan()
    t_eq(plan.lang, "romanian", "the account's rum mapped to Romanian")
    t_eq(plan.langFrom, "account", "language from the account")
    t_eq(plan.mode, "always", "mode Always")
    t_ok(Prefs_subAlways(), "subAlways in effect")
    t_eq(Prefs_subLang(), "romanian", "subLang in effect")
    t_eq(Subs_settingsLanguage(), "romanian", "Settings shows it")
    ' a value saved in Cove wins (personal key of this profile)
    Util_writeText("subLang", "french")
    Prefs_setFlag("subAlways", false)
    plan = Prefs_subPlan()
    t_eq(plan.lang, "french", "Cove's language wins")
    t_eq(plan.langFrom, "cove", "from Cove")
    t_eq(plan.mode, "default", "Cove's Off wins")
    t_ok(not Prefs_subAlways(), "Always Load off")
    t_eq(Prefs_langNameOfCode("ron"), "romanian", "ron")
    t_eq(Prefs_langNameOfCode("EN"), "english", "2-letter, any case")
    t_eq(Prefs_langNameOfCode("cat"), "cat", "a code Cove doesn't list stays")
end sub

function v190_tracks() as object
    return { sourceId: "s", audio: [
        { index: 1, label: "English", language: "eng", isDefault: true },
        { index: 2, label: "Romanian", language: "rum", isDefault: false }
    ], subs: [
        { index: 3, label: "Romanian", language: "rum", isText: true, forced: false, external: false },
        { index: 4, label: "English Forced", language: "eng", isText: true, forced: true, external: false },
        { index: 5, label: "English", language: "eng", isText: true, forced: false, external: true }
    ] }
end function

sub test_jf2_planSubLang()
    always = { mode: "always", lang: "romanian" }
    smart = { mode: "smart", lang: "romanian" }
    t_eq(Tracks_planSubLang(always, "eng"), "romanian", "Always: the language")
    t_eq(Tracks_planSubLang(smart, "eng"), "romanian", "Smart, English audio: Romanian subtitles")
    t_eq(Tracks_planSubLang(smart, "ron"), "", "Smart, Romanian audio (other code): none")
    t_eq(Tracks_planSubLang(smart, "ro"), "", "Smart, 2-letter code: none")
    t_eq(Tracks_planSubLang(smart, ""), "", "Smart, unknown audio: none")
    t_eq(Tracks_planSubLang({ mode: "forced", lang: "romanian" }, "eng"), "", "OnlyForced: none")
    t_eq(Tracks_planSubLang({ mode: "default", lang: "romanian" }, "eng"), "", "Default: none")
    t_eq(Tracks_planSubLang(invalid, "eng"), "", "no plan")
end sub

sub test_jf2_startSubModes()
    tr = v190_tracks()
    ' Always (Romanian) with English audio
    st = Tracks_startSub(tr, "", "", Tracks_planSubLang({ mode: "always", lang: "romanian" }, "eng"), "", "eng")
    t_eq(st.index, 3, "Always: Romanian")
    ' OnlyForced / Default: the English forced track goes with English audio (JF-1)
    st = Tracks_startSub(tr, "", "", "", "", "eng")
    t_eq(st.index, 4, "forced only")
    t_eq(st.from, "forced", "from forced")
    ' None: off even forced
    st = Tracks_startSub(tr, "", "", "", "", "eng", true)
    t_eq(st.index, -1, "None: no forced subtitles")
    ' None still honours the series' own choice
    st = Tracks_startSub(tr, "", "eng", "", "", "eng", true)
    t_eq(st.index, 5, "None: a series choice still applies")
    ' Smart with Romanian audio: forced only (here: none in Romanian -> off)
    st = Tracks_startSub(tr, "", "", Tracks_planSubLang({ mode: "smart", lang: "romanian" }, "rum"), "", "rum")
    t_eq(st.index, -1, "Smart, same language: forced only (none in Romanian)")
    ' Smart with English audio: Romanian
    st = Tracks_startSub(tr, "", "", Tracks_planSubLang({ mode: "smart", lang: "romanian" }, "eng"), "", "eng")
    t_eq(st.index, 3, "Smart, other language: Romanian")
end sub

sub test_jf2_labels()
    note = "from your Jellyfin account"
    t_eq(Account_sourceNote("jellyfin"), note, "Jellyfin")
    t_eq(Account_sourceNote("emby"), "from your Emby account", "Emby")
    t_eq(Subs_autoLabel({ mode: "always", modeFrom: "account", lang: "romanian", langFrom: "account" }, "", "jellyfin"), "Automatic (Romanian, from your Jellyfin account)", "account Always")
    t_eq(Subs_autoLabel({ mode: "always", modeFrom: "cove", lang: "romanian", langFrom: "cove" }, "", "jellyfin"), "Automatic (Romanian, from Settings)", "Cove Always")
    t_eq(Subs_autoLabel({ mode: "none", modeFrom: "account", lang: "english", langFrom: "default" }, "", "emby"), "Automatic (off, from your Emby account)", "None")
    t_eq(Subs_autoLabel({ mode: "default", modeFrom: "default", lang: "english", langFrom: "default" }, "", "jellyfin"), "Automatic (forced subtitles only)", "Default as before")
    t_eq(Subs_autoLabel({ mode: "default", modeFrom: "default", lang: "english", langFrom: "default" }, "german", "jellyfin"), "Automatic (German, Roku captions on)", "Roku captions as before")
    t_ok(Subs_autoLabel({ mode: "smart", modeFrom: "account", lang: "romanian", langFrom: "account" }, "", "jellyfin").instr("Romanian when the audio is another language") > 0, "Smart")
    t_eq(Subs_autoShort({ mode: "always", lang: "romanian" }, ""), "Romanian", "pill: Always")
    t_eq(Subs_autoShort({ mode: "none", lang: "romanian" }, ""), "Off", "pill: None")
    t_eq(Subs_autoShort({ mode: "default", lang: "english" }, ""), "Automatic", "pill: Default")
    t_eq(Subs_modeNote({ mode: "always", modeFrom: "account" }, "jellyfin"), "From your Jellyfin account", "Settings note: Always")
    t_eq(Subs_modeNote({ mode: "smart", modeFrom: "account" }, "jellyfin"), "Smart, from your Jellyfin account", "Settings note: Smart")
    t_eq(Subs_modeNote({ mode: "always", modeFrom: "cove" }, "jellyfin"), "", "no note when set in Cove")
end sub

' ---------------------------------------------------------------- 4. JF-3 server's audio choice (Jellyfin)
function v190_iceAge() as object
    return { Id: "ice", OriginalLanguage: "en", UserData: { Played: false }, MediaSources: [{ Id: "src1", DefaultAudioStreamIndex: 10, DefaultSubtitleStreamIndex: 0, MediaStreams: [
        { Index: 0, Type: "Subtitle", Language: "eng", Codec: "subrip", IsExternal: true },
        { Index: 4, Type: "Audio", Language: "cat", Codec: "ac3", IsDefault: true },
        { Index: 10, Type: "Audio", Language: "eng", Codec: "ac3" },
        { Index: 11, Type: "Audio", Language: "spa", Codec: "ac3" }
    ] }] }
end function

sub test_jf3_fromItemServerFields()
    tr = Tracks_fromItem(v190_iceAge())
    t_eq(tr.serverAudio, 10, "DefaultAudioStreamIndex")
    t_eq(tr.userAudio, -1, "no UserData.AudioStreamIndex")
    t_eq(tr.userSub, -1, "no UserData.SubtitleStreamIndex")
    it = v190_iceAge()
    it.UserData.AudioStreamIndex = 11
    it.UserData.SubtitleStreamIndex = 0
    tr = Tracks_fromItem(it)
    t_eq(tr.userAudio, 11, "remembered audio")
    t_eq(tr.userSub, 0, "remembered subtitle")
    t_eq(Tracks_fromItem({ MediaStreams: [] }).serverAudio, -1, "no MediaSources")
end sub

sub test_jf3_startAudioPick()
    tr = Tracks_fromItem(v190_iceAge())
    orig = Account_fromUser({ Configuration: { AudioLanguagePreference: "OriginalLanguage", PlayDefaultAudioTrack: true } })
    p = Tracks_startAudioPick(tr, "", orig, true)
    t_eq(p.index, 10, "Original Language: the server's English pick")
    t_eq(p.from, "server default", "from the server")
    t_eq(Tracks_audioStartLine(p), "Cove: audio start 10 from server default", "log line")
    ' Emby keeps today's path: the file default (Catalan)
    p = Tracks_startAudioPick(tr, "", orig, false)
    t_eq(p.index, 4, "Emby: file default")
    t_eq(p.from, "file", "from the file")
    ' the series memory wins over the server
    p = Tracks_startAudioPick(tr, "spa", orig, true)
    t_eq(p.index, 11, "series memory first")
    t_eq(p.from, "series", "from series")
    ' Remember audio selections on: the server default too
    remember = Account_fromUser({ Configuration: { RememberAudioSelections: true } })
    t_eq(Tracks_startAudioPick(tr, "", remember, true).index, 10, "Remember on: server default")
    ' neither: the account language (PlayDefault off) then the file
    plain = Account_fromUser({ Configuration: { AudioLanguagePreference: "spa", PlayDefaultAudioTrack: false } })
    p = Tracks_startAudioPick(tr, "", plain, true)
    t_eq(p.index, 11, "account language")
    t_eq(p.from, "account", "from account")
    t_eq(Tracks_startAudioPick(tr, "", invalid, true).index, 4, "nothing known: file default")
    ' a remembered track (UserData) beats the server default
    it = v190_iceAge()
    it.UserData.AudioStreamIndex = 11
    t_eq(Tracks_startAudioPick(Tracks_fromItem(it), "", remember, true).index, 11, "UserData.AudioStreamIndex")
    ' a server index that isn't an audio track is ignored
    bad = v190_iceAge()
    bad.MediaSources[0].DefaultAudioStreamIndex = 99
    t_eq(Tracks_startAudioPick(Tracks_fromItem(bad), "", remember, true).index, 4, "unknown index: file default")
end sub

sub test_jf3_serverSub()
    it = v190_iceAge()
    it.UserData.SubtitleStreamIndex = 0
    tr = Tracks_fromItem(it)
    t_eq(Tracks_serverSubOf(tr, true), 0, "remembered subtitle on Jellyfin")
    t_eq(Tracks_serverSubOf(tr, false), -1, "Emby: not used")
    st = Tracks_startSub(tr, "", "", "", "", "cat", false, Tracks_serverSubOf(tr, true))
    t_eq(st.index, 0, "starts with it")
    t_eq(st.from, "server", "from server")
    st = Tracks_startSub(tr, "", "off", "", "", "cat", false, 0)
    t_eq(st.index, -1, "the series' Off still wins")
end sub

' ---------------------------------------------------------------- 5. JF-7 / JA-9 Hide played in latest
sub test_jf7_hideWatchedLatest()
    v190_clear()
    t_ok(not Prefs_hideWatchedLatest(), "nothing set: off")
    t_eq(Prefs_hideWatchedLatestFrom().from, "default", "default")
    Account_remember(v190_server(), v190_user("", "Default"))
    v190_activate()
    t_ok(Prefs_hideWatchedLatest(), "the account's HidePlayedInLatest")
    t_eq(Prefs_hideWatchedLatestFrom().from, "account", "from the account")
    t_eq(Account_rowNote("account", "jellyfin"), "From your Jellyfin account", "Settings note")
    t_eq(Account_rowNote("cove", "jellyfin"), "", "no note for Cove's value")
    ' every latest-type query gets the filter
    t_ok(HomeLayout_releasedQuery("", Prefs_hideWatchedLatest()).instr("&IsPlayed=false") > 0, "Recently Released")
    t_eq(HomeLayout_unwatchedQuery(Prefs_hideWatchedLatest()), "&IsPlayed=false", "Latest rows")
    ' Cove's own Off wins
    Prefs_setFlag("hideWatchedLatest", false)
    t_ok(not Prefs_hideWatchedLatest(), "Cove's Off wins")
    t_eq(Prefs_hideWatchedLatestFrom().from, "cove", "from Cove")
    t_ok(Account_flagFrom("", "", true).on, "flagFrom fallback")
end sub

' ---------------------------------------------------------------- 6. JF-10 LatestItemsExcludes
sub test_jf10_libraryRowDefault()
    v190_clear()
    t_ok(NavPrefs_libraryOnHome("lib2"), "no account: on")
    Account_remember(v190_server(), v190_user("", "Default"))
    v190_activate()
    d = Prefs_library("lib2")
    t_ok(not d.home, "excluded library: Off")
    t_eq(Prefs_libraryHomeFrom(d), "account", "from the account")
    t_ok(not NavPrefs_libraryOnHome("LIB2"), "any case")
    t_ok(NavPrefs_libraryOnHome("lib3"), "another library: on")
    ' another setting written for the library keeps the Home row as the account's default
    Prefs_setLibrary("lib2", "sort", "latest")
    saved = Util_readJson(Prefs_libKey("lib2"))
    t_eq(saved.home, invalid, "the account's Off isn't saved as Cove's")
    t_eq(saved.homeFrom, invalid, "nor its marker")
    t_eq(saved.sort, "latest", "the other setting is")
    ' switched on in Cove: Cove wins
    NavPrefs_setLibraryOnHome("lib2", true)
    t_ok(NavPrefs_libraryOnHome("lib2"), "switched on in Cove")
    t_eq(Prefs_libraryHomeFrom(Prefs_library("lib2")), "", "no longer from the account")
    ' and Off saved in Cove stays Off
    NavPrefs_setLibraryOnHome("lib2", false)
    t_eq(Util_readJson(Prefs_libKey("lib2")).home, false, "Cove's Off saved")
    ' a dashed GUID matches the undashed id
    e = Account_fromUser({ Configuration: { LatestItemsExcludes: ["f137a2dd-21bb-c1b9-9aa5-c0f6bf02a805"] } })
    t_ok(Account_excludesLatest(e, "f137a2dd21bbc1b99aa5c0f6bf02a805"), "GUID with or without dashes")
    t_ok(not Account_excludesLatest(invalid, "x"), "no account")
end sub

' ---------------------------------------------------------------- 7. JF-8 autoplay
sub test_jf8_autoNext()
    v190_clear()
    t_ok(Prefs_autoNext(), "no account: on")
    t_eq(Prefs_autoNextFrom().from, "default", "default")
    Account_remember(v190_server(), v190_user("", "Default"))
    v190_activate()
    t_ok(not Prefs_autoNext(), "the account's autoplay off")
    t_eq(Prefs_autoNextFrom().from, "account", "from the account")
    Prefs_setFlag("autoNext", true)
    t_ok(Prefs_autoNext(), "Cove's On wins")
    t_eq(Prefs_autoNextFrom().from, "cove", "from Cove")
end sub

' ---------------------------------------------------------------- 8. JF-6b "<kind> start" / "<kind> end"
sub test_jf6b_chapterKindStartEnd()
    t_eq(Tracks_chapterKind("Recap start"), "recap", "Recap start")
    t_eq(Tracks_chapterKind("Intro Start"), "intro", "Intro Start")
    t_eq(Tracks_chapterKind("Opening Credits Start"), "intro", "Opening Credits Start")
    t_eq(Tracks_chapterKind("End Credits start"), "credits", "End Credits start")
    t_eq(Tracks_chapterKind("Recap_End"), "", "Recap end ends the part")
    t_eq(Tracks_chapterKind("Intro end"), "", "Intro end")
    t_eq(Tracks_chapterKind("Recap"), "recap", "plain names unchanged")
    t_eq(Tracks_chapterKind("End Credits"), "credits", "End Credits unchanged")
    t_eq(Tracks_chapterKind("The end"), "", "not a kind")
    t_eq(Tracks_chapterKind("Fresh start"), "", "not a kind")
    t_eq(Tracks_chapterKind("Weekend"), "", "a word ending in end")
end sub

sub test_jf6b_segmentsFromStartEnd()
    ch = [
        { Name: "Recap start", StartPositionTicks: 0 },
        { Name: "Recap end", StartPositionTicks: 600000000 },
        { Name: "Intro start", StartPositionTicks: 900000000 },
        { Name: "Intro end", StartPositionTicks: 1500000000 },
        { Name: "Chapter 3", StartPositionTicks: 1600000000 },
        { Name: "Credits start", StartPositionTicks: 24000000000 }
    ]
    r = Tracks_fromChapterNames(ch, 2600.0, invalid)
    t_eq(r.segs.count(), 1, "one recap part")
    t_eq(Int(r.segs[0].s), 0, "recap from its start")
    t_eq(Int(r.segs[0].e), 60, "to the Recap end chapter")
    t_eq(Int(r.introStart), 90, "intro from Intro start")
    t_eq(Int(r.introEnd), 150, "to Intro end")
    t_eq(Int(r.credits), 2400, "credits")
end sub

sub test_account_summaryLine()
    e = Account_fromUser(v190_user("rum", "Always"))
    t_eq(Account_summaryLine(e), "Cove: account sub rum/Always audio - remember on autonext off hidelatest on excludes 1 admin on", "log line")
end sub
