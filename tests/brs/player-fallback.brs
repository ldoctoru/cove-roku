' (PLAYER-069, PLAYER-068) The player's fallback chain and error panel, run by tests/scripts/player-fallback.test.js on
' the deployed PlayerScreen subs (player-fallback-page.brs) with the real ErrorPanel and remote keys. The trail holds
' every stream request ("ask:direct" / "ask:remux" / "ask:convert"), Stopped report ("stop@secs", "stop!@secs" when
' Failed) and ended conversion ("end"), in order.
sub Main()
    t_begin("player-fallback")
    screen = CreateObject("roSGScreen")
    m.scene = screen.CreateScene("FallbackScene")
    screen.show()
    m.page = m.scene.findNode("page")

    t_case("PLAYER-T-007 an error before the first frame: converted once")
    t_start("emby")
    t_stream("DirectPlay")
    t_videoError()
    t_trail("ask:direct stop!@2400 ask:convert", "converted retry")
    t_eq(t_look().startAt, 2390, "at the same start")
    t_case("PLAYER-T-008 the converted retry fails too: the panel, each session stopped once")
    t_stream("Transcode")
    t_videoError()
    t_trail("ask:direct stop!@2400 ask:convert end stop!@2400", "no third request")
    t_panel("retry", "can't be played on this Roku")

    t_case("PLAYER-T-007 errors in the middle: the same stream, converted, then the panel")
    t_start("jellyfin")
    t_stream("DirectPlay")
    t_frame(3000)
    t_videoError()
    t_trail("ask:direct stop@3000 ask:direct", "the same stream first")
    t_eq(t_look().startAt, 3000, "where it stopped")
    t_stream("DirectPlay")
    t_frame(3100)
    t_videoError()
    t_trail("ask:direct stop@3000 ask:direct stop@3100 ask:convert", "then converted")
    t_stream("Transcode")
    t_frame(3200)
    t_videoError()
    ended = t_look()
    t_eq(ended.trail.split("ask:").count() - 1, 3, "three requests in all")
    t_eq(ended.trail.split("stop").count() - 1, 3, "one Stopped per session")
    t_ok(ended.trail.instr("!") < 0, "none Failed: every one played")
    t_panel("retry", "can't be played on this Roku")

    t_case("PLAYER-T-009 a copied stream whose audio can't be decoded, the fallback off: the retry encodes the audio (and the video)")
    m.page.callFunc("fallbackOff", { value: "off" })
    t_start("emby")
    t_stream("DirectStream")
    t_videoError("Unsupported audio format AC3")
    t_ok(t_look().trail.instr("ask:convert+noaudiocopy") > 0, "converted, no audio copy: " + t_look().trail)
    t_eq(t_look().trail.split("ask:").count() - 1, 2, "one retry")
    m.page.callFunc("fallbackOff", { value: "on" })

    t_case("audio fallback: another codec, AAC stereo, the converted video, then the panel; never a fifth request")
    for each kind in ["emby", "jellyfin"]
        t_startAudio(kind, [[1, "eac3", 6, "eng"], [2, "ac3", 6, "rum"]])
        t_stream("DirectPlay")
        t_frame(3000)
        t_audioError()
        t_trail("ask:direct stop@3000 ask:remux+noaudiocopy", kind + ": the audio only")
        t_eq(t_look().startAt, 3000, "at the same place")
        t_eq(t_look().request, { codecs: "ac3,aac", most: "6", audio: 1, sub_: -1, copy: false, convert: false }, "another codec, the same track, the video not converted")
        t_stream("Transcode")
        t_frame(3010)
        t_audioError()
        t_eq(t_look().request, { codecs: "aac", most: "2", audio: 1, sub_: -1, copy: false, convert: false }, "then AAC stereo")
        t_stream("Transcode")
        t_audioError()
        t_eq(t_look().request.convert, true, "then the usual converted retry")
        t_eq(t_look().request.copy, false, "still without an audio copy")
        t_stream("Transcode")
        t_audioError()
        t_panel("retry", "can't be played on this Roku")
        look = t_look()
        t_eq(look.trail.split("ask:").count() - 1, 4, "four requests in all: " + look.trail)
        t_eq(look.trail.split("stop").count() - 1, 4, "one Stopped per session")
        ' (Jellyfin ends its own at the Stopped report)
        if kind = "emby" then t_eq(look.trail.split("end").count() - 1, 3, "every conversion ended")
    end for

    t_case("audio fallback: nothing left to try after AAC stereo")
    m.page.callFunc("output", { value: "2" })
    t_startAudio("jellyfin", [[1, "eac3", 6, "eng"]])
    t_eq(t_look().request, { codecs: "aac,ac3", most: "2", audio: 1, sub_: -1, copy: false, convert: false }, "stereo asked for from the start")
    t_stream("Transcode")
    t_audioError()
    t_eq(t_look().request.convert, true, "the converted retry, not AAC stereo once more")
    m.page.callFunc("output", { value: "auto" })

    t_case("audio fallback: other errors don't start it")
    for each msg in ["Decoder failed", "malformed data", "HTTP response code said error", "timeout reading socket"]
        t_startAudio("emby", [[1, "eac3", 6, "eng"]])
        t_stream("DirectStream")
        t_videoError(msg)
        t_ok(t_look().trail.instr("noaudiocopy") < 0, msg + ": " + t_look().trail)
        t_eq(t_look().steps, 0, msg + ": nothing remembered")
    end for

    t_case("audio fallback: kept for a restart of the title, not for another track of it")
    t_startAudio("emby", [[1, "aac", 6, "eng"], [2, "ac3", 6, "rum"]])
    t_stream("DirectPlay")
    t_audioError()
    t_stream("Transcode")
    t_frame(3000)
    m.page.callFunc("restart", { at: 3000 })
    t_eq(t_look().request.copy, false, "the same track: still converted")
    t_eq(t_look().request.codecs, "eac3,ac3", "the same step")
    t_stream("Transcode")
    t_frame(3100)
    m.page.callFunc("restart", { at: 3100, audio: 2 })
    t_eq([t_look().request.audio, t_look().request.copy], [2, true], "the other track as usual")

    t_case("audio fallback: a paused video comes back paused with its subtitle, a late answer of the old request is dropped")
    t_startAudio("emby", [[1, "eac3", 6, "eng"]])
    t_stream("DirectPlay")
    t_frame(3000)
    m.page.callFunc("restart", { paused: true, sub_: 4 })
    t_audioError()
    t_eq(t_look().pauseOnStart, true, "paused")
    t_eq(t_look().request.sub_, 4, "the subtitle is asked for again")
    m.page.callFunc("lateAnswer", { at: 3000 })
    t_ok(t_look().session <> "psOld", "the old request's answer starts nothing")
    t_eq(t_look().asking, true, "the new request is still waited for")
    t_stream("Transcode")
    t_ok(t_look().session <> "psOld" and t_look().session <> "", "the new one's answer plays")

    t_case("Audio Output 2.0: a start track in the user's language with more channels isn't held back for a switch")
    tracks = [[1, "aac", 2, "eng"], [2, "ac3", 6, "rum"]]
    m.page.callFunc("setup", { type: "jellyfin", audio: tracks, pick: 2, auto: true })
    t_eq([t_look().defer, t_look().trail], [2, "ask:direct"], "Auto: Direct Play, switched after the first frame")
    m.page.callFunc("output", { value: "2" })
    m.page.callFunc("setup", { type: "jellyfin", audio: tracks, pick: 2, auto: true })
    t_eq([t_look().defer, t_look().audio, t_look().trail], [-1, 2, "ask:remux"], "Stereo 2.0: the server's stream has it")
    t_eq(t_look().request, { codecs: "aac,eac3", most: "2", audio: 2, sub_: -1, copy: false, convert: false }, "in stereo")

    t_case("Audio Output 2.0: a multichannel default track is asked for as a stereo conversion at once")
    t_startAudio("emby", [[1, "ac3", 6, "eng"], [2, "aac", 2, "eng"]])
    t_trail("ask:remux", "not Direct Play")
    t_eq(t_look().request.audio, 1, "the track is named")
    t_startAudio("emby", [[2, "aac", 2, "eng"], [1, "ac3", 6, "eng"]])
    t_trail("ask:direct", "a stereo default: Direct Play")
    m.page.callFunc("output", { value: "auto" })

    t_case("PLAYER-T-078 an invalid HLS playlist: converted once, then the panel without the sign-in")
    t_start("emby")
    t_stream("DirectStream")
    t_videoError("malformed playlist http://nas:8096/x.m3u8?api_key=t0ken")
    t_trail("ask:direct stop!@2400 end ask:convert", "converted retry")
    t_stream("Transcode")
    t_videoError("malformed playlist http://nas:8096/x.m3u8?api_key=t0ken")
    t_trail("ask:direct stop!@2400 end ask:convert end stop!@2400", "no third request")
    t_panel("retry", "malformed playlist")
    t_ok(t_look().text.instr("t0ken") < 0, "no token on screen")

    t_case("PLAYER-T-055 Back on the error panel: closed, no second Stopped")
    before = t_look().trail
    t_key("back")
    t_eq(t_look().closing, true, "closed")
    t_eq(t_look().closeTimer, "start", "the page goes")
    t_ok(t_look().trail.replace(before, "").instr("stop") < 0, "no second Stopped: " + t_look().trail)
    t_ok(t_look().trail.replace(before, "").instr("ask") < 0, "no new request")

    t_case("PLAYER-T-056 other keys on the error panel: nothing underneath, the panel keeps the focus")
    t_toPanel("emby")
    before = t_look().trail
    for each key in ["up", "down", "left", "right", "play", "options", "replay", "rewind", "fastforward"]
        t_key(key)
        t_eq(t_look().trail, before, key + ": no seek, controls or menu")
        t_eq(t_look().panel, true, key + ": still there")
        t_eq(t_look().focused, true, key + ": still focused")
    end for

    t_case("PLAYER-T-057 OK on Try Again: converted at the same place, panel gone; fails again: the panel again")
    t_start("emby")
    t_stream("DirectPlay")
    t_frame(3000)
    t_videoError()
    t_stream("DirectPlay")
    t_videoError()
    t_stream("Transcode")
    t_videoError()
    t_panel("retry", "can't be played")
    before = t_look().trail
    t_key("OK")
    t_eq(t_look().panel, false, "the panel goes")
    t_eq(t_look().keysFocused, true, "the player has the remote")
    t_eq(t_look().startAt, 3000, "same position")
    t_ok(Right(t_look().trail, 11) = "ask:convert", "converted: " + t_look().trail)
    t_eq(t_look().trail.split("ask:").count(), before.split("ask:").count() + 1, "one request")
    t_stream("Transcode")
    t_videoError()
    t_panel("retry", "can't be played")
    t_eq(t_look().trail.split("ask:").count(), before.split("ask:").count() + 1, "no automatic retry after Try Again")

    t_case("PLAYER-T-058 Play Without Subtitles")
    t_start("emby", true)
    t_trail("ask:remux", "burned in")
    t_stream("Transcode")
    t_frame(3000)
    t_videoError()
    t_stream("Transcode")
    t_videoError()
    t_stream("Transcode")
    t_videoError()
    t_panel("retry nosubs", "can't be played")
    t_key("right")
    t_eq(t_look().index, 1, "Right: the second button")
    t_key("right")
    t_eq(t_look().index, 1, "and no further")
    before = t_look().trail
    t_key("OK")
    t_eq(t_look().sub_, -1, "subtitles off")
    t_eq(t_look().burn, false, "nothing burned in")
    t_eq(t_look().startAt, 3000, "same position")
    t_eq(t_look().panel, false, "the panel goes")
    t_eq(t_look().trail.split("ask:").count(), before.split("ask:").count() + 1, "one request")

    n = 0
    ids = ["070", "071", "072", "073", "074"]
    for each code in [401, 404, 429, 500, 503]
        t_case("PLAYER-T-" + ids[n] + " PlaybackInfo HTTP " + code.toStr() + ": the panel, no retry by itself; Try Again asks the same")
        n = n + 1
        t_start("emby")
        text = "The server couldn't prepare this video. " + Api_describePlayFailure({ code: code, error: "" })
        m.page.callFunc("fail", { kind: "http", text: text })
        t_trail("ask:direct", "one request, no Stopped without a session")
        t_panel("retry", text)
        t_key("OK")
        t_trail("ask:direct ask:direct", "Try Again: the same request")
        t_eq(t_look().panel, false, "the panel goes")
        t_stream("DirectPlay")
        t_eq(t_look().panel, false, "and it plays")
        t_eq(t_look().asking, false, "nothing asked any more")
    end for

    t_case("PLAYER-069 no way to play: a remux by itself, then one other request per Try Again")
    t_start("emby")
    t_noStream()
    t_trail("ask:direct ask:remux", "another way, once")
    t_noStream()
    t_trail("ask:direct ask:remux", "not a second time")
    t_panel("retry", "no way to play")
    t_key("OK")
    t_trail("ask:direct ask:remux ask:convert", "Try Again: the next way")
    t_noStream()
    t_key("OK")
    t_trail("ask:direct ask:remux ask:convert ask:remux", "never the one that just failed")

    t_case("PLAYER-069 no way to play with a burned-in subtitle: converted, then only Play Without Subtitles")
    t_start("emby", true)
    t_noStream()
    t_trail("ask:remux ask:convert", "converted")
    t_noStream()
    t_trail("ask:remux ask:convert", "nothing else to ask")
    t_panel("nosubs", "no way to play")

    t_case("PLAYER-069 a title that needed a conversion keeps it on a restart; another version doesn't")
    t_start("emby")
    t_stream("DirectPlay")
    t_videoError()
    t_stream("Transcode")
    t_frame(3000)
    m.page.callFunc("restart", { at: 3000 })
    t_trail("ask:direct stop!@2400 ask:convert stop@3000 end ask:convert", "converted again")
    t_stream("Transcode")
    t_frame(3100)
    m.page.callFunc("restart", { at: 3100, source: "ms2" })
    t_ok(Right(t_look().trail, 10) = "ask:direct", "the other version as usual: " + t_look().trail)

    t_case("PLAYER-069 a failed request of a converted retry: Try Again stays converted")
    t_start("emby")
    t_stream("DirectPlay")
    t_videoError()
    m.page.callFunc("fail", { kind: "http", text: "The server couldn't prepare this video." })
    t_trail("ask:direct stop!@2400 ask:convert", "the panel, the session's Stopped not repeated")
    t_key("OK")
    t_trail("ask:direct stop!@2400 ask:convert ask:convert", "converted")
    t_end()
