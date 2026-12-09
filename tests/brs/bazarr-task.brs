' (v1.11) Bazarr requests, run by tests/scripts/v111-bazarr.test.js on the deployed
' build/staging/components/tasks/BazarrTask.brs (runOp and the sign-in flow). httpSend (the one network call) is
' replaced here: it answers from m.answers in order and records every request in m.sent. No network.
sub Main()
    t_begin("bazarr-task")
    t_case("sign_in_then_api_with_key")
    t_bz_sign_in()
    t_case("held_key_reused")
    t_bz_held_key()
    t_case("refused_key_fetched_again_once")
    t_bz_refetch_once()
    t_case("wrong_password")
    t_bz_wrong_password()
    t_case("page_without_key")
    t_bz_page_without_key()
    t_case("fresh_key_refused_no_loop")
    t_bz_fresh_refused()
    t_case("timeout_and_no_network")
    t_bz_timeout()
    t_case("not_set_up")
    t_bz_not_set_up()
    t_case("match_movie_paged")
    t_bz_match_movie()
    t_case("match_movie_not_exactly_one")
    t_bz_match_none()
    t_case("match_episode")
    t_bz_match_episode()
    t_case("match_failure_is_not_not_found")
    t_bz_match_failure()
    t_case("langs")
    t_bz_langs()
    t_case("search_and_download")
    t_bz_search_download()
    t_case("translate")
    t_bz_translate()
    t_case("errors_per_op")
    t_bz_errors()
    t_case("big_ids")
    t_bz_big_ids()
    t_end()
end sub

function httpSend(req as object) as object
    m.sent.push(req)
    if m.answers.count() = 0 then return { code: -1, json: invalid, text: "", error: "no answer", timedOut: false }
    a = m.answers.shift()
    r = { code: a.code, json: a.json, text: Util_toText(a.text), error: "", timedOut: a.timedOut = true }
    return r
end function

function bzt_key() as string
    return "0123456789abcdef0123456789abcdef"
end function

function bzt_cfg() as object
    return { url: "https://bz.example.com/bazarr", user: "liviu", pass: "s3cret!" }
end function

function bzt_page(key as string) as object
    q = chr(34)
    body = "{" + q + "baseUrl" + q + ": " + q + "/bazarr" + q + "}"
    if key <> "" then body = "{" + q + "apiKey" + q + ": " + q + key + q + ", " + q + "baseUrl" + q + ": " + q + "/bazarr" + q + "}"
    return { code: 200, text: "<html><script>window.Bazarr = JSON.parse(" + chr(96) + body + chr(96) + ");</script></html>" }
end function

sub bzt_reset(answers as object)
    m.sent = []
    m.answers = answers
    m.bazarrKey = {}
end sub

sub t_bz_sign_in()
    bzt_reset([bzt_page(bzt_key()), { code: 200, json: [{ name: "English", code2: "en", code3: "eng", enabled: true }] }])
    r = runOp({ op: "test", cfg: bzt_cfg() })
    t_ok(r.ok = true, "connected")
    t_eq(r.text, "Connected", "the row's text")
    t_eq(m.sent.count(), 2, "the page, then the call")
    t_eq(m.sent[0].url, "https://bz.example.com/bazarr/", "the page under the path prefix")
    t_eq(m.sent[0].headers["Authorization"], "Basic bGl2aXU6czNjcmV0IQ==", "the page with Basic")
    t_ok(m.sent[0].headers["X-API-KEY"] = invalid, "no key yet")
    t_ok(m.sent[0].keepText = true, "the page as text")
    t_eq(m.sent[1].url, "https://bz.example.com/bazarr/api/system/languages", "then /api/system/languages")
    t_eq(m.sent[1].headers["X-API-KEY"], bzt_key(), "with the key from the page")
    t_eq(m.sent[1].headers["Authorization"], "Basic bGl2aXU6czNjcmV0IQ==", "and Basic")
    t_eq(m.sent[1].timeout, 20000, "20 s")
    t_eq(m.bazarrKey.key, bzt_key(), "the key held in memory")
