' (v1.11) Search and download with Bazarr (source/Bazarr.bs): /api/system/languages(/profiles) and
' /api/providers/* answers in Bazarr's shapes

function bzs_result(provider as string, lang as string, score as dynamic, hi as string, rel as string) as object
    return { provider: provider, score: score, orig_score: 300, score_without_hash: 290, language: lang, hearing_impaired: hi, forced: "False", original_format: "False", subtitle: "gASVpAEAAAAAAACMFHN1Ymxp+bWluYWwvc3Vi=", url: "https://www.opensubtitles.com/x", release_info: [rel], uploader: "someone", matches: ["title", "year"], dont_matches: ["hash"] }
end function

sub test_language_choices()
    profiles = [{ profileId: 1, name: "Main", cutoff: invalid, items: [{ id: 1, language: "ro", audio_exclude: "False", hi: "False", forced: "False" }, { id: 2, language: "en", audio_exclude: "False", hi: "True", forced: "False" }], mustContain: [], mustNotContain: [] }, { profileId: 2, name: "Kids", items: [{ id: 1, language: "en" }] }]
    langs = [{ name: "English", code2: "en", code3: "eng", enabled: true }, { name: "French", code2: "fr", code3: "fra", enabled: true }, { name: "Romanian", code2: "ro", code3: "rum", enabled: true }, { name: "German", code2: "de", code3: "deu", enabled: false }]
    t_eq(Bazarr_languageChoices(profiles, langs), [{ code2: "ro", name: "Romanian" }, { code2: "en", name: "English" }, { code2: "fr", name: "French" }], "the profiles' languages first, each once, then the enabled ones")
    t_eq(Bazarr_languageChoices([], langs).count(), 3, "no profiles: the enabled ones")
    t_eq(Bazarr_languageChoices([{ items: [{ language: "pb" }] }], []), [{ code2: "pb", name: "PB" }], "a code without a name")
    t_eq(Bazarr_languageChoices(invalid, invalid).count(), 0, "nothing")
end sub

sub test_same_language()
    t_ok(Bazarr_sameLanguage("en", "en"), "en")
    t_ok(Bazarr_sameLanguage("EN", "en"), "case")
    t_ok(Bazarr_sameLanguage("en:hi", "en"), "a modifier")
    t_ok(Bazarr_sameLanguage("pt-BR", "pb"), "Bazarr's pb")
    t_ok(Bazarr_sameLanguage("pt-BR", "pt"), "pt-BR is pt")
    t_ok(not Bazarr_sameLanguage("fr", "en"), "another language")
    t_ok(not Bazarr_sameLanguage("", "en"), "none")
end sub

sub test_provider_rows()
    json = { data: [bzs_result("opensubtitlescom", "en", 81.2, "False", "Arrival.2016.720p"), bzs_result("podnapisi", "fr", 99, "False", "x"), bzs_result("subdl", "en", 95.6, "True", "Arrival.2016.1080p.BluRay.x264-SPARKS"), { provider: "broken", language: "en", score: 100 }] }
    rows = Bazarr_providerRows(json, "en")
    t_eq(rows.count(), 2, "the chosen language only, with a subtitle to download")
    t_eq(rows[0].provider, "subdl", "best score first")
    t_eq(rows[0].label, "subdl  ·  95%  ·  HI  ·  Arrival.2016.1080p.BluRay.x264-SPARKS", "provider, score, release")
    t_eq(rows[0].hi, "True", "hi as Bazarr wants it")
    t_eq(rows[0].forced, "False", "forced")
    t_eq(rows[0].original_format, "False", "original_format")
    t_eq(rows[0].language, "en", "language")
    t_eq(rows[0].id, "r0", "ids by place")
    t_eq(rows[1].id, "r1", "ids by place")
    t_ok(rows[0].score = invalid, "no score kept")
    many = []
    for i = 1 to 70
        many.push(bzs_result("p" + i.toStr(), "en", i, "False", "rel"))
    end for
    t_eq(Bazarr_providerRows({ data: many }, "en").count(), 50, "at most 50")
    t_eq(Bazarr_providerRows({ data: [] }, "en").count(), 0, "none")
    long = bzs_result("p", "en", 50, "False", String(90, "x"))
    t_eq(Bazarr_resultLabel(long).len(), "p  ·  50%  ·  ".len() + 71, "a long release name cut")
end sub

sub test_download_request()
    row = Bazarr_providerRows({ data: [bzs_result("opensubtitlescom", "en", 81, "True", "r")] }, "en")[0]
    mv = Bazarr_downloadRequest({ kind: "movie", id: 12, seriesId: 0 }, row)
    t_eq(mv.path, "/api/providers/movies?radarrid=12", "the movie endpoint with its id")
    t_eq(mv.body, "radarrid=12&hi=True&forced=False&original_format=False&provider=opensubtitlescom&subtitle=gASVpAEAAAAAAACMFHN1Ymxp%2BbWluYWwvc3Vi%3D&language=en", "the swagger's fields, encoded")
    ep = Bazarr_downloadRequest({ kind: "episode", id: 71, seriesId: 7 }, row)
    t_eq(ep.path, "/api/providers/episodes?seriesid=7&episodeid=71", "the episode endpoint with both ids")
    t_ok(ep.body.startsWith("seriesid=7&episodeid=71&hi=True&"), "and in the form")
    t_eq(Bazarr_searchPath({ kind: "movie", id: 12 }), "/api/providers/movies?radarrid=12", "movie search")
    t_eq(Bazarr_searchPath({ kind: "episode", id: 71, seriesId: 7 }), "/api/providers/episodes?episodeid=71", "episode search")
    t_eq(Bazarr_formOf([["a b", "x&y=z/é"]]), "a%20b=x%26y%3Dz%2F%C3%A9", "percent-encoding")
    t_eq(Bazarr_timeoutOf("search"), 60000, "a search may take a minute")
    t_eq(Bazarr_timeoutOf("langs"), 20000, "other calls 20 s")
end sub
