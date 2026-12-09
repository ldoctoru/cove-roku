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
    t_eq(mv.path, "/api/subtitles?action=translate", "the endpoint and action")
    t_eq(mv.body, "language=ro&path=%2Fmovies%2FArrival%20(2016)%2FArrival.en.srt&type=movie&id=12&forced=False&hi=True", "language, path, type, id, forced, hi")
    ep = Bazarr_translateRequest({ kind: "episode", id: 71, seriesId: 7 }, { code2: "en", path: "/tv/a.srt", forced: "True", hi: "False" }, "fr")
    t_eq(ep.body, "language=fr&path=%2Ftv%2Fa.srt&type=episode&id=71&forced=True&hi=False", "an episode: its sonarrEpisodeId")
    t_ok(ep.body.instr("original_format") < 0, "original_format is for downloads")
    t_eq(Bazarr_timeoutOf("translate"), 300000, "five minutes for a translation")
end sub
