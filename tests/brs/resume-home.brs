' (Instant Resume) Run by tests/scripts/instant-resume.test.js on a ResumeTestScene (resume-scene.brs: the deployed
' MainScene suspend / resume handlers). Back from the Roku home screen (reason "home": the resume's, else the
' suspend's) the pages over Home close and Home has the remote (the same Home node, profile and server; a player
' left is ended, never resumed; the sign-in check and Who's watching? still run; a parent PIN's pass ends; Settings
' closed applies its changes as with Back). After the screensaver, with no or an unknown reason, with a deep link, or
' without Home at the bottom (sign-in) the stack stays as it was.
sub Main()
    t_begin("resume-home")
    t_case("roku_home_then_back_lands_on_home")
    t_rh_home()
    t_case("roku_home_from_a_playing_video_no_resume")
    t_rh_player()
    t_case("roku_home_closes_a_dialog_and_keeps_who_s_watching")
    t_rh_dialog_who()
    t_case("screensaver_keeps_the_pages")
    t_rh_screensaver()
    t_case("deep_link_keeps_the_pages_and_opens")
    t_rh_link()
    t_case("not_signed_in_untouched")
    t_rh_signin()
    t_case("home_from_the_suspend_only_when_the_resume_gives_none")
    t_rh_suspend_reason()
    t_case("no_or_unknown_reason_keeps_the_pages")
    t_rh_unknown()
    t_case("settings_closed_on_resume_applies_its_changes")
    t_rh_settings()
    t_case("a_suspend_reason_never_leaks_into_a_later_resume")
    t_rh_stale_reason()
    t_end()
end sub

sub t_rh_suspend_reason()
    s = t_rh_scene(["home", "library"])
    s.callFunc("suspend", { lastSuspendOrResumeReason: "home" })
    s.callFunc("resume", {})
    t_eq(s.callFunc("probe", invalid).kinds, "home", "suspended for home, the resume without a reason: Home")
    s2 = t_rh_scene(["home", "library"])
    s2.callFunc("suspend", { lastSuspendOrResumeReason: "home" })
    s2.callFunc("resume", { lastSuspendOrResumeReason: "screensaver" })
    t_eq(s2.callFunc("probe", invalid).kinds, "home,library", "the resume's screensaver wins: kept")
    s3 = t_rh_scene(["home", "library"])
    s3.callFunc("suspend", { lastSuspendOrResumeReason: "screensaver" })
    s3.callFunc("resume", { lastSuspendOrResumeReason: "home" })
    t_eq(s3.callFunc("probe", invalid).kinds, "home", "the resume's home wins: Home")
end sub

sub t_rh_unknown()
    for each r in [["", ""], [invalid, invalid], ["launch", "launch"], ["", "homescreen"]]
        s = t_rh_scene(["home", "library", "details"])
        sa = {}
        if r[0] <> invalid then sa.lastSuspendOrResumeReason = r[0]
        ra = {}
        if r[1] <> invalid then ra.lastSuspendOrResumeReason = r[1]
        s.callFunc("suspend", sa)
        s.callFunc("resume", ra)
        p = s.callFunc("probe", invalid)
        what = "reasons '" + Util_toText(r[0]) + "' / '" + Util_toText(r[1]) + "': "
        t_eq(p.kinds, "home,library,details", what + "the pages kept")
        t_eq(p.focus, "details", what + "the page on top keeps the remote")
        t_eq(p.requests, "resumeCheck", what + "the sign-in still checked")
        t_eq(p.beacons, "AppResumeComplete;", what + "the resume beacon")
    end for
end sub

' Settings among the pages closed on a resume: as when it closes with Back, its Live Connection changes apply, and a
' changed colour or a changed top bar / Home rows give a fresh Home; nothing changed: the same Home
sub t_rh_settings()
    s = t_rh_scene(["home", "settings"], { navPrint: "same" })
    home = s.callFunc("nodes", invalid)[0]
    s.callFunc("suspend", { lastSuspendOrResumeReason: "home" })
    s.callFunc("resume", { lastSuspendOrResumeReason: "home" })
    p = s.callFunc("probe", invalid)
    t_eq(p.kinds, "home", "unchanged Settings: Home")
    t_ok(s.callFunc("nodes", invalid)[0].isSameNode(home), "unchanged Settings: the same Home")
    t_eq(p.homesShown, 0, "unchanged Settings: no fresh Home")
    t_eq(p.liveAfter, 1, "unchanged Settings: the live settings applied")
    t_eq(p.navPrint, "", "unchanged Settings: its print cleared")
    t_eq(p.focus, "home", "unchanged Settings: Home has the remote")
    ' (a colour changed, with a page opened from Settings on top)
    s2 = t_rh_scene(["home", "settings", "profiles"], { themeDirty: true, navPrint: "same" })
    s2.callFunc("suspend", { lastSuspendOrResumeReason: "home" })
    s2.callFunc("resume", { lastSuspendOrResumeReason: "home" })
    p = s2.callFunc("probe", invalid)
    t_eq(p.homesShown, 1, "colour changed: a fresh Home")
    t_eq(p.kinds, "home", "colour changed: Home alone")
    t_eq(p.focus, "home", "colour changed: Home has the remote")
    t_eq(p.themeDirty, false, "colour changed: cleared")
    t_eq(p.liveAfter, 1, "colour changed: the live settings applied once")
    t_eq(p.server.id + "/" + p.server.userId, "s1/u1", "colour changed: the same server and profile")
    ' (the top bar or Home's rows changed: the print differs)
    s3 = t_rh_scene(["home", "settings"], { navPrint: "before" })
    s3.callFunc("suspend", { lastSuspendOrResumeReason: "home" })
    s3.callFunc("resume", { lastSuspendOrResumeReason: "home" })
    p = s3.callFunc("probe", invalid)
    t_eq(p.homesShown, 1, "menu or rows changed: a fresh Home")
    t_eq(p.themeDirty, false, "menu or rows changed: nothing left dirty")
    t_eq(p.navPrint, "", "menu or rows changed: its print cleared")
    ' (Back from Settings: the same effects as before the move into settingsClosed)
    s4 = t_rh_scene(["home", "settings"], { themeDirty: true, navPrint: "same" })
    s4.callFunc("back", invalid)
    p = s4.callFunc("probe", invalid)
    t_eq(p.homesShown, 1, "Back, colour changed: a fresh Home")
    t_eq(p.liveAfter, 1, "Back: the live settings applied")
    t_eq(p.themeDirty, false, "Back: cleared")
    s5 = t_rh_scene(["home", "settings"], { navPrint: "same" })
    s5.callFunc("back", invalid)
    p = s5.callFunc("probe", invalid)
    t_eq(p.homesShown, 0, "Back, nothing changed: the same Home")
    t_eq(p.liveAfter, 1, "Back, nothing changed: the live settings applied")
    t_eq(p.focus, "home", "Back: Home has the remote")
    ' (the screensaver: Settings stays open, nothing applied yet)
    s6 = t_rh_scene(["home", "settings"], { themeDirty: true, navPrint: "same" })
    s6.callFunc("suspend", { lastSuspendOrResumeReason: "screensaver" })
    s6.callFunc("resume", { lastSuspendOrResumeReason: "screensaver" })
    p = s6.callFunc("probe", invalid)
    t_eq(p.kinds, "home,settings", "screensaver: Settings stays")
    t_eq(p.liveAfter, 0, "screensaver: nothing applied")
    t_eq(p.themeDirty, true, "screensaver: the change waits for Settings to close")
