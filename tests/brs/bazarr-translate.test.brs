' (v1.11) Translate with Bazarr (source/Bazarr.bs): a subtitle file of the title (from its movie / episode
' record's subtitles) to another language, PATCH /api/subtitles?action=translate

sub test_subtitle_label()
    t_eq(Bazarr_subtitleLabel({ name: "English", code2: "en", path: "/movies/Arrival (2016)/Arrival.en.hi.srt", forced: false, hi: true }), "English  ·  HI  ·  Arrival.en.hi.srt", "name, HI, file")
    t_eq(Bazarr_subtitleLabel({ name: "", code2: "ro", path: "D:\Media\Show\ep.ro.forced.srt", forced: true, hi: false }), "RO  ·  Forced  ·  ep.ro.forced.srt", "a Windows path, the code as the name")
    long = Bazarr_subtitleLabel({ name: "English", code2: "en", path: "/x/" + String(80, "a") + ".srt", forced: false, hi: false })
    t_ok(long.len() <= "English  ·  ".len() + 60, "a long file name cut")
end sub

sub test_translate_targets()
    langs = [{ code2: "en", name: "English" }, { code2: "ro", name: "Romanian" }, { code2: "fr", name: "French" }]
    t_eq(Bazarr_translateTargets(langs, { code2: "en" }), [{ code2: "ro", name: "Romanian" }, { code2: "fr", name: "French" }], "every language but its own")
    t_eq(Bazarr_translateTargets([{ code2: "en", name: "English" }], { code2: "EN" }).count(), 0, "none left")
end sub

sub test_translate_request()
    sb = { name: "English", code2: "en", path: "/movies/Arrival (2016)/Arrival.en.srt", forced: false, hi: true }
    mv = Bazarr_translateRequest({ kind: "movie", id: 12, seriesId: 0 }, sb, "ro")
    ' (v1.11.1) the swagger's fields are all "in": "query": in the URL, no form body
    t_eq(mv.path, "/api/subtitles?action=translate&language=ro&path=%2Fmovies%2FArrival%20(2016)%2FArrival.en.srt&type=movie&id=12&forced=False&hi=True", "action, language, path, type, id, forced, hi in the query")
    t_eq(mv.body, "", "no body")
    ep = Bazarr_translateRequest({ kind: "episode", id: 71, seriesId: 7 }, { code2: "en", path: "/tv/a.srt", forced: "True", hi: "False" }, "fr")
    t_eq(ep.path, "/api/subtitles?action=translate&language=fr&path=%2Ftv%2Fa.srt&type=episode&id=71&forced=True&hi=False", "an episode: its sonarrEpisodeId, not the series id")
    t_ok(ep.path.instr("original_format") < 0, "original_format is for downloads")
    t_eq(Bazarr_timeoutOf("translate"), 300000, "five minutes for a translation")
end sub

' (v1.11.1) the translate debug line: type, id, language, whether a path was sent (only the file name's end), code
sub test_translate_log_line()
    ep = { kind: "episode", id: 71, seriesId: 7 }
    line = Bazarr_translateLogLine(ep, { code2: "en", path: "/tv/Some Long Show Name/Season 01/Some.Long.Show.S01E02.en.srt" }, "ro", 404)
    t_eq(line, "Cove: bazarr translate type=episode id=71 language=ro path=yes (.../.Long.Show.S01E02.en.srt) -> 404", "episode, the path cut to its file name's end")
    t_ok(line.instr("/tv/") < 0 and line.instr("Season") < 0, "no folders")
    t_eq(Bazarr_translateLogLine({ kind: "movie", id: 12 }, { code2: "en", path: "" }, "fr", 204), "Cove: bazarr translate type=movie id=12 language=fr path=no -> 204", "a movie, no path")
    t_eq(Bazarr_translateLogLine({ kind: "movie", id: 12 }, { path: "C:\subs\a.srt" }, "fr", -1), "Cove: bazarr translate type=movie id=12 language=fr path=yes (.../a.srt) -> -1", "a Windows path")
end sub
