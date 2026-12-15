' (Instant Resume) Run by tests/scripts/instant-resume.test.js on a ResumeTestScene (resume-scene.brs: the deployed
' MainScene suspend / resume handlers with the Play key, season card, deep link and PIN subs). Back from the Roku home
' screen on the same Home node, what was asked for before leaving is retired: a Play key, season or deep link answer
' (arriving later, or queued while the app was in the background) opens and plays nothing, and the PIN steps under
' way (MainScene's PinFlow, its result even when already queued) run no action. A fresh Play, season, PIN or a deep
' link that comes with the resume work as before; the screensaver and a Who's watching? gate keep what was under way.
' Home's * menu (the real Picker on a HomeMenuTestScreen) closes on that path before Home gets the remote; the
' screensaver keeps it.
sub Main()
    t_begin("resume-retire")
    t_case("play_key_answer_after_roku_home_never_plays")
    t_rr_play_late()
    t_case("play_key_answer_queued_in_the_background_never_plays")
    t_rr_play_queued()
    t_case("play_key_retired_when_only_the_resume_says_home")
    t_rr_play_resume_reason()
    t_case("screensaver_keeps_a_pending_play_key")
    t_rr_play_screensaver()
    t_case("season_answer_after_roku_home_opens_nothing")
    t_rr_season()
    t_case("deep_link_answer_after_roku_home_dropped_a_new_launch_link_plays")
    t_rr_link()
    t_case("malformed_resume_link_opens_nothing_and_still_lands_on_home")
    t_rr_bad_link()
    t_case("pin_steps_and_their_queued_result_retired_fresh_pin_works")
    t_rr_pin()
    t_case("pin_gate_and_screensaver_keep_the_pin_steps")
    t_rr_pin_kept()
    t_case("home_item_menu_closed_before_home_gets_the_remote")
    t_rr_menu()
    t_case("screensaver_keeps_home_item_menu")
    t_rr_menu_screensaver()
    t_end()
end sub

function t_rr_server() as object
    return { id: "s1", userId: "u1", token: "tok", name: "Kongflix", url: "http://nas:8096" }
end function

function t_rr_scene(kinds as object, extra = invalid as dynamic) as object
    s = createObject("roSGNode", "ResumeTestScene")
    args = { kinds: kinds, server: t_rr_server(), homeReady: true }
    if extra <> invalid then args.append(extra)
    s.callFunc("setup", args)
    return s
end function

function t_rr_movie(id as string) as object
    return { Id: id, Type: "Movie", Name: "Title " + id, UserData: { PlaybackPositionTicks: 0 } }
end function

sub t_rr_home(s as object)
    s.callFunc("suspend", { lastSuspendOrResumeReason: "home" })
    s.callFunc("resume", { lastSuspendOrResumeReason: "home" })
end sub

sub t_rr_play_late()
    s = t_rr_scene(["home"])
    s.callFunc("playKey", { itemId: "c1", itemType: "Movie", title: "Arrival" })
    t_eq(s.callFunc("probe", invalid).requests, "qpItem", "the Play key asks for the title")
    t_rr_home(s)
    p = s.callFunc("probe", invalid)
    t_eq(p.kinds, "home", "back on the same Home")
    t_eq(p.quickPending, false, "the Play key's lookup retired")
    s.callFunc("answer", { index: 0, code: 200, json: t_rr_movie("c1") })
    p = s.callFunc("probe", invalid)
    t_eq(p.plays, "", "the late answer starts no player")
    t_eq(p.kinds, "home", "Home stays")
    ' (a fresh Play key on Home works, not held as "still looking up")
    s.callFunc("playKey", { itemId: "f1", itemType: "Movie", title: "Heat" })
    s.callFunc("answer", { code: 200, json: t_rr_movie("f1") })
    t_eq(s.callFunc("probe", invalid).plays, "f1", "a fresh Play key plays")
end sub

