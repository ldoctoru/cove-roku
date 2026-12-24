' (v1.22.0 summaries) The summary of an item as the details page and the season list show it: Items.summaryText
' (trimmed, none when missing, none for an unwatched episode while Settings -> Hide spoilers is on) and the season's
' episode request asking for the Overview with the list itself (no request per row).

sub test_summary_text_trims_and_is_empty_when_missing()
    t_eq(Items_summaryText({ Type: "Movie", Overview: "  A ferry leaves late.  " }), "A ferry leaves late.", "trimmed")
    t_eq(Items_summaryText({ Type: "Movie" }), "", "no Overview: nothing, no placeholder")
    t_eq(Items_summaryText({ Type: "Movie", Overview: "   " }), "", "blank: nothing")
    t_eq(Items_summaryText({ Type: "Season", Overview: invalid }), "", "invalid: nothing")
end sub

sub test_summary_text_keeps_back_an_unwatched_episode_when_hiding_spoilers()
    Prefs_setFlag("hideSpoilers", true)
    m.spoilerClock = invalid
    ep = { Type: "Episode", Overview: "The ferry is the killer.", UserData: { Played: false } }
    t_eq(Items_summaryText(ep), "", "unwatched, hiding spoilers: nothing")
    t_eq(Items_summaryText({ Type: "Episode", Overview: "Seen.", UserData: { Played: true } }), "Seen.", "watched: shown")
    t_eq(Items_summaryText({ Type: "Movie", Overview: "A film.", UserData: { Played: false } }), "A film.", "a film is never hidden")
    Prefs_setFlag("hideSpoilers", false)
    m.spoilerClock = invalid
    t_eq(Items_summaryText(ep), "The ferry is the killer.", "setting off: shown")
end sub

sub test_season_episode_request_carries_the_overview()
    t_ok(Prefs_showEpisodeDescription(), "descriptions on by default")
    p = DetailsHead_episodesPath("ser", "sea", "u1", 0, 100, Prefs_showEpisodeDescription())
    t_ok(p.instr("&Fields=Overview,") > 0, "the page's request asks for the Overview")
    t_ok(p.instr("/Shows/ser/Episodes") = 0, "one request for the whole page of episodes")
    t_ok(p.instr("Limit=100") > 0, "a hundred at a time, not one per row")
    off = DetailsHead_episodesPath("ser", "sea", "u1", 0, 100, false)
    t_ok(off.instr("Overview") < 0, "descriptions turned off in Settings: not asked for")
end sub
