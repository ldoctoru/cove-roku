' Language tags, commentary / audio description and the pick among several subtitles of one language
' (PLAYER-003, PLAYER-004, PLAYER-005, PLAYER-022)
function t_aud(index as integer, lang as string, label = "" as string, isDefault = false as boolean) as object
    return { index: index, label: label, language: lang, isDefault: isDefault }
end function

function t_audio(list as object) as object
    return { sourceId: "", subs: [], audio: list, serverAudio: -1, userAudio: -1, userSub: -1 }
end function

' kind: "full" | "sdh" | "forced"
function t_sub(index as integer, lang as string, kind as string, external = false as boolean, isText = true as boolean) as object
    return { index: index, label: lang + " " + index.toStr(), language: lang, isText: isText, forced: kind = "forced", sdh: kind = "sdh", external: external, isDefault: false }
end function

function t_subs(list as object) as object
    return { sourceId: "", audio: [], subs: list, serverAudio: -1, userAudio: -1, userSub: -1 }
end function

function t_groups() as object
    return [
        ["ro", "ron", "rum", "ro-ro", "ro_ro", "ro-RO", "ro_RO", "RO", " ron "],
        ["en", "eng", "en-us", "en-gb", "en_us", "en-US", "en-GB", "eng-US", "EN"]
    ]
end function

sub test_variants_bothWays()
    groups = t_groups()
    for g = 0 to 1
        for each a in groups[g]
            for each b in groups[g]
                t_ok(Tracks_sameLanguage(a, b), "same: " + a + " / " + b)
                t_ok(Tracks_forcedFits(a, b), "forced fits: " + a + " / " + b)
            end for
            for each b in groups[1 - g]
                t_ok(not Tracks_sameLanguage(a, b), "different: " + a + " / " + b)
            end for
            ' (the picks: each variant as the wanted language and as the track's)
            base = groups[g][0]
            other = groups[1 - g][0]
            for each p in [[a, base], [base, a]]
                t_eq(Tracks_audioInLanguage(t_audio([t_aud(1, "jpn"), t_aud(2, LCase(p[1]))]), p[0]), 2, "audio: " + p[0] + " finds " + p[1])
                t_eq(Tracks_subByCode(t_subs([t_sub(1, "jpn", "full"), t_sub(2, LCase(p[1]), "full")]), p[0]), 2, "subtitle: " + p[0] + " finds " + p[1])
            end for
            t_ok(not Tracks_forcedFits(a, other), "forced doesn't fit: " + a + " / " + other)
            t_eq(Tracks_audioInLanguage(t_audio([t_aud(2, LCase(a))]), other), -1, "audio: " + other + " isn't " + a)
        end for
    end for
end sub

sub test_regions_settingsLanguage()
    t_eq(Tracks_subForLanguage(t_subs([t_sub(3, "ro-ro", "full")]), "romanian"), 3, "Settings Romanian finds ro-RO")
    t_eq(Tracks_subForLanguage(t_subs([t_sub(3, "ron", "full")]), "ro-ro"), 3, "an account language ro-RO finds ron")
    t_eq(Tracks_planSubLang({ mode: "smart", lang: "english" }, "en-us"), "", "Smart: en-US audio is English")
    t_eq(Tracks_planSubLang({ mode: "smart", lang: "romanian" }, "en-us"), "romanian", "Smart: en-US audio isn't Romanian")
end sub

sub test_regions_unlistedAndUnknown()
    t_ok(Tracks_sameLanguage("cat-ES", "cat"), "a language Cove doesn't list")
    t_ok(Tracks_sameLanguage("und", "ro-RO"), "unknown matches anything, as before")
    t_ok(Tracks_sameLanguage("", "en-US"), "none matches anything, as before")
end sub

' A choice with a region still prefers its own region when the file has both
sub test_regions_exactFirst()
    t_eq(Tracks_audioInLanguage(t_audio([t_aud(1, "pt-pt", "", true), t_aud(2, "pt-br")]), "pt-br"), 2, "audio pt-BR")
    t_eq(Tracks_audioInLanguage(t_audio([t_aud(1, "pt-pt"), t_aud(2, "pt-br")]), "pt_BR"), 2, "audio pt_BR")
    t_eq(Tracks_subByCode(t_subs([t_sub(1, "pt-pt", "full", true), t_sub(2, "pt-br", "full")]), "pt-br"), 2, "subtitle pt-BR")
    t_eq(Tracks_subByCode(t_subs([t_sub(1, "pt-pt", "full")]), "pt-br"), 1, "no pt-BR: Portuguese")
end sub