sub t_rr_play_queued()
    s = t_rr_scene(["home"])
    s.callFunc("playKey", { itemId: "c1", itemType: "Movie", title: "Arrival" })
    s.callFunc("suspend", { lastSuspendOrResumeReason: "home" })
    ' (the answer's callback runs before the resume: queued while the app went to the background)
    s.callFunc("answer", { index: 0, code: 200, json: t_rr_movie("c1") })
    t_eq(s.callFunc("probe", invalid).plays, "", "queued: no player in the background")
    s.callFunc("resume", { lastSuspendOrResumeReason: "home" })
    p = s.callFunc("probe", invalid)
    t_eq(p.plays, "", "queued: nothing plays after the resume")
    t_eq(p.kinds, "home", "queued: Home")
    t_eq(p.focus, "home", "queued: Home has the remote")
end sub

sub t_rr_play_resume_reason()
    s = t_rr_scene(["home"])
    s.callFunc("playKey", { itemId: "c1", itemType: "Movie", title: "Arrival" })
    s.callFunc("suspend", {})
    s.callFunc("resume", { lastSuspendOrResumeReason: "home" })
    s.callFunc("answer", { index: 0, code: 200, json: t_rr_movie("c1") })
    t_eq(s.callFunc("probe", invalid).plays, "", "the resume's home: the late answer plays nothing")
end sub

sub t_rr_play_screensaver()
    s = t_rr_scene(["home"])
    s.callFunc("playKey", { itemId: "c1", itemType: "Movie", title: "Arrival" })
    s.callFunc("suspend", { lastSuspendOrResumeReason: "screensaver" })
    s.callFunc("resume", { lastSuspendOrResumeReason: "screensaver" })
    t_eq(s.callFunc("probe", invalid).quickPending, true, "the screensaver: the lookup kept")
    s.callFunc("answer", { index: 0, code: 200, json: t_rr_movie("c1") })
    t_eq(s.callFunc("probe", invalid).plays, "c1", "the screensaver: the Play key plays as before")
end sub

sub t_rr_season()
    s = t_rr_scene(["home"])
    s.callFunc("openSeason", { itemId: "se1", itemType: "Season", title: "Season 2" })
    t_eq(s.callFunc("probe", invalid).requests, "seasonOpen", "the season card asks for its series")
    t_rr_home(s)
    t_eq(s.callFunc("probe", invalid).seasonPending, false, "the season lookup retired")
    s.callFunc("answer", { index: 0, code: 200, json: { Id: "se1", SeriesId: "sr1", SeriesName: "Tracker", Name: "Season 2" } })
    t_eq(s.callFunc("probe", invalid).opened, "", "the late answer opens no page")
    s.callFunc("openSeason", { itemId: "se2", itemType: "Season", title: "Season 3" })
    s.callFunc("answer", { code: 200, json: { Id: "se2", SeriesId: "sr1", SeriesName: "Tracker", Name: "Season 3" } })
    t_eq(s.callFunc("probe", invalid).opened, "details", "a fresh season card opens its series")
end sub

sub t_rr_link()
    s = t_rr_scene(["home"])
    s.deepLink = { contentId: "l1", mediaType: "movie" }
    t_eq(s.callFunc("probe", invalid).requests, "deeplink", "the link asks for its title")
    t_rr_home(s)
    s.callFunc("answer", { index: 0, code: 200, json: t_rr_movie("l1") })
    t_eq(s.callFunc("probe", invalid).plays, "", "the link left behind plays nothing")
    ' (a link that comes with the resume: opened and played)
    s.callFunc("suspend", { lastSuspendOrResumeReason: "home" })
    s.callFunc("resume", { lastSuspendOrResumeReason: "home", launchParams: { contentId: "l2", mediaType: "movie" } })
    p = s.callFunc("probe", invalid)
    t_eq(p.requests, "deeplink,resumeCheck,resumeCheck,deeplink", "the new link asks for its title")
    t_eq(p.kinds, "home", "the new link opens over Home")
    s.callFunc("answer", { code: 200, json: t_rr_movie("l2") })
    t_eq(s.callFunc("probe", invalid).plays, "l2", "the new launch link plays")
    ' (the old link's answer, later still: dropped)
    s.callFunc("answer", { index: 0, code: 200, json: t_rr_movie("l1") })
    t_eq(s.callFunc("probe", invalid).plays, "l2", "the old link still plays nothing")
    ' (the same title's link again with the launch, within 2 s of the one left behind: a new launch, not a repeat)
    s2 = t_rr_scene(["home"])
    s2.deepLink = { contentId: "l1", mediaType: "movie" }
    s2.callFunc("suspend", { lastSuspendOrResumeReason: "home" })
    s2.callFunc("resume", { lastSuspendOrResumeReason: "home", launchParams: { contentId: "l1", mediaType: "movie" } })
    t_eq(s2.callFunc("probe", invalid).requests, "deeplink,resumeCheck,deeplink", "the same title's launch link asks again")
    ' (the same launch's link twice, as launchParams and as an roInputEvent: still once)
    s2.deepLink = { contentId: "l1", mediaType: "movie" }
    t_eq(s2.callFunc("probe", invalid).requests, "deeplink,resumeCheck,deeplink", "its repeat is dropped")
    s2.callFunc("answer", { index: 0, code: 200, json: t_rr_movie("l1") })
    t_eq(s2.callFunc("probe", invalid).plays, "", "the link left behind plays nothing")
    s2.callFunc("answer", { code: 200, json: t_rr_movie("l1") })
    t_eq(s2.callFunc("probe", invalid).plays, "l1", "the same title's launch link plays")
