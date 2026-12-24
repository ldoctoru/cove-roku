' (v1.22.0 D1, R1) Run by tests/scripts/v1220-fixes.test.js on a ResumeTestScene (resume-scene.brs: the deployed MainScene
' deep link, Play key and response subs): the latest accepted deep link wins whatever order the answers come in, a
' late 401 of an older link clears nothing and holds nothing, a held sign-in link stays; a series rating asked for one
' profile (or limit) is never kept for, or shown to, another.
sub Main()
    t_begin("deeplink-order")
    t_case("older_link_answer_after_the_newer_one")
    t_dl_newer_first()
    t_case("older_link_answer_before_the_newer_one")
    t_dl_older_first()
    t_case("late_401_of_the_older_link")
    t_dl_late_401()
    t_case("held_sign_in_link_is_kept")
    t_dl_held()
    t_case("a_link_held_while_signed_out_survives_a_late_401")
    t_dl_held_late_401()
    t_case("a_single_link_still_plays")
    t_dl_single()
    t_case("series_reply_for_another_profile_is_not_kept")
    t_sr_profile()
    t_case("series_reply_after_a_limit_change_is_not_kept")
    t_sr_policy()
    t_case("series_reply_of_the_same_scope_still_works")
    t_sr_same()
    t_case("play_key_series_reply_for_another_profile_is_not_kept")
    t_sr_quick()
    t_end()
end sub

function t_dl_server(uid as string, limit as string) as object
    return { id: "s1", userId: uid, token: "tok" + uid, name: "Kongflix", url: "http://nas:8096", maxRating: limit }
end function

function t_dl_scene(server as object) as object
    s = createObject("roSGNode", "ResumeTestScene")
    s.callFunc("setup", { kinds: ["home"], server: server, homeReady: true })
    return s
end function

function t_dl_movie(id as string) as object
    return { Id: id, Type: "Movie", Name: "Title " + id, UserData: { PlaybackPositionTicks: 0 } }
end function

function t_dl_episode(id as string, sid as string) as object
    return { Id: id, Type: "Episode", Name: "Ep " + id, SeriesId: sid, SeriesName: "Tracker", OfficialRating: "", UserData: { PlaybackPositionTicks: 0 } }
end function

function t_dl_two(s as object) as object
    s.deepLink = { contentId: "a1", mediaType: "movie" }
    s.deepLink = { contentId: "b1", mediaType: "movie" }
    p = s.callFunc("probe", invalid)
    t_eq(p.requests, "deeplink,deeplink", "both links ask for their title")
    return p
end function

sub t_dl_newer_first()
    s = t_dl_scene(t_dl_server("u1", ""))
    t_dl_two(s)
    s.callFunc("answer", { index: 1, code: 200, json: t_dl_movie("b1") })
    t_eq(s.callFunc("probe", invalid).plays, "b1", "the newer link plays")
    s.callFunc("answer", { index: 0, code: 200, json: t_dl_movie("a1") })
    p = s.callFunc("probe", invalid)
    t_eq(p.plays, "b1", "the older link's reply, later: nothing more plays over it")
    t_eq(p.notices, 0, "and no notice")
end sub

sub t_dl_older_first()
    s = t_dl_scene(t_dl_server("u1", ""))
    t_dl_two(s)
    s.callFunc("answer", { index: 0, code: 200, json: t_dl_movie("a1") })
    t_eq(s.callFunc("probe", invalid).plays, "", "the older link's reply first: dropped, nothing plays")
    s.callFunc("answer", { index: 1, code: 200, json: t_dl_movie("b1") })
    t_eq(s.callFunc("probe", invalid).plays, "b1", "the newer link plays")
end sub

sub t_dl_late_401()
    s = t_dl_scene(t_dl_server("u1", ""))
    t_dl_two(s)
    s.callFunc("answer", { index: 1, code: 200, json: t_dl_movie("b1") })
    s.callFunc("answer", { index: 0, code: 401, json: invalid })
    p = s.callFunc("probe", invalid)
    t_eq(p.plays, "b1", "B plays")
    t_eq(p.acts, "", "the older link's late 401 opens no sign-in page")
    t_eq(p.held, "", "and holds no link")
    ' (and found missing: no "Not found" over the newer link either)
    s.callFunc("answer", { index: 0, code: 404, json: invalid })
    t_eq(s.callFunc("probe", invalid).notices, 0, "a late 404 of the older link: no notice")
end sub

sub t_dl_held()
    s = t_dl_scene(t_dl_server("u1", ""))
    s.deepLink = { contentId: "a1", mediaType: "movie" }
    s.callFunc("answer", { code: 401, json: invalid })
    p = s.callFunc("probe", invalid)
    t_eq(p.acts, "signin", "the latest link's 401 asks for the sign-in")
    t_eq(p.held, "a1", "and keeps the link for after it")
