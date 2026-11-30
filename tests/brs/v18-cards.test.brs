' v1.8 CARDS: Continue Watching / Next Up text under the picture (features.md #1, the Mac's HomeCardText)

sub v18c_clear()
    sec = createObject("roRegistrySection", "Cove")
    for each k in sec.getKeyList()
        sec.delete(k)
    end for
end sub

function v18c_ep(season as dynamic, episode as dynamic, name as dynamic, posSecs as integer, runMins as integer) as object
    it = { Type: "Episode", SeriesName: "Seinfeld", UserData: { Played: false, PlaybackPositionTicks: posSecs * 10000000& } }
    if season <> invalid then it.ParentIndexNumber = season
    if episode <> invalid then it.IndexNumber = episode
    if name <> invalid then it.Name = name
    if runMins > 0 then it.RunTimeTicks = runMins * 600000000&
    return it
end function

sub test_v18c_subline_episode()
    f = { isEpisode: true, season: "2", episode: "3", name: "The Trip (2)", timeLeft: "23m left", year: "1992", airLabel: "" }
    t_eq(Items_cardSubline(f), "S2:E3  ·  The Trip (2)  ·  23m left", "episode: S:E, name, time left")
    f.timeLeft = ""
    t_eq(Items_cardSubline(f), "S2:E3  ·  The Trip (2)", "episode not started: no left part, no year")
end sub

sub test_v18c_subline_film()
    t_eq(Items_cardSubline({ isEpisode: false, name: "Alien", timeLeft: "1h 12m left", year: "1979" }), "1h 12m left", "film with time left")
    t_eq(Items_cardSubline({ isEpisode: false, name: "Alien", timeLeft: "", year: "1979" }), "1979", "film, no time left: the year")
    t_eq(Items_cardSubline({ isEpisode: false, name: "Alien", timeLeft: "", year: "" }), "", "film, nothing: empty")
end sub

sub test_v18c_subline_upcoming()
    f = { isEpisode: true, season: "1", episode: "2", name: "Pilot Two", timeLeft: "", year: "", airLabel: "Tomorrow" }
    t_eq(Items_cardSubline(f), "Tomorrow  ·  S1:E2  ·  Pilot Two", "upcoming: air date first")
    f.name = ""
    t_eq(Items_cardSubline(f), "Tomorrow  ·  S1:E2", "upcoming, no name")
end sub

sub test_v18c_subline_missing_parts()
    t_eq(Items_cardSubline({ isEpisode: true, season: "4", episode: "2", name: "", timeLeft: "23m left" }), "S4:E2  ·  23m left", "missing name dropped")
    t_eq(Items_cardSubline({ isEpisode: true, season: "", episode: "7", name: "  Forks ", timeLeft: "" }), "E7  ·  Forks", "no season: E only, name trimmed")
    t_eq(Items_cardSubline({ isEpisode: true, season: "", episode: "", name: "Special", timeLeft: "12m left" }), "Special  ·  12m left", "no numbers")
    t_eq(Items_cardSubline({}), "", "nothing at all")
end sub

sub test_v18c_fieldsOf_item()
    ' 19 of 42 minutes watched: ring shows, 23m left
    it = v18c_ep(2, 3, "The Trip (2)", 1140, 42)
    t_eq(Items_cardSubline(Items_cardFieldsOf(it)), "S2:E3  ·  The Trip (2)  ·  23m left", "episode item in progress")
    ' Next Up: not started, no left part
    it = v18c_ep(2, 4, "The Pitch", 0, 22)
    t_eq(Items_cardSubline(Items_cardFieldsOf(it)), "S2:E4  ·  The Pitch", "next up, not started")
    ' 20 s in: below the Resume rule, no left part (the ring doesn't show either)
    it = v18c_ep(2, 4, "The Pitch", 20, 22)
    t_eq(Items_cardSubline(Items_cardFieldsOf(it)), "S2:E4  ·  The Pitch", "20 s in: no time left")
    film = { Type: "Movie", Name: "Alien", ProductionYear: 1979, RunTimeTicks: 117 * 600000000&, UserData: { PlaybackPositionTicks: 45 * 600000000& } }
    t_eq(Items_cardSubline(Items_cardFieldsOf(film)), "1h 12m left", "film in progress")
    film.UserData = { PlaybackPositionTicks: 0 }
    t_eq(Items_cardSubline(Items_cardFieldsOf(film)), "1979", "film not started: the year")
    film.Delete("UserData")
    t_eq(Items_cardSubline(Items_cardFieldsOf(film)), "1979", "no UserData: the year")
    t_eq(Items_cardSubline(Items_cardFieldsOf(v18c_ep(1, 2, "Name", 0, 0), "Tomorrow")), "Tomorrow  ·  S1:E2  ·  Name", "upcoming item")
end sub

sub test_v18c_setting_default_under()
    v18c_clear()
    t_eq(Prefs_cardTextUnder(), true, "default: Under Picture")
    Util_writeText("cardText", "on")
    t_eq(Prefs_cardTextUnder(), false, "On Picture")
    Util_writeText("cardText", "under")
    t_eq(Prefs_cardTextUnder(), true, "Under Picture")
    t_eq(PrefScope_isPersonal("cardText"), true, "personal key")
    v18c_clear()
end sub