end sub

sub t_bz_held_key()
    bzt_reset([{ code: 200, json: [] }])
    m.bazarrKey = { owner: "https://bz.example.com/bazarr|liviu", key: bzt_key() }
    r = runOp({ op: "test", cfg: bzt_cfg() })
    t_ok(r.ok = true, "connected")
    t_eq(m.sent.count(), 1, "no sign-in with a held key")
    m.sent = []
    m.answers = [bzt_page("ffffffffffffffffffffffffffffffff"), { code: 200, json: [] }]
    other = bzt_cfg()
    other.user = "someone"
    runOp({ op: "test", cfg: other })
    t_eq(m.sent.count(), 2, "another user signs in for itself")
    t_eq(m.sent[1].headers["X-API-KEY"], "ffffffffffffffffffffffffffffffff", "with its own key")
end sub

sub t_bz_refetch_once()
    bzt_reset([{ code: 401, json: invalid }, bzt_page("ffffffffffffffffffffffffffffffff"), { code: 200, json: [] }])
    m.bazarrKey = { owner: "https://bz.example.com/bazarr|liviu", key: bzt_key() }
    r = runOp({ op: "test", cfg: bzt_cfg() })
    t_ok(r.ok = true, "connected after a new sign-in")
    t_eq(m.sent.count(), 3, "call, page, call again")
    t_eq(m.sent[2].headers["X-API-KEY"], "ffffffffffffffffffffffffffffffff", "with the new key")
    bzt_reset([{ code: 401, json: invalid }, bzt_page(bzt_key()), { code: 401, json: invalid }])
    m.bazarrKey = { owner: "https://bz.example.com/bazarr|liviu", key: "eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee" }
    r = runOp({ op: "test", cfg: bzt_cfg() })
    t_ok(r.ok = false, "refused again")
    t_eq(m.sent.count(), 3, "only once")
    t_eq(r.error, "Bazarr login failed: check the user name and password.", "said as a login failure")
end sub

sub t_bz_wrong_password()
    bzt_reset([{ code: 401, json: invalid, text: "Unauthorized" }])
    r = runOp({ op: "test", cfg: bzt_cfg() })
    t_ok(r.ok = false, "failed")
    t_ok(r.loginFailed = true, "a login failure")
    t_eq(r.error, "Bazarr login failed: check the user name and password.", "the message")
    t_eq(m.sent.count(), 1, "no /api call")
    t_eq(m.bazarrKey, {}, "no key held")
end sub

sub t_bz_page_without_key()
    bzt_reset([bzt_page("")])
    r = runOp({ op: "test", cfg: bzt_cfg() })
    t_ok(r.ok = false, "failed")
    t_ok(Left(r.error, 19) = "Bazarr login failed", "Bazarr login failed: " + r.error)
    t_eq(m.sent.count(), 1, "no /api call without a key")
end sub

sub t_bz_fresh_refused()
    bzt_reset([bzt_page(bzt_key()), { code: 403, json: invalid }])
    r = runOp({ op: "test", cfg: bzt_cfg() })
    t_ok(r.ok = false, "failed")
    t_eq(m.sent.count(), 2, "a fresh key isn't fetched again")
    t_eq(r.error, "Bazarr login failed: check the user name and password.", "the message")
end sub

sub t_bz_timeout()
    bzt_reset([{ code: -1, json: invalid, timedOut: true }])
    r = runOp({ op: "test", cfg: bzt_cfg() })
    t_eq(r.error, "Bazarr didn't answer in time.", "timeout")
    bzt_reset([{ code: -1, json: invalid }])
    r = runOp({ op: "test", cfg: bzt_cfg() })
    t_eq(r.error, "Can't reach Bazarr. Check the address and the network.", "no network")
    bzt_reset([bzt_page(bzt_key()), { code: 200, json: { data: [] } }])
    r = runOp({ op: "test", cfg: bzt_cfg() })
    t_eq(r.error, "That address answered, but not as Bazarr.", "not Bazarr's answer")
