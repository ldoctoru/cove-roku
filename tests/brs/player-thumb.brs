' (review19 PR7) Late seek-thumbnail answers and the preview's picture, run by tests/scripts/player-look.test.js on the
' DEPLOYED PlayerScreen subs (player-thumb-page.brs): an answer of an earlier load of the same title (the same item
' started again) is dropped and never deletes the newer load's file; another title's is dropped; one after Back /
' a Home reset is dropped and its file deleted; this load's is used. Rapid scrubs show the newest frame only, and
' hiding lets the picture go. (round 1) The same title switched to another media source (a version pick or a server
' fallback): the old source's BIF frames / tiles go, its late answer is dropped; the same source keeps them.
sub Main()
    t_begin("player-thumb")
    t_case("same_title_started_again_earlier_answer_dropped")
    t_pt_same_id()
    t_case("another_titles_answer_dropped")
    t_pt_other_title()
    t_case("answer_after_back_or_home_reset_dropped")
    t_pt_after_close()
    t_case("rapid_scrubs_and_hide_show_only_the_newest_frame")
    t_pt_rapid_seek()
    t_case("same_title_version_switch_late_bif_of_the_old_version_dropped")
    t_pt_version_late_bif()
    t_case("same_title_version_switch_drops_loaded_bif")
    t_pt_version_loaded_bif()
    t_case("same_title_version_switch_jellyfin_tiles_follow_the_version")
    t_pt_version_tiles()
    t_case("same_version_restart_keeps_the_thumbnails")
    t_pt_same_version()
    t_case("failed_frame_write_is_not_marked_cached")
    t_pt_failed_write()
    t_case("frame_files_are_capped")
    t_pt_frame_cap()
    t_case("version_without_tiles")
    p = t_pt_page()
    p.callFunc("newTitle", "i1")
    tile = { Width: 320, Height: 180, TileWidth: 10, TileHeight: 10, ThumbnailCount: 500, Interval: 10000 }
    a = p.callFunc("stream", { server: "jellyfin", info: { Id: "i1", Trickplay: { sA: { "320": tile } } }, asked: "sA", source: "sA" })
    t_ok(a.tiles <> "", "A has tiles")
    b = p.callFunc("stream", { server: "jellyfin", asked: "sB", source: "sB" })
    t_eq(b.tiles, "", "no metadata for B")
    t_end()
end sub

' (round 1) Version A's BIF still downloading when the player switches to version B of the same title: its late answer
' is dropped (and its file deleted); B gets its own download
sub t_pt_version_late_bif()
    p = t_pt_page()
    p.callFunc("newTitle", "i1")
    a = p.callFunc("stream", { server: "emby", asked: "sA", source: "sA", start: true })
    t_ok(a.newTask, "version A's BIF download")
    b = p.callFunc("stream", { server: "emby", asked: "sB", source: "sB" })
    t_eq(b.kind, "unset", "version B: A's thumbnails no longer apply")
    t_ok(b.deferred, "B's BIF waits for its video")
    r = p.callFunc("deliver", { index: a.index, code: 200 })
    t_ok(r.kind <> "bif", "A's late answer: not used for B")
    t_ok(not r.exists, "its file deleted")
    b = p.callFunc("stream", { server: "emby", asked: "sB", source: "sB", start: true })
    t_ok(b.newTask, "B's own BIF download")
    t_ok(b.current <> a.current, "to its own file")
    r = p.callFunc("deliver", { index: b.index, code: 200 })
    t_ok(r.exists, "B's answer is used: read from its file, which stays")
    t_eq(r.thumbPath, b.current, "B's frames from B's file")
end sub

' (round 1) A's BIF loaded, then a fallback: asked for A again, but the server sent B; A's frames go, B's load
sub t_pt_version_loaded_bif()
    p = t_pt_page()
    p.callFunc("newTitle", "i1")
    a = p.callFunc("stream", { server: "emby", asked: "sA", source: "sA", start: true })
    r = p.callFunc("deliver", { index: a.index, code: 200 })
    t_ok(r.exists, "version A's answer used")
    t_eq(r.thumbPath, a.current, "version A's frames")
    b = p.callFunc("stream", { server: "emby", asked: "sA", source: "sB", start: true })
    t_ok(b.newTask, "the version actually sent (B) gets its own download")
    t_ok(b.kind <> "bif", "A's frames are not B's")
    t_eq(b.thumbPath, "", "none of A's frames left")
    t_ok(not p.callFunc("state", a.current).exists, "A's file deleted")
    r = p.callFunc("deliver", { index: a.index, code: 200 })
    t_ok(r.kind <> "bif", "A's answer again (late): still not used")
    t_ok(not r.exists, "and its file deleted again")
    r = p.callFunc("deliver", { index: b.index, code: 200 })
    t_ok(r.exists, "B's answer used")
