' (v1.10.4 AP-7) Shuffle: a failed search vs an empty pool, run by tests/scripts/v1104-components.test.js: work,
' pick, filterPart, fetchItems and mix from build/staging/components/tasks/ShuffleTask.brs and onShuffle /
' onShuffleError from components/library/LibraryScreen.brs. getItems (the one request) answers from m.answers:
' the first entry whose key is in the request's params, else 200 with no items. Every request is recorded.
sub Main()
    t_begin("shuffle-failure")
    t_case("unwatched_failure_is_an_error_not_all")
    t_sh_unwatched_failure()
    t_case("unwatched_empty_then_all")
    t_sh_unwatched_empty()
    t_case("unwatched_choice_failure_vs_empty")
    t_sh_unwatched_choice()
    t_case("wrong_shape_is_a_failure")
    t_sh_wrong_shape()
    t_case("genre_shows_failure")
    t_sh_genre_shows_failure()
    t_case("genre_some_shows_answer")
    t_sh_genre_partial()
    t_case("genre_every_show_fails")
    t_sh_genre_all_fail()
    t_case("genre_empty_and_failed_show_all")
    t_sh_genre_empty_failed("all")
    t_case("genre_empty_and_failed_unwatched")
    t_sh_genre_empty_failed("unwatched")
    t_case("genre_partial_with_an_empty_show")
    t_sh_genre_partial_empty()
    t_case("library_error_notice_and_line")
    t_sh_library_error()
    t_case("library_empty_pool_line")
    t_sh_library_empty()
    t_case("rating_lookup_fails_no_wider_search")
    t_sh_rating_fails()
    t_case("rating_lookup_fails_unwatched_choice")
    t_sh_rating_fails_unwatched()
    t_case("rating_lookup_fails_some_eligible")
    t_sh_rating_partial()
    t_case("rating_lookup_fails_genre_other_show")
    t_sh_rating_genre_partial()
    t_case("rating_resolved_nothing_eligible_widens")
    t_sh_rating_empty_widens()
    t_end()
end sub

' ---- the task around the extracted subs
sub t_sh_task(query as object, answers as object)
    m.top = { query: query, server: { id: "s1", url: "http://nas:8096", userId: "u1", type: "emby", token: "tok" }, result: invalid, error: "" }
    m.answers = answers
    m.asked = []
    m.lookups = []
end sub

' (round 4) the same with the profile's rating limit (TV-14) and an empty series-rating cache; seriesGet answers
' the series-rating lookup with m.ratings
sub t_sh_limited(query as object, answers as object, ratings as object)
    t_sh_task(query, answers)
    m.top.server.maxRating = "TV-14"
    m.global = { seriesRatings: {}, hasField: t_sh_hasField, addFields: t_sh_addFields }
    m.seriesMemo = invalid
    m.ratings = ratings
end sub

' (a stand-in for m.global's node methods)
function t_sh_hasField(n as string) as boolean
    return m.doesExist(n)
end function

sub t_sh_addFields(f as object)
    m.append(f)
end sub

function seriesGet(srv as object, url as string) as object
    m.lookups.push(url)
    return m.ratings
end function

' episodes: "id:series:rating" ("" rating = unrated, decided by its series)
function t_sh_eps(list as object) as object
    out = []
    for each e in list
        f = e.split(":")
        out.push({ Id: f[0], Name: "E" + f[0], Type: "Episode", SeriesId: f[1], OfficialRating: f[2] })
    end for
    return { code: 200, json: { Items: out, TotalRecordCount: out.count() }, error: "" }
end function

function t_sh_failures() as object
    return [{ code: -1, json: invalid, error: "The request couldn't be started." }, { code: 500, json: invalid, error: "" }, { code: 200, json: invalid, error: "" }]
end function

function getItems(srv as object, params as string) as object
    m.asked.push(params)
    for each a in m.answers
        if Instr(1, params, a.key) > 0 then return a.r
    end for
    return { code: 200, json: { Items: [] }, error: "" }
end function

function t_sh_ok(ids as object) as object
    list = []
    for each id in ids
        list.push({ Id: id, Name: "T" + id, Type: "Movie" })
    end for
    return { code: 200, json: { Items: list, TotalRecordCount: list.count() }, error: "" }
end function

function t_sh_down() as object
    return { code: -1, json: invalid, error: "The request timed out." }
end function

