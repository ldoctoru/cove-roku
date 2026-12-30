' (review19 PR7) The player overlay in the monochrome look (PlayerLook): the title block's meta line, the white
' scrubber (played part, buffer, chapter ticks, knob), the time row, the row of round buttons and the Up Next card

sub test_geometry()
    g = PlayerLook_geometry()
    t_eq(g.inset, 88, "88 px side inset")
    t_eq(g.width, 1744, "the scrubber spans the inset")
    t_eq(g.inset + g.width, 1832, "right edge at 1920 - 88")
    t_eq(g.barH, 8, "8 px track at rest")
    t_eq(g.btn, 76, "76 px round buttons")
    t_eq(g.rowY + g.btn, 1010, "the row ends 70 px above the bottom")
    t_ok(g.timesY >= g.barY + g.barFocusH \ 2 + 8, "the times sit under the (focused) bar")
    t_ok(g.timesY + g.timesH <= g.rowY, "the times end above the row")
    t_eq(g.titleY, 60, "title 60 px from the top")
    t_ok(g.metaY >= g.titleY + g.titleH, "meta line under the title")
end sub

sub test_barX_bounds()
    t_eq(PlayerLook_barX(0, 100), 0, "start")
    t_eq(PlayerLook_barX(50, 100), 872, "half way")
    t_eq(PlayerLook_barX(100, 100), 1744, "end")
    t_eq(PlayerLook_barX(150, 100), 1744, "past the end clamps")
    t_eq(PlayerLook_barX(-5, 100), 0, "before the start clamps")
    t_eq(PlayerLook_barX(30, 0), 0, "no duration: nothing played")
    t_eq(PlayerLook_barX(30, -1), 0, "a negative duration: nothing played")
end sub

sub test_bufferX()
    t_eq(PlayerLook_bufferX(60, 50, 100), 1046, "buffered to 60 s")
    t_eq(PlayerLook_bufferX(40, 50, 100), 0, "behind the position: none")
    t_eq(PlayerLook_bufferX(50, 50, 100), 0, "at the position: none")
    t_eq(PlayerLook_bufferX(500, 50, 100), 1744, "past the end clamps")
    t_eq(PlayerLook_bufferX(60, 50, 0), 0, "no duration: none")
    t_eq(PlayerLook_bufferX(-1, 0, 100), 0, "unknown buffer: none")
end sub