end sub

sub t_bz_not_set_up()
    bzt_reset([])
    r = runOp({ op: "test", cfg: { url: "", user: "", pass: "" } })
    t_eq(r.error, "Bazarr isn't set up.", "nothing set up")
    r = runOp(invalid)
    t_eq(r.error, "Bazarr isn't set up.", "no request")
    t_eq(m.sent.count(), 0, "nothing sent")
end sub

sub bzt_signed_in(answers as object)
    bzt_reset(answers)
    m.bazarrKey = { owner: "https://bz.example.com/bazarr|liviu", key: bzt_key() }
end sub

function bzt_movies(first as integer, count as integer, total as integer) as object
    list = []
    for i = first to first + count - 1
        list.push({ radarrId: i, title: "Film " + i.toStr(), year: "2000", subtitles: [] })
    end for
    return { code: 200, json: { data: list, total: total } }
end function

sub t_bz_match_movie()
    p1 = bzt_movies(1, 250, 300)
    p2 = bzt_movies(251, 50, 300)
    p2.json.data.push({ radarrId: 999, title: "Arrival", year: "2016", subtitles: [{ name: "English", code2: "en", path: "/m/a.en.srt", forced: false, hi: false }] })
    bzt_signed_in([p1, p2])
    r = runOp({ op: "match", cfg: bzt_cfg(), look: { kind: "movie", title: "Arrival", alt: "", year: 2016 } })
    t_ok(r.ok = true, "found")
    t_eq(m.sent.count(), 2, "two pages")
    t_eq(m.sent[0].url, "https://bz.example.com/bazarr/api/movies?start=0&length=250", "page 1")
    t_eq(m.sent[1].url, "https://bz.example.com/bazarr/api/movies?start=250&length=250", "page 2")
    t_eq(r.match.id, "999", "radarrId")
    t_eq(r.match.subtitles.count(), 1, "its subtitles")
    bzt_signed_in([bzt_movies(1, 250, 250)])
    runOp({ op: "match", cfg: bzt_cfg(), look: { kind: "movie", title: "Film 3", alt: "", year: 2000 } })
    t_eq(m.sent.count(), 1, "the total reached: no empty page asked")
end sub

sub t_bz_match_none()
    twice = { code: 200, json: { data: [{ radarrId: 1, title: "Solaris", year: "2002" }, { radarrId: 2, title: "Solaris", year: "2002" }], total: 2 } }
    bzt_signed_in([twice])
    r = runOp({ op: "match", cfg: bzt_cfg(), look: { kind: "movie", title: "Solaris", alt: "", year: 2002 } })
    t_ok(r.ok = false and r.notFound = true, "two: not found")
    t_eq(r.error, "Not found in Bazarr", "the message")
    t_ok(r.match = invalid, "nothing else")
    bzt_signed_in([{ code: 200, json: { data: [], total: 0 } }])
    r = runOp({ op: "match", cfg: bzt_cfg(), look: { kind: "movie", title: "Solaris", alt: "", year: 2002 } })
    t_eq(r.error, "Not found in Bazarr", "none")
    r = runOp({ op: "match", cfg: bzt_cfg(), look: invalid })
    t_eq(r.error, "Not found in Bazarr", "nothing to look for")
end sub

