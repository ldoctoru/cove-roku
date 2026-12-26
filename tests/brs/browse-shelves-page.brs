' (review19 PR5) A library page's Recommended view for tests/brs/browse-shelves.brs (component ShelfTestLibrary): the
' deployed LibraryScreen loadShelves, onShelf, onShelfError, shelfAnswered and buildShelves run on this page with a
' stand-in SeeAllTask (tests/brs/browse-shelves-task.brs: it runs nothing; the test delivers each answer). Faked
' here: the shelves (a Group with the RowList fields buildShelves sets), the status line and the panel calls
' (recorded).

sub init()
    if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get() })
    m.shelves = m.top.createChild("Group")
    m.shelves.focusable = true
    m.shelves.addFields({ rowItemSize: [], rowHeights: [], rowItemFocused: [0, 0] })
    m.shelves.addField("content", "node", false)
    m.status = m.top.createChild("Label")
    m.status.addFields({ busy: false })
    m.status.visible = false
    m.view = "recommended"
    m.inSeg = false
    m.inBar = false
    m.shelfTasks = []
    m.shelfGen = 0
    m.shelvesState = ""
    m.panel = ""
end sub

' Interface: { lib } opens the Recommended view on that library
function open(a as object) as object
    m.top.library = a.lib
    m.top.setFocus(true)
    m.prevTasks = m.shelfTasks
    loadShelves()
    return probe()
end function

' The test's answer to shelf task i: n titles, or an error (old: a task of the load before this one)
function deliver(a as object) as object
    t = m.shelfTasks[a.i]
    if a.old = true then t = m.prevTasks[a.i]
    if a.error = true
        t.error = "Couldn't load the list."
    else
        holder = createObject("roSGNode", "ContentNode")
        for k = 1 to a.n
            c = holder.createChild("ContentNode")
            c.addFields({ itemId: "t" + Util_toText(a.i) + "_" + Util_toText(k), itemType: "Movie", landscape: false })
            c.title = "Title " + Util_toText(k)
        end for
        t.result = { nodes: holder, total: a.n, served: a.n, startIndex: 0, gen: t.gen, paged: true }
    end if
    return probe()
end function

function probe(x = invalid as dynamic) as object
    rows = []
    content = m.shelves.content
    if content <> invalid
        for i = 0 to content.getChildCount() - 1
            r = content.getChild(i)
            rows.push({ title: r.title, n: r.getChildCount() })
        end for
    end if
    tasks = []
    for each t in m.shelfTasks
        tasks.push({ style: Util_toText(t.preset.style), kind: Util_toText(t.preset.kind), libId: Util_toText(t.preset.libId), limit: t.limit, start: t.startIndex, control: t.control })
    end for
    f = ""
    if m.shelves.hasFocus() then f = "shelves"
    if m.top.hasFocus() then f = "page"
    return { rows: rows, tasks: tasks, status: m.status.visible, statusText: m.status.text, panel: m.panel, state: m.shelvesState, focus: f, sizes: m.shelves.rowItemSize, heights: m.shelves.rowHeights }
end function

sub showEmpty(title as string, detail as string, buttons as object)
    m.panel = "empty:" + title + ":" + okp_ids(buttons)
end sub

sub showPanel(text as string, icon as string, buttons as object)
    m.panel = icon + ":" + text + ":" + okp_ids(buttons)
end sub

sub hidePanel()
    m.panel = ""
end sub

function okp_ids(buttons as object) as string
    ids = []
    for each b in buttons
        ids.push(b.id)
    end for
    return ids.join(",")
end function

function overlayOpen() as boolean
    return false
end function
