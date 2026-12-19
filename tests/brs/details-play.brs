sub Main()
    t_begin("details-play")
    ep = { Id: "six", Type: "Episode", SeriesName: "Show", ParentIndexNumber: 1, IndexNumber: 6, Name: "Six", UserData: {} }
    t_case("series_ok_plays_s1e6")
    t_pressPlay({ item: { Id: "show", Type: "Series" }, nextUp: ep }, "Play S1:E6", "six", 0)
    t_case("episode_ok_resumes")
    ep.UserData.PlaybackPositionTicks = 900000000
    ep.RunTimeTicks = 18000000000
    t_pressPlay({ item: ep }, "Resume", "six", 90)
    t_case("movie_ok_plays")
    t_pressPlay({ item: { Id: "film", Type: "Movie", UserData: {} } }, "Play", "film", 0)
    t_case("series_ok_resumes_s1e6")
    t_pressPlay({ item: { Id: "show", Type: "Series" }, nextUp: ep }, "Resume S1:E6", "six", 90)
    t_case("episode_ok_plays")
    ep.UserData = {}
    t_pressPlay({ item: ep }, "Play", "six", 0)
    t_case("movie_ok_resumes")
    film = { Id: "film", Type: "Movie", UserData: { PlaybackPositionTicks: 900000000 }, RunTimeTicks: 18000000000 }
    t_pressPlay({ item: film }, "Resume", "film", 90)
    t_case("series_play_key_plays_s1e6")
    t_pressPlay({ item: { Id: "show", Type: "Series" }, nextUp: ep }, "Play S1:E6", "six", 0, "play")
    t_case("confirm_season_return_to_play_and_start_s1e6")
    t_pressPlay({ item: { Id: "show", Type: "Series" }, nextUp: ep, confirmSeason: true }, "Play S1:E6", "six", 0)
    t_end()
end sub

sub t_pressPlay(a as object, label as string, id as string, start as integer, key = "OK" as string)
    page = createObject("roSGNode", "DetailsPlayPage")
    scene = createObject("roSGNode", "DetailsPlayScene")
    scene.callFunc("watch", page)
    t_eq(page.callFunc("prepare", a), label, "focused button")
    if a.confirmSeason = true
        for each stepKey in ["down", "OK", "up"]
            _brs_.triggerKeyEvent(stepKey, true)
            _brs_.triggerKeyEvent(stepKey, false)
        end for
        t_ok(scene.findNode("testPlayer") = invalid, "season confirmation does not play")
    end if
    _brs_.triggerKeyEvent(key, true)
    _brs_.triggerKeyEvent(key, false)
    t_ok(page.play <> invalid, "play request emitted")
    if page.play = invalid then return
    player = scene.findNode("testPlayer")
    t_ok(player <> invalid, "scene opened player")
    if player = invalid then return
    t_eq(player.item.id, id, "playable item")
    t_eq(player.item.start, start, "start seconds")
end sub
