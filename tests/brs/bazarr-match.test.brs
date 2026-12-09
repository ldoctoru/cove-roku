' (v1.11) Finding a film or episode in Bazarr (source/Bazarr.bs): records shaped as Bazarr's /api/movies,
' /api/series and /api/episodes answers ({ data: [...], total })

function bzm_movie(id as integer, title as string, year as string) as object
    return { radarrId: id, title: title, year: year, monitored: true, path: "/movies/" + title + " (" + year + ")/" + title + ".mkv", sceneName: invalid, profileId: 1, tags: [], audio_language: [{ name: "English", code2: "en", code3: "eng" }], missing_subtitles: [], subtitles: [{ name: "English", code2: "en", code3: "eng", path: "/movies/" + title + " (" + year + ")/" + title + ".en.srt", forced: false, hi: false, file_size: 52000 }, { name: "French", code2: "fr", code3: "fra", path: invalid, forced: false, hi: false, file_size: invalid }] }
end function

function bzm_series(id as integer, title as string, year as string) as object
    return { sonarrSeriesId: id, title: title, year: year, monitored: true, path: "/tv/" + title, profileId: 1, tags: [], episodeFileCount: 10, episodeMissingCount: 0, seriesType: "standard" }
end function

function bzm_episode(id as integer, season as integer, episode as integer) as object
    return { sonarrSeriesId: 7, sonarrEpisodeId: id, season: season, episode: episode, title: "Ep " + episode.toStr(), monitored: true, path: "/tv/x/S0" + season.toStr() + "E0" + episode.toStr() + ".mkv", subtitles: [{ name: "Romanian", code2: "ro", code3: "rum", path: "/tv/x/ep.ro.hi.srt", forced: "False", hi: "True", file_size: 1 }], missing_subtitles: [] }
end function

sub test_norm_title()
    t_eq(Bazarr_normTitle("Marvel's The Avengers!"), "marvels the avengers", "apostrophe and marks")
    t_eq(Bazarr_normTitle("  Fast & Furious  "), "fast and furious", "& as and")
    t_eq(Bazarr_normTitle("Mission: Impossible - Fallout"), "mission impossible fallout", "colon and dash")
    t_eq(Bazarr_normTitle("WALL·E"), "wall e", "a middle dot")
    t_eq(Bazarr_normTitle("Amélie"), Bazarr_normTitle("amélie"), "letters beyond ASCII kept")
    t_eq(Bazarr_normTitle(invalid), "", "nothing")
end sub

sub test_lookup_of()
    t_eq(Bazarr_lookupOf({ Type: "Movie", Name: "Arrival", OriginalTitle: "Arrival", ProductionYear: 2016 }), { alt: "Arrival", kind: "movie", title: "Arrival", year: 2016 }, "a film")
    t_eq(Bazarr_lookupOf({ Type: "Episode", SeriesName: "The Office", ParentIndexNumber: 2, IndexNumber: 3 }), { episode: 3, kind: "episode", season: 2, series: "The Office", year: 0 }, "an episode")
    t_eq(Bazarr_lookupOf({ Type: "Episode", SeriesName: "Show", ParentIndexNumber: 0, IndexNumber: 1 }).season, 0, "a special (season 0)")
    t_ok(Bazarr_lookupOf({ Type: "Episode", SeriesName: "Show", ParentIndexNumber: 1 }) = invalid, "an episode without a number")
    t_ok(Bazarr_lookupOf({ Type: "Series", Name: "Show" }) = invalid, "a series")
    t_ok(Bazarr_lookupOf(invalid) = invalid, "nothing")
end sub

