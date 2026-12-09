' (v1.11) Where Subtitles (Bazarr) opens: a title's ⋯ More (source/DetailsHead.bs), only for a film or an
' episode and only when Bazarr is set up (the player's Subtitles menu: tests/scripts/v111-bazarr.test.js)

function bze_ids(entries as object) as string
    ids = []
    for each e in entries
        ids.push(e.id)
    end for
    return Util_join(ids, ",")
end function

sub test_more_entry_when_set_up()
    film = DetailsHead_moreEntries({ itemType: "Movie", isFav: false, played: false, isAdmin: false, collections: 0, versions: 1, bazarr: true })
    t_eq(bze_ids(film), "addcoll,addlist,fav,watched,info,quality,bazarr", "a film: after Quality")
    t_eq(film[6], { icon: "captions", id: "bazarr", label: "Subtitles (Bazarr)" }, "its row")
    ep = DetailsHead_moreEntries({ itemType: "Episode", hasSeries: true, hasSeason: true, seasonLabel: "Season 2", bazarr: true })
    t_ok(bze_ids(ep).instr("quality,bazarr,series,season") >= 0, "an episode: " + bze_ids(ep))
    adm = DetailsHead_moreEntries({ itemType: "Movie", isAdmin: true, collections: 1, versions: 2, bazarr: true })
    t_eq(bze_ids(adm), "addcoll,addlist,fav,watched,info,version,quality,bazarr,gocoll,refresh,activity", "with the admin entries")
end sub

sub test_more_entry_not_set_up_or_other_kinds()
    t_ok(bze_ids(DetailsHead_moreEntries({ itemType: "Movie", bazarr: false })).instr("bazarr") < 0, "not set up: none")
    t_ok(bze_ids(DetailsHead_moreEntries({ itemType: "Movie" })).instr("bazarr") < 0, "no flag: none")
    for each kind in ["Series", "Season", "BoxSet", "Person", "MusicVideo", "Trailer"]
        t_ok(bze_ids(DetailsHead_moreEntries({ itemType: kind, bazarr: true })).instr("bazarr") < 0, kind + ": none")
    end for
end sub

sub test_configured_gate()
    t_ok(not Bazarr_isConfigured(), "nothing saved: not set up")
    Bazarr_saveConfig({ url: "https://bz.example.com", user: "", pass: "pw" })
    t_ok(not Bazarr_isConfigured(), "no user: not set up")
    Bazarr_saveConfig({ url: "https://bz.example.com", user: "liviu", pass: "" })
    t_ok(Bazarr_isConfigured(), "address and user: set up")
    t_ok(Bazarr_lookupOf({ Type: "Movie", Name: "Arrival" }) <> invalid, "the player's row for a film")
    t_ok(Bazarr_lookupOf({ Type: "TvChannel", Name: "News" }) = invalid, "not for a channel")
    t_ok(Bazarr_lookupOf(invalid) = invalid, "nor before the item's info came")
end sub
