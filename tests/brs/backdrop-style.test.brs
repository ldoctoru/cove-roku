sub test_backdrop_profile_default_persistence_and_reset()
    sec = createObject("roRegistrySection", "Cove")
    sec.write("pscope", "first")
    t_eq(Prefs_backdropStyle(), "dim", "unset defaults to Dim")
    Util_writeText("backdropStyle", "blur")
    t_eq(sec.read("backdropStyle@first"), "blur", "saved under active profile")
    sec.write("pscope", "second")
    t_eq(Prefs_backdropStyle(), "dim", "second profile starts at Dim")
    Util_writeText("backdropStyle", "off")
    t_eq(Prefs_backdropStyle(), "off", "second profile selects Off")
    sec.write("pscope", "first")
    t_eq(Prefs_backdropStyle(), "blur", "first profile still has Blur")
    Prefs_resetAll()
    t_eq(Prefs_backdropStyle(), "dim", "reset restores default")
    sec.write("pscope", "second")
    t_eq(Prefs_backdropStyle(), "off", "reset preserves other profile")
    Util_writeText("backdropStyle", "unknown")
    t_eq(Prefs_backdropStyle(), "dim", "invalid value defaults to Dim")
end sub

sub test_backdrop_requests_for_emby_and_jellyfin()
    for each backend in ["emby", "jellyfin"]
        srv = { url: "http://" + backend, kind: backend }
        base = srv.url + "/Items/title/Images/Backdrop/0?"
        tagged = Items_backdrop(srv, { Id: "title", BackdropImageTags: ["abc"] }, 1280)
        t_eq(tagged, base + "maxWidth=1280&quality=85&tag=abc", backend + " standard source URL")
        guessed = base + "maxWidth=1280&quality=85"
        t_eq(Backdrop_request(tagged, "dim"), tagged, backend + " keeps existing tagged URL")
        t_eq(Backdrop_request(guessed, "dim"), guessed, backend + " keeps existing untagged URL")
        t_eq(Backdrop_request(tagged, "blur"), tagged, backend + " Blur keeps the sharp Dim URL")
        t_eq(Backdrop_request(guessed, "blur"), guessed, backend + " Blur keeps the sharp preview guess")
        t_eq(Backdrop_edgeRequest(tagged, "blur"), base + "maxWidth=96&quality=90&tag=abc", backend + " tagged edge request")
        t_eq(Backdrop_edgeRequest(guessed, "blur"), base + "maxWidth=96&quality=90", backend + " untagged edge request")
        t_eq(Backdrop_edgeRequest(tagged, "dim"), "", backend + " Dim does not request edges")
        t_eq(Backdrop_edgeRequest(tagged, "off"), "", backend + " Off does not request edges")
        t_eq(Backdrop_request(tagged, "off"), "", backend + " suppresses tagged URL")
        t_eq(Backdrop_request(guessed, "off"), "", backend + " suppresses preview guess")
    end for
    t_eq(Backdrop_request("", "blur"), "", "missing backdrop")
    t_eq(Backdrop_edgeRequest("", "blur"), "", "missing edge source")
    t_eq(Backdrop_edgeRequest("pkg:/images/example.jpg", "blur"), "", "unknown URL keeps only the sharp source")
end sub

sub test_off_blocks_backdrop_card_fallback_but_keeps_other_art()
    srv = { url: "http://emby" }
    it = { Id: "title", Type: "Movie", BackdropImageTags: ["art"], ImageTags: { Primary: "cover" } }
    back = Items_landscape(srv, it, 480)
    cover = Items_landscape(srv, it, 480, false)
    t_eq(Backdrop_card(back, cover, "off"), "http://emby/Items/title/Images/Primary?maxWidth=480&quality=85&tag=cover", "Off falls back to Primary")
    t_eq(Backdrop_card(back, "", "off"), "", "Off tolerates no card fallback")
    t_eq(Backdrop_card(cover, "", "off"), cover, "Off retains Primary")
    t_eq(Backdrop_card(back, cover, "blur"), back, "Blur leaves card artwork sharp")
    t_eq(Backdrop_card(back, cover, "dim"), back, "Dim keeps Backdrop card artwork")
    t_eq(Backdrop_card(back, back, "off"), "", "Off rejects a Backdrop fallback too")
    t_eq(Backdrop_card("", "", "off"), "", "Off tolerates an empty card")
    ep = { Id: "ep", Type: "Episode", PrimaryImageAspectRatio: 0.6, BackdropImageTags: ["art"], ParentThumbItemId: "season", ParentThumbImageTag: "thumb" }
    t_eq(Items_landscape(srv, ep, 480, false), "http://emby/Items/season/Images/Thumb?maxWidth=480&quality=85&tag=thumb", "Off keeps the next wide Thumb fallback")
    session = { Id: "ep", Type: "Episode", SeriesId: "series", ParentBackdropItemId: "series", ParentBackdropImageTags: ["art"] }
    t_eq(Items_sessionPoster(srv, session, 160, false).source, "untagged", "Off session card uses Primary")
end sub

sub test_covered_page_never_restores_a_backdrop_across_styles()
    t_eq(Backdrop_canRestore("dim", "dim"), true, "Dim keeps its cover and restore behavior")
    t_eq(Backdrop_canRestore("blur", "blur"), true, "Blur restores its saved requests")
    t_eq(Backdrop_canRestore("off", "dim"), false, "Off blocks saved Dim URI")
    t_eq(Backdrop_canRestore("off", "blur"), false, "Off blocks saved Blur URI")
    t_eq(Backdrop_canRestore("off", "off"), false, "Off always blocks restores")
    t_eq(Backdrop_canRestore("blur", "dim"), false, "Blur discards previous style state")
    t_eq(Backdrop_canRestore("dim", "blur"), false, "Dim discards Blur edge state")
end sub

sub test_backdrop_blur_texture_and_url_suffix()
    poster = {}
    Backdrop_sizePoster(poster)
    t_eq(poster.loadWidth, 160, "edge texture has more samples for the Roku scaler")
    t_eq(poster.loadHeight, 90, "edge texture keeps the widescreen aspect")
    uri = "http://server/Items/title/Images/Backdrop/0?maxWidth=1280&quality=85&tag=abc&api_key=fake"
    t_eq(Backdrop_edgeRequest(uri, "blur"), "http://server/Items/title/Images/Backdrop/0?maxWidth=96&quality=90&tag=abc&api_key=fake", "Blur preserves all trailing image parameters")
end sub
