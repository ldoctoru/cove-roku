' (review19 PR5) A See All page for tests/brs/ok-details.brs (component OkSeeAll): the deployed SeeAllScreen
' onSelected (OK on a card), isUnairedCard and onKeyEvent (the Play key) run on this page. Faked here: the grid as a
' focusable Group with the MarkupGrid fields, quickAction (the Play key's action) and pageJump.

sub init()
    m.grid = m.top.createChild("Group")
    m.grid.focusable = true
    m.grid.addFields({ itemSelected: -1, itemFocused: 0 })
    m.grid.addField("content", "node", false)
    m.quickAsked = ""
end sub

function oks_node(f as object) as object
    c = createObject("roSGNode", "ContentNode")
    c.addFields({ itemId: "", itemType: "", collectionType: "", title: "", meta: "", heroMeta: "", chip: "", overview: "", backdrop: "", logo: "", progress: 0.0, landscape: false, favorite: false, played: false, unplayed: 0, timeLeft: "", resumeAt: 0.0, resumable: false, episode: "" })
    extra = {}
    for each k in f
        if c.hasField(k) then c.setField(k, f[k]) else extra[k] = f[k]
    end for
    if extra.count() > 0 then c.addFields(extra)
    return c
end function

sub oks_fill(cards as object, at as integer)
    root = createObject("roSGNode", "ContentNode")
    for each f in cards
        root.appendChild(oks_node(f))
    end for
    m.grid.content = root
    m.grid.itemSelected = at
    m.grid.itemFocused = at
end sub

function choose(a as object) as dynamic
    oks_fill(a.cards, a.at)
    m.top.action = {}
    onSelected()
    return ok_act()
end function

function press(a as object) as object
    oks_fill(a.cards, a.at)
    m.top.action = {}
    m.quickAsked = ""
    m.grid.setFocus(true)
    used = onKeyEvent(a.key, true)
    return { used: used, action: ok_act(), asked: m.quickAsked }
end function

' The action the page sent since the reset ({}), or invalid
function ok_act() as dynamic
    a = m.top.action
    if not Util_isAA(a) or a.id = invalid then return invalid
    return a
end function

function quickAction(card as dynamic) as dynamic
    if card = invalid then return invalid
    m.quickAsked = card.itemId
    return { id: "quickplay", itemId: card.itemId, itemType: card.itemType, title: card.title }
end function

sub pageJump(forward as boolean)
end sub
