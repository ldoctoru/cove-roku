' v1.8.3: review 9 leftovers (pure helpers)

' ---------------------------------------------------------------- R-2 HDR / Dolby Vision on Emby
function t183_caps(extra as object) as object
    c = { hevc: true, hevc4k: true, hevc10: true, hdr10: true, hlg: true, dolbyVision: true, videoMode: "2160p60b10" }
    c.append(extra)
    return c
end function

function t183_src(stream as object) as object
    stream.Type = "Video"
    return { Id: "s1", MediaStreams: [{ Type: "Audio", Index: 1 }, stream] }
end function

sub test_r2_rangeTypeOf()
    t_eq(DeviceCaps_rangeTypeOf(invalid), "SDR", "no stream: SDR")
    t_eq(DeviceCaps_rangeTypeOf({ VideoRange: "SDR" }), "SDR", "SDR")
    t_eq(DeviceCaps_rangeTypeOf({ VideoRangeType: "DOVIWithHDR10" }), "DOVIWithHDR10", "Jellyfin's own type")
    t_eq(DeviceCaps_rangeTypeOf({ VideoRangeType: "Unknown", ColorTransfer: "smpte2084" }), "HDR10", "Jellyfin unknown: transfer")
    t_eq(DeviceCaps_rangeTypeOf({ ExtendedVideoType: "Hdr10", VideoRange: "HDR 10" }), "HDR10", "Emby HDR10")
    t_eq(DeviceCaps_rangeTypeOf({ ExtendedVideoType: "Hdr10Plus" }), "HDR10Plus", "Emby HDR10+")
    t_eq(DeviceCaps_rangeTypeOf({ ExtendedVideoType: "HyperLogGamma" }), "HLG", "Emby HLG")
    t_eq(DeviceCaps_rangeTypeOf({ ExtendedVideoType: "DolbyVision", ExtendedVideoSubType: "DoviProfile50" }), "DOVI", "DV profile 5")
    t_eq(DeviceCaps_rangeTypeOf({ ExtendedVideoType: "DolbyVision", ExtendedVideoSubtype: "DoviProfile81" }), "DOVIWithHDR10", "DV 8.1 (key case as Emby sends it)")
    t_eq(DeviceCaps_rangeTypeOf({ ExtendedVideoType: "DolbyVision", ExtendedVideoSubType: "DoviProfile84" }), "DOVIWithHLG", "DV 8.4")
    t_eq(DeviceCaps_rangeTypeOf({ ExtendedVideoType: "DolbyVision", ExtendedVideoSubType: "DoviProfile82" }), "DOVIWithSDR", "DV 8.2")
    t_eq(DeviceCaps_rangeTypeOf({ ExtendedVideoType: "DolbyVision", ExtendedVideoSubType: "None", ColorTransfer: "smpte2084" }), "DOVIWithHDR10", "DV, no profile, PQ transfer")
    t_eq(DeviceCaps_rangeTypeOf({ ExtendedVideoType: "DolbyVision", ExtendedVideoSubType: "None" }), "DOVI", "DV, nothing known: DV only")
    t_eq(DeviceCaps_rangeTypeOf({ VideoRange: "HDR" }), "HDR10", "older Emby: VideoRange HDR")
    t_eq(DeviceCaps_rangeTypeOf({ VideoRange: "HDR", ColorTransfer: "arib-std-b67" }), "HLG", "older Emby: HLG transfer")
end sub

