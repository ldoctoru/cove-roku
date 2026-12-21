sub Main()
    t_begin("editor")
    t_case("cancel_without_writes")
    sec = createObject("roRegistrySection", "Cove")
    sec.write("pscope", "alpha")
    m.top = createObject("roSGNode","Group")
    m.top.createChild("Group").id = "preview"
    m.top.createChild("Group").id = "controls"
    m.top.addFields({config:HomeLayout_draft("srv",[]), applied:true})
    init()
    openDraft()
    for i = 1 to 5
        onKeyEvent("down",true)
    end for
    onKeyEvent("right",true)
    t_eq(m.d.homeDensity,"9","adjust")
    t_eq(Util_readText("homeDensity"),"","not saved yet")
    onKeyEvent("back",true)
    t_ok(not m.top.applied,"discard event")
    t_eq(Util_readText("homeDensity"),"","back writes nothing")
    t_case("apply_reorder_and_visibility")
    m.top.config = HomeLayout_draft("srv",[])
    openDraft()
    for i = 1 to 7
        onKeyEvent("down",true)
    end for
    onKeyEvent("right",true)
    t_eq(m.index,8,"cursor follows row")
    t_eq(m.d.order[1],"resume","row moved")
    onKeyEvent("OK",true)
    t_ok(not m.d.flags.resume,"hidden")
    for i = 9 to m.endRows
        onKeyEvent("down",true)
    end for
    onKeyEvent("OK",true)
    t_ok(m.top.applied,"apply")
    t_ok(not HomeLayout_isOn("srv","resume"),"saved visibility")
    t_eq(HomeLayout_orderedIds("srv",[])[1],"resume","saved order")
    root = createObject("roSGNode","ContentNode")
    for each id in ["resume","favorites"]
        row = root.createChild("ContentNode")
        row.addFields({rowId:id})
        card = row.createChild("ContentNode")
        card.title = id
        card.addFields({itemType:"Movie",favorite:id="favorites",backdrop:"fixture"})
    end for
    m.top.addFields({content:root})
    m.d.source = "favorites"
    refreshPreview()
    t_eq(m.preview.getChild(1).text,"favorites","preview follows source")
    m.d.source = "rows"
    m.d.flags.favorites = false
    refreshPreview()
    t_ok(m.preview.getChild(1).text <> "resume","hidden row cannot supply banner")
    t_end()
end sub