' (round 1) The Video node's downloadedSegment (Roku docs: Status 0 = success, SegType 0 mux / 1 audio / 2 video /
' 3 captions, SegStart in seconds from the start of the video, SegDuration in milliseconds, typed as a string)
sub test_downloadedRange()
    r = PlayerLook_downloadedRange({ Status: 0, SegType: 2, SegStart: 120.5, SegDuration: 6000 })
    t_eq(r.start, 120.5, "a video segment's start (s)")
    t_eq(r.end, 126.5, "its end: the start plus the duration in ms / 1000")
    t_eq(PlayerLook_downloadedRange({ Status: 0, SegType: 0, SegStart: 90, SegDuration: 4000 }).end, 94.0, "a mux segment counts")
    t_eq(PlayerLook_downloadedRange({ Status: 0, SegType: 2, SegStart: 10, SegDuration: "6006" }).end, 16.006, "the duration as text (its documented type)")
    t_eq(PlayerLook_downloadedRange({ status: 0, segtype: 2, segstart: 30, segduration: 2000 }).end, 32.0, "keys in any case")
    t_eq(PlayerLook_downloadedRange({ Status: 1, SegType: 2, SegStart: 120, SegDuration: 6000 }), invalid, "a failed download: unknown")
    t_eq(PlayerLook_downloadedRange({ SegType: 2, SegStart: 120, SegDuration: 6000 }), invalid, "no status: unknown")
    t_eq(PlayerLook_downloadedRange({ Status: 0, SegType: 1, SegStart: 120, SegDuration: 6000 }), invalid, "an audio segment: no picture")
    t_eq(PlayerLook_downloadedRange({ Status: 0, SegType: 3, SegStart: 120, SegDuration: 6000 }), invalid, "captions neither")
    t_eq(PlayerLook_downloadedRange({ Status: 0, SegStart: 120, SegDuration: 6000 }), invalid, "no kind: unknown")
    t_eq(PlayerLook_downloadedRange({ Status: 0, SegType: 2, SegDuration: 6000 }), invalid, "no start")
    t_eq(PlayerLook_downloadedRange({ Status: 0, SegType: 2, SegStart: 120 }), invalid, "no duration")
    t_eq(PlayerLook_downloadedRange({ Status: 0, SegType: 2, SegStart: 120, SegDuration: 0 }), invalid, "a zero duration")
    t_eq(PlayerLook_downloadedRange({ Status: 0, SegType: 2, SegStart: -4, SegDuration: 6000 }), invalid, "a negative start")
    t_eq(PlayerLook_downloadedRange({ Status: 0, SegType: 2, SegStart: 120, SegDuration: "x" }), invalid, "a duration that is no number")
    t_eq(PlayerLook_downloadedRange(invalid), invalid, "no segment info")
    t_eq(PlayerLook_downloadedRange({}), invalid, "an empty one")
end sub

' (round 1) The buffer grows only from where its owner (the stream, the jump) starts, segment after segment
sub test_bufferGrow()
    t_eq(PlayerLook_bufferGrow(-1, 100, { start: 98, end: 104 }), 104.0, "the first segment covers the start")
    t_eq(PlayerLook_bufferGrow(-1, 100, { start: 100.5, end: 106 }), 106.0, "or begins just after it")
    t_eq(PlayerLook_bufferGrow(-1, 100, { start: 140, end: 146 }), -1.0, "a segment far ahead of the start: not this owner's")
    t_eq(PlayerLook_bufferGrow(-1, 100, { start: 20, end: 26 }), -1.0, "one before the start (the old position): not either")
    t_eq(PlayerLook_bufferGrow(104, 100, { start: 104, end: 110 }), 110.0, "the next segment")
    t_eq(PlayerLook_bufferGrow(110, 100, { start: 98, end: 104 }), 110.0, "a segment again (another bitrate): no shrink")
    t_eq(PlayerLook_bufferGrow(110, 100, { start: 150, end: 156 }), 110.0, "a gap: not contiguous")
    t_eq(PlayerLook_bufferGrow(110, 100, invalid), 110.0, "unknown: unchanged")
end sub

sub test_segmented()
    t_ok(PlayerLook_segmented("hls"), "HLS has segments")
    t_ok(PlayerLook_segmented("DASH"), "DASH too")
    t_ok(not PlayerLook_segmented("mkv"), "Direct Play of a file: none")
    t_ok(not PlayerLook_segmented("mp4"), "nor an MP4")
    t_ok(not PlayerLook_segmented(""), "unknown")
end sub

sub test_chapterTicks_boundaries()
    t_eq(PlayerLook_chapterTicks([0, 25, 50, 75], 100), [435, 871, 1307], "chapter starts in the bar, 3 px centred; none at 0")
    t_eq(PlayerLook_chapterTicks([0.5, 1, 99, 99.5], 100), [], "within 1 s of either end: none")
    t_eq(PlayerLook_chapterTicks([0.2, 1.5], 2), [], "a 2 s title: nothing between its ends")
    t_eq(PlayerLook_chapterTicks([1.1], 1000), [], "a start whose tick would touch the bar's left end: none")
    t_eq(PlayerLook_chapterTicks([50], 0), [], "no duration: none")
    t_eq(PlayerLook_chapterTicks([150, -3], 100), [], "outside the title: none")
    t_eq(PlayerLook_chapterTicks([], 100), [], "no chapters")
    t_eq(PlayerLook_chapterTicks(invalid, 100), [], "chapters missing")
end sub

sub test_chapterTicks_duplicates_and_order()
    t_eq(PlayerLook_chapterTicks([50, 50, 25], 100), [435, 871], "duplicates once, in order")
    t_eq(PlayerLook_chapterTicks([50, 50.1, 50.15], 100), [871], "starts closer than 4 px: one tick")
    t_eq(PlayerLook_chapterTicks([75, 25, "x", invalid], 100), [435, 1307], "unsorted and non-numbers")
end sub

sub test_knobRect()
    k = PlayerLook_knobRect(100, false)
    t_eq(k.size, 28, "28 px knob at rest")
    t_eq(k.x, 86, "centred on the played edge")
    t_eq(k.y, -14, "centred on the bar")
    t_eq(k.haloSize, 38, "5 px halo around it")
    t_eq(k.haloX, 81, "halo centred too")
    f = PlayerLook_knobRect(100, true)
    t_eq(f.size, 36, "36 px with the focus")
    t_eq(f.x, 82, "still centred")
    t_ok(f.haloOpacity > k.haloOpacity, "a stronger halo with the focus")
end sub

sub test_remainingText()
    mn = Chr(8722)
    t_eq(PlayerLook_remainingText(2472, 7680), mn + "1:26:48", "negative remaining, the minus sign")
    t_eq(PlayerLook_remainingText(7680, 7680), mn + "0:00", "at the end")
    t_eq(PlayerLook_remainingText(8000, 7680), mn + "0:00", "past the end")
    t_eq(PlayerLook_remainingText(10, 0), "", "no duration")
end sub

sub test_timesRight()
    mn = Chr(8722)
    t_eq(PlayerLook_timesRight(mn + "39:22", "Ends at 10:41 PM"), "Ends at 10:41 PM  ·  " + mn + "39:22", "Ends at, then the time left")
    t_eq(PlayerLook_timesRight(mn + "39:22", ""), mn + "39:22", "no clock")
    t_eq(PlayerLook_timesRight("", "Ends at 10:41 PM"), "", "no duration: nothing")
end sub

sub test_metaLine()
    t_eq(PlayerLook_metaLine({ episode: "", year: "2025", rating: "", resolution: "4K", range: "Dolby Vision", method: "Direct play" }), "2025 · 4K · Dolby Vision · Direct play", "a film")
    t_eq(PlayerLook_metaLine({ episode: "S2:E3  ·  The Long Table", year: "2024", rating: "TV-14", resolution: "1080p", range: "", method: "" }), "S2:E3  ·  The Long Table · 2024 · TV-14 · 1080p", "an episode")
    t_eq(PlayerLook_metaLine({}), "", "nothing known yet")
    t_eq(PlayerLook_metaLine({ year: 2019 }), "2019", "a number year")
end sub

sub test_rowXs()
    r = PlayerLook_rowXs(5, 9)
    t_eq(r.ctl, [88, 184, 280, 376, 472], "controls 20 px apart from the inset")
    t_eq(r.ctlEnd, 548, "after the last control")
    t_eq(r.tools[0], 988, "tools end at the right inset")
    t_eq(r.tools[8] + 76, 1832, "the last tool on the right edge")
    t_eq(r.toolsX, 988, "the tool block's left")
    t_ok(r.captionW >= 300, "room for the caption between them")
    t_eq(r.captionX, 572, "caption 24 px after the controls")
    e = PlayerLook_rowXs(3, 0)
    t_eq(e.tools, [], "no tools")
    t_eq(e.toolsX, 1832, "no tool block")
end sub

sub test_cardLook_episode_vs_collection()
    t_eq(PlayerLook_cardLook(true, false), "episode", "the next episode: the new card")
    t_eq(PlayerLook_cardLook(false, true), "legacy", "a collection's next film: the legacy card")
    t_eq(PlayerLook_cardLook(true, true), "legacy", "a collection wins")
    t_eq(PlayerLook_cardLook(false, false), "legacy", "a film from a Shuffle queue: the legacy card")
end sub

sub test_upNextText()
    n = { Name: "The Long Table", IndexNumber: 3, ParentIndexNumber: 2, SeriesName: "Iron Orchard", RunTimeTicks: 28200000000 }
    u = PlayerLook_upNextText(n)
    t_eq(u.series, "Iron Orchard", "series beside the still")
    t_eq(u.title, "3. The Long Table", "number and name")
    t_eq(u.meta, "S2 · E3 · 47 min", "season, episode, runtime")
    b = PlayerLook_upNextText({ Name: "Pilot" })
    t_eq(b.title, "Pilot", "no number")
    t_eq(b.meta, "", "nothing else known")
    t_eq(b.series, "", "no series")
    c = PlayerLook_upNextText({ IndexNumber: 4 })
    t_eq(c.title, "Episode 4", "no name")
    t_eq(PlayerLook_upNextText(invalid).title, "", "nothing")
end sub

sub test_upNextHead()
    t_eq(PlayerLook_upNextHead(8), "Next episode · 8 s", "the countdown in the head")
    t_eq(PlayerLook_upNextHead(0), "Next episode", "no countdown")
end sub

sub test_upNextLayout()
    u = PlayerLook_upNextLayout()
    t_ok(u.x + u.w <= 1824 and u.y >= 54, "overscan inset")
    t_ok(u.y + u.h <= 1080 - 108 - 204, "two caption lines clear")
    t_ok(u.w * u.h < 450 * 460, "less area than old card")
    t_eq(u.artW * 9, u.artH * 16, "16:9")
    t_ok(u.textX + u.textW <= u.w - u.pad and u.textX > u.pad + u.artW, "bounded text column")
    t_eq(u.playW + 12 + u.altW, u.w - 2 * u.pad, "one action row")
    t_ok(u.btnY + u.btnH <= u.warningY and u.warningY + 30 <= u.h, "warning clear of actions")
    longName = String(180, "x")
    t_eq(PlayerLook_upNextText({ Name: longName }).title, longName, "label clips without losing speech text")
    t_eq(PlayerLook_upNextText({ Name: " " }).title, "Next episode", "blank name")
end sub

sub test_panelLook()
    p = PlayerLook_panel()
    t_eq(p.uri, "pkg:/images/ui/white_r18.9.png", "the r18 panel, tinted")
    t_eq(p.border, "pkg:/images/ui/card_border_r18.9.png", "hairline border")
    t_eq(p.mask, "pkg:/images/ui/mask_r18_charcoal.9.png", "the still mask in the card colour")
    t_eq(p.card, "0x1C1C1CFF", "an opaque card the mask matches")
end sub

sub test_titleFacts_incomplete_items()
    e = { year: "", rating: "", resolution: "", range: "" }
    t_eq(PlayerLook_titleFacts(invalid, ""), e, "no details")
    t_eq(PlayerLook_titleFacts("not json", ""), e, "not an object")
    t_eq(PlayerLook_titleFacts({ MediaSources: "x" }, ""), e, "sources not a list")
    t_eq(PlayerLook_titleFacts({ MediaSources: [invalid, "s"] }, "s1"), e, "junk sources")
    junk = { ProductionYear: 2025, MediaSources: [{ Id: "s1", MediaStreams: [invalid, 3, { Type: "Video", Width: "3840", Height: 2160 }] }] }
    t_eq(PlayerLook_titleFacts(junk, "s1"), { year: "2025", rating: "", resolution: "4K", range: "" }, "junk streams skipped")
    two = { OfficialRating: "PG", MediaSources: [{ Id: "a", MediaStreams: [{ Type: "Video", Width: 1280, Height: 720 }] }, { Id: "b", MediaStreams: [{ Type: "Video", Width: 3840, Height: 2160, VideoRangeType: "HDR10" }] }] }
    t_eq(PlayerLook_titleFacts(two, "b"), { year: "", rating: "PG", resolution: "4K", range: "HDR10" }, "the version playing")
    t_eq(PlayerLook_titleFacts(two, "").resolution, "720p", "no version chosen: the first")
    t_eq(PlayerLook_titleFacts({ MediaSources: [{ Id: "a", MediaStreams: "x" }] }, "a").resolution, "", "streams not a list")
end sub

sub test_bifFile_per_load()
    t_eq(PlayerLook_bifFile("i1", 7), "tmp:/cove-i1-7.bif", "item and load generation")
    t_ok(PlayerLook_bifFile("i1", 7) <> PlayerLook_bifFile("i1", 8), "the same title loaded again gets its own file")
end sub

sub test_thumbAnswerFits()
    t_ok(PlayerLook_thumbAnswerFits({ itemId: "i1", gen: 7, sourceId: "s1" }, "i1", 7, "s1"), "this load's answer")
    t_ok(not PlayerLook_thumbAnswerFits({ itemId: "i1", gen: 6, sourceId: "s1" }, "i1", 7, "s1"), "the same title's earlier load")
    t_ok(not PlayerLook_thumbAnswerFits({ itemId: "i0", gen: 7, sourceId: "s1" }, "i1", 7, "s1"), "another title")
    t_ok(not PlayerLook_thumbAnswerFits({ itemId: "i1", gen: 7, sourceId: "s0" }, "i1", 7, "s1"), "(round 1) another version of the title")
    t_ok(not PlayerLook_thumbAnswerFits({ itemId: "i1", sourceId: "s1" }, "i1", 7, "s1"), "no generation: never")
    t_ok(not PlayerLook_thumbAnswerFits(invalid, "i1", 7, "s1"), "no tag")
end sub

' (round 1) A reply belongs to the visit of the title that asked: the same item and the same visit generation
sub test_ownedAnswer()
    boxed = createObject("roInt")
    boxed.setInt(3)
    t_ok(PlayerLook_ownedAnswer({ itemId: "a", gen: boxed }, "a", 3), "boxed visit number")
    t_ok(not PlayerLook_ownedAnswer({ itemId: "a", gen: boxed }, "a", 4), "stale boxed visit")
    t_ok(PlayerLook_ownedAnswer({ itemId: "a", gen: 3 }, "a", 3), "this visit's reply")
    t_ok(not PlayerLook_ownedAnswer({ itemId: "a", gen: 1 }, "a", 3), "the same title's earlier visit (A, B, A)")
    t_ok(not PlayerLook_ownedAnswer({ itemId: "b", gen: 3 }, "a", 3), "another title")
    t_ok(not PlayerLook_ownedAnswer({ itemId: "a" }, "a", 3), "no generation: never")
    t_ok(not PlayerLook_ownedAnswer({ itemId: "a", gen: "3" }, "a", 3), "a generation that is no number")
    t_ok(not PlayerLook_ownedAnswer(invalid, "a", 3), "no tag")
end sub

sub test_transport_bounds_and_time()
    g = PlayerLook_geometry()
    for each n in [3, 5]
        for tools = 0 to 10
            r = PlayerLook_rowXs(n, tools)
            t_ok(r.captionW >= 280 and r.captionX + r.captionW <= r.toolsX - 24, "conditional tools clear caption")
        end for
    end for
    t_ok(g.timesY >= g.barY + g.knobFocus \ 2 + g.halo, "time clears focused halo")
    t_eq(PlayerLook_timePair(65, 0), "1:05", "unknown total")
    t_eq(PlayerLook_timePair(65, 3601), "1:05 / 1:00:01", "known total")
    t_ok(PlayerLook_previewTop(260) + 236 + 204 <= 820, "two caption lines clear picture")
    t_eq(PlayerLook_previewTop(0), g.previewY, "no captions")
    t_eq(PlayerLook_previewX(88), 88, "left edge")
    t_eq(PlayerLook_previewX(1832), 1496, "right edge")
end sub

sub test_player_track_facts()
    t = Tracks_fromItem({ MediaStreams: [{ Type: "Subtitle", Index: 3, Language: "ron", IsExternal: true, Codec: "subrip", DisplayTitle: String(100, "W") }, { Type: "Audio", Index: 2, Language: "eng", Codec: "ac3", Channels: 6, DisplayTitle: "Commentary" }] })
    s = PlayerLook_trackText(t.subs[0])
    t_ok(s.startsWith("Romanian · External SRT") and s.len() <= 38, "sidecar facts survive overflow")
    t_eq(PlayerLook_trackText(t.audio[0]), "English · AC3 · 6 ch · Commentary", "actual channel count")
    t_eq(PlayerLook_trackText({ index: 4 }), "Track 4", "missing metadata")
end sub

' (PLAYER-006) A film with one text and one picture subtitle, and this video stream
function t_imageSubTracks(video as object) as object
    video.Type = "Video"
    return Tracks_fromItem({ MediaSources: [{ Id: "s1", MediaStreams: [
        video,
        { Type: "Subtitle", Index: 2, Language: "eng", Codec: "subrip", DisplayTitle: "English (SUBRIP)" },
        { Type: "Subtitle", Index: 3, Language: "eng", Codec: "PGSSUB", DisplayTitle: "English (PGSSUB)" }
    ] }] })
end function

sub t_imageSubCase(video as object, hint as string, note as string, name as string)
    t = t_imageSubTracks(video)
    t_eq(PlayerLook_trackText(t.subs[1], "Converts video"), "English · PGSSUB · Converts video · (…", name + ": the player's row")
    t_eq(Tracks_convertHint(t, t.subs[1]), hint, name + ": the player's hint")
    t_eq(Tracks_subMenuLabel(t, t.subs[1]), "English (PGSSUB)  (" + note + ")", name + ": the details row")
    t_eq(PlayerLook_trackText(t.subs[0], "Converts video"), "English · SRT · (SUBRIP)", name + ": a text track's row")
    t_eq(Tracks_convertHint(t, t.subs[0]), "", name + ": a text track has no hint")
    t_eq(Tracks_subMenuLabel(t, t.subs[0]), "English (SUBRIP)", name + ": a text track's details row")
end sub

sub test_image_subtitle_says_it_converts()
    plain = "The server converts the video"
    lower = "Converts the video and lowers picture quality"
    t_imageSubCase({ Width: 1920, Height: 1080, VideoRange: "SDR" }, plain, "converts the video", "SDR 1080p")
    t_imageSubCase({ Width: 1920, Height: 1080, VideoRangeType: "HDR10" }, lower, "converts, lower quality", "HDR 1080p")
    t_imageSubCase({ Width: 3840, Height: 1600, VideoRange: "SDR" }, lower, "converts, lower quality", "SDR 4K")
    t_imageSubCase({ Width: 3840, Height: 2160, VideoRangeType: "DOVI" }, lower, "converts, lower quality", "Dolby Vision 4K")
    t_imageSubCase({}, plain, "converts the video", "unknown video")
    t = t_imageSubTracks({ Width: 3840, Height: 2160 })
    t_eq(t.subs[1].label, "English (PGSSUB)  (burned in)", "the track's own label (its identity) stays")
    t_eq(PlayerLook_trackText(t.subs[1]), "English · PGSSUB · Burned in · (PGSSU…", "Playback info stays")
end sub