sub test_regions_audioInPlace()
    server = [t_aud(1, "en-us"), t_aud(2, "ro-ro")]
    roku = [{ Track: "a1", Language: "eng" }, { Track: "a2", Language: "ron" }]
    t_eq(Tracks_rokuAudioTrack(server, 2, roku), "a2", "by position, ro-RO is ron")
    roku.push({ Track: "a3", Language: "fre" })
    t_eq(Tracks_rokuAudioTrack(server, 1, roku), "a1", "by language, en-US is eng")
    t_eq(Tracks_rokuAudioTrack(server, 1, [{ Track: "a1", Language: "ron" }, { Track: "a2", Language: "eng" }]), "", "another language: restart")
end sub

sub test_forcedFollowsRegionAudio()
    t = t_subs([t_sub(4, "eng", "forced")])
    t_eq(Tracks_defaultSub(t, "", "en-us"), 4, "en-US audio starts the English forced track")
    t_eq(Tracks_defaultSub(t, "", "ro-ro"), -1, "ro-RO audio doesn't")
end sub

sub test_commentary_titles()
    for each l in ["Comentariu regizor", "Română - COMENTARIU", "Comentarii audio", "Descriere audio", "English - Audio Description - AAC", "Descriptive Audio", "Audiodescription", "Audiodeskription", "English AD", "AD - English", "English (AD) - AC3", "English [AD]", "Director's Commentary"]
        t_ok(Tracks_isCommentary(l), "skipped: " + l)
    end for
    for each l in ["English - AAC - Stereo", "Română - AC3 5.1", "Radio Drama", "ADR mix", "Canada", "MAD 5.1", "Dolby Digital", "Stereo ad hoc mix", "AD5", ""]
        t_ok(not Tracks_isCommentary(l), "normal: " + l)
    end for
end sub

sub test_audioDescription_neverStarts()
    t = t_audio([t_aud(1, "eng", "English 5.1"), t_aud(2, "eng", "Audio Description", true)])
    t_eq(Tracks_startAudio(t, ["eng"]), 1, "wanted English: the normal track, not the flagged description")
    t_eq(Tracks_startAudio(t, []), 1, "file default is a description: the normal track")
    t = t_audio([t_aud(1, "fre", "Français"), t_aud(2, "en-us", "English AD", true), t_aud(3, "eng", "English")])
    t_eq(Tracks_startAudio(t, []), 3, "the same language's normal track, en-US / eng")
    t = t_audio([t_aud(1, "ron", "Comentariu regizor", true), t_aud(2, "ron", "Română")])
    t_eq(Tracks_startAudio(t, ["ro"]), 2, "Romanian commentary skipped")
    t_eq(Tracks_startAudio(t_audio([t_aud(7, "ron", "Descriere audio", true)]), ["ro"]), 7, "the only track still plays")
end sub

sub test_audioDescription_serverPick()
    t = t_audio([t_aud(1, "eng", "English 5.1"), t_aud(2, "eng", "Audio Description", true), t_aud(3, "ron", "Română")])
    t.serverAudio = 2
    t_eq(Tracks_startAudioPick(t, "", { originalLang: true, rememberAudio: false }, true).index, 1, "Original Language on a description: that language's normal track")
    t_eq(Tracks_startAudioPick(t, "", { originalLang: true, rememberAudio: true }, true).index, 2, "remembered on the server: kept")
    t.userAudio = 2
    t_eq(Tracks_startAudioPick(t, "", invalid, true).index, 2, "chosen by the user on the server: kept")
    only = t_audio([t_aud(2, "eng", "Audio Description", true)])
    only.serverAudio = 2
    t_eq(Tracks_startAudioPick(only, "", { originalLang: true, rememberAudio: false }, true).index, 2, "the only track")
end sub

' Full, SDH and forced of one language in every order
function t_orders() as object
    return [["full", "sdh", "forced"], ["full", "forced", "sdh"], ["sdh", "full", "forced"], ["sdh", "forced", "full"], ["forced", "full", "sdh"], ["forced", "sdh", "full"]]
end function

function t_ordered(lang as string, kinds as object, without = "" as string) as object
    list = []
    for each k in kinds
        if k <> without then list.push(t_sub(list.count() + 1, lang, k))
    end for
    return t_subs(list)
end function

function t_kindAt(t as object, index as integer) as string
    s = Tracks_findSub(t, index)
    if s = invalid then return "none"
    if s.forced then return "forced"
    if s.sdh then return "sdh"
    return "full"
end function

sub test_threeSubs_everyOrder()
    names = { ron: "romanian", eng: "english" }
    for each lang in ["ron", "eng"]
        for each o in t_orders()
            what = lang + " " + o[0] + "," + o[1] + "," + o[2]
            t = t_ordered(lang, o)
            t_eq(t_kindAt(t, Tracks_subByCode(t, lang)), "full", "series / session: " + what)
            t_eq(t_kindAt(t, Tracks_subForLanguage(t, names[lang])), "full", "Settings: " + what)
            t_eq(t_kindAt(t, Tracks_startSub(t, "", "", names[lang], "", "jpn").index), "full", "start: " + what)
            t_eq(t_kindAt(t, Tracks_startSub(t, "", "", "", "", lang).index), "forced", "no preference, audio in that language: " + what)
            t_eq(Tracks_startSub(t, "", "", "", "", "jpn").index, -1, "no preference, foreign audio: " + what)
            t = t_ordered(lang, o, "full")
            t_eq(t_kindAt(t, Tracks_subByCode(t, lang)), "sdh", "no full track: " + what)
        end for
    end for
