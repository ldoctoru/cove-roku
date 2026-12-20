' Run the deployed Library and See All timers and completion handlers, with the
' memory release in between. The animation nodes only record their instructions.
sub Main()
    t_begin("backdrop-recovery")
    t_case("warning_before_ready")
    m.global = createObject("roSGNode", "Node")
    m.global.addFields({ backdropStyle: "dim" })
    m.top = createObject("roSGNode", "Group")
    m.bdFront = m.top.createChild("Poster")
    m.bdFront.id = "bdA"
    m.bdFront.opacity = 0
    m.bdBack = m.top.createChild("Poster")
    m.bdBack.id = "bdB"
    m.bdBack.opacity = 0.4
    m.bdBack.uri = "https://example.org/previous"
    for each id in ["bdIn", "bdOut", "bdFade"]
        node = m.top.createChild("Node")
        node.id = id
        node.addFields({ fieldToInterp: "", keyValue: [], control: "" })
    end for
    m.bdUrl = ""
    m.bdPending = "https://example.org/incoming"
    m.viewGen = 1
    m.bdPendingGen = 1
    onBackdropTimer()
    t_eq(m.bdFront.uri, m.bdPending, "timer assigned the incoming poster")
    clearHiddenBackdrops(m.top)
    m.bdFront.loadStatus = "ready"
    onBackdropLoaded()
    t_eq(m.top.findNode("bdFade").control, "start", "ready starts the fade without a key")
    t_eq(m.top.findNode("bdIn").fieldToInterp, "bdA.opacity", "incoming surface fades in")
    t_eq(m.bdBack.uri, "https://example.org/previous", "visible surface retained")
    t_end()
end sub
