sub Main()
    t_begin("pictures")
    m.global = createObject("roSGNode", "Node")
    m.global.addFields({ backdropStyle: "dim", imageFailed: {} })
    for each n in [12, 1200]
        t_case("navigation " + n.toStr())
        page = createObject("roSGNode", "Group")
        page.addFields({ screenId: "library" })
        grid = page.createChild("MarkupGrid")
        root = createObject("roSGNode", "ContentNode")
        m.stack = [page]
        grid.content = PicMem_cardRoot(root, true)
        for i = 1 to n
            card = root.createChild("ContentNode")
            card.hdPosterUrl = "https://example.org/a"
            card.addFields({ liveRev: 0 })
        end for
        changed = holdCards(page)
        t_eq(changed, 1, "one list toggled on cover")
        t_eq(holdCards(page), 0, "repeat warning leaves covered root alone")
        t_eq(card.hdPosterUrl, "https://example.org/a", "cover leaves model URL intact")
        restoreHeldCards(page)
        t_eq(root.picturesHidden, false, "original root restored")
        writes = 0
        for i = 0 to n - 1
            writes = writes + root.getChild(i).liveRev
        end for
        print "operations "; n; " revision writes "; writes
        t_eq(writes, 0, "round trip revision writes " + n.toStr())
        holdCards(page)
        late = root.createChild("ContentNode")
        late.hdPosterUrl = "https://example.org/late"
        t_ok(root.hasField("picturesHidden") and root.picturesHidden = true, "append inherits hidden root")
        grid.content = PicMem_cardRoot(createObject("roSGNode", "ContentNode"), false)
        replacement = grid.content.createChild("ContentNode")
        replacement.hdPosterUrl = "https://example.org/new"
        holdCards(page)
        t_ok(grid.content.hasField("picturesHidden") and grid.content.picturesHidden = true, "warning covers replacement")
        replacement.hdPosterUrl = "https://example.org/current"
        restoreHeldCards(page)
        t_eq(replacement.hdPosterUrl, "https://example.org/current", "current URL wins")
        t_eq(grid.content.picturesHidden, false, "replacement restored")
        t_eq(root.picturesHidden, true, "obsolete root never restored")
        holdCards(page)
        m.stack = []
        restoreHeldCards(page)
        t_eq(grid.content.picturesHidden, true, "detached page cannot restore")
    end for
    for each sid in ["home", "library", "seeall"]
        t_case(sid)
        s = createObject("roSGNode", "Group")
        s.addFields({ screenId: sid })
        p = s.createChild("Poster")
        p.id = "bdA"
        p.opacity = 0
        p.uri = "https://example.org/incoming"
        old = s.createChild("Poster")
        old.id = "bdB"
        old.opacity = 0
        old.uri = "https://example.org/old"
        PicMem_targetBackdrop(old, p)
        PicMem_targetBackdrop(p, old)
        clearHiddenBackdrops(s)
        t_eq(p.uri, "https://example.org/incoming", "incoming survives recovery through ready")
        t_eq(old.uri, "", "unused surface released")
    end for
    t_case("details")
    m.top = createObject("roSGNode", "Group")
    m.cinematic = true
    m.artLow = { uri: "" }
    m.artImg = { uri: "", loadStatus: "failed" }
    m.artLowSource = "https://example.org/preview"
    m.artSource = "https://example.org/full"
    m.artFallback = ""
    m.artLowFallback = ""
    renderHeaderArt()
    t_ok(m.artLow.uri = "" and m.artImg.uri = "", "cinematic header decodes neither foreground layer")
    m.cinematic = false
    renderHeaderArt()
    t_eq(m.artLow.uri, m.artLowSource, "failed full retains preview")
    m.top.visible = false
    renderHeaderArt()
    t_eq(m.artLow.uri, "", "hidden preview")
    t_eq(m.artImg.uri, "", "hidden full")
    m.artSource = "https://example.org/replaced"
    renderHeaderArt()
    t_eq(m.artImg.uri, "", "late hidden update")
    m.top.visible = true
    renderHeaderArt()
    t_eq(m.artImg.uri, m.artSource, "current full restored")
    m.artImg.loadStatus = "ready"
    renderHeaderArt()
    t_eq(m.artLow.uri, "", "ready full retires preview")
    m.artImg.loadStatus = "failed"
    onHeaderStatus()
    t_eq(m.artLow.uri, m.artLowSource, "failed full brings preview back")
    m.artSource = "https://example.org/Images/Backdrop/0"
    m.artFallback = "https://example.org/poster"
    m.global.backdropStyle = "off"
    renderHeaderArt()
    t_eq(m.artImg.uri, m.artFallback, "Off uses current non-backdrop fallback")
    m.isReleased = true
    renderHeaderArt()
    t_eq(m.artImg.uri, "", "released page cannot repopulate")
    t_case("recovery")
    h = createObject("roSGNode", "Group")
    h.addFields({ screenId: "home", reloadPictures: false })
    m.stack = [h, page]
    m.imgGate = {}
    m.now = 1000
    for each kind in ["logo", "backdrop", "card"]
        m.memWarnAt = 990
        if kind = "card" then m.memWarnAt = 1
        m.picReloadAt = 0
        m.failsSinceWarn = 0
        m.homePicsWanted = false
        m.global.imageFailed = { kind: kind, w: 1, h: 2, status: "failed" }
        onImageFailed()
        t_ok(not m.homePicsWanted, "no deferred recovery for unrelated or expired " + kind)
    end for
    m.memWarnAt = 990
    onImageFailed()
    t_ok(m.homePicsWanted, "card within warning window defers")
    m.stack = [h]
    ev = { node: h, getRoSGNode: function() as object
        return m.node
    end function, getData: function() as boolean
        return true
    end function }
    onScreenVisible(ev)
    t_ok(h.reloadPictures and not m.homePicsWanted, "uncover consumes pending recovery")
    h.reloadPictures = false
    onScreenVisible(ev)
    onImageFailed()
    t_ok(not h.reloadPictures and not m.homePicsWanted, "once per warning")
    m.now = 1600
    m.memWarnAt = 1599
    onImageFailed()
    t_ok(h.reloadPictures, "new warning and elapsed throttle reload visible Home")
    t_end()
end sub

function nowSecs() as integer
    return m.now
end function

function top() as object
    return m.stack.peek()
end function

function topIs(id as string) as boolean
    return top().screenId = id
end function

' This test page has no backdrop component.
function hasStyledBackdrop(s as object) as boolean
    return false
end function