end sub

' (round 1) Jellyfin: version A's tiles loaded, then version B of the same title (also a fallback B -> A)
sub t_pt_version_tiles()
    p = t_pt_page()
    p.callFunc("newTitle", "i1")
    tile = { Width: 320, Height: 180, TileWidth: 10, TileHeight: 10, ThumbnailCount: 500, Interval: 10000 }
    info = { Id: "i1", Trickplay: { sA: { "320": tile }, sB: { "320": tile } } }
    a = p.callFunc("stream", { server: "jellyfin", info: info, asked: "sA", source: "sA" })
    t_ok(Instr(1, a.tiles, "MediaSourceId=sA") > 0, "version A's tiles")
    b = p.callFunc("stream", { server: "jellyfin", asked: "sB", source: "sB" })
    t_ok(Instr(1, b.tiles, "MediaSourceId=sB") > 0, "version B: B's tiles, not A's")
    c = p.callFunc("stream", { server: "jellyfin", asked: "sB", source: "sA" })
    t_ok(Instr(1, c.tiles, "MediaSourceId=sA") > 0, "the server sent A instead: A's tiles")
end sub

' (round 1) A restart of the same version (audio, quality, a retry): the thumbnails stay, nothing is downloaded again
sub t_pt_same_version()
    p = t_pt_page()
    p.callFunc("newTitle", "i1")
    a = p.callFunc("stream", { server: "emby", asked: "sA", source: "sA", start: true })
    r = p.callFunc("deliver", { index: a.index, code: 200 })
    t_eq(r.kind, "bif", "version A's frames")
    b = p.callFunc("stream", { server: "emby", asked: "sA", source: "sA", start: true })
    t_ok(not b.newTask, "no new download")
    t_eq(b.thumbPath, a.current, "the same frames")
    t_ok(b.exists, "their file kept")
    p.callFunc("newTitle", "i1")
    tile = { Width: 320, Height: 180, TileWidth: 10, TileHeight: 10, ThumbnailCount: 500, Interval: 10000 }
    j = p.callFunc("stream", { server: "jellyfin", info: { Id: "i1", Trickplay: { sA: { "320": tile } } }, asked: "", source: "sA" })
    k = p.callFunc("stream", { server: "jellyfin", asked: "", source: "sA" })
    t_eq(k.tiles, j.tiles, "Jellyfin: the same tiles")
end sub

sub t_pt_same_id()
    p = t_pt_page()
    a = p.callFunc("load", { id: "i1" })
    b = p.callFunc("load", { id: "i1" })
    t_ok(a.path <> b.path, "the same title loaded again downloads to its own file")
    t_eq(p.callFunc("state", b.path).current, b.path, "the newer load owns the thumbnails")
    r = p.callFunc("deliver", { index: b.index, code: 200 })
    t_ok(r.exists, "this load's answer is read from its own file, which stays")
    r = p.callFunc("deliver", { index: a.index, code: 200 })
    t_ok(not r.exists, "the earlier load's late answer: its file deleted, nothing used")
    t_ok(p.callFunc("state", b.path).exists, "the newer load's file untouched")
    t_eq(r.thumbPath, b.path, "newer frames kept")
end sub

sub t_pt_other_title()
    p = t_pt_page()
    a = p.callFunc("load", { id: "e1" })
    b = p.callFunc("load", { id: "e2" })
    r = p.callFunc("deliver", { index: a.index, code: 200 })
    t_eq(r.kind, "none", "the previous episode's answer: no thumbnails")
    t_ok(not r.exists, "its file deleted")
    r = p.callFunc("deliver", { index: b.index, code: 200 })
    t_ok(r.exists, "this episode's file kept for its frames")
end sub

sub t_pt_after_close()
    p = t_pt_page()
    a = p.callFunc("load", { id: "i1" })
    p.callFunc("leave", invalid)
    r = p.callFunc("deliver", { index: a.index, code: 200 })
    t_ok(r.kind <> "bif", "after Back / a Home reset: not used")
    t_ok(not r.exists, "its file deleted")
