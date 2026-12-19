' NavUtil (source/NavUtil.bs): focus and layout helpers of the screens

' (Instant Resume) Back from the Roku home screen (reason "home": the resume's, else the suspend's): the pages over
' Home close; the screensaver, no reason, any other reason, a deep link, or no Home at the bottom (sign-in, server
' list, Who's watching?) keep them
sub test_resumeToHome()
    t_eq(NavUtil_resumeToHome("", "home", false, true), true, "resumed for home: back to Home")
    t_eq(NavUtil_resumeToHome("home", "", false, true), true, "no resume reason: the suspend's home")
    t_eq(NavUtil_resumeToHome("home", "home", false, true), true, "both home")
    t_eq(NavUtil_resumeToHome("", " Home ", false, true), true, "any case, spaces trimmed")
    t_eq(NavUtil_resumeToHome("home", "screensaver", false, true), false, "the resume's screensaver wins over the suspend's home")
    t_eq(NavUtil_resumeToHome("screensaver", "home", false, true), true, "the resume's home wins over the suspend's screensaver")
    t_eq(NavUtil_resumeToHome("screensaver", "", false, true), false, "suspended for the screensaver: as it was")
    t_eq(NavUtil_resumeToHome("", "ScreenSaver", false, true), false, "resumed from the screensaver (any case): as it was")
    t_eq(NavUtil_resumeToHome("", "", false, true), false, "no reason at all: as it was")
    t_eq(NavUtil_resumeToHome(invalid, invalid, false, true), false, "reasons missing: as it was")
    t_eq(NavUtil_resumeToHome("home_button", "launch", false, true), false, "undocumented reasons: as it was")
    t_eq(NavUtil_resumeToHome("", "homescreen", false, true), false, "not an exact home: as it was")
    t_eq(NavUtil_resumeToHome("home", "home", true, true), false, "launchParams with a link: the link opens as before")
    t_eq(NavUtil_resumeToHome("home", "home", false, false), false, "Home not at the bottom (sign-in, a gate): untouched")
end sub

sub test_resumeHasLink()
    t_eq(NavUtil_resumeHasLink({ launchParams: { contentId: "abc", mediaType: "movie" } }), true, "contentId and mediaType")
    t_eq(NavUtil_resumeHasLink({ launchParams: { contentId: "abc", mediaType: "" } }), true, "an empty mediaType: onDeepLink opens it")
    t_eq(NavUtil_resumeHasLink({ launchParams: { contentId: "", mediaType: "" } }), false, "an empty contentId: onDeepLink opens nothing")
    t_eq(NavUtil_resumeHasLink({ launchParams: { contentId: "", mediaType: "movie" } }), false, "an empty contentId with a mediaType: nothing opens")
    t_eq(NavUtil_resumeHasLink({ launchParams: { contentId: "../Users", mediaType: "movie" } }), false, "an unsafe contentId: ignored by onDeepLink")
    t_eq(NavUtil_resumeHasLink({ launchParams: { contentId: "abc", mediaType: "mo vie" } }), false, "an unsafe mediaType: ignored by onDeepLink")
    t_eq(NavUtil_resumeHasLink({ launchParams: { contentId: 12345, mediaType: "movie" } }), false, "a contentId that isn't text: ignored by onDeepLink")
    t_eq(NavUtil_resumeHasLink({ launchParams: { contentId: "abc" } }), false, "no mediaType")
    t_eq(NavUtil_resumeHasLink({ launchParams: { source: "homescreen" } }), false, "an ordinary launch")
    t_eq(NavUtil_resumeHasLink({}), false, "no launchParams")
    t_eq(NavUtil_resumeHasLink(invalid), false, "no args")
end sub

' (Instant Resume) The deep link test onDeepLink opens and customResume's decision share: a plain item id, a plain
' (or no) media type
sub test_deepLinkOpens()
    t_eq(NavUtil_deepLinkOpens({ contentId: "abc123", mediaType: "movie" }), true, "a plain id and type")
    t_eq(NavUtil_deepLinkOpens({ contentId: "abc-123", mediaType: "" }), true, "an empty type")
    t_eq(NavUtil_deepLinkOpens({ contentId: "abc" }), true, "no type")
    t_eq(NavUtil_deepLinkOpens({ contentId: "", mediaType: "movie" }), false, "an empty id")
    t_eq(NavUtil_deepLinkOpens({ mediaType: "movie" }), false, "no id")
    t_eq(NavUtil_deepLinkOpens({ contentId: "a/b", mediaType: "movie" }), false, "an id with a slash")
    t_eq(NavUtil_deepLinkOpens({ contentId: "abc", mediaType: "movie?x=1" }), false, "an unsafe type")
    t_eq(NavUtil_deepLinkOpens({ contentId: 7, mediaType: "movie" }), false, "an id that isn't text")
    t_eq(NavUtil_deepLinkOpens(invalid), false, "no link")
end sub

sub test_indexOfId()
    btns = [{ id: "play" }, { id: "fav" }, { id: "trailer" }, { id: "tracks" }]
    t_eq(NavUtil_indexOfId(btns, "tracks"), 3, "found")
    t_eq(NavUtil_indexOfId(btns, "series"), -1, "missing")
    t_eq(NavUtil_indexOfId(btns, ""), -1, "empty id")
    t_eq(NavUtil_indexOfId(invalid, "play"), -1, "no list")
    t_eq(NavUtil_indexOfId([invalid, { id: "x" }], "x"), 1, "skips invalid entries")
