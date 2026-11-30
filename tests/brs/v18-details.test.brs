' v1.8 DETAILS: Playback info title row (#19), About card key facts / file line / subtitles (#6),
' collection Resume rule (review8, Mac ccb51f6)

sub test_v18_titleLineFilm()
    t_eq(MediaInfo_titleLine({ Type: "Movie", Name: "Arrival", ProductionYear: 2016 }), "Arrival (2016)", "film with year")
    t_eq(MediaInfo_titleLine({ Type: "Movie", Name: "Arrival" }), "Arrival", "film without year")
    t_eq(MediaInfo_titleLine({ Type: "Video", Name: "Home clip", ProductionYear: 2020 }), "Home clip", "other video: the name")
    t_eq(MediaInfo_titleLine(invalid), "", "nothing known")
end sub

sub test_v18_titleLineEpisode()
    ep = { Type: "Episode", Name: "The Trip", SeriesName: "Seinfeld", ParentIndexNumber: 4, IndexNumber: 2, ProductionYear: 1992 }
    t_eq(MediaInfo_titleLine(ep), "Seinfeld  ·  S4:E2  ·  The Trip", "episode in the cards' format, no year")
    t_eq(MediaInfo_titleLine({ Type: "Episode", Name: "Pilot", SeriesName: "Show", ParentIndexNumber: 1 }), "Show  ·  S1  ·  Pilot", "no episode number")
    t_eq(MediaInfo_titleLine({ Type: "Episode", SeriesName: "Show", ParentIndexNumber: 1, IndexNumber: 3 }), "Show  ·  S1:E3", "no episode name")
    t_eq(MediaInfo_titleLine({ Type: "Episode", Name: "Special" }), "Special", "no series name, no numbers")
end sub

sub test_v18_resolution()
    t_eq(MediaInfo_resolutionText(3840, 2160), "4K", "4K")
    t_eq(MediaInfo_resolutionText(3840, 1600), "4K", "4K scope")
    t_eq(MediaInfo_resolutionText(1920, 800), "1080p", "1080p scope (width)")
    t_eq(MediaInfo_resolutionText(1280, 720), "720p", "720p")
    t_eq(MediaInfo_resolutionText(720, 576), "SD", "SD")
    t_eq(MediaInfo_resolutionText(invalid, invalid), "", "missing")
end sub

sub test_v18_rangeFact()
    t_eq(MediaInfo_rangeFact({ VideoRangeType: "DOVI", VideoRange: "HDR" }), "Dolby Vision", "Jellyfin DOVI")
    t_eq(MediaInfo_rangeFact({ VideoRange: "HDR", ExtendedVideoType: "DolbyVision" }), "Dolby Vision", "Emby Dolby Vision")
    t_eq(MediaInfo_rangeFact({ VideoRangeType: "HDR10Plus" }), "HDR10+", "HDR10+")
    t_eq(MediaInfo_rangeFact({ VideoRange: "HDR 10" }), "HDR10", "Emby HDR 10")
    t_eq(MediaInfo_rangeFact({ VideoRangeType: "HLG" }), "HLG", "HLG")
    t_eq(MediaInfo_rangeFact({ VideoRange: "HDR" }), "HDR", "plain HDR")
    t_eq(MediaInfo_rangeFact({ VideoRange: "SDR" }), "", "SDR: nothing")
    t_eq(MediaInfo_rangeFact({}), "", "missing")
end sub

sub test_v18_audioFact()
    t_eq(MediaInfo_audioFact({ Codec: "truehd", DisplayTitle: "English - Dolby TrueHD Atmos 7.1", ChannelLayout: "7.1" }), "Dolby Atmos 7.1", "Atmos")
    t_eq(MediaInfo_audioFact({ Codec: "dts", Profile: "DTS-HD MA", ChannelLayout: "5.1(side)" }), "DTS-HD MA 5.1", "DTS-HD MA, layout cut")
    t_eq(MediaInfo_audioFact({ Codec: "dts", Profile: "DTS:X", Channels: 8 }), "DTS:X 7.1", "DTS:X from channels")
    t_eq(MediaInfo_audioFact({ Codec: "aac", ChannelLayout: "stereo" }), "AAC 2.0", "AAC stereo")
    t_eq(MediaInfo_audioFact({ Codec: "eac3", Channels: 6 }), "Dolby Digital+ 5.1", "EAC3 from channels")
    t_eq(MediaInfo_audioFact({ Codec: "ac3" }), "Dolby Digital", "no channels")
    t_eq(MediaInfo_audioFact({ Codec: "pcm_s16le", Channels: 3 }), "PCM_S16LE 3 ch", "unknown codec")
    t_eq(MediaInfo_audioFact(invalid), "", "no track")
end sub

sub test_v18_runtimeAndSize()
    t_eq(MediaInfo_runtimeText(80400000000&), "2h 14m", "2h 14m")
    t_eq(MediaInfo_runtimeText(72000000000&), "2h", "whole hours")
    t_eq(MediaInfo_runtimeText(28800000000&), "48m", "minutes only")
    t_eq(MediaInfo_runtimeText(invalid), "", "missing")
    t_eq(MediaInfo_sizeShort(58200000000&), "58 GB", "58 GB")
    t_eq(MediaInfo_sizeShort(4210000000&), "4.2 GB", "4.2 GB")
    t_eq(MediaInfo_sizeShort(700000000), "700 MB", "700 MB")
    t_eq(MediaInfo_sizeShort(invalid), "", "missing")