sub t_bz_match_episode()
    series = { code: 200, json: { data: [{ sonarrSeriesId: 7, title: "Fargo", year: "2014" }, { sonarrSeriesId: 8, title: "Lost", year: "2004" }], total: 2 } }
    eps = { code: 200, json: { data: [{ sonarrSeriesId: 7, sonarrEpisodeId: 70, season: 1, episode: 1, subtitles: [] }, { sonarrSeriesId: 7, sonarrEpisodeId: 71, season: 1, episode: 2, subtitles: [] }] } }
    bzt_signed_in([series, eps])
    r = runOp({ op: "match", cfg: bzt_cfg(), look: { kind: "episode", series: "Fargo", year: 0, season: 1, episode: 2 } })
    t_ok(r.ok = true, "found")
    t_eq(m.sent[0].url, "https://bz.example.com/bazarr/api/series?start=0&length=250", "series paged")
    t_eq(m.sent[1].url, "https://bz.example.com/bazarr/api/episodes?seriesid%5B%5D=7", "its episodes")
    t_eq(r.match.id, "71", "sonarrEpisodeId")
    t_eq(r.match.seriesId, "7", "sonarrSeriesId")
    bzt_signed_in([series, eps])
    r = runOp({ op: "match", cfg: bzt_cfg(), look: { kind: "episode", series: "Fargo", year: 0, season: 2, episode: 1 } })
    t_eq(r.error, "Not found in Bazarr", "no such episode")
    bzt_signed_in([series])
    r = runOp({ op: "match", cfg: bzt_cfg(), look: { kind: "episode", series: "Dark", year: 0, season: 1, episode: 1 } })
    t_eq(r.error, "Not found in Bazarr", "no such series")
    t_eq(m.sent.count(), 1, "no episodes asked")
end sub

sub t_bz_match_failure()
    bzt_signed_in([bzt_movies(1, 250, 600), { code: -1, json: invalid, timedOut: true }])
    r = runOp({ op: "match", cfg: bzt_cfg(), look: { kind: "movie", title: "Arrival", alt: "", year: 2016 } })
    t_ok(r.ok = false, "failed")
    t_ok(r.notFound <> true, "not 'not found'")
    t_eq(r.error, "Bazarr didn't answer in time.", "the failure")
end sub

sub t_bz_langs()
    profiles = { code: 200, json: [{ profileId: 1, name: "Main", items: [{ id: 1, language: "ro" }] }] }
    langs = { code: 200, json: [{ name: "English", code2: "en", enabled: true }, { name: "Romanian", code2: "ro", enabled: true }] }
    bzt_signed_in([profiles, langs])
    r = runOp({ op: "langs", cfg: bzt_cfg() })
    t_eq(m.sent[0].url, "https://bz.example.com/bazarr/api/system/languages/profiles", "profiles")
    t_eq(m.sent[1].url, "https://bz.example.com/bazarr/api/system/languages", "languages")
    t_eq(r.langs, [{ code2: "ro", name: "Romanian" }, { code2: "en", name: "English" }], "the choices")
    bzt_signed_in([{ code: 200, json: [] }, { code: 200, json: [] }])
    r = runOp({ op: "langs", cfg: bzt_cfg() })
    t_eq(r.error, "Bazarr has no languages set up.", "none")
end sub

sub t_bz_search_download()
    found = { code: 200, json: { data: [{ provider: "subdl", score: 90, language: "en", hearing_impaired: "False", forced: "False", original_format: "False", subtitle: "abc=", release_info: ["Rel"] }, { provider: "x", score: 99, language: "fr", subtitle: "def", release_info: [] }] } }
    bzt_signed_in([found])
    match = { kind: "episode", id: 71, seriesId: 7, title: "Ep", subtitles: [] }
    r = runOp({ op: "search", cfg: bzt_cfg(), match: match, lang: "en" })
    t_eq(m.sent[0].url, "https://bz.example.com/bazarr/api/providers/episodes?episodeid=71", "searched")
    t_eq(m.sent[0].timeout, 60000, "a minute")
    t_eq(r.rows.count(), 1, "English only")
    bzt_signed_in([{ code: 204, json: invalid }])
    r2 = runOp({ op: "download", cfg: bzt_cfg(), match: match, row: r.rows[0] })
    t_ok(r2.ok = true, "downloaded (204)")
    t_eq(m.sent[0].method, "POST", "POST")
    t_eq(m.sent[0].url, "https://bz.example.com/bazarr/api/providers/episodes?seriesid=7&episodeid=71", "the same endpoint")
    t_eq(m.sent[0].headers["X-API-KEY"], bzt_key(), "with the key")
    t_ok(m.sent[0].body.instr("provider=subdl") > 0 and m.sent[0].body.instr("subtitle=abc%3D") > 0, "the result's fields")
    bzt_signed_in([{ code: 500, json: invalid, text: "Provider error" }])
    r3 = runOp({ op: "download", cfg: bzt_cfg(), match: match, row: r.rows[0] })
    t_ok(r3.ok = false, "a failed download")
    r4 = runOp({ op: "search", cfg: bzt_cfg(), match: { kind: "movie", id: 0 }, lang: "en" })
    t_eq(r4.error, "Not found in Bazarr", "no id: nothing sent")