end sub

' A suspend's reason belongs to its own resume: a later suspend / resume without reasons keeps the pages
sub t_rh_stale_reason()
    s = t_rh_scene(["home", "library"])
    s.callFunc("suspend", { lastSuspendOrResumeReason: "screensaver" })
    s.callFunc("resume", { lastSuspendOrResumeReason: "screensaver" })
    t_eq(s.callFunc("probe", invalid).suspendReason, "", "cleared on resume")
    s.callFunc("resume", {})
    t_eq(s.callFunc("probe", invalid).kinds, "home,library", "a second resume alone: kept")
    s2 = t_rh_scene(["home", "library"])
    s2.callFunc("suspend", { lastSuspendOrResumeReason: "home" })
    s2.callFunc("resume", { lastSuspendOrResumeReason: "screensaver" })
    t_eq(s2.callFunc("probe", invalid).kinds, "home,library", "the screensaver resume: kept")
    s2.callFunc("resume", {})
    t_eq(s2.callFunc("probe", invalid).kinds, "home,library", "an earlier suspend's home not reused")
end sub

function t_rh_server() as object
    return { id: "s1", userId: "u1", token: "tok", name: "Kongflix", url: "http://nas:8096" }
end function

function t_rh_scene(kinds as object, extra = invalid as dynamic) as object
    s = createObject("roSGNode", "ResumeTestScene")
    args = { kinds: kinds, server: t_rh_server(), homeReady: true }
    if extra <> invalid then args.append(extra)
    s.callFunc("setup", args)
    return s
end function