sub test_r2_convertReason()
    p5 = t183_src({ ExtendedVideoType: "DolbyVision", ExtendedVideoSubType: "DoviProfile50" })
    p81 = t183_src({ ExtendedVideoType: "DolbyVision", ExtendedVideoSubType: "DoviProfile81" })
    hdr = t183_src({ ExtendedVideoType: "Hdr10" })
    hlg = t183_src({ ExtendedVideoType: "HyperLogGamma" })
    sdr = t183_src({ VideoRange: "SDR" })
    full = t183_caps({})
    noDv = t183_caps({ dolbyVision: false })
    sdrTv = t183_caps({ hdr10: false, hlg: false, dolbyVision: false })
    dvOnly = t183_caps({ hdr10: false, hlg: false })
    t_eq(DeviceCaps_convertReason(full, p5), "", "DV TV: profile 5 plays")
    t_eq(DeviceCaps_convertReason(noDv, p5), "DOVI DoviProfile50", "HDR10 TV without DV: profile 5 converted")
    t_eq(DeviceCaps_convertReason(noDv, p81), "", "HDR10 TV without DV: 8.1 plays its HDR10 base")
    t_eq(DeviceCaps_convertReason(noDv, hdr), "", "HDR10 TV: HDR10 plays")
    t_eq(DeviceCaps_convertReason(sdrTv, hdr), "HDR10", "SDR TV: HDR10 converted")
    t_eq(DeviceCaps_convertReason(sdrTv, hlg), "HLG", "SDR TV: HLG converted")
    t_eq(DeviceCaps_convertReason(sdrTv, p81), "DOVIWithHDR10 DoviProfile81", "SDR TV: DV 8.1 converted")
    t_eq(DeviceCaps_convertReason(sdrTv, sdr), "", "SDR TV: SDR plays")
    t_eq(DeviceCaps_convertReason(dvOnly, p81), "", "DV TV without HDR10 flag: 8.1 plays as DV")
    t_eq(DeviceCaps_convertReason(dvOnly, hdr), "HDR10", "DV-only TV: HDR10 converted")
    t_eq(DeviceCaps_convertReason(t183_caps({ hlg: false, dolbyVision: false }), hlg), "HLG", "HDR10 only: HLG converted")
    t_eq(DeviceCaps_convertReason(sdrTv, { Id: "x" }), "", "no streams: nothing to decide")
    t_eq(DeviceCaps_convertReason(sdrTv, invalid), "", "no source")
end sub

sub test_r2_sharedTable()
    ' the Jellyfin profile sends exactly the shared table
    c = t183_caps({ dolbyVision: false, hlg: false })
    conds = DeviceCaps_hevcConditions(c, true)
    names = []
    for each x in conds
        if x.Property = "VideoRangeType" then names.push(x.Value)
    end for
    ' (v1.8.7 JP-5) one EqualsAny allow-list now: none of Emby's bad types is in it
    t_eq(names.count(), 1, "Jellyfin: one allow-list")
    allowed = "|" + names[0] + "|"
    overlap = []
    for each bad in DeviceCaps_badRangeTypes(c)
        if allowed.instr("|" + bad + "|") >= 0 then overlap.push(bad)
    end for
    t_eq(overlap.join(","), "", "the allow-list and badRangeTypes don't overlap")
    t_eq(DeviceCaps_hevcConditions(c, false).count(), 0, "Emby: no VideoRangeType conditions")
end sub

sub test_r2_capsLine()
    t_eq(DeviceCaps_capsLine(t183_caps({ dolbyVision: false })), "Cove: device caps hdr=hdr10,hlg dv=false mode=2160p60b10 hevc10=true", "HDR TV")
    t_eq(DeviceCaps_capsLine(t183_caps({ hdr10: false, hlg: false, dolbyVision: false, videoMode: "1080p" })), "Cove: device caps hdr=none dv=false mode=1080p hevc10=true", "SDR TV")
end sub

' ---------------------------------------------------------------- R-3 brief video error mid-film
sub test_r3_errorAction()
    t_eq(Playback_errorAction(true, false, false), "same", "first error mid-film: same stream once more")
    t_eq(Playback_errorAction(true, true, false), "convert", "second error mid-film: converted")
    t_eq(Playback_errorAction(false, false, false), "convert", "error before the first frame: converted")
    t_eq(Playback_errorAction(false, true, false), "convert", "the same-stream retry failed to start: converted")
    t_eq(Playback_errorAction(true, false, true), "panel", "already converted: error panel")
    t_eq(Playback_errorAction(false, true, true), "panel", "converted retry failed: error panel")
end sub

' ---------------------------------------------------------------- PLAYER-010 / PLAYER-028 the 10 s health tick
' Feeds [state, position, clock ms] ticks and gives the last tick's action
function t183_health(ticks as object) as string
    h = invalid
    act = ""
    for each k in ticks
        h = Playback_playHealth(h, k[0], k[1], k[2])
        act = Playback_healthAction(h, k[2])
    end for
    return act
end function

