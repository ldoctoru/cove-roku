' v1.9.1 (review 12): subtitle sync diagnostics and the steadier subtitle clock

' ---- 1: diagnostics helpers
sub test_v191_throttle()
    t_ok(SubSync_isDue(-1, 0, 10000), "never logged: due")
    t_ok(not SubSync_isDue(1000, 5000, 10000), "4 s after: held back")
    t_ok(SubSync_isDue(1000, 11000, 10000), "10 s after: due")
    t_ok(SubSync_isDue(1000, 1000, 0), "no gap: always due")
end sub

sub test_v191_formats()
    t_eq(SubSync_signedMs(312), "+312", "positive ms")
    t_eq(SubSync_signedMs(-40), "-40", "negative ms")
    t_eq(SubSync_signedMs(0), "+0", "zero")
    t_eq(SubSync_secText(1234.567), "1234.57", "two decimals")
    t_eq(SubSync_secText(-0.5), "-0.50", "negative")
    t_eq(SubSync_secText(0.004), "0.00", "rounds to zero without a sign")
    t_eq(SubSync_secText(9999.995), "10000.00", "carries")
    t_eq(SubSync_signedSec(3.24), "+3.24", "signed seconds")
    t_eq(SubSync_signedSec(-2.5), "-2.50", "signed negative")
    t_eq(SubSync_rateText(1.0), "1.000", "rate 1")
    t_eq(SubSync_rateText(0.9876), "0.988", "rate rounded")
end sub

sub test_v191_subclockJump()
    t_eq(SubSync_jumpMsOf(100.0, 100.312), 312, "report ahead of the clock")
    t_eq(SubSync_jumpMsOf(100.5, 100.0), -500, "report behind")
    t_eq(SubSync_jumpLine(1234.1, 1234.41, 0), "Cove: subclock jump +310 ms (est 1234.10 rep 1234.41)", "the line")
    t_ok(SubSync_jumpLine(10, 12, 3).instr("+3 more") > 0, "held-back count")
end sub

sub test_v191_tickLate()
    t_eq(SubSync_tickLateMs(100, 100), 0, "on time")
    t_eq(SubSync_tickLateMs(90, 100), 0, "early")
    t_eq(SubSync_tickLateMs(612, 100), 512, "late by 512 ms")
    t_eq(SubSync_tickLateMs(0, 100), 0, "first tick")
end sub

sub test_v191_rate()
    t_eq(SubSync_rateOf(60.0, 60000), 1.0, "normal")
    t_eq(SubSync_rateOf(1.0, 0), 0, "no wall time")
    t_ok(not SubSync_rateOff(1.02, 1.0), "2 % off: fine")
    t_ok(SubSync_rateOff(0.96, 1.0), "4 % slow: off")
    t_ok(SubSync_rateOff(1.04, 1.0), "4 % fast: off")
    t_ok(not SubSync_rateOff(1.5, 1.5), "at 1.5x speed: fine")
    t_ok(SubSync_rateOff(1.0, 1.5), "1.0 at 1.5x speed: off")
    t_eq(SubSync_rateLine(1.0, 60, 1.0, ""), "Cove: position rate 1.000 over 60 s (speed 1)", "the line")
    av = SubSync_avPart(100.0, { video: 99.95, audio: 99.9 })
    t_eq(av, "Cove: av position 100.00 video 99.95 audio 99.90", "av part")
    t_eq(SubSync_avPart(5, invalid), "Cove: av position 5.00 video n/a audio n/a", "no positionInfo")
    t_eq(SubSync_avPart(5, { video: "x" }), "Cove: av position 5.00 video n/a audio n/a", "not a number")
    t_ok(SubSync_rateLine(1.0, 60, 1.0, av).instr("| Cove: av position") > 0, "av on the minute line")
end sub

sub test_v191_posJump()
    t_eq(SubSync_posJumpSec(100.0, -1, 200.0, 1000, 1.0, 2.0), 0, "no previous report")
    t_eq(SubSync_posJumpSec(100.0, 0, 100.5, 500, 1.0, 2.0), 0, "a normal report")
    d = SubSync_posJumpSec(100.0, 0, 103.5, 500, 1.0, 2.0)
    t_ok(d > 2.9 and d < 3.1, "3 s forward")
    d = SubSync_posJumpSec(100.0, 0, 97.0, 500, 1.0, 2.0)
    t_ok(d < -3.4 and d > -3.6, "3.5 s back")
    t_eq(SubSync_posJumpSec(100.0, 0, 101.0, 500, 2.0, 2.0), 0, "at 2x speed")
