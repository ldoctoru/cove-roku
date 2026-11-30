' v1.8.1 subtitle leftovers: pure helpers (L-3 reuse on restart, T-4 report tracks, L-2 retry, L-5 parser)

' ---- L-3: a restart keeps the same track's cues or its download on the way
sub test_v181_subReuse_same_key()
    t_eq(Playback_subReuse("k1", "k1", true, false, false, false), "loaded", "cues shown: reused, no request")
    t_eq(Playback_subReuse("k1", "k1", true, true, false, true), "loaded", "first part shown, whole coming: reused")
    t_eq(Playback_subReuse("k1", "k1", false, true, false, false), "in flight", "first part on its way")
    t_eq(Playback_subReuse("k1", "k1", false, false, false, true), "in flight", "whole on its way after Off and On")
    t_eq(Playback_subReuse("k1", "k1", false, false, true, false), "", "failed: loaded again")
    t_eq(Playback_subReuse("k1", "k1", false, false, false, false), "", "nothing loaded: load it")
end sub

sub test_v181_subReuse_other_key()
    t_eq(Playback_subReuse("k2", "k1", true, true, false, true), "", "another track or title: loaded anew")
    t_eq(Playback_subReuse("", "", true, false, false, false), "", "no key")
end sub

sub test_v181_subAnswerWanted()
    t_ok(Playback_subAnswerWanted(3, 3, "piece", "k1", "k2"), "current load: wanted")
    t_ok(Playback_subAnswerWanted(2, 3, "whole", "k1", "k1"), "whole of the same key after a restart: wanted")
    t_ok(not Playback_subAnswerWanted(2, 3, "piece", "k1", "k1"), "an old piece: dropped")
    t_ok(not Playback_subAnswerWanted(2, 3, "cache", "k1", "k1"), "an old cache read: dropped")
    t_ok(not Playback_subAnswerWanted(2, 3, "whole", "k1", "k2"), "another track's whole: dropped")
    t_ok(not Playback_subAnswerWanted(2, 3, "whole", "", ""), "no key: dropped")
end sub
