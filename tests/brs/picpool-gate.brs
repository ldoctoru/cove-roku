' (v1.23.0 A) A helper node for tests/brs/picpool.brs (component PicGateHelper): Main has no m.global, so this node
' writes the gate and the picture-failure report that every component, PicPool included, shares.

sub init()
end sub

' Interface: m.global.picGate = gate (the field is added on the first call)
function setGate(gate as object) as object
    if not m.global.hasField("picGate") then m.global.addFields({ picGate: gate })
    m.global.picGate = gate
    return {}
end function

' Interface: the failure report present and empty
function armFail(a = invalid as dynamic) as object
    if not m.global.hasField("imageFailed") then m.global.addFields({ imageFailed: {} })
    m.global.imageFailed = {}
    return {}
end function

' Interface: { n } how many keys the failure report holds (0 = nothing was reported)
function failCount(a = invalid as dynamic) as object
    return { n: m.global.imageFailed.count() }
end function
