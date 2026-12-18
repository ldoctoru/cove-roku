' (review19 PR9) Stand-ins for tests/scripts/settings-look.test.js: PinFlow (counts the notices and PIN steps asked
' for, and whether it was told to retire) and DiagnosticsScreen (its interface only), plus SetGlobal (m.global.theme
' for the Settings page, made first: Main has no m.global).

sub init()
    if m.top.hasField("notices")
        m.top.observeField("request", "sf_request")
        m.top.observeField("retire", "sf_retire")
    end if
    if m.top.subtype() = "SetGlobal"
        if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get() })
        ' (main.bs's log fields: logAsk asks for the ring's copy, coveLog carries it; logAsks counts the asks here)
        if m.top.hasField("logs") and not m.global.hasField("logAsk")
            m.global.addField("logAsk", "integer", true)
            m.global.addField("coveLog", "assocarray", true)
            m.global.addFields({ logAsks: 0 })
            m.global.observeField("logAsk", "sf_logAsk")
        end if
    end if
end sub

sub sf_logAsk()
    m.global.logAsks = m.global.logAsks + 1
end sub

' Interface (SetGlobal): { lines } the ring's copy delivered, as main.bs answers logAsk
function deliverLog(a as object) as object
    gen = m.global.logAsk
    if a.gen <> invalid then gen = a.gen
    m.global.coveLog = { gen: gen, lines: a.lines }
    return {}
end function

sub sf_request()
    q = m.top.request
    if Util_isAA(q) and Util_toText(q.goal) = "notice"
        m.top.notices = m.top.notices + 1
    else
        m.top.asks = m.top.asks + 1
    end if
end sub

sub sf_retire()
    if m.top.retire = true then m.top.retired = true
end sub
