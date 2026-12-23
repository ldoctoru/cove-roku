' (review19 PR6) A details page for tests/brs/details-look.brs (component DetailsLogoPage): the deployed DetailsScreen
' applyLogo, clearLogo, onLogoLoaded, swapLogo and showLogo (the logo, with its spare, over the title) and
' wrapOverview and placeMore (the cut description and MORE) run in this component on real Posters and Labels, so
' the logos' loadStatus observer fires as on the device when Main sets a Poster's fields. Faked here: layoutHeader.

sub init()
    if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get() })
    col = m.top.createChild("Group")
    m.logo = col.createChild("Poster")
    m.logo.id = "logo"
    m.logo.visible = false
    m.logoNext = col.createChild("Poster")
    m.logoNext.id = "logoNext"
    m.logoNext.visible = false
    t = col.createChild("Label")
    t.id = "title"
    t.text = "Northern Lights"
    for each id in ["ovMeasure", "ovMore"]
        l = col.createChild("Label")
        l.id = id
        l.font = Theme_monoFont("regular", 26)
    end for
    m.top.findNode("ovMore").font = Theme_monoFont("bold", 22)
    m.logo.observeField("loadStatus", "onLogoLoaded")
    m.logoNext.observeField("loadStatus", "onLogoLoaded")
    m.logoH = 150
    m.logoReady = false
    m.logoWant = ""
    m.ovLimit = 1200
    m.ovMore = false
    m.ovWidth = 0
    m.moreW = 0
    m.state = "buttons"
    m.layouts = 0
end sub

function logo(a as object) as object
    applyLogo(a.uri)
    return probe(invalid)
end function

function clear(a as dynamic) as object
    clearLogo()
    return probe(invalid)
end function

' A Poster's picture answered: "spare" (the one loading) or "shown", ready (with its bitmap size) or failed
function deliver(a as object) as object
    p = m.logo
    if a.which = "spare" then p = m.logoNext
    p.bitmapWidth = a.w
    p.bitmapHeight = a.h
    p.loadStatus = a.status
    return probe(invalid)
end function

' The logo node let go by the last swap (its picture an earlier one's) reports a late ready
function deliverOld(a as dynamic) as object
    p = m.logoNext
    p.bitmapWidth = 400
    p.bitmapHeight = 100
    p.loadStatus = "ready"
    return probe(invalid)
end function

function probe(a as dynamic) as object
    return { shown: m.logo.uri, shownVisible: m.logo.visible, spare: m.logoNext.uri, spareVisible: m.logoNext.visible, ready: m.logoReady, titleVisible: m.top.findNode("title").visible, w: m.logo.width, h: m.logo.height, want: m.logoWant }
end function

function overview(a as object) as object
    kind = "Movie"
    if a.type <> invalid then kind = a.type
    Prefs_setFlag("hideSpoilers", a.spoilers = true)
    m.spoilerClock = invalid
    lines = wrapOverview(a.text, 3)
    placeMore({ Overview: a.text, Type: kind, UserData: { Played: a.played = true } }, lines)
    more = m.top.findNode("ovMore")
    return { lines: lines, more: m.ovMore, moreVisible: more.visible, moreX: more.translation[0], moreY: more.translation[1], moreW: m.moreW }
end function

sub layoutHeader()
    m.layouts = m.layouts + 1
end sub
