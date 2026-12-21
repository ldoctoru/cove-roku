' v1.8.6 details + search fixes (review 10, DETAILS agent): pure helpers

' ---------------------------------------------------------------- D-3 labels
sub test_d3_episodeNumbers()
    t_eq(Items_episodeNumbers({ IndexNumber: 5 }), "E5", "single episode")
    t_eq(Items_episodeNumbers({ IndexNumber: 1, IndexNumberEnd: 2 }), "E1-2", "double episode")
    t_eq(Items_episodeNumbers({ IndexNumber: 3, IndexNumberEnd: 3 }), "E3", "end = start: no range")
    t_eq(Items_episodeNumbers({ Name: "x" }), "", "no number")
    t_eq(Items_seasonEpisode({ ParentIndexNumber: 1, IndexNumber: 1, IndexNumberEnd: 2 }), "S1:E1-2", "S:E with range")
    t_eq(Items_seasonEpisode({ IndexNumber: 5 }), "", "no season: no S:E fragment")
    t_eq(Items_seasonEpisode({ ParentIndexNumber: 2 }), "", "no episode: no S:E fragment")
    t_eq(Items_seasonEpisode({ ParentIndexNumber: 0, IndexNumber: 4 }), "S0:E4", "specials keep S0")
end sub

sub test_d3_episodeLabel()
    t_eq(Items_episodeLabel({ ParentIndexNumber: 2, IndexNumber: 5, Name: "Pilot" }), "S2:E5  ·  Pilot", "full label")
    t_eq(Items_episodeLabel({ IndexNumber: 5, Name: "Pilot" }), "E5  ·  Pilot", "no season: no ':E5'")
    t_eq(Items_episodeLabel({ ParentIndexNumber: 1, IndexNumber: 1, IndexNumberEnd: 2, Name: "Two Parter" }), "S1:E1-2  ·  Two Parter", "double episode")
    t_eq(Items_episodeLabel({ Name: "2024-01-05" }), "2024-01-05", "date-named: the name alone")
    t_eq(Items_episodeChip({ Type: "Episode", ParentIndexNumber: 1, IndexNumber: 1, IndexNumberEnd: 2 }), "S1, E1-2", "hero chip range")
    f = Items_cardFieldsOf({ Type: "Episode", ParentIndexNumber: 1, IndexNumber: 1, IndexNumberEnd: 2, Name: "N" })
    t_eq(Items_cardSubline(f), "S1:E1-2  ·  N", "card line range")
    f = Items_cardFieldsOf({ Type: "Episode", ParentIndexNumber: 1, Name: "N" })
    t_eq(Items_cardSubline(f), "S1  ·  N", "card line, no episode number: no 'S1:E'")
end sub

sub test_d3_episodeLine()
    t_eq(DetailsHead_episodeLine({ ParentIndexNumber: 1, IndexNumber: 1, IndexNumberEnd: 2, Name: "Pilot" }), "S01E01-02 · Pilot", "double episode line")
    t_eq(DetailsHead_episodeLine({ ParentIndexNumber: 2, IndexNumber: 7, Name: "Under the Influence" }), "S02E07 · Under the Influence", "unchanged")
    t_eq(DetailsHead_episodeLine({ IndexNumber: 3 }), "E03", "number only")
    t_eq(DetailsHead_episodeLine({ Name: "Pilot" }), "Pilot", "no numbers")
end sub

sub test_d3_seriesPlayLabel()
    t_eq(DetailsHead_seriesPlayLabel({ ParentIndexNumber: 2, IndexNumber: 5 }, false), "Play S2:E5", "full")
    t_eq(DetailsHead_seriesPlayLabel({ ParentIndexNumber: 2, IndexNumber: 5 }, true), "Resume S2:E5", "resume")
    t_eq(DetailsHead_seriesPlayLabel({ ParentIndexNumber: 1, IndexNumber: 1, IndexNumberEnd: 2 }, false), "Play S1:E1-2", "double")
    t_eq(DetailsHead_seriesPlayLabel({ IndexNumber: 5 }, false), "Play Episode 5", "no season")
    t_eq(DetailsHead_seriesPlayLabel({ ParentIndexNumber: 3 }, true), "Resume", "no episode number")
    t_eq(DetailsHead_seriesPlayLabel({ Name: "x" }, false), "Play", "no numbers")
    t_eq(DetailsHead_seriesPlayLabel(invalid, false), "Play", "no target")