end sub

sub test_v191_landedAndCue()
    t_eq(SubSync_landedLine(600.0, 598.76), "Cove: seek landed -1240 ms from target (target 600.00 pos 598.76)", "seek landed")
    t_eq(SubSync_cueLine(412, 1234.56, 1234.4, 1234.52), "Cove: cue 412 shown at clock 1234.56 / video 1234.40 (start 1234.52)", "cue line")
    t_ok(SubSync_cueDue(10.0, 10.1, -1, 0, 120000, 2000), "first one")
    t_ok(not SubSync_cueDue(10.0, 10.1, 0, 60000, 120000, 2000), "routine: held for 2 min")
    t_ok(SubSync_cueDue(10.0, 10.1, 0, 120000, 120000, 2000), "routine after 2 min")
    t_ok(SubSync_cueDue(10.0, 10.4, 0, 3000, 120000, 2000), "300 ms apart: at once")
    t_ok(not SubSync_cueDue(10.0, 10.4, 0, 1000, 120000, 2000), "but not twice in 2 s")
end sub

sub test_v191_playlistAndSegments()
    t_eq(SubSync_playlistKind("DirectPlay", "mkv"), "direct", "direct")
    t_eq(SubSync_playlistKind("DirectStream", "hls"), "hls copy", "copy")
    t_eq(SubSync_playlistKind("Transcode", "hls"), "hls transcode", "transcode")
    t_eq(SubSync_playlistKind("Transcode", ""), "hls transcode", "no format")
    t_eq(SubSync_segServerStart("http://x/hls1/main/5.ts?api_key=k&runtimeTicks=300000000&actualSegmentLengthTicks=60000000"), 30.0, "Jellyfin runtimeTicks")
    t_eq(SubSync_segServerStart("http://x/hls1/main/5.ts?RunTimeTicks=0"), 0.0, "at 0, any case")
    t_eq(SubSync_segServerStart("http://x/videos/1/hls1/main/5.ts?api_key=k"), -1.0, "Emby: none")
    t_eq(SubSync_segServerStart("http://x/5.ts?runtimeTicks=abc"), -1.0, "not a number")
    t_eq(SubSync_segLine(5, 30.0, -1, 21.5), "Cove: hls segment 5 start 30.00 server n/a pos 21.50", "segment line")
    t_ok(SubSync_segWorth(30, -1, 0), "first after a start")
    t_ok(not SubSync_segWorth(30, -1, 2), "Emby later: none")
    t_ok(not SubSync_segWorth(30, 30.2, 5), "within 0.5 s")
    t_ok(SubSync_segWorth(30, 29.0, 5), "1 s apart")
end sub

' ---- 2: SC-3 clock guards
sub test_v191_acceptReport()
    t_ok(SubSync_acceptReport(50.0, false, 600.0, 0, false), "no jump pending: every report")
    t_ok(not SubSync_acceptReport(50.0, true, 600.0, 400, false), "the old position right after a seek: ignored")
    t_ok(SubSync_acceptReport(599.0, true, 600.0, 400, false), "within 2 s of the target")
    t_ok(SubSync_acceptReport(50.0, true, 600.0, 400, true), "after playing: taken")
    t_ok(SubSync_acceptReport(50.0, true, 600.0, 3000, false), "after 3 s: taken")
end sub

sub test_v191_anchorFor()
    t_eq(SubSync_anchorFor("paused", 100.4, 100.0, false, 0), 100.4, "paused: the interpolated clock, not the stale report")
    t_eq(SubSync_anchorFor("buffering", 100.4, 100.0, false, 0), 100.4, "buffering: the same")
    t_eq(SubSync_anchorFor("buffering", 50.7, 50.0, true, 600.0), 600.0, "buffering after a seek: the target")
    t_eq(SubSync_anchorFor("playing", 50.7, 50.0, true, 600.0), 600.0, "playing with the old report: the target")
    t_eq(SubSync_anchorFor("playing", 600.1, 598.8, true, 600.0), 598.8, "playing near the target: the report")
    t_eq(SubSync_anchorFor("playing", 100.4, 100.0, false, 0), 100.0, "playing, no jump: the report")
end sub

