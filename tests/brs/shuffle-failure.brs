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
    t_end()
end sub

' ---- the task around the extracted subs
sub t_sh_task(query as object, answers as object)
    m.top = { query: query, server: { id: "s1", url: "http://nas:8096", userId: "u1", type: "emby", token: "tok" }, result: invalid, error: "" }
    m.answers = answers
    m.asked = []
end sub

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
    m.shuffleTask = { id: "task" }
    m.top = { action: invalid, getScene: t_sh_scene, findNode: t_sh_find }
end sub

function t_sh_ev(data as dynamic) as object
    return { d: data, getData: function() as dynamic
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
