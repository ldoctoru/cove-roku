' v1.8 device-test fix round 1: pure helpers (card line fit, banner lift, Playback Info rows, admin lists)

' ---- 1. the grey card line keeps its time left; only the episode name is shortened
sub test_v18f_fitline_keeps_tail()
    parts = ["S7:E10", "The Luminous Fish Effect", "12m left"]
    full = "S7:E10  ·  The Luminous Fish Effect  ·  12m left"
    t_eq(Util_fitLine(parts, 1, "  ·  ", 100), full, "fits: unchanged")
    t_eq(Util_fitLine(parts, 1, "  ·  ", full.len()), full, "exactly fits: unchanged")
    out = Util_fitLine(parts, 1, "  ·  ", 40)
    t_ok(out.len() <= 40, "shortened to the budget: " + out)
    t_ok(out.right(len("  ·  12m left")) = "  ·  12m left", "time left kept: " + out)
    t_ok(out.left(len("S7:E10  ·  The")) = "S7:E10  ·  The", "S:E and the name's start kept: " + out)
    t_ok(out.instr("…") > 0, "the name ends in an ellipsis: " + out)
end sub

sub test_v18f_fitline_drops_name_without_room()
    parts = ["S7:E10", "The Luminous Fish Effect", "12m left"]
    t_eq(Util_fitLine(parts, 1, "  ·  ", 22), "S7:E10  ·  12m left", "no room for 3 letters: the name goes, the time stays")
end sub

sub test_v18f_fitline_word_cut()
    ' a cut right after 1-3 letters of a new word goes back to the space before it
    t_eq(Util_fitLine(["S1:E1", "Alpha Beta Gamma", "5m left"], 1, "  ·  ", 33), "S1:E1  ·  Alpha Beta…  ·  5m left", "cut at a word end")
    t_eq(Util_fitLine(["S1:E1", "Alpha Beta Gamma", "5m left"], 1, "  ·  ", 30), "S1:E1  ·  Alpha…  ·  5m left", "no ""Alpha B…"": back to the space")
end sub

sub test_v18f_fitline_no_shrink_part()
    t_eq(Util_fitLine(["1h 12m left"], -1, "  ·  ", 5), "1h 12m left", "nothing to shorten (films): the plain line")
    t_eq(Util_fitLine(["a", "b"], 5, "  ·  ", 2), "a  ·  b", "index out of range: the plain line")
end sub

sub test_v18f_subline_parts()
    sp = Items_cardSublineParts({ isEpisode: true, season: "7", episode: "10", name: "The Gum", timeLeft: "12m left" })
    t_eq(sp.nameAt, 1, "episode: name after S:E")
    t_eq(sp.parts.count(), 3, "three parts")
    sp = Items_cardSublineParts({ isEpisode: true, season: "1", episode: "2", name: "Pilot", airLabel: "Tomorrow" })
    t_eq(sp.nameAt, 2, "upcoming: name after the air label and S:E")
    sp = Items_cardSublineParts({ isEpisode: false, name: "Alien", timeLeft: "1h 12m left", year: "1979" })
    t_eq(sp.nameAt, -1, "film: no name in the grey line")
    t_eq(Util_join(sp.parts, "  ·  "), "1h 12m left", "film: time left")
    sp = Items_cardSublineParts({ isEpisode: true, season: "4", episode: "2", name: "", timeLeft: "23m left" })
    t_eq(sp.nameAt, -1, "no name: nothing to shorten")
end sub

' ---- 2. the banner block moves up when the first row has its text under the picture
sub test_v18f_hero_lift()
    t_eq(NavUtil_heroLift(true), 50, "Under Picture first row: 50 px up")
    t_eq(NavUtil_heroLift(false), 0, "On Picture: unchanged")
end sub

' ---- 3b. the Roku's declared ("Indicated") bitrate only when it isn't far below the real one
sub test_v18f_show_indicated()
    t_ok(not MediaInfo_showIndicated(128000, 7000000), "128 kbps next to a 7 Mbps segment: hidden")
    t_ok(MediaInfo_showIndicated(6500000, 7000000), "close to the segment: shown")
    t_ok(MediaInfo_showIndicated(1750000, 7000000), "exactly 25 %: shown")
    t_ok(not MediaInfo_showIndicated(1700000, 7000000), "below 25 %: hidden")
    t_ok(MediaInfo_showIndicated(128000, 0), "nothing to compare: shown")
    t_ok(not MediaInfo_showIndicated(0, 7000000), "no value: hidden")
    t_ok(not MediaInfo_showIndicated(invalid, invalid), "invalid: hidden")
end sub

' ---- 3c. "Why transcoding" names Cove's own MKV remux and its retry
sub test_v18f_why_converting()
    t_eq(MediaInfo_whyConverting("DirectPlayError", true, false), "Start MKV Files as a Stream (setting)", "remux by the setting is no error")
    t_eq(MediaInfo_whyConverting(["DirectPlayError"], false, true), "Playback error on this Roku (converted retry)", "the retry after a real error")
    t_eq(MediaInfo_whyConverting("DirectPlayError", false, false), "Direct play error", "neither: the server's word")
    t_eq(MediaInfo_whyConverting("DirectPlayError,AudioCodecNotSupported", true, false), "Start MKV Files as a Stream (setting), Audio codec not supported", "other reasons kept")
    t_eq(MediaInfo_whyConverting("VideoCodecNotSupported", false, false), "Video codec not supported", "plain reasons as before")
    t_eq(MediaInfo_whyConverting("", false, false), "", "none: empty")
end sub

' ---- 5c. admin lists show only whole rows
sub test_v18f_whole_rows_height()
    tops = [0, 60, 132, 204, 276]
    hs = [60, 72, 72, 72, 72]
    t_eq(Util_wholeRowsHeight(tops, hs, 0, 250), 204, "the 4th row would be cut: the view ends after the 3rd")
    t_eq(Util_wholeRowsHeight(tops, hs, 0, 400), 348, "all fit: the last row's bottom")
    t_eq(Util_wholeRowsHeight(tops, hs, 60, 150), 144, "scrolled: rows from the scroll position")
    t_eq(Util_wholeRowsHeight(tops, hs, 0, 40), 40, "no whole row fits: the full view")
    t_eq(Util_wholeRowsHeight([], [], 0, 700), 700, "empty: the full view")
end sub

' ---- 3c. an MKV remux with a burned-in subtitle asks only once for the video options (no "false,true")
sub test_v18f_remux_with_burn_query()
    srv = { url: "http://emby:8096", userId: "u1", type: "emby" }
    o = { audio: -1, defaultAudio: -1, sub: 3, burn: true, maxBitrate: 0, sourceId: "", remux: true }
    q = Playback_infoQuery(srv, false, o)
    t_eq(q.split("AllowVideoStreamCopy=").count() - 1, 1, "one AllowVideoStreamCopy: " + q)
    t_eq(q.split("EnableDirectStream=").count() - 1, 1, "one EnableDirectStream")
    t_ok(q.instr("AllowVideoStreamCopy=false") > 0, "burn-in: the video is encoded")
    o.burn = false
    o.sub = -1
    q = Playback_infoQuery(srv, false, o)
    t_ok(q.instr("AllowVideoStreamCopy=true") > 0, "remux alone: copied as before")
end sub