end sub

' Back from the Roku home screen with a page over Home: a launch link onDeepLink would ignore (an empty or unsafe
' id, an unsafe type, an id that isn't text) asks for nothing, so it doesn't keep the page: Home, as without a link.
' A valid one (the control) keeps the page and asks for its title.
sub t_rr_bad_link()
    s = t_rr_scene(["home", "library"])
    s.callFunc("suspend", { lastSuspendOrResumeReason: "home" })
    s.callFunc("resume", { lastSuspendOrResumeReason: "home", launchParams: { contentId: "ok1", mediaType: "movie" } })
    p = s.callFunc("probe", invalid)
    t_eq(p.kinds, "home,library", "a valid launch link: the page kept, the link opens over it")
    t_eq(p.requests, "resumeCheck,deeplink", "a valid launch link: its title asked for")
    bad = [{ contentId: "", mediaType: "movie" }, { contentId: "", mediaType: "" }, { contentId: "../Users/u1", mediaType: "movie" }, { contentId: "ok2", mediaType: "movie/../x" }, { contentId: 42, mediaType: "movie" }]
    for each lp in bad
        what = "link '" + Util_toText(lp.contentId) + "' / '" + Util_toText(lp.mediaType) + "': "
        s = t_rr_scene(["home", "library", "details"])
        s.callFunc("suspend", { lastSuspendOrResumeReason: "home" })
        s.callFunc("resume", { lastSuspendOrResumeReason: "home", launchParams: lp })
        p = s.callFunc("probe", invalid)
        t_eq(p.kinds, "home", what + "the pages over Home closed")
        t_eq(p.focus, "home", what + "Home has the remote")
        t_eq(p.requests, "resumeCheck", what + "no deep link request, the sign-in checked")
        t_eq(p.plays, "", what + "nothing plays")
    end for
end sub

function t_rr_pinArgs() as object
    return { q: { goal: "verify", serverId: "s1", userId: "u2", title: "", message: "", doneText: "" }, act: { do: "servers" } }
end function

