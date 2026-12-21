sub Main()
    t_begin("find-library")
    m.global = createObject("roSGNode", "Node")
    m.top = {library:{id:"lib",collectionType:"movies"},server:{url:"fixture",userId:"u"},released:false}
    m.tab = "main"
    m.defShow = "watched"
    m.defSort = "name"
    m.show = "unwatched"
    m.favorites = true
    m.genre = "A & B"
    m.letter = "#"
    m.group = true
    m.reloads = 0
    m.draws = 0
    t_case("scoped_queries")
    for each sort in ["name","added","year","rating"]
        m.sort = sort
        for each direction in ["asc","desc"]
            m.order = direction
            t_ok(sortQuery().instr("SortOrder=") >= 0, "server order")
            t_eq(filterQuery(), "&Filters=IsUnplayed,IsFavorite&Genres=A%20%26%20B&NameLessThan=A", "combined filters")
        end for
    end for
    t_eq(tagQuery({tagKind:"Studio",tagId:"safe-id"}), "&StudioIds=safe-id", "id")
    t_eq(tagQuery({tagKind:"Studio",tagId:"bad&id",tagName:"A|B & C"}), "&Studios=A%20B%20%26%20C", "encoded name")
    m.letter = "A"
    t_ok(filterQuery().instr("&NameStartsWith=A") > 0, "prefix")
    saveFilters()
    t_ok(LibGrid_savedFavorites(Prefs_libFilters("lib")), "favorites persisted")
    t_case("one_clear")
    resetFilters()
    t_eq(m.reloads, 1, "one reload")
    t_eq(m.draws, 1, "one redraw")
    t_eq(activeFilters(), 0, "group also reset")
    t_eq(m.sort + "/" + m.order, "rating/desc", "order kept")
    t_eq(Prefs_libFilters("lib").w, "all", "explicit All overrides watched default")
    t_case("same_index_replacement")
    content = createObject("roSGNode", "ContentNode")
    a = content.createChild("ContentNode")
    a.addFields({itemId:"first"})
    m.grid = {content:content,itemFocused:0}
    m.restoring = false
    rememberPosition()
    a.itemId = "second"
    rememberPosition()
    findPosition()
    t_eq(m.restoreId, "second", "index zero now holds a different id")
    m.sort = "year"
    findPosition()
    t_ok(not m.restoring, "new sort is independent")
    t_end()
end sub

sub drawBar()
    m.draws = m.draws + 1
end sub

sub reload()
    m.reloads = m.reloads + 1
end sub