sub test_match_movie()
    list = Bazarr_dataOf({ data: [bzm_movie(1, "Arrival", "2016"), bzm_movie(2, "Dune", "1984"), bzm_movie(3, "Dune", "2021"), bzm_movie(4, "Amélie", "2001")], total: 4 })
    m1 = Bazarr_matchMovie(list, { title: "Arrival", alt: "", year: 2016 })
    t_ok(m1 <> invalid and m1.radarrId = 1, "title and year")
    m2 = Bazarr_matchMovie(list, { title: "DUNE", alt: "", year: 2021 })
    t_ok(m2 <> invalid and m2.radarrId = 3, "the year picks the remake")
    t_ok(Bazarr_matchMovie(list, { title: "Dune", alt: "", year: 0 }) = invalid, "two titles, no year: not found")
    t_ok(Bazarr_matchMovie(list, { title: "Arrival", alt: "", year: 2015 }) = invalid, "another year: not found")
    t_ok(Bazarr_matchMovie(list, { title: "Nope", alt: "", year: 2016 }) = invalid, "no title: not found")
    m3 = Bazarr_matchMovie(list, { title: "Le Fabuleux Destin", alt: "Amélie", year: 2001 })
    t_ok(m3 <> invalid and m3.radarrId = 4, "the original title")
    twice = [bzm_movie(5, "Solaris", "2002"), bzm_movie(6, "Solaris", "2002")]
    t_ok(Bazarr_matchMovie(twice, { title: "Solaris", alt: "", year: 2002 }) = invalid, "two the same: not found")
    t_ok(Bazarr_matchMovie([{ title: "Solaris", year: "2002" }], { title: "Solaris", alt: "", year: 2002 }) = invalid, "no radarrId")
    t_eq(Bazarr_notFoundText(), "Not found in Bazarr", "the message")
end sub

sub test_candidates_across_pages()
    page = [bzm_movie(1, "Arrival", "2016"), bzm_movie(2, "Dune", "2021"), bzm_movie(3, "Other", "2016")]
    c = Bazarr_candidates(page, ["Arrival", "Arrival"], 2016)
    t_eq(c.count(), 1, "a record once, even when the title and the original title are the same")
    t_eq(Bazarr_candidates(page, ["Dune", ""], 0).count(), 1, "no year: by title")
    t_eq(Bazarr_candidates(page, [""], 0).count(), 0, "an empty name finds nothing")
    t_eq(Bazarr_totalOf({ data: [], total: 1234 }), 1234, "total")
    t_eq(Bazarr_totalOf([]), -1, "no total")
    t_eq(Bazarr_dataOf([1, 2]).count(), 2, "a bare list")
    t_eq(Bazarr_dataOf({ data: "x" }).count(), 0, "a broken answer")
end sub

sub test_match_series_and_episode()
    series = [bzm_series(7, "The Office (US)", "2005"), bzm_series(8, "The Office", "2001"), bzm_series(9, "Fargo", "2014")]
    s1 = Bazarr_matchSeries(series, { series: "Fargo", year: 0 })
    t_ok(s1 <> invalid and s1.sonarrSeriesId = 9, "by title")
    s2 = Bazarr_matchSeries(series, { series: "The Office", year: 2001 })
    t_ok(s2 <> invalid and s2.sonarrSeriesId = 8, "with a year")
    t_ok(Bazarr_matchSeries(series, { series: "Fargo", year: 1996 }) = invalid, "another year: not found")
    t_ok(Bazarr_matchSeries(series, { series: "Lost", year: 0 }) = invalid, "missing: not found")
    eps = Bazarr_dataOf({ data: [bzm_episode(100, 1, 1), bzm_episode(101, 1, 2), bzm_episode(200, 2, 1)] })
    e1 = Bazarr_matchEpisode(eps, 2, 1)
    t_ok(e1 <> invalid and e1.sonarrEpisodeId = 200, "season and episode")
    t_ok(Bazarr_matchEpisode(eps, 3, 1) = invalid, "missing episode")
    t_ok(Bazarr_matchEpisode([bzm_episode(1, 1, 1), bzm_episode(2, 1, 1)], 1, 1) = invalid, "two: not found")
    t_ok(Bazarr_matchEpisode([{ season: 1, episode: 1 }], 1, 1) = invalid, "no sonarrEpisodeId")
end sub

