' (review19 PR5) One stub for the other card lists in tests/brs/ok-cards.brs (components OkSearch, OkFavorites,
' OkPerson, OkNotices): each runs its screen's deployed onSelected (OK on a card of its RowList). Faked here: the
' RowList as a Group with its content (rows of cards) and rowItemSelected, under both names the screens use (m.rows,
' Search's m.grid).

sub init()
    m.rows = m.top.createChild("Group")
    m.rows.focusable = true
    m.rows.addFields({ rowItemSelected: [0, 0], rowItemFocused: [0, 0] })
    m.rows.addField("content", "node", false)
    m.grid = m.rows
    m.dimmed = false
    m.keyboard = {text:"word"}
    m.shownTerm = "word"
    m.released = false
end sub

function okr_node(f as object) as object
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
    for each r in a.rows
        row = root.createChild("ContentNode")
        for each f in r
            row.appendChild(okr_node(f))
        end for
    end for
    m.rows.content = root
    m.rows.rowItemSelected = a.at
    m.rows.rowItemFocused = a.at
    m.top.action = {}
    onSelected()
    act = m.top.action
    if not Util_isAA(act) or act.id = invalid then return invalid
    return act
end function
