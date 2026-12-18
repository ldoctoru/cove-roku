' (review19 PR8) Favorites for tests/brs/ok-cards.brs (component OkFavorites): the deployed FavoritesScreen onSelected
' (OK on a card of the selected tab's MarkupGrid) runs on this page. Faked here: the grid as a Group with its content
' and itemSelected. choose takes ok-cards' rows: row at[0] is the tab shown, at[1] the card in its grid.

sub init()
    m.grid = m.top.createChild("Group")
    m.grid.focusable = true
    m.grid.addFields({ itemSelected: 0, itemFocused: 0 })
    m.grid.addField("content", "node", false)
end sub

function okf_node(f as object) as object
    c = createObject("roSGNode", "ContentNode")
    c.addFields({ itemId: "", itemType: "", collectionType: "", title: "", meta: "", heroMeta: "", chip: "", overview: "", backdrop: "", logo: "", progress: 0.0, landscape: false, favorite: false, played: false, unplayed: 0, timeLeft: "", resumeAt: 0.0, resumable: false, episode: "" })
    extra = {}
    for each k in f
        if c.hasField(k) then c.setField(k, f[k]) else extra[k] = f[k]
    end for
    if extra.count() > 0 then c.addFields(extra)
    return c
end function

function choose(a as object) as dynamic
    root = createObject("roSGNode", "ContentNode")
    for each f in a.rows[a.at[0]]
        root.appendChild(okf_node(f))
    end for
    m.grid.content = root
    m.grid.itemSelected = a.at[1]
    m.grid.itemFocused = a.at[1]
    m.top.action = {}
    onSelected()
    act = m.top.action
    if not Util_isAA(act) or act.id = invalid then return invalid
    return act
end function