end sub

sub test_d3_episodeCardLabel()
    t_eq(DetailsHead_episodeCardLabel({ IndexNumber: 4 }, "Jan 5, 2024"), "Episode 4", "number wins")
    t_eq(DetailsHead_episodeCardLabel({ IndexNumber: 1, IndexNumberEnd: 2 }, ""), "Episode 1-2", "double")
    t_eq(DetailsHead_episodeCardLabel({ Name: "x" }, "Jan 5, 2024"), "Jan 5, 2024", "no number: air date")
    t_eq(DetailsHead_episodeCardLabel({ Name: "x" }, ""), "", "nothing: no bare 'Episode '")
end sub

sub test_d3_runtimeUnderMinute()
    t_eq(DetailsHead_runtimeLabel(300000000), "", "30 s clip: omitted, no 0m")
    t_eq(DetailsHead_runtimeLabel(600000000), "1m", "one minute")
    t_eq(DetailsHead_runtimeLabel(invalid), "", "missing")
end sub

' ---------------------------------------------------------------- D-1 season switch
sub test_d1_episodesAnswerFits()
    t_eq(DetailsHead_episodesAnswerFits({ gen: 3, seasonId: "s2" }, 3, "s2"), true, "newest answer for the season shown")
    t_eq(DetailsHead_episodesAnswerFits({ gen: 2, seasonId: "s2" }, 3, "s2"), false, "an older request: dropped")
    t_eq(DetailsHead_episodesAnswerFits({ gen: 3, seasonId: "s1" }, 3, "s2"), false, "another season: dropped")
    t_eq(DetailsHead_episodesAnswerFits({ gen: 3 }, 3, "s2"), false, "untagged: dropped")
    t_eq(DetailsHead_episodesAnswerFits(invalid, 3, "s2"), false, "no tag")
    t_eq(DetailsHead_episodesAnswerFits({ gen: 3, seasonId: "s2" }, 3, ""), false, "no season shown")
end sub

' ---------------------------------------------------------------- D-2 Play placeholder
sub test_d2_headerButtonIds_pending()
    t_eq(Util_join(DetailsHead_headerButtonIds("Series", false, false, 0, true), ","), "play,watched,fav,more", "series waiting: Play placeholder first")
    t_eq(Util_join(DetailsHead_headerButtonIds("Series", false, false, 0, false), ","), "watched,fav,more", "series with nothing to play: no Play")
    t_eq(Util_join(DetailsHead_headerButtonIds("BoxSet", false, false, 0, true), ","), "play,watched,fav,more", "collection waiting: placeholder")
    t_eq(Util_join(DetailsHead_headerButtonIds("Series", false, true, 0, true), ","), "play,playall,shuffle,watched,fav,more", "target known: the real row")
    ids = DetailsHead_headerButtonIds("Series", false, false, 0, true)
    b = []
    for each id in ids
        b.push({ id: id })
    end for
    r = NavUtil_buttonFocus(b, "", true)
    t_eq(r.id, "play", "the placeholder takes the first focus, not Watched")
    ' Next Up answers: the real Play keeps the focus (same id)
    b2 = []
    for each id in DetailsHead_headerButtonIds("Series", false, true, 0, false)
        b2.push({ id: id })
    end for
    r = NavUtil_buttonFocus(b2, r.id, r.focusPlay)
    t_eq(r.id, "play", "real Play keeps the focus")
end sub