sub test_health_decay()
    t_eq(t183_health([["playing", 10.0, 1000]]), "", "just playing")
    t_eq(t183_health([["playing", 10.0, 1000], ["playing", 309.0, 300999]]), "", "a moment under 5 minutes")
    t_eq(t183_health([["playing", 10.0, 1000], ["playing", 310.0, 301000]]), "decay", "5 minutes of playing")
    t_eq(t183_health([["playing", 10.0, 1000], ["buffering", 200.0, 200000], ["playing", 210.0, 301000]]), "", "buffering in between: counts again")
    t_eq(t183_health([["playing", 10.0, 1000], ["paused", 10.0, 2000], ["paused", 10.0, 900000]]), "", "paused time doesn't count")
end sub

sub test_health_stall()
    t_eq(t183_health([["buffering", 50.0, 1000], ["buffering", 50.0, 90999]]), "", "a moment under 90 s")
    t_eq(t183_health([["buffering", 50.0, 1000], ["buffering", 50.0, 91000]]), "stall", "90 s without progress")
    t_eq(t183_health([["buffering", 50.0, 1000], ["buffering", 51.0, 60000], ["buffering", 51.0, 100000]]), "", "the position moved: counts again")
    t_eq(t183_health([["buffering", 50.0, 1000], ["playing", 50.0, 60000], ["buffering", 50.0, 100000]]), "", "it played in between")
    t_eq(t183_health([["paused", 50.0, 1000], ["paused", 50.0, 999000]]), "", "paused")
    t_eq(t183_health([["stopped", 50.0, 1000], ["stopped", 50.0, 999000]]), "", "stopped")
    t_eq(Playback_healthAction(invalid, 999000), "", "nothing seen yet")
end sub

' ---------------------------------------------------------------- A-13 Now Playing push
function t183_session(id as string, pos as dynamic, paused as boolean) as object
    return {
        Id: "sess" + id, UserName: "Anna", DeviceName: "Roku", Client: "Cove", Capabilities: { big: [1, 2, 3] },
        NowPlayingItem: { Id: id, Type: "Episode", Name: "Pilot", SeriesName: "Show", SeriesId: "ser", ParentIndexNumber: 1, IndexNumber: 2, RunTimeTicks: 36000000000&, OfficialRating: "TV-14", SeriesPrimaryImageTag: "tag1", ImageTags: { Primary: "p1", Logo: "l1" }, ParentBackdropImageTags: ["b1", "b2"], MediaStreams: [{ Type: "Video" }], Overview: "long text" },
        PlayState: { PositionTicks: pos, IsPaused: paused, PlayMethod: "DirectPlay", VolumeLevel: 100 }
    }
end function

sub test_a13_slimSession()
    sl = Live_slimSession(t183_session("7", 600000000&, false))
    t_eq(sl.Id, "sess7", "session id kept")
    t_eq(sl.NowPlayingItem.SeriesPrimaryImageTag, "tag1", "poster tag kept")
    t_eq(sl.NowPlayingItem.OfficialRating, "TV-14", "rating kept (limits)")
    t_eq(sl.NowPlayingItem.ImageTags.Primary, "p1", "primary tag kept")
    t_eq(sl.NowPlayingItem.ImageTags.Logo, invalid, "other tags dropped")
    t_eq(sl.NowPlayingItem.ParentBackdropImageTags.count(), 1, "first backdrop tag only")
    t_eq(sl.NowPlayingItem.MediaStreams, invalid, "streams dropped")
    t_eq(sl.NowPlayingItem.Overview, invalid, "overview dropped")
    t_eq(sl.Capabilities, invalid, "capabilities dropped")
    t_eq(sl.PlayState.PlayMethod, "DirectPlay", "play method kept")
    t_eq(sl.PlayState.VolumeLevel, invalid, "volume dropped")
    t_eq(Live_slimSession({ Id: "idle", UserName: "Bob" }), invalid, "nothing playing: no card")
    t_eq(Live_slimSessions([{ Id: "idle" }, t183_session("1", 0, false), "junk"]).count(), 1, "only playing sessions")
    t_eq(Live_slimSessions(invalid).count(), 0, "no list")
end sub