sub t_rh_home()
    s = t_rh_scene(["home", "library", "details"], { lockPass: true })
    home = s.callFunc("nodes", invalid)[0]
    details = s.callFunc("nodes", invalid)[2]
    s.callFunc("suspend", { lastSuspendOrResumeReason: "home" })
    t_eq(s.callFunc("probe", invalid).kinds, "home,library,details", "suspended: the pages kept in memory")
    s.callFunc("resume", { lastSuspendOrResumeReason: "home" })
    p = s.callFunc("probe", invalid)
    t_eq(p.kinds, "home", "back from the Roku home screen: Home alone")
    t_eq(p.focus, "home", "Home has the remote")
    t_eq(p.visible, true, "Home shown")
    t_ok(s.callFunc("nodes", invalid)[0].isSameNode(home), "the same Home (kept, not rebuilt)")
    t_eq(home.released, false, "Home not released")
    t_eq(home.suspended, false, "Home's timers back")
    t_eq(details.released, true, "the closed pages released")
    t_eq(p.server.id + "/" + p.server.userId, "s1/u1", "the same server and profile")
    t_eq(p.requests, "resumeCheck", "the saved sign-in still checked")
    t_eq(p.lockPass, false, "a parent PIN's pass ends")
    t_eq(p.who, 0, "no Who's watching? when not wanted")
    t_eq(p.beacons, "AppResumeComplete;", "the resume beacon once")
end sub

sub t_rh_player()
    s = t_rh_scene(["home", "details", "player"])
    player = s.callFunc("nodes", invalid)[2]
    s.callFunc("suspend", { lastSuspendOrResumeReason: "home" })
    t_eq(player.stopNow, true, "suspend ends the video as on Back")
    s.callFunc("resume", { lastSuspendOrResumeReason: "home" })
    p = s.callFunc("probe", invalid)
    t_eq(p.kinds, "home", "back on Home, not the details page under the player")
    t_eq(p.focus, "home", "Home has the remote")
    t_ok(Instr(1, p.requests, "play") = 0, "nothing plays")
    t_eq(p.homeStale, false, "Home reloads its rows (the resume point changed)")
    t_eq(s.callFunc("nodes", invalid)[0].reload, true, "Home asked to reload")
end sub

sub t_rh_dialog_who()
    s = t_rh_scene(["home", "settings"], { wantWho: true })
    d = s.callFunc("openDialog", invalid)
    s.callFunc("suspend", { lastSuspendOrResumeReason: "home" })
    s.callFunc("resume", { lastSuspendOrResumeReason: "home" })
    p = s.callFunc("probe", invalid)
    t_eq(d.close, true, "the open dialog closed")
    t_eq(p.kinds, "home", "Home")
    ' (away for 0 s here: Who's watching? stays for a resume after more than 60 s, as before)
    t_eq(p.who, 0, "Who's watching? only after a while away (unchanged)")
    t_eq(p.requests, "resumeCheck", "the sign-in check instead")
end sub

sub t_rh_screensaver()
    s = t_rh_scene(["home", "library", "details"])
    s.callFunc("suspend", { lastSuspendOrResumeReason: "screensaver" })
    s.callFunc("resume", { lastSuspendOrResumeReason: "screensaver" })
    p = s.callFunc("probe", invalid)
    t_eq(p.kinds, "home,library,details", "the screensaver: the pages as they were")
    t_eq(p.focus, "details", "the page on top keeps the remote")
    s2 = t_rh_scene(["home", "details"])
    s2.callFunc("suspend", { lastSuspendOrResumeReason: "screensaver" })
    s2.callFunc("resume", { lastSuspendOrResumeReason: "" })
    t_eq(s2.callFunc("probe", invalid).kinds, "home,details", "suspended for the screensaver, no resume reason: kept")
end sub

sub t_rh_link()
    s = t_rh_scene(["home", "library"])
    s.callFunc("suspend", { lastSuspendOrResumeReason: "home" })
    s.callFunc("resume", { lastSuspendOrResumeReason: "home", launchParams: { contentId: "abc123", mediaType: "movie" } })
    p = s.callFunc("probe", invalid)
    t_eq(p.kinds, "home,library", "a deep link: the pages kept, the link opens over them")
    t_ok(p.deepLink <> invalid and p.deepLink.contentId = "abc123", "the deep link handed on")
end sub

sub t_rh_signin()
    s = t_rh_scene(["signin"], { homeReady: false })
    s.callFunc("suspend", { lastSuspendOrResumeReason: "home" })
    s.callFunc("resume", { lastSuspendOrResumeReason: "home" })
    p = s.callFunc("probe", invalid)
    t_eq(p.kinds, "signin", "no Home yet: the sign-in stays")
    t_eq(p.focus, "signin", "and keeps the remote")
    s2 = t_rh_scene(["home", "profiles"], { homeReady: false })
    s2.callFunc("suspend", { lastSuspendOrResumeReason: "home" })
    s2.callFunc("resume", { lastSuspendOrResumeReason: "home" })
    t_eq(s2.callFunc("probe", invalid).kinds, "home,profiles", "Home not ready (a gate over it): untouched")
end sub