' ---------------------------------------------------------------- D-8 first regular season
sub test_d8_firstRegularSeasonIndex()
    t_eq(DetailsHead_firstRegularSeasonIndex([{ IndexNumber: 0, Name: "Specials" }, { IndexNumber: 1 }, { IndexNumber: 2 }]), 1, "Specials listed first: season 1")
    t_eq(DetailsHead_firstRegularSeasonIndex([{ IndexNumber: 1 }, { IndexNumber: 2 }, { IndexNumber: 0 }]), 0, "Specials last")
    t_eq(DetailsHead_firstRegularSeasonIndex([{ IndexNumber: 3 }, { IndexNumber: 2 }]), 1, "the lowest number, whatever the order")
    t_eq(DetailsHead_firstRegularSeasonIndex([{ IndexNumber: 0 }]), 0, "only Specials: Specials")
    t_eq(DetailsHead_firstRegularSeasonIndex([{ IndexNumber: 0 }, { Name: "Extras" }]), 1, "an unnumbered season before Specials")
    t_eq(DetailsHead_firstRegularSeasonIndex([]), -1, "no seasons")
    t_eq(DetailsHead_firstRegularSeasonIndex(invalid), -1, "no list")
end sub

sub test_d8_firstUnwatched()
    eps = [{ Id: "1", UserData: { Played: true } }, { Id: "2", UserData: { Played: false } }, { Id: "3" }]
    t_eq(DetailsHead_firstUnwatched(eps).Id, "2", "first not watched")
    t_eq(DetailsHead_firstUnwatched([{ Id: "1", UserData: { Played: true } }, { Id: "2", UserData: { Played: true } }]).Id, "1", "all watched: the first")
    t_eq(DetailsHead_firstUnwatched([{ Id: "9" }]).Id, "9", "no UserData counts as not watched")
    t_eq(DetailsHead_firstUnwatched([]), invalid, "empty")
end sub

sub test_d9_episodesPath()
    p = DetailsHead_episodesPath("ser", "sea", "u1", 100, 100, false)
    t_ok(p.instr("/Shows/ser/Episodes?UserId=u1&SeasonId=sea&StartIndex=100&Limit=100&Fields=") = 0, "paged season query: " + p)
    t_ok(p.instr("Overview") < 0, "no Overview when the cards don't show it")
    t_ok(p.instr("Genres") < 0, "no Genres")
    t_ok(p.instr("PremiereDate") > 0, "air date for unnumbered episodes / unaired check")
    t_ok(DetailsHead_episodesPath("ser", "sea", "u1", 0, 100, true).instr("Fields=Overview,") > 0, "Overview when shown")
    t_ok(DetailsHead_episodesPath("ser", "", "u1", 0, 1, false).instr("SeasonId") < 0, "no season: the series")
end sub

sub test_d9_needsNextPage()
    t_eq(DetailsHead_needsNextPage(89, 100, 100, 250), false, "11 from the end: not yet")
    t_eq(DetailsHead_needsNextPage(90, 100, 100, 250), true, "10 from the end: next page")
    t_eq(DetailsHead_needsNextPage(99, 100, 250, 250), false, "everything loaded")
    t_eq(DetailsHead_needsNextPage(0, 3, 100, 250), true, "few shown (watched hidden): next page")
end sub

' ---------------------------------------------------------------- D-6 / D-7 search
sub test_d6_searchRowNames()
    t_eq(Util_join(Items_searchRowNames(["episodes", "people"]), ","), "People,Episodes", "screen order")
    t_eq(Util_join(Items_searchRowNames(["collections"]), ","), "Collections", "collections row")
    t_eq(Items_searchRowNames([]).count(), 0, "none")
end sub

sub test_d6_searchStatus()
    t_eq(Items_searchStatus(0, ["People", "Episodes"], "alien"), "Search failed " + chr(8212) + " check the connection (People, Episodes).", "no hits, some failed: not 'No results'")
    t_eq(Items_searchStatus(0, [], "alien"), "No results for " + chr(34) + "alien" + chr(34) + ".", "no hits, all answered")
    t_eq(Items_searchStatus(12, [], "alien"), "12 matches shown   ·   press Right to choose", "hits")
    t_eq(Items_searchStatus(1, [], "alien"), "1 match shown   ·   press Right to choose", "one hit")
    t_eq(Items_searchStatus(5, ["Episodes"], "alien"), "5 matches shown   ·   press Right to choose   ·   Episodes failed", "hits, a row failed")
end sub