sub test_a13_cardSig()
    a = Live_cardSig(t183_session("7", 600000000&, false))
    t_eq(a, Live_cardSig(Live_slimSession(t183_session("7", 600000000&, false))), "full and slim sessions sign the same")
    t_eq(a, Live_cardSig(t183_session("7", 600400000&, false)), "under a second later: same card")
    t_eq(a <> Live_cardSig(t183_session("7", 610000000&, false)), true, "a second later: the card changes")
    t_eq(a <> Live_cardSig(t183_session("7", 600000000&, true)), true, "paused: the card changes")
    t_eq(a <> Live_cardSig(t183_session("8", 600000000&, false)), true, "another item: the card changes")
    t_eq(Live_cardSig(invalid), "", "nothing")
    l1 = Live_listSig(Live_slimSessions([t183_session("1", 0, true), t183_session("2", 0, false)]))
    l2 = Live_listSig(Live_slimSessions([t183_session("1", 0, true), t183_session("2", 0, false)]))
    t_eq(l1, l2, "an unchanged push has the same list signature")
end sub

' ---------------------------------------------------------------- profiles: A-4, A-6, A-8, A-9
sub t183_clearReg()
    sec = createObject("roRegistrySection", "Cove")
    for each k in sec.getKeyList()
        sec.delete(k)
    end for
    sec.flush()
end sub

sub test_a4_homeToastText()
    pending = { text: "Switched to Anna", owner: "srv1/userA" }
    t_eq(Servers_homeToastText(pending, "srv1/userA"), "Switched to Anna", "the profile's own Home")
    t_eq(Servers_homeToastText(pending, "srv1/userB"), "", "another profile's Home")
    t_eq(Servers_homeToastText(pending, "srv2/userA"), "", "another server's Home")
    t_eq(Servers_homeToastText(invalid, "srv1/userA"), "", "nothing waiting")
    t_eq(Servers_homeToastText({ text: "Switched to Anna", owner: "" }, ""), "", "no owner: never shown")
end sub

sub test_a6_reset_keeps_other_new_lists()
    t183_clearReg()
    sec = createObject("roRegistrySection", "Cove")
    sec.write("newMedia", formatJson([{ k: "srvAAAAA:userAAAA", u: ["1"] }, { k: "srvAAAAA:userBBBB", u: ["2", "3"] }]))
    sec.write("jumpSeconds", "60")
    sec.flush()
    Prefs_resetAll("srvAAAAA:userBBBB")
    t_ok(not sec.exists("jumpSeconds"), "a TV setting reset")
    left_ = ParseJson(sec.read("newMedia"))
    t_eq(left_.count(), 1, "one entry left")
    t_eq(left_[0].k, "srvAAAAA:userAAAA", "the other profile keeps its New list")
    ' (the last entry going removes the key)
    Prefs_resetAll("srvAAAAA:userAAAA")
    t_ok(not sec.exists("newMedia"), "no entry left: key removed")
    ' (no active profile: every entry kept)
    sec.write("newMedia", formatJson([{ k: "a:b", u: [] }]))
    sec.flush()
    Prefs_resetAll()
    t_eq(ParseJson(sec.read("newMedia")).count(), 1, "no profile given: list kept")
    t183_clearReg()
end sub

sub test_a6_withoutNoticeEntry()
    store = [{ k: "a", u: [] }, { k: "b", u: [] }, "junk"]
    t_eq(Prefs_withoutNoticeEntry(store, "a").count(), 1, "the profile's entry dropped (junk too)")
    t_eq(Prefs_withoutNoticeEntry(store, "").count(), 2, "no key: entries kept")
    t_eq(Prefs_withoutNoticeEntry(invalid, "a").count(), 0, "not a list")
end sub

sub test_a8_keptName()
    t_eq(Servers_keptName("Living room", "EMBY-NAS"), "Living room", "the user's own name stays")
    t_eq(Servers_keptName("", "EMBY-NAS"), "EMBY-NAS", "a new server: the server's name")
    t_eq(Servers_keptName("  ", "EMBY-NAS"), "EMBY-NAS", "blank saved name: the server's")
end sub

sub test_a9_seriesCacheKey_per_profile()
    a = Ratings_seriesCacheKey({ id: "srv1aaaa0000xyz", userId: "userAAAA1111" }, "s9")
    b = Ratings_seriesCacheKey({ id: "srv1aaaa0000xyz", userId: "userBBBB2222" }, "s9")
    t_eq(a <> b, true, "two profiles on one server: two keys")
    t_eq(a, "srv1aaaa0000xyz:userAAAA1111:::s9", "server and profile in the key")
    t_eq(Ratings_seriesCacheKey(invalid, "s9"), ":s9", "no server")
end sub