end sub

sub test_clampIndex()
    t_eq(NavUtil_clampIndex(3, 2), 1, "list got shorter: the last one")
    t_eq(NavUtil_clampIndex(1, 4), 1, "kept")
    t_eq(NavUtil_clampIndex(0, 0), -1, "empty")
    t_eq(NavUtil_clampIndex(-1, 3), 0, "nothing focused yet")
end sub

sub test_seasonButtonText()
    t_eq(NavUtil_seasonButtonText("Season 2", 2), "Go to Season 2", "short name kept")
    t_eq(NavUtil_seasonButtonText("Specials", 0), "Go to Specials", "specials")
    t_eq(NavUtil_seasonButtonText("The Complete Director's Cut Season", 3), "Go to Season 3", "long name, number")
    long = NavUtil_seasonButtonText("The Complete Director's Cut Season", invalid)
    t_eq(long, "Go to The Complete Di...", "long name, no number: cut")
    t_ok(long.len() <= 24, "short enough")
end sub

sub test_buttonShift()
    t_eq(NavUtil_buttonShift(100, 400, 1728), 0, "fits")
    t_eq(NavUtil_buttonShift(1600, 1900, 1728), -172, "moves left until the right edge fits")
    t_eq(NavUtil_buttonShift(100, 2000, 1728), -100, "never past the row start")
end sub

' (BG-8 / review3 test 7) the stack cap and page reuse, over plain arrays
sub test_capDropIndex()
    k = ["home", "details", "person", "details", "library", "details", "details", "person", "details", "library", "details"]
    t_eq(NavUtil_capDropIndex(k, 12), -1, "11 screens: fits")
    k.push("details")
    t_eq(NavUtil_capDropIndex(k, 12), 1, "12 screens: the oldest page above Home")
    t_eq(NavUtil_capDropIndex(["home", "settings", "details", "player"], 4), 2, "settings is kept, the page goes")
    t_eq(NavUtil_capDropIndex(["home", "settings", "player"], 3), -1, "nothing droppable, the top kept")
    t_eq(NavUtil_capDropIndex(["home", "details"], 2), -1, "the top page is never dropped")
    t_eq(NavUtil_capDropIndex(invalid, 12), -1, "no stack")
end sub

sub test_pageKey()
    t_eq(NavUtil_pageKey("details", "abc", invalid, invalid), "abc", "details: item id")
    t_eq(NavUtil_pageKey("person", invalid, { id: "p1", name: "Ann" }, invalid), "p1", "person: id")
    t_eq(NavUtil_pageKey("library", invalid, invalid, { feed: "tag", tagKind: "Genre", tagId: "g7", tagName: "Comedy" }), "Genre:g7", "genre page: id")
    t_eq(NavUtil_pageKey("library", invalid, invalid, { feed: "tag", tagKind: "Studio", tagId: "", tagName: "A24" }), "Studio:A24", "studio without id: name")
    t_eq(NavUtil_pageKey("library", invalid, invalid, { feed: "", id: "lib1" }), "", "a normal library is never reused")
    t_eq(NavUtil_pageKey("search", invalid, invalid, invalid), "", "other pages")
    t_eq(NavUtil_tagPageKey("Genre", "g7", "Comedy"), "Genre:g7", "same key as the pill opens")
    t_eq(NavUtil_tagPageKey("Genre", "", ""), "", "nothing to match")
end sub

' (v1.3.1) after Home playback: the page to open (Cove for macOS returnAfterPlay / openPage)
sub test_returnPage()
    ep = { id: "e1", type: "Episode", seriesId: "s1", seasonId: "se2" }
    r = NavUtil_returnPage({ itemId: "e1", itemType: "Episode" }, ep)
    t_eq(r.itemId, "s1", "an episode: its series")
    t_eq(r.itemType, "Series", "a series page")
    t_eq(r.seasonId, "se2", "on that episode's season")
    r = NavUtil_returnPage({ itemId: "e1", itemType: "" }, ep)
    t_eq(r.itemId, "s1", "type unknown on the card: from the player")
    r = NavUtil_returnPage({ itemId: "e1", itemType: "Episode" }, invalid)
    t_eq(r.itemId, "e1", "series unknown (left during loading): the episode's page")
    t_eq(r.itemType, "Episode", "its own page")
    r = NavUtil_returnPage({ itemId: "m1", itemType: "Movie" }, { id: "m1", type: "Movie", seriesId: "", seasonId: "" })
    t_eq(r.itemId, "m1", "a film: its page")
    r = NavUtil_returnPage({ itemId: "s9", itemType: "Series" }, { id: "e5", type: "Episode", seriesId: "s9", seasonId: "x" })
    t_eq(r.itemId, "s9", "the Play key on a series card: the series page")
    t_eq(r.seasonId, invalid, "no season for a series card")
    t_eq(NavUtil_returnPage({ itemId: "e2", itemType: "" }, ep), invalid, "nothing known: nothing opens")
    t_eq(NavUtil_returnPage(invalid, ep), invalid, "not from Home")
    t_eq(NavUtil_returnPage({}, ep), invalid, "an empty returnTo field")
end sub