function t_sh_ids() as string
    if m.top.result = invalid then return "none"
    out = []
    for each it in m.top.result.queue
        out.push(it.Id)
    end for
    out.sort()
    return out.join(",")
end function

' ---- the library page around onShuffle / onShuffleError
function t_sh_has(name as string) as boolean
    return name = "toast"
end function

function t_sh_scene() as object
    return GetGlobalAA().shScene
end function

function t_sh_find(id as string) as object
    return GetGlobalAA().shInfo
end function

sub updateInfo()
    GetGlobalAA().shInfo.text = "120 movies"
end sub

sub t_sh_page()
    g = GetGlobalAA()
    g.shScene = { toast: invalid, hasField: t_sh_has }
    g.shInfo = { text: "Shuffling..." }
    m.viewGen = 1
    m.shuffleGen = m.viewGen
    m.shuffleTask = createObject("roSGNode", "Node")
    m.top = { action: invalid, getScene: t_sh_scene, findNode: t_sh_find }
end sub

function t_sh_ev(data as dynamic) as object
    return { task: m.shuffleTask, getRoSGNode: function() as object
        return m.task
    end function, d: data, getData: function() as dynamic
        return m.d
    end function }
end function

' ---- cases
sub t_sh_unwatched_failure()
    ' Show All: the unwatched search times out: an error, not a shuffle of watched titles
    t_sh_task({ libraryId: "lib", collectionType: "movies", genre: "", show: "all" }, [{ key: "Filters=IsUnplayed", r: t_sh_down() }, { key: "IncludeItemTypes=Movie", r: t_sh_ok(["w1", "w2"]) }])
    work()
    t_eq(m.asked.count(), 1, "no second search for everything")
    t_eq(m.top.result, invalid, "no queue")
    t_eq(m.top.error, "Couldn't shuffle. The request timed out.", "the failure")
end sub

sub t_sh_unwatched_empty()
    ' Show All: nothing unwatched (a real empty answer): everything
    t_sh_task({ libraryId: "lib", collectionType: "movies", genre: "", show: "all" }, [{ key: "Filters=IsUnplayed", r: t_sh_ok([]) }, { key: "IncludeItemTypes=Movie", r: t_sh_ok(["w1", "w2"]) }])
    work()
    t_eq(m.asked.count(), 2, "then everything")
    t_eq(t_sh_ids(), "w1,w2", "the watched titles")
    t_eq(m.top.error, "", "no error")
end sub

sub t_sh_unwatched_choice()
    t_sh_task({ libraryId: "lib", collectionType: "movies", genre: "", show: "unwatched" }, [{ key: "Filters=IsUnplayed", r: { code: 500, json: invalid, error: "" } }])
    work()
    t_eq(m.top.error, "Couldn't shuffle. The server answered with error 500.", "Unwatched + 500: an error")
    t_eq(m.top.result, invalid, "not an empty queue")
    t_sh_task({ libraryId: "lib", collectionType: "movies", genre: "", show: "unwatched" }, [{ key: "Filters=IsUnplayed", r: t_sh_ok([]) }])
    work()
    t_eq(m.top.error, "", "Unwatched + nothing: no error")
    t_eq(t_sh_ids(), "", "an empty queue (Nothing to shuffle here)")
    t_eq(m.asked.count(), 1, "Unwatched only")
end sub

sub t_sh_wrong_shape()
    t_sh_task({ libraryId: "lib", collectionType: "movies", genre: "", show: "watched" }, [{ key: "Filters=IsPlayed", r: { code: 200, json: { Nothing: true }, error: "" } }])
    work()
    t_ok(m.top.error <> "", "a 200 without Items is a failure")
    t_eq(m.top.result, invalid, "no queue")
end sub

sub t_sh_genre_shows_failure()
    t_sh_task({ libraryId: "lib", collectionType: "tvshows", genre: "Drama", show: "all" }, [{ key: "IncludeItemTypes=Series", r: t_sh_down() }])
    work()
    t_eq(m.asked.count(), 1, "the shows search only")
    t_eq(m.top.error, "Couldn't shuffle. The request timed out.", "an error")
end sub

sub t_sh_genre_partial()
    t_sh_task({ libraryId: "lib", collectionType: "tvshows", genre: "Drama", show: "all" }, [{ key: "IncludeItemTypes=Series", r: t_sh_ok(["s1", "s2"]) }, { key: "ParentId=s1", r: t_sh_down() }, { key: "ParentId=s2", r: t_sh_ok(["e1", "e2"]) }])
    work()
    t_eq(m.top.error, "", "one show answered: no error")
    t_eq(t_sh_ids(), "e1,e2", "its episodes")
