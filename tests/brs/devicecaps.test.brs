' DeviceCaps.hevcConditions (source/DeviceCaps.bs, PL-12)
function t_caps(extra as object) as object
    c = { hevc: true, hevc4k: true, hevc10: true, hdr10: true, hlg: true, dolbyVision: true }
    c.append(extra)
    return c
end function

function t_ranges(conds as object) as string
    out = []
    for each c in conds
        if c.Property = "VideoRangeType" then out.push(c.Value)
    end for
    return out.join(",")
end function

function t_props(conds as object) as string
    out = []
    for each c in conds
        out.push(c.Property + " " + c.Condition + " " + c.Value)
    end for
    return out.join("|")
end function

sub test_hevcConditions_full()
    t_eq(t_ranges(DeviceCaps_hevcConditions(t_caps({}))), "SDR|DOVIWithSDR|HDR10|HDR10Plus|DOVIWithHDR10|DOVIWithHDR10Plus|DOVIWithEL|DOVIWithELHDR10Plus|HLG|DOVIWithHLG|DOVI", "4K Main 10 with every HDR: one allow-list with every range (v1.8.7 JP-5)")
end sub

sub test_hevcConditions_noHevc()
    t_eq(DeviceCaps_hevcConditions(t_caps({ hevc: false })).count(), 0, "no HEVC: no HEVC profile")
end sub

sub test_hevcConditions_hd()
    t_eq(t_props(DeviceCaps_hevcConditions(t_caps({ hevc4k: false, hevc10: false }))), "VideoBitDepth LessThanEqual 8|Width LessThanEqual 1920|VideoRangeType EqualsAny SDR|DOVIWithSDR|HDR10|HDR10Plus|DOVIWithHDR10|DOVIWithHDR10Plus|DOVIWithEL|DOVIWithELHDR10Plus|HLG|DOVIWithHLG|DOVI", "1080p-only 8-bit decoder (plus the range allow-list)")
end sub

sub test_hevcConditions_sdrTv()
    c = t_caps({ hdr10: false, hlg: false, dolbyVision: false })
    t_eq(t_ranges(DeviceCaps_hevcConditions(c)), "SDR|DOVIWithSDR", "SDR TV on Jellyfin: SDR only (v1.8.7 JP-5 allow-list)")
end sub

sub test_hevcConditions_hdr10NoDv()
    t_eq(t_ranges(DeviceCaps_hevcConditions(t_caps({ dolbyVision: false }))), "SDR|DOVIWithSDR|HDR10|HDR10Plus|DOVIWithHDR10|DOVIWithHDR10Plus|DOVIWithEL|DOVIWithELHDR10Plus|HLG|DOVIWithHLG", "HDR10 + HLG TV without DV: DV-only files converted (v1.8.7 JP-5)")
end sub

sub test_hevcConditions_dvNoHdr10()
    t_eq(t_ranges(DeviceCaps_hevcConditions(t_caps({ hdr10: false, hlg: false }))), "SDR|DOVIWithSDR|DOVIWithHDR10|DOVIWithHDR10Plus|DOVIWithEL|DOVIWithELHDR10Plus|DOVIWithHLG|DOVI", "DV TV: DV files with a base layer still play (v1.8.7 JP-5)")
end sub
