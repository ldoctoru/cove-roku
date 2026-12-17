' (review19 PR7) Late seek-thumbnail answers and the preview's picture, run by tests/scripts/player-look.test.js on the
' DEPLOYED PlayerScreen subs (player-thumb-page.brs): an answer of an earlier load of the same title (the same item
' started again) is dropped and never deletes the newer load's file; another title's is dropped; one after Back /
' a Home reset is dropped and its file deleted; this load's is used. Rapid scrubs show the newest frame only, and
' hiding lets the picture go.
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
    t_end()
end sub

' (the interpreter's BIF parse of this file gives no frames, so what shows is whose file an answer may touch: a
' dropped answer deletes its own file, the current load's file is never touched by another load's answer)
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
    t_eq(r.thumbPath, "", "no frames from the earlier load")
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
    r = p.callFunc("seek", { at: 30.0, tiles: tiles })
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
