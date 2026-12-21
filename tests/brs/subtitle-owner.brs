function reuseSubLoad() as boolean
    return false
end function

sub clearSubs()
    m.loaded = -1
end sub

sub startSubLoad(idx as integer, replay as boolean)
    m.loaded = idx
end sub

sub Main()
    t_begin("subtitle-owner")
    m.session = {}
    m.subLayer = {}
    m.replaySub = -1
    en = { index: 2, language: "eng", isText: true, external: false, forced: true, isDefault: true }
    ro = { index: 3, language: "ron", isText: true, external: true }
    img = { index: 4, language: "eng", isText: false }
    caps = { hevc: true, hevc4k: true, hevc10: true, hdr10: true, hlg: true, dolbyVision: true, eac3: true, ac3: true, dts: false, fourK: true }
    info = { PlaySessionId: "ps", MediaSources: [{ Id: "src", Container: "mkv", SupportsDirectPlay: true, TranscodingUrl: "/master.m3u8?x=1&SubtitleStreamIndex=2&subtitleMethod=Hls&subtitlestreamindex=5", MediaStreams: [] }] }
    for each kind in ["emby", "jellyfin"]
        srv = { type: kind, url: "http://example.invalid", userId: "u" }
        ' Available tracks, session language, expected selection, burn request.
        nextRo = { index: 7, language: "ron", isText: true, external: true }
        rows = [
            [[en, ro], "ron", 3, false],
            [[en, ro], "eng", 2, false],
            [[en], "eng", 2, false],
            [[ro], "ron", 3, false],
            [[img], "eng", 4, true],
            [[ro], "ron", 3, true],
            [[en, ro], "off", -1, false],
            [[en], "off", -1, false],
            [[en, nextRo], "ron", 7, false]
        ]
        for each row in rows
            t_case(kind + " " + row[1] + " " + row[2].toStr())
            m.tracks = { subs: row[0] }
            pick = Tracks_startSub(m.tracks, row[1], "", "", "English", "eng")
            t_eq(pick.index, row[2], "session language or Off")
            m.opts = { audio: -1, sub: pick.index, burn: row[3], defaultAudio: -1, maxBitrate: 0, sourceId: "src" }
            loadTextSub()
            idx = -1
            if row[3]
                idx = pick.index
                t_eq(m.loaded, -1, "burn clears overlay")
            else
                t_eq(m.loaded, pick.index, "only selected SRT or Off")
                t_eq(Playback_streamFrom(srv, "i", info, false, m.opts).method, "DirectPlay", "direct file retained")
            end if
            body = ParseJson(Playback_infoBody(caps, m.opts, kind = "jellyfin"))
            t_eq(body.SubtitleStreamIndex, idx, "body")
            t_ok(Playback_infoQuery(srv, false, m.opts).instr("SubtitleStreamIndex=" + idx.toStr()) > 0, "query")
            for each convert in [false,true]
                info.MediaSources[0].SupportsDirectPlay = false
                stream = Playback_streamFrom(srv, "i", info, convert, m.opts)
                info.MediaSources[0].SupportsDirectPlay = true
                t_eq(Playback_urlParam(stream.url, "SubtitleStreamIndex"), idx.toStr(), "HLS index")
                t_eq(LCase(stream.url).split("subtitlestreamindex=").count(), 2, "one index")
                method = ""
                if row[3] then method = "Encode"
                t_eq(Playback_urlParam(stream.url, "SubtitleMethod"), method, "HLS method")
            end for
        end for
    end for
    t_case("switch text in place and restart when crossing a burn")
    m.tracks = { subs: [en, ro, img], audio: [] }
    m.started = false
    m.video = { position: 42 }
    onPicked({ getData: subChoice, id: "2" })
    t_eq(m.loaded, 2, "embedded replaces external")
    onPicked({ getData: subChoice, id: "3" })
    t_eq(m.loaded, 3, "external replaces embedded")
    t_eq(m.restartPos, invalid, "text switches in place")
    onPicked({ getData: subChoice, id: "4" })
    t_eq(m.loaded, -1, "no overlay over burn")
    t_eq(m.restartPos, 42, "restart to burn")
    m.video.position = 46
    onPicked({ getData: subChoice, id: "3" })
    t_eq(m.restartPos, 46, "restart to remove burn")
    t_eq(m.loaded, -1, "wait for replacement stream")
    loadTextSub()
    t_eq(m.loaded, 3, "text on replacement stream")
    onPicked({ getData: subChoice, id: "-1" })
    t_eq(m.loaded, -1, "Off clears text")
    t_case("explicit Off cancels hidden Instant Replay")
    m.replaySub = 7
    m.replayReady = true
    m.started = false
    m.video = { position: 42 }
    m.restartPos = invalid
    onPicked({ getData: subChoice, id: "-1" })
    t_eq(m.replaySub, -1, "do not reload on restart")
    t_eq(m.replayReady, false, "no replay overlay")
    t_eq(m.loaded, -1, "clear old cues")
    t_case("refresh removes burn while adding a text track")
    m.tracks = { subs: [img], audio: [] }
    m.opts.sub = 4
    m.opts.burn = true
    m.deferAudio = -1
    m.replaySub = -1
    remapTracks({ subs: [ro], audio: [] }, true)
    t_eq(m.restartPos, 42, "replace stream with old burn")
    t_eq(m.opts.burn, false, "no burn in new stream")
    t_end()
end sub

function subChoice() as object
    return { purpose: "subs", id: m.id }
end function

function langKey() as string
    return ""
end function

sub closePicker()
end sub

sub focusPlayer()
end sub

sub drawControls()
end sub

sub resumeAfterPicker()
end sub

sub restartAt(pos as float)
    m.restartPos = pos
end sub
