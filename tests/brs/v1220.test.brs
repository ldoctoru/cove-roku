' v1.22.0 hardening: the behaviour of the pure namespaces (the component-level fixes are in tests/scripts/v1220-fixes.test.js)

sub test_noAddToPlaylist()
    ' (v1.22.0 B3) Opening a playlist says "later update", so no title offers adding to one
    for each ty in ["Movie", "Episode", "Series", "BoxSet", "MusicAlbum", "Photo"]
        for each e in DetailsHead_moreEntries({ itemType: ty, isAdmin: true, collections: 1, versions: 2 })
            t_ok(e.id <> "addlist" and e.label <> "Add to Playlist", ty + ": no Add to Playlist")
        end for
    end for
end sub

sub test_headerButtonsByType()
    ' (v1.22.0 B1) A type Cove can't play (QuickPlay.playKind = "") has no Play, From Beginning or Trailer, even
    ' when started, with a target and trailers; the round buttons stay
    for each ty in ["MusicAlbum", "Photo", "PhotoAlbum", "Book", "Audio", "MusicArtist", "Playlist", ""]
        t_eq(Util_join(DetailsHead_headerButtonIds(ty, true, true, 2), ","), "watched,fav,more", "'" + ty + "': only the round buttons")
        t_eq(Util_join(DetailsHead_headerButtonIds(ty, false, false, 0, true), ","), "watched,fav,more", "'" + ty + "': no Play placeholder either")
    end for
    for each ty in ["Video", "MusicVideo", "Trailer"]
        t_eq(Util_join(DetailsHead_headerButtonIds(ty, true, true, 1), ","), "play,restart,trailer,watched,fav,more", ty + ": as a film")
    end for
end sub

sub test_recentlyAddedTypes()
    ' (v1.22.0 B1) Recently Added asks for playable / browsable types only, on both routes, whatever the other parts
    p = HomeLayout_recentPaths("u1", "&IsPlayed=false", "Fields=X")
    types = "IncludeItemTypes=Movie,Series,Episode,Video,MusicVideo,BoxSet"
    t_eq(p.emby, "/Users/u1/Items/Latest?Limit=20&" + types + "&IsPlayed=false&Fields=X", "Emby route")
    t_eq(p.jellyfin, "/Items/Latest?userId=u1&Limit=20&" + types + "&IsPlayed=false&Fields=X", "Jellyfin route")
    for each route in [p.emby, p.jellyfin]
        for each bad in ["MusicAlbum", "Audio", "Photo", "Book", "Playlist"]
            t_ok(route.instr(bad) < 0, "no " + bad + " in " + route)
        end for
    end for
    t_eq(HomeLayout_recentPaths("u1", "", "F").emby, "/Users/u1/Items/Latest?Limit=20&" + types + "&F", "nothing hidden: no gap")
end sub

sub test_resetKeepsServersButClearsBazarr()
    Util_writeText("servers", "[{""id"":""abc""}]")
    Util_writeText("active", "abc")
    Bazarr_saveConfig({ url: "https://bz.example.com", user: "liviu", pass: "pw" })
    Prefs_resetAll()
    t_eq(Util_readText("servers"), "[{""id"":""abc""}]", "servers kept")
    t_eq(Util_readText("active"), "abc", "the active server kept")
    t_eq(Bazarr_config().pass, "", "Bazarr password gone")
    t_eq(Util_readText("bazarr"), "", "and its registry key")
end sub