end sub

sub t_sh_genre_all_fail()
    t_sh_task({ libraryId: "lib", collectionType: "tvshows", genre: "Drama", show: "all" }, [{ key: "IncludeItemTypes=Series", r: t_sh_ok(["s1", "s2"]) }, { key: "ParentId=s", r: { code: 503, json: invalid, error: "" } }])
    work()
    t_eq(m.asked.count(), 3, "no fallback to every episode after failures")
    t_eq(m.top.error, "Couldn't shuffle. The server answered with error 503.", "an error")
end sub

' (round 2) one show answers with nothing, the other fails: no usable episode and a failure = the failure (Show
' All doesn't widen to watched titles, Unwatched doesn't say "Nothing to shuffle here"); a retry that answers plays
sub t_sh_genre_empty_failed(show as string)
    answers = [{ key: "IncludeItemTypes=Series", r: t_sh_ok(["s1", "s2"]) }, { key: "ParentId=s1", r: t_sh_ok([]) }, { key: "ParentId=s2", r: t_sh_down() }]
    t_sh_task({ libraryId: "lib", collectionType: "tvshows", genre: "Drama", show: show }, answers)
    work()
    t_eq(m.asked.count(), 3, show + ": the shows and their two searches only, no wider search")
    t_eq(m.top.result, invalid, show + ": no queue (not an empty pool, not watched titles)")
    t_eq(m.top.error, "Couldn't shuffle. The request timed out.", show + ": the failure")
    ' (Shuffle pressed again, the server answers now)
    t_sh_task({ libraryId: "lib", collectionType: "tvshows", genre: "Drama", show: show }, [{ key: "IncludeItemTypes=Series", r: t_sh_ok(["s1", "s2"]) }, { key: "ParentId=s1", r: t_sh_ok([]) }, { key: "ParentId=s2", r: t_sh_ok(["e3", "e4"]) }])
    work()
    t_eq(m.top.error, "", show + ", retry: no error")
    t_eq(t_sh_ids(), "e3,e4", show + ", retry: the episodes play")
end sub

' Candidates found: played even though another show failed (and one answered with nothing)
sub t_sh_genre_partial_empty()
    t_sh_task({ libraryId: "lib", collectionType: "tvshows", genre: "Drama", show: "unwatched" }, [{ key: "IncludeItemTypes=Series", r: t_sh_ok(["s1", "s2", "s3"]) }, { key: "ParentId=s1", r: t_sh_ok([]) }, { key: "ParentId=s2", r: t_sh_down() }, { key: "ParentId=s3", r: t_sh_ok(["e5"]) }])
    work()
    t_eq(m.top.error, "", "no error")
    t_eq(t_sh_ids(), "e5", "the episode found")
end sub

sub t_sh_library_error()
    t_sh_page()
    onShuffleError(t_sh_ev("Couldn't shuffle. The request timed out."))
    t_eq(m.shuffleTask, invalid, "Shuffle can run again")
    t_eq(GetGlobalAA().shInfo.text, "120 movies", "the line back (not the failure, not Nothing to shuffle)")
    toast = GetGlobalAA().shScene.toast
    t_ok(toast <> invalid, "a notice")
    if toast <> invalid then t_eq(toast.text, "Couldn't shuffle. The request timed out. Press Shuffle to try again.", "with the way to retry")
end sub

sub t_sh_library_empty()
    t_sh_page()
    onShuffle(t_sh_ev({ queue: [] }))
    t_eq(GetGlobalAA().shInfo.text, "Nothing to shuffle here.", "an empty pool says so")
    t_eq(GetGlobalAA().shScene.toast, invalid, "no failure notice")
end sub

