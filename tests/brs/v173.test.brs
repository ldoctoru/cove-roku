' v1.7.3 subtitle fixes: start subtitle order (T-1), 2/3-letter codes (T-2), clock clamp (S-1),
' cache key identity (L-1)

function v173_tracks() as object
    return { sourceId: "", audio: [], subs: [
        { index: 2, label: "English (SRT)", language: "eng", isText: true, forced: false, external: false },
        { index: 3, label: "Romanian (SRT)", language: "ron", isText: true, forced: false, external: false },
        { index: 4, label: "English Forced (SRT)", language: "eng", isText: true, forced: true, external: false },
        { index: 5, label: "French (PGS)", language: "fre", isText: false, forced: false, external: false }
    ] }
end function

sub test_v173_startSubSeries()
    t = v173_tracks()
    st = Tracks_startSub(t, "", "rum", "", "")
    t_eq(st.index, 3, "series rum finds the ron track")
    t_eq(st.from, "series", "from series")
    st = Tracks_startSub(t, "", "off", "english", "english")
    t_eq(st.index, -1, "series Off stays off, even with Always load and Roku captions")
    t_eq(st.from, "off", "from off")
    st = Tracks_startSub(t, "", "ger", "english", "")
    t_eq(st.index, 4, "series language missing: forced, not Always load")
    t_eq(st.from, "forced", "from forced")
end sub

sub test_v173_startSubSession()
    t = v173_tracks()
    st = Tracks_startSub(t, "en", "rum", "", "")
    t_eq(st.index, 2, "session en (next episode) beats the series and matches eng")
    t_eq(st.from, "session", "from session")
    st = Tracks_startSub(t, "off", "rum", "", "")
    t_eq(st.index, -1, "turned Off in the session stays off")
end sub

sub test_v173_startSubAutomatic()
    t = v173_tracks()
    st = Tracks_startSub(t, "", "", "romanian", "english")
    t_eq(st.index, 3, "automatic + Always load Romanian")
    t_eq(st.from, "pref", "from pref")
    st = Tracks_startSub(t, "", "", "", "romanian")
    t_eq(st.index, 4, "forced before Roku captions")
    noForced = v173_tracks()
    noForced.subs.delete(2)
    st = Tracks_startSub(noForced, "", "", "", "romanian")
    t_eq(st.index, 3, "Roku captions language")
    t_eq(st.from, "roku", "from roku")
    st = Tracks_startSub(noForced, "", "", "", "french")
    t_eq(st.index, -1, "Roku captions never burn an image track in")
    st = Tracks_startSub(noForced, "", "", "", "")
    t_eq(st.from, "off", "nothing set: off")
end sub

sub test_v173_defaultSubCodes()
    t = v173_tracks()
    t_eq(Tracks_defaultSub(t, "en"), 2, "en matches eng")
    t_eq(Tracks_defaultSub(t, "ro"), 3, "ro matches ron")
    t_eq(Tracks_defaultSub(t, "eng"), 2, "exact code still works")
    t_eq(Tracks_defaultSub(t, "xx"), 4, "unknown code: forced fallback")
    t_eq(Tracks_subByCode(t, ""), -1, "no code: none")
end sub

sub test_v173_startSubLine()
    t = v173_tracks()
    t_eq(Tracks_startSubLine(t, 3, "series"), "Cove: subtitle start ron/3 from series", "log line")
    t_eq(Tracks_startSubLine(t, -1, "off"), "Cove: subtitle start off from off", "off line")
end sub
