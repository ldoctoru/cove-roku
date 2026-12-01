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
    t_eq(names.join(","), DeviceCaps_badRangeTypes(c).join(","), "Jellyfin conditions = badRangeTypes")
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