' (round 4) The probe: Show All, the unwatched search answers an unrated episode, its series-rating lookup fails:
' the retry error, no second (wider) search, no watched episode; a healthy retry plays the unwatched one
sub t_sh_rating_fails()
    q = { libraryId: "lib", collectionType: "tvshows", genre: "", show: "all" }
    answers = [{ key: "Filters=IsUnplayed", r: t_sh_eps(["u1:s9:"]) }, { key: "IncludeItemTypes=Episode", r: t_sh_eps(["w1:s8:TV-PG"]) }]
    for each bad in t_sh_failures()
        t_sh_limited(q, answers, bad)
        work()
        what = "lookup " + bad.code.toStr() + ": "
        t_eq(m.lookups.count(), 1, what + "the series rating asked")
        t_eq(m.asked.count(), 1, what + "no second, wider search")
        t_eq(m.top.result, invalid, what + "no queue (no watched episode)")
        t_eq(m.top.error, "Couldn't shuffle. " + Api_describeFailure(bad), what + "the retry error")
    end for
    t_sh_limited(q, answers, { code: 200, json: { Items: [{ Id: "s9", OfficialRating: "TV-PG" }] }, error: "" })
    work()
    t_eq(m.top.error, "", "retry: no error")
    t_eq(m.asked.count(), 1, "retry: the unwatched search only")
    t_eq(t_sh_ids(), "u1", "retry: the unwatched episode")
end sub

' Unwatched: the same failure is an error, not "Nothing to shuffle here"
sub t_sh_rating_fails_unwatched()
    t_sh_limited({ libraryId: "lib", collectionType: "tvshows", genre: "", show: "unwatched" }, [{ key: "Filters=IsUnplayed", r: t_sh_eps(["u1:s9:"]) }], { code: 503, json: invalid, error: "" })
    work()
    t_eq(m.top.error, "Couldn't shuffle. The server answered with error 503.", "an error")
    t_eq(m.top.result, invalid, "not an empty queue")
end sub

' One eligible (its own rating) and one unresolved (lookup failed): the eligible one plays, no error, no wider search
sub t_sh_rating_partial()
    t_sh_limited({ libraryId: "lib", collectionType: "tvshows", genre: "", show: "all" }, [{ key: "Filters=IsUnplayed", r: t_sh_eps(["u1:s1:TV-PG", "u2:s2:"]) }, { key: "IncludeItemTypes=Episode", r: t_sh_eps(["w1:s8:TV-PG"]) }], { code: -1, json: invalid, error: "The request couldn't be started." })
    work()
    t_eq(m.lookups.count(), 1, "the series rating asked")
    t_eq(m.top.error, "", "no error")
    t_eq(m.asked.count(), 1, "no wider search")
    t_eq(t_sh_ids(), "u1", "the eligible episode (not the unresolved one)")
end sub

' Genre: one show's episodes unresolved (lookup failed), another show's eligible: those play
sub t_sh_rating_genre_partial()
    t_sh_limited({ libraryId: "lib", collectionType: "tvshows", genre: "Drama", show: "all" }, [{ key: "IncludeItemTypes=Series", r: t_sh_ok(["s1", "s2"]) }, { key: "ParentId=s1", r: t_sh_eps(["a1:s1:"]) }, { key: "ParentId=s2", r: t_sh_eps(["b1:s2:TV-14"]) }], { code: 500, json: invalid, error: "" })
    work()
    t_eq(m.top.error, "", "no error")
    t_eq(m.asked.count(), 3, "no wider search")
    t_eq(t_sh_ids(), "b1", "the other show's episode")
    ' every show unresolved: the failure
    t_sh_limited({ libraryId: "lib", collectionType: "tvshows", genre: "Drama", show: "all" }, [{ key: "IncludeItemTypes=Series", r: t_sh_ok(["s1"]) }, { key: "ParentId=s1", r: t_sh_eps(["a1:s1:"]) }], { code: 500, json: invalid, error: "" })
    work()
    t_eq(m.top.error, "Couldn't shuffle. The server answered with error 500.", "only unresolved: the error")
    t_eq(m.asked.count(), 2, "only unresolved: no wider search")
end sub

' The lookup answered and nothing is eligible (above the limit / not visible): a real empty pool, widened as before
sub t_sh_rating_empty_widens()
    q = { libraryId: "lib", collectionType: "tvshows", genre: "", show: "all" }
    answers = [{ key: "Filters=IsUnplayed", r: t_sh_eps(["u1:s9:"]) }, { key: "IncludeItemTypes=Episode", r: t_sh_eps(["w1:s8:TV-PG"]) }]
    for each good in [{ code: 200, json: { Items: [{ Id: "s9", OfficialRating: "TV-MA" }] }, error: "" }, { code: 200, json: { Items: [] }, error: "" }]
        t_sh_limited(q, answers, good)
        work()
        what = "answered with " + good.json.Items.count().toStr() + " series: "
        t_eq(m.top.error, "", what + "no error")
        t_eq(m.asked.count(), 2, what + "then everything")
        t_eq(t_sh_ids(), "w1", what + "the watched episode")
    end for
end sub
