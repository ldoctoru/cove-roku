' (PLAYER-002) A text subtitle whose download fails with an HTTP error, run by tests/scripts/http-failures.test.js:
' onSubProbe is taken from build/staging/components/player/PlayerScreen.brs; the player around it is stubbed here.
sub Main()
    t_begin("subtitle-http")
    for each code in [401, 403, 404, 429, 500, 502, 503]
        t_case("http_" + code.toStr() + "_keeps_the_stream")
        t_sh_player()
        t_sh_fail(code)
        t_eq(m.restarts, 0, "the stream isn't restarted")
        t_eq(m.opts.burn, false, "no burn-in")
        t_ok(m.subFailed, "the Subtitles menu can try again")
        t_ok(not m.subFetching, "nothing is loading any more")
        t_eq(m.scene.toast.text, "Subtitles couldn't be loaded. Try again from the Subtitles menu.", "the note")
    end for
    for each code in [400, 415, 501]
        t_case("http_" + code.toStr() + "_burns_in")
        t_sh_player()
        t_sh_fail(code)
        t_eq(m.restarts, 1, "restarted once with the subtitle in the picture")
        t_eq(m.opts.burn, true, "burned in")
    end for
    t_end()
end sub

sub t_sh_player()
    m.global = CreateObject("roSGNode", "Node")
    m.scene = CreateObject("roSGNode", "Node")
    m.scene.addFields({ toast: {} })
    m.top = { item: { id: "item1" }, scene: m.scene, getScene: t_sh_scene }
    m.opts = { sub: 3, burn: false }
    m.closing = false
    m.subGen = 1
    m.subFresh = 0
    m.subWhole = {}
    m.subCacheKey = "k"
    m.subLoadReplay = false
    m.subLoadClock = invalid
    m.subsOn = false
    m.subFetching = true
    m.subFailed = false
    m.subAutoRetried = false
    m.subUpTo = 0.0
    m.video = { position: 600.0 }
    m.loadNote = ""
    m.restarts = 0
    m.asked = []
end sub

' The first part fails, the whole track is asked, and that fails too
sub t_sh_fail(code as integer)
    onSubProbe(t_sh_answer(code, "piece"))
    t_eq(m.asked, ["whole"], "the first part failed: the whole track is asked")
    onSubProbe(t_sh_answer(code, "whole"))
    t_eq(m.asked.count(), 1, "nothing more is asked")
end sub

function t_sh_answer(code as integer, part as string) as object
    return { code: code, tag: { kind: "subProbe", itemId: "item1", index: 3, replay: false, gen: 1, part: part, endSec: 900.0, cacheKey: "k", fresh: 0 } }
end function

' (called as m.top.getScene(): m is the fake m.top)
function t_sh_scene() as object
    return m.scene
end function

sub requestSubPart(part as string, index as integer, forReplay as boolean, endSec as float, readFrom as string, delayMs = 0 as integer)
    m.asked.push(part)
end sub

sub restartAt(at as float)
    m.restarts = m.restarts + 1
end sub

sub updateSubNote()
end sub