sub test_match_record()
    mv = Bazarr_matchOf("movie", bzm_movie(1, "Arrival", "2016"), 0)
    t_eq(mv.id, "1", "radarrId")
    t_eq(mv.kind, "movie", "kind")
    t_eq(mv.subtitles.count(), 1, "external subtitles only (with a path)")
    t_eq(mv.subtitles[0], { code2: "en", forced: false, hi: false, name: "English", path: "/movies/Arrival (2016)/Arrival.en.srt" }, "the subtitle kept")
    ep = Bazarr_matchOf("episode", bzm_episode(200, 2, 1), 7)
    t_eq(ep.id, "200", "sonarrEpisodeId")
    t_eq(ep.seriesId, "7", "sonarrSeriesId")
    t_ok(ep.subtitles[0].hi, "hi from a string flag")
    t_ok(not ep.subtitles[0].forced, "forced from a string flag")
    t_ok(Bazarr_isTrue(1) and Bazarr_isTrue("true") and not Bazarr_isTrue(invalid) and not Bazarr_isTrue("False"), "flags")
end sub

' (v1.11.1 translate 404) /api/episodes and /api/movies as the swagger's subtitles_model sends them (parsed from
' the JSON, so null is invalid): only Bazarr-indexed external files are offered to translate; an embedded track
' (embedded_track_id set, even with a path) or a subtitle without a path is counted, not offered
sub test_match_translatable_sources()
    js = "{""data"":[{""sonarrSeriesId"":7,""sonarrEpisodeId"":71,""season"":1,""episode"":2,""title"":""Ep"",""path"":""/tv/x/S01E02.mkv"",""subtitles"":["
    js = js + "{""name"":""English"",""code2"":""en"",""code3"":""eng"",""path"":""/tv/x/S01E02.en.srt"",""forced"":false,""hi"":false,""file_size"":4100,""embedded_track_id"":null,""id"":501},"
    js = js + "{""name"":""French"",""code2"":""fr"",""code3"":""fra"",""path"":""/tv/x/S01E02.mkv"",""forced"":false,""hi"":false,""file_size"":null,""embedded_track_id"":3,""id"":502},"
    js = js + "{""name"":""German"",""code2"":""de"",""code3"":""deu"",""path"":null,""forced"":false,""hi"":false,""file_size"":null,""embedded_track_id"":4,""id"":503}]}]}"
    ep = Bazarr_matchOf("episode", parseJson(js).data[0], 7)
    t_eq(ep.id, "71", "the sonarrEpisodeId, not the series id")
    t_eq(ep.subtitles.count(), 1, "only the indexed external file")
    t_eq(ep.subtitles[0].path, "/tv/x/S01E02.en.srt", "the path exactly as Bazarr listed it")
    t_eq(ep.embedded, 2, "the embedded tracks counted, not offered")
    only = "{""sonarrEpisodeId"":72,""subtitles"":[{""name"":""French"",""code2"":""fr"",""path"":""/tv/x/S01E03.mkv"",""forced"":false,""hi"":false,""embedded_track_id"":0,""id"":9}]}"
    e2 = Bazarr_matchOf("episode", parseJson(only), 7)
    t_eq(e2.subtitles.count(), 0, "an embedded-only episode: nothing to translate")
    t_eq(e2.embedded, 1, "its embedded track counted")
    mjs = "{""radarrId"":12,""title"":""Arrival"",""subtitles"":[{""name"":""English"",""code2"":""en"",""path"":""/movies/Arrival (2016)/Arrival.en.hi.srt"",""forced"":false,""hi"":true,""embedded_track_id"":null,""id"":7},{""name"":""Romanian"",""code2"":""ro"",""forced"":false,""hi"":false}]}"
    mv = Bazarr_matchOf("movie", parseJson(mjs), 0)
    t_eq(mv.id, "12", "the radarrId")
    t_eq(mv.subtitles.count(), 1, "a movie: the external file; a subtitle with no path left out")
    t_ok(mv.subtitles[0].hi, "hi kept")
    t_eq(mv.embedded, 1, "the missing path counted")
end sub