end sub

' ---- helpers
function t_look() as object
    return m.page.callFunc("look", {})
end function

sub t_start(kind as string, burn = false as boolean)
    m.page.callFunc("setup", { type: kind, burn: burn })
end sub

sub t_startAudio(kind as string, tracks as object)
    m.page.callFunc("setup", { type: kind, audio: tracks })
end sub

sub t_audioError()
    t_videoError("decoder:pump:Unsupported audio stream")
end sub

sub t_stream(method as string)
    fmt = "hls"
    if method = "DirectPlay" then fmt = "mkv"
    m.page.callFunc("answer", { method: method, format: fmt })
end sub

sub t_noStream()
    m.page.callFunc("fail", { kind: "nostream", text: "The server offered no way to play this video on this Roku." })
end sub

sub t_frame(secs as integer)
    m.page.callFunc("frame", { at: secs })
end sub

sub t_videoError(msg = "Decoder failed" as string)
    m.page.callFunc("videoError", { code: -3, msg: msg })
end sub

' Both automatic answers failed: the error panel is up
sub t_toPanel(kind as string)
    t_start(kind)
    t_stream("DirectPlay")
    t_videoError()
    t_stream("Transcode")
    t_videoError()
    t_eq(t_look().panel, true, "the error panel shows")
end sub

sub t_key(key as string)
    _brs_.triggerKeyEvent(key, true)
    _brs_.triggerKeyEvent(key, false)
end sub

sub t_trail(want as string, what as string)
    t_eq(t_look().trail, want, what)
end sub

' The panel is up with these buttons and this reason, holds the remote, and nothing runs behind it
sub t_panel(buttons as string, text as string)
    s = t_look()
    t_eq(s.panel, true, "the error panel shows")
    t_eq(s.focused, true, "it has the remote")
    t_eq(s.buttons, buttons, "its buttons")
    t_ok(s.text.instr(text) >= 0, "its reason: " + s.text)
    t_eq(s.asking, false, "no request pending")
    t_eq(s.orphans, 0, "no request dropped on the way")
    t_eq(s.watchdog, "stop", "the start watchdog is off")
end sub
