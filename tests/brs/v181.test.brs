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

' ---- L-5: the SRT / WebVTT parser
function t_v181_text(lines as object) as string
    return lines.join(chr(10))
end function

sub test_v181_parse_blank_line_inside_cue()
    cues = Subs_parseSrt(t_v181_text(["1", "00:00:01,000 --> 00:00:03,000", "First part", "", "Second part", "", "2", "00:00:04,000 --> 00:00:05,000", "Next", ""]))
    t_eq(cues.count(), 2, "two cues")
    t_eq(cues[0].t, "First part" + chr(10) + "Second part", "the text after the blank line is kept as a new line")
    t_eq(cues[1].t, "Next", "the next cue is whole, its number dropped")
    cues = Subs_parseSrt(t_v181_text(["1", "00:00:01,000 --> 00:00:03,000", "A", "", "", "B", "", "", ""]))
    t_eq(cues[0].t, "A" + chr(10) + "B", "several blank lines, and trailing blanks trimmed")
end sub

sub test_v181_parse_arrow_in_text()
    cues = Subs_parseSrt(t_v181_text(["1", "00:00:01,000 --> 00:00:03,000", "Go --> there", "and back <--", "", "2", "00:00:04,000 --> 00:00:05,000", "-->", ""]))
    t_eq(cues.count(), 2, "a text line with --> is not a timing line")
    t_eq(cues[0].t, "Go --> there" + chr(10) + "and back <--", "kept as text")
    t_eq(cues[0].e, 3, "the times of the real timing line")
    t_eq(cues[1].t, "-->", "a bare arrow line is text too")
    cues = Subs_parseSrt(t_v181_text(["1", "Lyric --> 00:00:09,000", "00:00:01,000 --> 00:00:02,000", "Real", ""]))
    t_eq(cues.count(), 1, "a line with a time only after the arrow starts no cue")
    t_eq(cues[0].s, 1, "the valid timing line is used")
end sub

sub test_v181_parse_crlf_bom()
    crlf = chr(13) + chr(10)
    text = chr(65279) + "1" + crlf + "00:00:01,000 --> 00:00:02,000" + crlf + "One" + crlf + crlf + "Two" + crlf + crlf + "2" + crlf + "00:00:03,000 --> 00:00:04,000" + crlf + "Three" + crlf
    cues = Subs_parseSrt(text)
    t_eq(cues.count(), 2, "CRLF and BOM: two cues")
    t_eq(cues[0].t, "One" + chr(10) + "Two", "blank line in a CRLF file kept as a line break")
    t_eq(cues[1].t, "Three", "second")
    cues = Subs_parseSrt(chr(65279) + "00:00:01,000 --> 00:00:02,000" + crlf + "No number" + crlf)
    t_eq(cues.count(), 1, "BOM right before a timing line")
    t_eq(cues[0].s, 1, "its start read")
end sub

sub test_v181_parse_vtt_blocks()
    text = t_v181_text(["WEBVTT", "", "STYLE", "::cue { color: yellow }", "", "NOTE a comment", "over two lines", "", "intro", "00:01.000 --> 00:02.500 align:start position:10%", "Hello", "", "NOTE between cues", "", "00:00:03.000 --> 00:00:04.000", "World", "", "id-2", "00:00:05.000 --> 00:00:06.000", "Last line", ""])
    cues = Subs_parseSrt(text)
    t_eq(cues.count(), 3, "three cues")
    t_eq(cues[0].s, 1, "mm:ss.ttt start")
    t_eq(cues[0].e, 2.5, "end, cue settings ignored")
    t_eq(cues[0].t, "Hello", "the NOTE block after it is not text")
    t_eq(cues[1].t, "World", "the next identifier is not text")
    t_eq(cues[2].t, "Last line", "third")
end sub

sub test_v181_parse_identifier_rules()
    ' a number that is the last text line, with the next cue's number after a blank line: only the index goes
    cues = Subs_parseSrt(t_v181_text(["1", "00:00:01,000 --> 00:00:02,000", "Room", "101", "", "2", "00:00:03,000 --> 00:00:04,000", "Two"]))
    t_eq(cues[0].t, "Room" + chr(10) + "101", "a number inside the text stays")
    t_ok(Subs_isTiming("00:00:01,000 --> 00:00:02,000", 13), "timing line")
    t_ok(not Subs_isTiming("I said --> no", 7), "text with an arrow")
    t_ok(Subs_isStamp("01:02.500"), "mm:ss.ttt")
    t_ok(not Subs_isStamp("1:2a"), "letters")
    t_ok(not Subs_isStamp("1500"), "no colon")
    t_ok(Subs_isVttBlock("NOTE"), "NOTE")
    t_ok(Subs_isVttBlock("NOTE this"), "NOTE text")
    t_ok(not Subs_isVttBlock("NOTEBOOK"), "a word starting with NOTE")
end sub