sub t_rr_pin()
    s = t_rr_scene(["home", "profiles"], { saved: true })
    s.callFunc("askPinFor", t_rr_pinArgs())
    t_eq(s.callFunc("pinTimer", invalid).control, "start", "the PIN steps under way (their result next)")
    t_rr_home(s)
    p = s.callFunc("probe", invalid)
    t_eq(s.callFunc("pinTimer", invalid).control, "stop", "the PIN steps cancelled: no result to come")
    t_eq(p.kinds, "home", "Home")
    t_eq(p.focus, "home", "Home has the remote")
    ' (their result arriving after all: emitted before leaving and queued, or late)
    s.callFunc("pinQueued", invalid)
    p = s.callFunc("probe", invalid)
    t_eq(p.acts, "", "the earlier PIN steps' result: no action")
    t_eq(p.kinds, "home", "still Home")
    ' (a fresh PIN step on Home)
    s.callFunc("askPinFor", t_rr_pinArgs())
    t_eq(s.callFunc("pinTimer", invalid).control, "start", "a fresh PIN step under way")
    s.callFunc("pinQueued", invalid)
    t_eq(s.callFunc("probe", invalid).acts, "servers", "a fresh PIN step runs its action")
    ' (cancelled as the app leaves: a result queued in the background, then the resume)
    s2 = t_rr_scene(["home", "profiles"], { saved: true })
    s2.callFunc("askPinFor", t_rr_pinArgs())
    s2.callFunc("suspend", { lastSuspendOrResumeReason: "home" })
    t_eq(s2.callFunc("pinTimer", invalid).control, "stop", "cancelled as the app leaves for the Roku home screen")
    s2.callFunc("pinQueued", invalid)
    t_eq(s2.callFunc("probe", invalid).acts, "", "a result queued in the background: no action")
    s2.callFunc("resume", { lastSuspendOrResumeReason: "home" })
    t_eq(s2.callFunc("probe", invalid).acts, "", "nor after the resume")
end sub

sub t_rr_pin_kept()
    ' (Who's watching? as the gate, no Home under it: the PIN steps go on)
    s = t_rr_scene(["profiles"], { saved: true, homeReady: false })
    s.callFunc("askPinFor", t_rr_pinArgs())
    t_rr_home(s)
    t_eq(s.callFunc("pinTimer", invalid).control, "start", "the gate: the PIN steps go on")
    s.callFunc("pinQueued", invalid)
    p = s.callFunc("probe", invalid)
    t_eq(p.kinds, "profiles", "the gate stays")
    t_eq(p.acts, "servers", "the gate's PIN step runs its action")
    ' (the screensaver)
    s2 = t_rr_scene(["home", "profiles"], { saved: true })
    s2.callFunc("askPinFor", t_rr_pinArgs())
    s2.callFunc("suspend", { lastSuspendOrResumeReason: "screensaver" })
    s2.callFunc("resume", { lastSuspendOrResumeReason: "screensaver" })
    t_eq(s2.callFunc("pinTimer", invalid).control, "start", "the screensaver: the PIN steps go on")
    s2.callFunc("pinQueued", invalid)
    p = s2.callFunc("probe", invalid)
    t_eq(p.kinds, "home,profiles", "the screensaver: the pages kept")
    t_eq(p.acts, "servers", "the screensaver: the PIN step runs its action")
end sub

sub t_rr_menu()
    s = t_rr_scene(["menuhome"])
    home = s.callFunc("nodes", invalid)[0]
    home.callFunc("openMenu", invalid)
    m0 = home.callFunc("menuProbe", invalid)
    t_ok(m0.picker and m0.pickerFocused, "the * menu open on Home, focused")
    t_rr_home(s)
    mp = home.callFunc("menuProbe", invalid)
    t_ok(s.callFunc("nodes", invalid)[0].isSameNode(home), "the same Home")
    t_eq(mp.picker, false, "the menu closed")
    t_eq(mp.pickerChildren, 0, "the Picker taken off Home")
    t_eq(mp.pickerFocused, false, "no remote on a menu")
    t_eq(mp.rowsFocused, true, "Home's rows have the remote")
    ' (the * menu again afterwards)
    home.callFunc("openMenu", invalid)
    t_ok(home.callFunc("menuProbe", invalid).pickerFocused, "a new * menu opens")
end sub

sub t_rr_menu_screensaver()
    s = t_rr_scene(["menuhome"])
    home = s.callFunc("nodes", invalid)[0]
    home.callFunc("openMenu", invalid)
    s.callFunc("suspend", { lastSuspendOrResumeReason: "screensaver" })
    s.callFunc("resume", { lastSuspendOrResumeReason: "screensaver" })
    mp = home.callFunc("menuProbe", invalid)
    t_eq(mp.picker, true, "the screensaver: the menu stays")
    t_eq(mp.pickerFocused, true, "the screensaver: the menu keeps the remote")
end sub