end sub

sub test_oneSub_asBefore()
    for each k in ["full", "sdh", "forced"]
        for each text in [true, false]
            t = t_subs([t_sub(5, "ron", k, false, text)])
            t_eq(Tracks_subByCode(t, "ro"), 5, "the only one, by code: " + k)
            t_eq(Tracks_subForLanguage(t, "romanian"), 5, "the only one, Settings: " + k)
        end for
    end for
end sub

sub test_subs_textAndPictures()
    t = t_subs([t_sub(1, "ron", "full", false, false), t_sub(2, "ron", "sdh")])
    t_eq(Tracks_subByCode(t, "ron"), 2, "SDH text before a full picture track (no conversion), as before")
    t = t_subs([t_sub(1, "ron", "forced"), t_sub(2, "ron", "full", false, false)])
    t_eq(Tracks_subByCode(t, "ron"), 2, "a full picture track before forced text")
    t_eq(Tracks_startSub(t, "", "", "", "romanian", "eng").index, 1, "Roku captions: text only, as before")
    t = t_subs([t_sub(1, "ron", "sdh", true), t_sub(2, "ron", "full"), t_sub(3, "ron", "full", true)])
    t_eq(Tracks_subByCode(t, "ron"), 3, "full and external first")
end sub

sub test_sdh_byName()
    for each l in ["Romanian SDH", "Romanian (sdh)", "English [CC]", "English - Hearing Impaired - SUBRIP", "English HI"]
        t = t_subs([t_sub(1, "ron", "full"), t_sub(2, "ron", "full")])
        t.subs[0].label = l
        t_eq(Tracks_subByCode(t, "ron"), 2, "hearing impaired by name: " + l)
    end for
    t = t_subs([t_sub(1, "ron", "full"), t_sub(2, "ron", "full")])
    t.subs[0].label = "Machine translated, history accent"
    t_eq(Tracks_subByCode(t, "ron"), 1, "an ordinary name: file order")
end sub

sub test_sdh_serverFlag()
    t = Tracks_fromItem({ MediaStreams: [{ Type: "Subtitle", Index: 2, Language: "ron", Codec: "subrip", DisplayTitle: "Romanian", IsHearingImpaired: true }, { Type: "Subtitle", Index: 3, Language: "ron", Codec: "subrip", DisplayTitle: "Romanian" }] })
    t_eq(Tracks_subByCode(t, "ro"), 3, "IsHearingImpaired from the server")
end sub

sub test_bazarr_codes()
    for each r in ["ro", "ron", "rum", "ro-RO", "ro_RO", "RON", "ro:forced"]
        t_ok(Bazarr_sameLanguage(r, "ro"), r + " is ro")
        t_ok(not Bazarr_sameLanguage(r, "en"), r + " isn't en")
    end for
    for each r in ["en", "eng", "en-US", "en_GB", "eng-US", "en:hi", "eng:hi"]
        t_ok(Bazarr_sameLanguage(r, "en"), r + " is en")
        t_ok(not Bazarr_sameLanguage(r, "ro"), r + " isn't ro")
    end for
    t_ok(Bazarr_sameLanguage("pob", "pb"), "pob is Bazarr's pb")
    t_ok(Bazarr_sameLanguage("zht", "zt"), "zht is Bazarr's zt")
    t_ok(not Bazarr_sameLanguage("pt", "pb"), "pt isn't pb")
    t_ok(not Bazarr_sameLanguage("por", "pb"), "por isn't pb")
    t_ok(not Bazarr_sameLanguage("zh", "zt"), "zh isn't zt")
end sub

' (last: Tracks.sessionSub is new, so an older build stops here) What the next episode keeps
sub test_session_keepsKind()
    for each o in t_orders()
        t = t_ordered("ron", o)
        for each s in t.subs
            kept = Tracks_sessionSub(t, s.index)
            t_eq(Tracks_startSub(t, kept, "", "", "", "eng").index, s.index, "next episode keeps the " + t_kindAt(t, s.index) + " track")
        end for
    end for
    t = t_ordered("ron", ["sdh", "forced"])
    t_eq(Tracks_sessionSub(t, 1), "ron", "SDH only because there was no full track: just the language")
    t_eq(Tracks_startSub(t_ordered("ron", ["full"]), "ron+forced", "", "", "", "eng").index, 1, "no forced track next: the language, as before")
    t_eq(Tracks_sessionSub(t_subs([t_sub(1, "", "forced")]), 1), "", "no language: automatic, as before")
    t_eq(Tracks_sessionSub(t, 99), "", "no track")
end sub
