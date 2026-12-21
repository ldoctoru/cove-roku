sub init()
    m.gen = 1
    m.viewGen = 0
    m.sort = "year"
    m.order = "desc"
    m.show = "watched"
    m.favorites = true
    m.letter = "Z"
    m.genre = "A&B"
    m.group = false
    m.rows = m.top.createChild("Group")
    m.rows.addField("content", "node", false)
    m.rows.addFields({rowItemFocused:[0,0],jumpToRowItem:[0,0],rowItemSelected:[0,0]})
    m.skeleton = {active:true}
    m.status = {visible:false}
    m.requests = {}
    m.waiting = 0
    m.failedRows = {}
    m.fullRows = {}
    m.lists = {}
end sub

function paths(a as object) as object
    m.tab = "main"
    if a.mode = "collections" then m.tab = "collections"
    if a.mode = "browse" then loadGenres()
    offset = 36
    if a.mode = "person" then offset = 132
    loadPage(offset,96)
    return {primary:m.task.path, fallback:m.task.fallback, genres:m.genreTask.path}
end function

function filmography(a as object) as object
    m.top.person = {id:"person-1",name:"Person"}
    requestCredits("movies")
    requestCredits("shows")
    shows = m.requests.shows
    movies = m.requests.movies
    holder = createObject("roSGNode","ContentNode")
    card = holder.createChild("ContentNode")
    card.title = "Show"
    card.addFields({itemId:"show1"})
    shows.result = {nodes:holder,served:1}
    first = m.rows.content.getChild(0).title
    shows.error = "duplicate"
    movies.error = "timeout"
    failed = m.rows.content.getChild(0).getChild(0).title
    onSelected()
    retried = m.waiting
    holder = createObject("roSGNode","ContentNode")
    for i = 1 to 100
        card = holder.createChild("ContentNode")
        card.addFields({itemId:"movie" + i.toStr()})
    end for
    m.requests.movies.result = {nodes:holder,served:100}
    return {first:first, failed:failed, retried:retried, more:m.rows.content.getChild(0).getChild(100).title, kept:m.rows.content.getChild(1).getChild(0).title, pending:m.waiting}
end function
