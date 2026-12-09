' (v1.11) Subtitles (Bazarr): the steps of the deployed build/staging/components/bazarr/BazarrFlow.brs (onStart,
' onAnswer, onChosen, onCancelled, goBack, ...), run by tests/scripts/v111-bazarr.test.js. The panel (showPanel /
' closePanel), the requests (startRequest / stopTask) and the media server nudge are recorded here instead.
sub Main()
    t_begin("bazarr-flow")
    t_case("search_and_download")
    t_bf_download()
    t_case("not_found_closes")
    t_bf_not_found()
    t_case("no_subtitles_found")
    t_bf_none_found()
    t_case("back_while_busy_drops_the_answer")
    t_bf_back_busy()
    t_case("back_walks_the_steps")
    t_bf_back_steps()
    t_end()
end sub

' ---- the component around the extracted subs
sub bf_reset(item as object)
    m.top = { item: item, server: { url: "https://media", userId: "u1" }, closed: invalid }
    m.global = invalid
    m.picker = invalid
    m.task = invalid
    m.gen = 0
    m.step = ""
    m.back = "close"
    m.match = invalid
    m.langList = invalid
    m.lang = invalid
    m.rows = []
    m.changed = false
    m.panels = []
    m.requests = []
    m.nudges = 0
    m.stopped = 0
    Bazarr_saveConfig({ url: "https://bz.example.com", user: "liviu", pass: "pw" })
end sub

sub showPanel(stepName as string, title as string, options as object)
    m.step = stepName
    m.picker = { purpose: stepName }
    m.panels.push({ step: stepName, title: title, options: options })
end sub

sub closePanel()
    m.picker = invalid
end sub

sub startRequest(req as object)
    m.gen = m.gen + 1
    req.tag = { gen: m.gen }
    m.task = { req: req }
    m.requests.push(req)
end sub

sub stopTask()
    if m.task <> invalid then m.stopped = m.stopped + 1
    m.task = invalid
end sub

sub nudgeServer()
    m.nudges = m.nudges + 1
end sub

function bf_ev(data as object) as object
    return { d: data, getData: bf_getData }
end function

function bf_getData() as object
    return m.d
end function

' the answer of the request running now
sub bf_answer(r as object)
    r.op = m.requests.peek().op
    r.tag = { gen: m.gen }
    onAnswer(bf_ev(r))
end sub

sub bf_choose(id as string)
    onChosen(bf_ev({ id: id, purpose: m.step }))
end sub

function bf_panel() as object
    return m.panels.peek()
end function

function bf_movie() as object
    return { Id: "m1", Type: "Movie", Name: "Arrival", ProductionYear: 2016 }
end function

function bf_match() as object
    return { kind: "movie", id: 12, seriesId: 0, title: "Arrival", subtitles: [{ name: "English", code2: "en", path: "/m/a.en.srt", forced: false, hi: false }] }
end function

sub bf_to_results()
    onStart()
    bf_answer({ ok: true, code: 200, match: bf_match() })
    bf_choose("search")
    bf_answer({ ok: true, code: 200, langs: [{ code2: "en", name: "English" }, { code2: "ro", name: "Romanian" }] })
    bf_choose("en")
    bf_answer({ ok: true, code: 200, rows: [{ id: "r0", label: "subdl  ·  95%  ·  Rel", provider: "subdl", subtitle: "abc", language: "en", hi: "False", forced: "False", original_format: "False" }] })
end sub

