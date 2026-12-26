' A helper node for tests/brs/look-tokens.brs (component LookGlobal): Main has no m.global, so this node saves a
' theme choice as Settings does and shares Theme.get() with the components.

sub init()
end sub

' Interface: Settings' Theme and Background choices, read back into m.global.theme
function choose(a as object) as object
    Util_writeText("uiTheme", a.theme)
    Util_writeText("background", a.background)
    look = Theme_get()
    if m.global.hasField("theme") then m.global.theme = look else m.global.addFields({ theme: look })
    return look
end function

' Interface: the tokens components read now
function shades(a = invalid as dynamic) as object
    return { mono: Theme_mono(), tones: Theme_tones() }
end function
