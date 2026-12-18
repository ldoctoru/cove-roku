' (review19 PR8 rework) A helper node for tests/brs/find-tile.brs (component FindGlobal): Main has no m.global, so
' this node arms and reads the picture-failure report (m.global.imageFailed, PicMem.reportFail) the tiles send.

sub init()
end sub

' Interface: the report field present and empty
function arm(a = invalid as dynamic) as object
    if not m.global.hasField("imageFailed") then m.global.addFields({ imageFailed: {} })
    m.global.imageFailed = {}
    return {}
end function

' Interface: the last report ({ kind, w, h, status }; {} when none since arm)
function lastFail(a = invalid as dynamic) as object
    r = m.global.imageFailed
    if r = invalid then return {}
    return r
end function
