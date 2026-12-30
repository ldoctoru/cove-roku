' PlayerLook: the seek preview's frame files (PLAYER-012) and the track list check (PLAYER-026)
sub test_thumbTouch()
    files = {}
    for i = 1 to 3
        t_eq(PlayerLook_thumbTouch(files, "f" + i.toStr(), 3).count(), 0, "room for " + i.toStr())
    end for
    t_eq(PlayerLook_thumbTouch(files, "f1", 3).count(), 0, "looked at again: nothing goes")
    out = PlayerLook_thumbTouch(files, "f4", 3)
    t_eq(out.count(), 1, "one too many")
    t_eq(out[0], "f2", "the one not looked at longest")
    t_eq(files.count(), 3, "forgotten too")
    t_ok(files.doesExist("f1"), "f1 kept")
end sub

sub test_streamsCheckDue()
    t_eq(PlayerLook_streamsCheckDue("start", 5000, true), false, "just read")
    t_eq(PlayerLook_streamsCheckDue("start", 60000, true), true, "a minute old")
    t_eq(PlayerLook_streamsCheckDue("start", -1, true), true, "age unknown")
    t_eq(PlayerLook_streamsCheckDue("start", 5000, false), true, "no tracks in it")
    t_eq(PlayerLook_streamsCheckDue("menu", 5000, true), true, "the menu always asks")
end sub