end sub

sub t_bz_translate()
    bzt_signed_in([{ code: 204, json: invalid }])
    match = { kind: "movie", id: 12, seriesId: 0, title: "Arrival", subtitles: [{ name: "English", code2: "en", path: "/m/a.en.srt", forced: false, hi: false }] }
    r = runOp({ op: "translate", cfg: bzt_cfg(), match: match, sub: match.subtitles[0], lang: "ro" })
    t_ok(r.ok = true, "translated")
    t_eq(m.sent[0].method, "PATCH", "PATCH")
    t_eq(m.sent[0].url, "https://bz.example.com/bazarr/api/subtitles?action=translate&language=ro&path=%2Fm%2Fa.en.srt&type=movie&id=12&forced=False&hi=False", "the translate action and its fields in the query")
    t_eq(m.sent[0].body, "", "no body")
    t_eq(m.sent[0].timeout, 300000, "a longer wait")
    bzt_signed_in([{ code: 502, json: invalid, text: "Translation failed" }])
    r = runOp({ op: "translate", cfg: bzt_cfg(), match: match, sub: match.subtitles[0], lang: "ro" })
    t_ok(r.ok = false, "a failed translation")
    ' (v1.11.1) Bazarr's 404: an actionable message, its reason in the log line
    bzt_signed_in([{ code: 404, json: invalid, text: chr(34) + "Subtitles file is not indexed by Bazarr" + chr(34) }])
    r = runOp({ op: "translate", cfg: bzt_cfg(), match: match, sub: match.subtitles[0], lang: "ro" })
    t_eq(r.error, "Bazarr hasn't indexed this subtitle (404): Refresh the title in Bazarr, then try again.", "404: refresh the title in Bazarr")
    t_eq(r.code, 404, "the 404 kept")
    bzt_signed_in([])
    r = runOp({ op: "translate", cfg: bzt_cfg(), match: match, lang: "ro" })
    t_ok(r.ok = false and m.sent.count() = 0, "no subtitle: nothing sent")
end sub

sub t_bz_errors()
    match = { kind: "movie", id: 12, seriesId: 0, title: "Arrival", subtitles: [{ name: "English", code2: "en", path: "/m/a.en.srt", forced: false, hi: false }] }
    bzt_signed_in([{ code: 503, json: invalid, text: "" }])
    r = runOp({ op: "search", cfg: bzt_cfg(), match: match, lang: "en" })
    t_eq(r.error, "Bazarr is busy or not reachable right now (503). Try again in a moment.", "busy")
    bzt_signed_in([{ code: -1, json: invalid, timedOut: true }])
    r = runOp({ op: "translate", cfg: bzt_cfg(), match: match, sub: match.subtitles[0], lang: "ro" })
    t_ok(r.error.startsWith("Bazarr didn't finish the translation in 5 minutes."), "translate timeout: " + r.error)
    t_ok(r.timedOut = true, "said as a timeout")
    q = chr(34)
    bzt_signed_in([{ code: 500, json: invalid, text: q + "Movie file not found. Path mapping issue?" + q }])
    r = runOp({ op: "download", cfg: bzt_cfg(), match: match, row: { provider: "p", subtitle: "s", language: "en", hi: "False", forced: "False", original_format: "False" } })
    t_eq(r.error, "Bazarr had an error (500): Movie file not found. Path mapping issue?", "Bazarr's message")
    bzt_signed_in([{ code: 401, json: invalid }, { code: 401, json: invalid }])
    r = runOp({ op: "langs", cfg: bzt_cfg() })
    t_eq(r.error, "Bazarr login failed: check the user name and password.", "the password changed: the page refuses it")
    t_eq(m.sent.count(), 2, "the call, then one sign-in")