end sub

sub t_dl_held_late_401()
    s = t_dl_scene(t_dl_server("u1", ""))
    s.deepLink = { contentId: "a1", mediaType: "movie" }
    s.callFunc("useServer", t_dl_server("u1", ""))
    s.callFunc("setToken", "")
    s.deepLink = { contentId: "b1", mediaType: "movie" }
    t_eq(s.callFunc("probe", invalid).held, "b1", "B waits for the sign-in")
    s.callFunc("answer", { index: 0, code: 401, json: invalid })
    p = s.callFunc("probe", invalid)
    t_eq(p.held, "b1", "A's late 401 doesn't replace the held link")
    t_eq(p.acts, "", "and opens nothing")
end sub

sub t_dl_single()
    s = t_dl_scene(t_dl_server("u1", ""))
    s.deepLink = { contentId: "a1", mediaType: "movie" }
    s.callFunc("answer", { code: 200, json: t_dl_movie("a1") })
    t_eq(s.callFunc("probe", invalid).plays, "a1", "one link: plays")
end sub

' A deep link to an unrated episode under a limit asks for its series' rating (deeplinkSeries)
' (each case its own series id: the series ratings cache is shared by every scene of the run)
function t_sr_ask(s as object, sid as string) as object
    s.deepLink = { contentId: "e1", mediaType: "episode" }
    s.callFunc("answer", { code: 200, json: t_dl_episode("e1", sid) })
    p = s.callFunc("probe", invalid)
    t_eq(p.requests, "deeplink,deeplinkSeries", "the series' rating is asked for")
    return p
end function

function t_sr_reply(sid as string, rating as string) as object
    return { Items: [{ Id: sid, OfficialRating: rating }] }
end function

sub t_sr_profile()
    a = t_dl_server("u1", "PG")
    b = t_dl_server("u2", "PG")
    s = t_dl_scene(a)
    t_sr_ask(s, "sr1")
    s.callFunc("useServer", b)
    s.callFunc("answer", { index: 1, code: 200, json: t_sr_reply("sr1", "TV-MA") })
    p = s.callFunc("probe", invalid)
    t_eq(s.callFunc("cachedSeries", { server: b, id: "sr1" }), "none", "profile B's cache is untouched")
    t_eq(s.callFunc("cachedSeries", { server: a, id: "sr1" }), "none", "and A's isn't written from a reply that arrived for B")
    t_eq(p.plays, "", "nothing plays")
    t_eq(p.opened, "", "nothing opens")
    s.callFunc("answer", { index: 1, code: 500, json: invalid })
    t_eq(s.callFunc("probe", invalid).notices, 0, "a late failure shows no notice on B's screen")
end sub

sub t_sr_policy()
    a = t_dl_server("u1", "PG")
    s = t_dl_scene(a)
    t_sr_ask(s, "sr2")
    changed = t_dl_server("u1", "TV-MA")
    s.callFunc("useServer", changed)
    s.callFunc("answer", { index: 1, code: 200, json: t_sr_reply("sr2", "TV-MA") })
    t_eq(s.callFunc("cachedSeries", { server: changed, id: "sr2" }), "none", "the changed limit's cache is untouched")
    t_eq(s.callFunc("probe", invalid).plays, "", "nothing plays")
end sub

sub t_sr_same()
    a = t_dl_server("u1", "PG")
    s = t_dl_scene(a)
    t_sr_ask(s, "sr3")
    s.callFunc("answer", { index: 1, code: 200, json: t_sr_reply("sr3", "PG") })
    t_eq(s.callFunc("cachedSeries", { server: a, id: "sr3" }), "[PG]", "the same profile and limit: kept")
    t_eq(s.callFunc("probe", invalid).plays, "e1", "and the episode plays")
end sub

sub t_sr_quick()
    a = t_dl_server("u1", "PG")
    b = t_dl_server("u2", "PG")
    s = t_dl_scene(a)
    s.callFunc("playKey", { itemId: "e1", itemType: "Episode", title: "Ep" })
    s.callFunc("answer", { code: 200, json: t_dl_episode("e1", "sr4") })
    t_eq(s.callFunc("probe", invalid).requests, "qpItem,qpSeries", "the Play key asks for the series' rating")
    s.callFunc("useServer", b)
    s.callFunc("answer", { index: 1, code: 200, json: t_sr_reply("sr4", "TV-MA") })
    t_eq(s.callFunc("cachedSeries", { server: b, id: "sr4" }), "none", "B's cache is untouched")
    t_eq(s.callFunc("probe", invalid).plays, "", "nothing plays")
end sub
