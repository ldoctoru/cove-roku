sub Main()
    t_begin("home-backdrop-recovery")
    t_case("warning_with_ready_queued")
    m.global = createObject("roSGNode", "Node")
    m.global.addFields({ backdropStyle: "dim", startupDone: true })
    page = createObject("roSGNode", "Group")
    m.top = { visible: true, released: false, page: page, findNode: function(id as string) as object
        return m.page.findNode(id)
    end function, getScene: function() as object
        return { memEvent: { level: "low" } }
    end function }
    m.bdA = page.createChild("Poster")
    m.bdA.id = "bdA"
    m.bdA.opacity = 0
    m.bdA.addFields({ artToken: -1 })
    m.bdB = page.createChild("Poster")
    m.bdB.id = "bdB"
    m.bdB.uri = "https://example.org/previous"
    m.front = m.bdB
    m.artGeneration = 2
    m.wantBackdrop = ""
    m.xfade = { control: "" }
    for each id in ["xfadeA", "xfadeB"]
        node = page.createChild("Node")
        node.id = id
        node.addFields({ keyValue: [] })
    end for
    uri = "https://example.org/incoming"
    showBackdrop(uri)
    m.bdA.loadStatus = "ready"
    clearHiddenBackdrops(page)
    ev = { poster: m.bdA, getRoSGNode: function() as object
        return m.poster
    end function, getData: function() as string
        return "ready"
    end function }
    onBackdropLoaded(ev)
    t_eq(m.front.uri, uri, "queued ready selects the current title")
    t_eq(m.bdA.opacity, 1, "incoming is visible under low memory")
    t_eq(m.bdB.uri, "", "previous image retired")
    t_end()
end sub