sub t_bf_download()
    bf_reset(bf_movie())
    onStart()
    t_eq(m.step, "busy", "finding the title first")
    t_eq(m.requests[0].op, "match", "match asked")
    t_eq(m.requests[0].look, { alt: "", kind: "movie", title: "Arrival", year: 2016 }, "for the film")
    bf_answer({ ok: true, code: 200, match: bf_match() })
    t_eq(m.step, "menu", "the menu")
    t_eq(bf_panel().title, "Subtitles (Bazarr)", "its title")
    t_eq(bf_panel().options[0], { id: "search", label: "Search and Download..." }, "Search and Download")
    bf_choose("search")
    t_eq(m.requests.peek().op, "langs", "the languages asked")
    bf_answer({ ok: true, code: 200, langs: [{ code2: "en", name: "English" }, { code2: "ro", name: "Romanian" }] })
    t_eq(m.step, "langs", "a language to pick")
    t_eq(bf_panel().options.count(), 2, "both languages")
    bf_choose("ro")
    t_eq(m.requests.peek().op, "search", "searched")
    t_eq(m.requests.peek().lang, "ro", "in Romanian")
    t_eq(m.requests.peek().match.id, 12, "for the match")
    t_ok(bf_panel().options[0].label.instr("Romanian") > 0, "the wait says what: " + bf_panel().options[0].label)
    bf_answer({ ok: true, code: 200, rows: [{ id: "r0", label: "subdl  ·  95%  ·  Rel", provider: "subdl" }] })
    t_eq(m.step, "results", "the results")
    t_eq(bf_panel().options, [{ id: "r0", label: "subdl  ·  95%  ·  Rel" }], "provider, score, release")
    bf_choose("r0")
    t_eq(m.requests.peek().op, "download", "downloaded")
    t_eq(m.requests.peek().row.provider, "subdl", "that result")
    bf_answer({ ok: true, code: 204 })
    t_eq(m.step, "note", "a result note")
    t_ok(m.changed, "a subtitle was added")
    t_eq(m.nudges, 1, "the media server told")
    t_ok(bf_panel().options[0].label.startsWith("Downloaded."), "says so: " + bf_panel().options[0].label)
    bf_choose("ok")
    t_eq(m.top.closed, { changed: true, itemId: "m1" }, "closed: the host reads the tracks again")
    t_ok(m.picker = invalid, "the panel gone")
end sub

sub t_bf_not_found()
    bf_reset(bf_movie())
    onStart()
    bf_answer({ ok: false, code: 200, notFound: true, error: "Not found in Bazarr" })
    t_eq(m.step, "note", "a note")
    t_eq(bf_panel().options, [{ id: "none", label: "Not found in Bazarr" }, { id: "ok", label: "OK" }], "only that")
    onCancelled()
    t_eq(m.top.closed, { changed: false, itemId: "m1" }, "Back closes")
    bf_reset({ Id: "s1", Type: "Series", Name: "Show" })
    onStart()
    t_eq(m.requests.count(), 0, "a series isn't looked up")
    t_eq(bf_panel().options[0].label, "Not found in Bazarr", "not found")
    Bazarr_saveConfig({ url: "", user: "", pass: "" })
    bf_reset(bf_movie())
    Bazarr_saveConfig({ url: "", user: "", pass: "" })
    onStart()
    t_eq(m.requests.count(), 0, "not set up: nothing sent")
end sub

sub t_bf_none_found()
    bf_reset(bf_movie())
    onStart()
    bf_answer({ ok: true, code: 200, match: bf_match() })
    bf_choose("search")
    bf_answer({ ok: true, code: 200, langs: [{ code2: "en", name: "English" }] })
    bf_choose("en")
    bf_answer({ ok: true, code: 200, rows: [] })
    t_eq(bf_panel().options[0].label, "No subtitles found in English.", "No subtitles found")
    bf_choose("ok")
    t_eq(m.step, "langs", "OK: back to the languages")
end sub

sub t_bf_back_busy()
    bf_reset(bf_movie())
    bf_to_results()
    bf_choose("r0")
    t_eq(m.step, "busy", "downloading")
    gen = m.gen
    onCancelled()
    t_eq(m.step, "results", "Back while downloading: the results again")
    t_eq(m.stopped, 1, "the answer dropped")
    onAnswer(bf_ev({ op: "download", ok: true, code: 204, tag: { gen: gen } }))
    t_eq(m.step, "results", "a late answer changes nothing")
    t_ok(not m.changed, "and isn't counted")
    bf_reset(bf_movie())
    onStart()
    onCancelled()
    t_eq(m.top.closed, { changed: false, itemId: "m1" }, "Back while finding the title closes")
end sub

sub t_bf_back_steps()
    bf_reset(bf_movie())
    bf_to_results()
    t_eq(m.step, "results", "results")
    onCancelled()
    t_eq(m.step, "langs", "Back: languages")
    onCancelled()
    t_eq(m.step, "menu", "Back: menu")
    bf_choose("search")
    t_eq(m.step, "langs", "the languages again, not asked again")
    t_eq(m.requests.peek().op, "search", "no new request")
    onCancelled()
    onCancelled()
    t_eq(m.top.closed, { changed: false, itemId: "m1" }, "Back from the menu closes")
    bf_reset(bf_movie())
    onStart()
    bf_answer({ ok: true, code: 200, match: bf_match() })
    bf_choose("search")
    bf_answer({ ok: false, code: 401, error: "Bazarr login failed: check the user name and password." })
    t_eq(m.step, "note", "a failure note")
    t_eq(bf_panel().options[0].label, "Bazarr login failed: check the user name and", "its text, wrapped")
    bf_choose("ok")
    t_eq(m.step, "menu", "OK: the menu again")
end sub
