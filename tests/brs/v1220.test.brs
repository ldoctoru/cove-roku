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