' ---- 3: SC-2 the clock's cap follows the 0.5 s report interval
sub test_v191_clockCapHalfSecond()
    t_eq(Subs_clockAt(100.0, 0.3, 1.0, true, 0.5), 100.3, "between reports: anchor + elapsed")
    t_eq(Subs_clockAt(100.0, 2.0, 1.0, true, 0.5), 100.75, "a missed report: capped at 1.5 x 0.5 s")
    t_eq(Subs_clockAt(100.0, 2.0, 1.0, false, 0.5), 100.0, "paused: the anchor")
end sub

' ---- 5: SL-3 / SL-4 external subtitle identity, a title's session copies
sub test_v191_trackSigFile()
    a = { language: "ro", label: "Romanian - SRT  ·  External", external: true }
    t_eq(Tracks_trackSig(a), "ro|Romanian - SRT  ·  External|1", "no file known: as before")
    b = { language: "ro", label: "Romanian - SRT  ·  External", external: true, file: "ep.ro.srt", modified: "" }
    c = { language: "ro", label: "Romanian - SRT  ·  External", external: true, file: "ep.ro.1.srt", modified: "" }
    t_ok(Tracks_trackSig(b) <> Tracks_trackSig(c), "two Romanian files: two identities")
    d = { language: "ro", label: "Romanian - SRT  ·  External", external: true, file: "ep.ro.srt", modified: "2026-12-03T10:00:00Z" }
    t_ok(Tracks_trackSig(b) <> Tracks_trackSig(d), "the same file with a new date: another identity")
    t_eq(Tracks_addedTracks([b], [b, c]).count(), 1, "the second file counts as added")
    t_eq(Tracks_fileNameOf("/media/tv/Show/S01E01.ro.srt"), "S01E01.ro.srt", "unix path")
    t_eq(Tracks_fileNameOf("C:\x\a.srt"), "a.srt", "windows path")
    t_eq(Tracks_fileNameOf(""), "", "none")
    item = { Id: "i1", MediaSources: [{ Id: "s1", MediaStreams: [{ Type: "Subtitle", Index: 3, Codec: "srt", Language: "ron", DisplayTitle: "Romanian", IsExternal: true, Path: "/m/ep.ro.srt" }, { Type: "Subtitle", Index: 4, Codec: "srt", Language: "eng", DisplayTitle: "English" }] }] }
    tr = Tracks_fromItem(item, "s1")
    t_eq(tr.subs[0].file, "ep.ro.srt", "external: the file name kept")
    t_eq(Util_field(tr.subs[1], "file"), invalid, "embedded: none")
end sub

sub test_v191_subKeysOfItem()
    keys = ["i1_s1_3_abc", "i1_s1_4", "i10_s1_3", "i2_s1_3"]
    got = Playback_subKeysOfItem(keys, "i1")
    t_eq(got.count(), 2, "only this title's keys")
    t_eq(got[0], "i1_s1_3_abc", "first")
    t_eq(Playback_subKeysOfItem(invalid, "i1").count(), 0, "no cache")
    t_eq(Playback_subKeysOfItem(keys, "").count(), 0, "no item")
end sub

' ---- 6: SL-1 long cues, SL-2 hh:mm:ss:mmm
sub test_v191_srtColonMs()
    t_eq(Subs_srtTime("00:01:02:500"), 62.5, "colon before the milliseconds")
    t_eq(Subs_srtTime("01:00:00:050"), 3600.05, "an hour")
    t_eq(Subs_srtTime("00:01:02,500"), 62.5, "the usual comma still")
    cues = Subs_parseSrt("1" + chr(10) + "00:00:01:000 --> 00:00:02:500" + chr(10) + "Hello" + chr(10))
    t_eq(cues.count(), 1, "the file parses")
    t_eq(cues[0].e, 2.5, "its end")
end sub

sub test_v191_longCue()
    cues = [{ s: 0.0, e: 120.0, t: "SIGN" }, { s: 90.0, e: 92.0, t: "Talk" }, { s: 95.0, e: 96.0, t: "More" }]
    ends = Subs_maxEnds(cues)
    t_eq(ends[2], 120.0, "the running latest end")
    t_eq(Subs_lookbackFirst(ends, 1, 91.0), 0, "at 91 s the 2-minute sign is still looked at")
    t_eq(Subs_lookbackFirst(ends, 2, 125.0), 2, "after its end: not any more")
    short = [{ s: 0.0, e: 2.0, t: "a" }, { s: 3.0, e: 4.0, t: "b" }, { s: 5.0, e: 6.0, t: "c" }]
    t_eq(Subs_lookbackFirst(Subs_maxEnds(short), 2, 5.5), 2, "short cues: no walk back")
end sub