end sub

' (v1.11.2) ids past 2^31 (Liviu's Bazarr: seriesid 1015, episodeid 101500006457) parsed from JSON as Bazarr
' sends them: the exact digits reach the episodes list, search, download and translate (Int() made 2147483647)
sub t_bz_big_ids()
    series = { code: 200, json: parseJson("{""data"":[{""sonarrSeriesId"":1015,""title"":""Fargo"",""year"":""2014""}],""total"":1}") }
    eps = { code: 200, json: parseJson("{""data"":[{""sonarrSeriesId"":1015,""sonarrEpisodeId"":101500006457,""season"":1,""episode"":2,""subtitles"":[{""name"":""English"",""code2"":""en"",""path"":""/tv/f.en.srt"",""forced"":false,""hi"":false,""embedded_track_id"":null}]}]}") }
    bzt_signed_in([series, eps])
    r = runOp({ op: "match", cfg: bzt_cfg(), look: { kind: "episode", series: "Fargo", year: 0, season: 1, episode: 2 } })
    t_ok(r.ok = true, "found")
    t_eq(m.sent[1].url, "https://bz.example.com/bazarr/api/episodes?seriesid%5B%5D=1015", "its episodes")
    t_eq(r.match.id, "101500006457", "the exact sonarrEpisodeId")
    match = r.match
    bzt_signed_in([{ code: 200, json: { data: [] } }])
    runOp({ op: "search", cfg: bzt_cfg(), match: match, lang: "en" })
    t_eq(m.sent[0].url, "https://bz.example.com/bazarr/api/providers/episodes?episodeid=101500006457", "searched with the exact id")
    bzt_signed_in([{ code: 204, json: invalid }])
    runOp({ op: "download", cfg: bzt_cfg(), match: match, row: { provider: "p", subtitle: "s", language: "en", hi: "False", forced: "False", original_format: "False" } })
    t_eq(m.sent[0].url, "https://bz.example.com/bazarr/api/providers/episodes?seriesid=1015&episodeid=101500006457", "download with the exact ids")
    t_ok(m.sent[0].body.startsWith("seriesid=1015&episodeid=101500006457&"), "and in the form")
    bzt_signed_in([{ code: 204, json: invalid }])
    r = runOp({ op: "translate", cfg: bzt_cfg(), match: match, sub: match.subtitles[0], lang: "ro" })
    t_ok(r.ok = true, "translated")
    t_eq(m.sent[0].url, "https://bz.example.com/bazarr/api/subtitles?action=translate&language=ro&path=%2Ftv%2Ff.en.srt&type=episode&id=101500006457&forced=False&hi=False", "translate with the exact id")
    movies = { code: 200, json: parseJson("{""data"":[{""radarrId"":300000000123,""title"":""Arrival"",""year"":""2016"",""subtitles"":[]}],""total"":1}") }
    bzt_signed_in([movies])
    r = runOp({ op: "match", cfg: bzt_cfg(), look: { kind: "movie", title: "Arrival", alt: "", year: 2016 } })
    t_eq(r.match.id, "300000000123", "the exact radarrId")
    bzt_signed_in([{ code: 200, json: { data: [] } }])
    runOp({ op: "search", cfg: bzt_cfg(), match: r.match, lang: "en" })
    t_eq(m.sent[0].url, "https://bz.example.com/bazarr/api/providers/movies?radarrid=300000000123", "movie search with the exact id")
end sub
