' The player around the Playback Info and settings subs (tests/scripts/player-overlay.test.js). The timer is a plain
' record (its control and duration are what the subs set); reading the facts and asking the server are counted.
sub init()
    m.pbInfo = invalid
    m.pbTimer = { control: "", duration: 1.5 }
    m.reads = 0
    m.asks = 0
    m.picker = invalid
    m.closing = false
    m.osdShown = false
    m.osd = m.top.createChild("Group")
    m.still = { visible: false }
    m.errorBox = { visible: false }
    m.upNext = { visible: false }
    m.subLayer = { visible: true, cueActive: false }
    m.devCaps = invalid
end sub

function panel(a as object) as object
    if a.op = "theme"
        m.global.addFields({ theme: Theme_get() })
        return {}
    else if a.op = "on"
        togglePlaybackInfo()
    else if a.op = "onFromMenu"
        m.closing = false
        togglePlaybackInfo()
        m.reads = 0
        m.picker = {}
        togglePlaybackInfo()
    else if a.op = "tick"
        refreshPlaybackInfo()
    else if a.op = "menu"
        m.picker = {}
        placePlaybackInfo()
    else if a.op = "menuClosed"
        m.picker = invalid
        placePlaybackInfo()
    else if a.op = "closing"
        m.closing = true
        m.picker = invalid
        placePlaybackInfo()
    end if
    return { reads: m.reads, asks: m.asks, timer: m.pbTimer.control, duration: m.pbTimer.duration, visible: m.pbInfo.visible }
end function

function prefs(a as object) as object
    if a.op = "raw" then createObject("roRegistrySection", "Cove").write("jumpSeconds", "15")
    if a.op = "save" then Util_writeText("jumpSeconds", a.value)
    if a.op = "reset" then Util_deletePref("jumpSeconds")
    if a.op = "account"
        Util_writeAll([{ k: "active", v: "s1" }, { k: "pscope", v: "u1" }])
        refreshPrefs()
        ' (the session's copy only, as a save of the account cache would also count as a change)
        Account_writeSession({ "s1:u1": { autoNext: "off", ok: true } })
    end if
    refreshPrefs()
    return m.pf
end function

function caps(a as object) as object
    if a.op <> "read"
        c = m.global.deviceCaps
        if c <> invalid
            c.caps.model = "marked"
            if a.op = "display" then c.key = "another display"
            m.global.deviceCaps = c
        end if
    end if
    return playerCaps()
end function

function playbackInfoLines() as object
    m.reads = m.reads + 1
    return [{ k: "Title", v: "Film" }, { k: "Position", v: m.reads.toStr() }]
end function

sub askSessionInfo()
    m.asks = m.asks + 1
end sub

sub sizeTitleBlock()
end sub
