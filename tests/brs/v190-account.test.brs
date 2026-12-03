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

sub test_account_summaryLine()
    e = Account_fromUser(v190_user("rum", "Always"))
    t_eq(Account_summaryLine(e), "Cove: account sub rum/Always audio - remember on autonext off hidelatest on excludes 1 admin on", "log line")
end sub