end sub

sub t_pt_rapid_seek()
    p = t_pt_page()
    tiles = { kind: "tiles", url: "https://jf.example.com/Videos/i1/Trickplay/320/", query: ".jpg?ApiKey=x", interval: 10000, cols: 10, rows: 10, count: 500, width: 320, height: 180 }
    r = p.callFunc("seek", { at: 61.0, tiles: { kind: "none" } })
    t_ok(r.visible and not r.picture and r.clock = "1:01", "clock alone without thumbnails")
    r = p.callFunc("seek", { at: 30.0, tiles: tiles })
    t_ok(r.picture, "picture returns once available")
    t_ok(r.visible, "the preview shows while scrubbing")
    t_eq(r.uri, "https://jf.example.com/Videos/i1/Trickplay/320/0.jpg?ApiKey=x", "the first sheet")
    r = p.callFunc("seek", { at: 1500.0 })
    t_eq(r.uri, "https://jf.example.com/Videos/i1/Trickplay/320/1.jpg?ApiKey=x", "the next press: the newest sheet only")
    r = p.callFunc("seek", { at: -1.0 })
    t_ok(not r.visible, "hidden after the jump")
    t_eq(r.uri, "", "and its picture let go (a late load has nothing to land on)")
    p.callFunc("seek", { at: 40.0, tiles: tiles })
    p.callFunc("leave", invalid)
    r = p.callFunc("seek", { at: -1.0 })
    t_eq(r.uri, "", "Back / a Home reset lets it go too")
end sub

' One page for every case (findNode in the interpreter can reach into another instance)
function t_pt_page() as object
    if m.ptPage = invalid then m.ptPage = createObject("roSGNode", "PlayerThumbPage")
    return m.ptPage
end function

' (v1.22.0 B6) A frame whose file can't be written is not counted as cached: no broken picture, and the next look at it
' tries the write again
sub t_pt_failed_write()
    p = t_pt_page()
    p.callFunc("newTitle", "i1")
    a = p.callFunc("stream", { server: "emby", asked: "sA", source: "sA", start: true })
    p.callFunc("deliver", { index: a.index, code: 200 })
    p.callFunc("blockFrame", { i: 1, block: true })
    r = p.callFunc("seek", { at: 12.0 })
    t_eq(p.callFunc("cachedFrames", invalid), 0, "a failed write is not marked cached")
    t_ok(r.uri <> "tmp:/cove_th" + p.callFunc("state", a.current).gen.toStr() + "_1.jpg", "no picture from the file that was not written")
    p.callFunc("blockFrame", { i: 1, block: false })
    r = p.callFunc("seek", { at: 12.0 })
    t_eq(p.callFunc("cachedFrames", invalid), 1, "the retry writes it")
    t_ok(r.uri.instr("_1.jpg") > 0, "and shows it")
    p.callFunc("seek", { at: -1.0 })
end sub

' (PLAYER-012) A scrub over 100 frames leaves the newest 32 files; one looked at again stays, one evicted is written again
sub t_pt_frame_cap()
    p = t_pt_page()
    p.callFunc("newTitle", "i1")
    p.callFunc("longBif", 100)
    for i = 0 to 31
        p.callFunc("seek", { at: i * 10.0 })
    end for
    t_eq(p.callFunc("framesOnDisk", 100), 32, "all of the first 32")
    p.callFunc("seek", { at: 0.0 })
    p.callFunc("seek", { at: 320.0 })
    t_eq(p.callFunc("framesOnDisk", 1), 1, "the frame looked at again is kept")
    t_eq(p.callFunc("framesOnDisk", 2), 1, "the oldest one goes")
    for i = 33 to 99
        p.callFunc("seek", { at: i * 10.0 })
    end for
    t_eq(p.callFunc("framesOnDisk", 100), 32, "files left after 100 frames")
    t_eq(p.callFunc("cachedFrames", invalid), 32, "frames counted as cached")
    r = p.callFunc("seek", { at: 50.0 })
    t_ok(r.uri.instr("_5.jpg") > 0, "an evicted frame shows again")
    t_eq(p.callFunc("framesOnDisk", 6), 1, "from a new file")
    p.callFunc("leave", invalid)
    t_eq(p.callFunc("cachedFrames", invalid), 0, "none left after Back")
end sub