end sub

sub test_v18_keyFacts()
    src = { Size: 58200000000&, Container: "mkv", MediaStreams: [
        { Type: "Video", Index: 0, Width: 3840, Height: 2160, VideoRangeType: "HDR10" },
        { Type: "Audio", Index: 1, Codec: "aac", ChannelLayout: "stereo" },
        { Type: "Audio", Index: 2, Codec: "truehd", Profile: "TrueHD + Atmos", ChannelLayout: "7.1", IsDefault: true },
        { Type: "Subtitle", Index: 3, Codec: "srt" }
    ] }
    t_eq(MediaInfo_keyFacts(src, { RunTimeTicks: 80400000000& }), "4K  ·  HDR10  ·  Dolby Atmos 7.1  ·  2h 14m  ·  58 GB", "every fact, default audio")
    sdr = { MediaStreams: [{ Type: "Video", Width: 1920, Height: 1080, VideoRange: "SDR" }], RunTimeTicks: 28800000000& }
    t_eq(MediaInfo_keyFacts(sdr, {}), "1080p  ·  48m", "SDR, no audio, no size, runtime from the source")
    t_eq(MediaInfo_keyFacts(invalid, invalid), "", "nothing")
end sub

sub test_v18_fileLineAndCollapse()
    t_eq(MediaInfo_fileLine({ Container: "mkv", Size: 58200000000& }, "Mar 12, 2025"), "MKV  ·  58 GB  ·  Added Mar 12, 2025", "file row")
    t_eq(MediaInfo_fileLine({ Container: "mp4" }, ""), "MP4", "no size, no date")
    t_eq(MediaInfo_fileLine(invalid, "Mar 12, 2025"), "Added Mar 12, 2025", "date only")
    seven = ["a", "b", "c", "d", "e", "f", "g"]
    t_eq(MediaInfo_collapseLines(seven, 3), ["a", "b", "c", "+4 more"], "3 then +4 more")
    t_eq(MediaInfo_collapseLines(["a", "b", "c"], 3), ["a", "b", "c"], "exactly 3: all")
    t_eq(MediaInfo_collapseLines([], 3), [], "none")
end sub

' ---------------------------------------------------------------- collection Resume (review8)

function v18_film(id as string, played as boolean, posSecs as integer) as object
    return { Id: id, Type: "Movie", Name: id, RunTimeTicks: 72000000000&, UserData: { Played: played, PlaybackPositionTicks: posSecs * 10000000& } }
end function

sub test_v18_collectionPickRewatch()
    ' a watched film being watched again (saved position) wins over the first unwatched one
    list = [v18_film("a", true, 0), v18_film("b", true, 1200), v18_film("c", false, 0)]
    t_eq(QuickPlay_collectionPickIndex(list), 1, "rewatch in progress")
    t_eq(QuickPlay_pickTitle(list).Id, "b", "the Play key on the card: same rule")
end sub

sub test_v18_collectionPickOutOfOrder()
    list = [v18_film("a", false, 0), v18_film("b", false, 0), v18_film("c", false, 600)]
    t_eq(QuickPlay_collectionPickIndex(list), 2, "the started film, even after unwatched ones")
    short = [v18_film("a", false, 20), v18_film("b", false, 0)]
    t_eq(QuickPlay_collectionPickIndex(short), 0, "20 s doesn't count as started: the first unwatched")
end sub

sub test_v18_collectionPickNothingStarted()
    list = [v18_film("a", true, 0), { Id: "s", Type: "Series", Name: "s" }, v18_film("b", false, 0)]
    t_eq(QuickPlay_collectionPickIndex(list), 2, "the first unwatched playable (the series skipped)")
    fresh = [v18_film("a", false, 0), v18_film("b", false, 0)]
    t_eq(QuickPlay_collectionPickIndex(fresh), 0, "nothing started: the first film (Play Collection)")
end sub

sub test_v18_collectionPickAllWatched()
    list = [{ Id: "s", Type: "Series", Name: "s" }, v18_film("a", true, 0), v18_film("b", true, 0)]
    t_eq(QuickPlay_collectionPickIndex(list), 1, "all watched: the first playable")
    t_eq(QuickPlay_collectionPickIndex([{ Id: "s", Type: "Series" }]), -1, "nothing playable")
    t_eq(QuickPlay_collectionPickIndex(invalid), -1, "no list")
    t_ok(QuickPlay_pickTitle([]) = invalid, "pickTitle: nothing")
end sub

sub test_v18_collectionResumeMatchesItems()
    ' the QuickPlay rule is the same as Items.showsResume (the Resume button's rule)
    cases = [v18_film("a", true, 1200), v18_film("b", false, 20), v18_film("c", false, 7200), v18_film("d", false, 31), { Id: "e", Type: "Movie" }]
    for each c in cases
        t_eq(QuickPlay_resumable(c), Items_showsResume(c), "same as showsResume: " + c.Id)
    end for
end sub
