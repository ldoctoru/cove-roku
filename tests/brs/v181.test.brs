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

' ---- T-4: progress reports carry the audio and subtitle tracks
function t_v181_session() as object
    return { itemId: "i1", mediaSourceId: "ms1", playSessionId: "ps1", method: "DirectPlay" }
end function

sub test_v181_reportBody_tracks()
    b = ParseJson(Playback_reportBody(t_v181_session(), 62.5, false, 1, 4))
    t_eq(b.AudioStreamIndex, 1, "audio index")
    t_eq(b.SubtitleStreamIndex, 4, "subtitle index")
    t_eq(b.ItemId, "i1", "item kept")
    t_eq(b.PlayMethod, "DirectPlay", "method kept")
    t_eq(b.PositionTicks, 620000000&, "position in ticks")
    t_ok(b.IsPaused = false, "not paused")
    raw = Playback_reportBody(t_v181_session(), 0, true, 1, 4)
    t_ok(raw.instr(chr(34) + "AudioStreamIndex" + chr(34)) >= 0, "key case kept: AudioStreamIndex")
    t_ok(raw.instr(chr(34) + "SubtitleStreamIndex" + chr(34)) >= 0, "key case kept: SubtitleStreamIndex")
end sub

sub test_v181_reportBody_off_and_unknown()
    b = ParseJson(Playback_reportBody(t_v181_session(), 10, false, 2, -1))
    t_eq(b.SubtitleStreamIndex, -1, "subtitles off: -1")
    b = ParseJson(Playback_reportBody(t_v181_session(), 10, false, -1, -5))
    t_ok(b.AudioStreamIndex = invalid, "no audio track known: left out")
    t_eq(b.SubtitleStreamIndex, -1, "any negative subtitle: -1")
    b = ParseJson(Playback_reportBody(t_v181_session(), 10, false))
    t_eq(b.SubtitleStreamIndex, -1, "old callers: subtitles off")
    t_ok(b.AudioStreamIndex = invalid, "old callers: no audio")
    t_eq(b.MediaSourceId, "ms1", "source kept")
end sub

' ---- L-2: one automatic retry of the whole track after a network failure
sub test_v181_subRetryWhole()
    t_ok(Playback_subRetryWhole(-1, false, false), "network failure: try again in 5 s")
    t_ok(not Playback_subRetryWhole(-1, true, false), "the long wait ran out: no second wait")
    t_ok(not Playback_subRetryWhole(-1, false, true), "already tried once: the toast")
    t_ok(not Playback_subRetryWhole(500, false, false), "a server error: no automatic retry")
    t_ok(not Playback_subRetryWhole(200, false, false), "an answer without cues: no automatic retry")
end sub

sub test_v181_keep_allows_menu_retry()
    ' the keep step (the first part stays) is the one the Subtitles menu retries from
    t_eq(Playback_cueStep(-1, 0, false, true), "keep", "whole failed with cues shown: keep")
    t_eq(Playback_cueStep(-1, 0, false, false), "failed", "nothing shown: failed")
end sub
