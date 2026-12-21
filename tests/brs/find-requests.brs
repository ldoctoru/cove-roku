sub Main()
    t_begin("find-requests")
    for each adapter in ["emby", "jellyfin"]
        t_case(adapter + "_requests")
        page = createObject("roSGNode", "FindRequests")
        page.server = {userId:"viewer",type:adapter,url:"fixture",id:"server"}
        page.library = {id:"lib",collectionType:"movies"}
        r = page.callFunc("paths", {mode:"browse"})
        for each part in ["UserId=viewer","ParentId=lib","IncludeItemTypes=Movie"]
            t_ok(r.genres.instr(part) >= 0, "genre listing " + part)
        end for
        for each path in [r.primary,r.fallback]
            for each part in ["ParentId=lib","StartIndex=36","Limit=96","Genres=A%26B","IsPlayed,IsFavorite","NameStartsWith=Z"]
                t_ok(path.instr(part) > 0, "both routes keep " + part)
            end for
            t_ok(path.instr("Years=") < 0 and path.instr("MinCommunityRating=") < 0 and path.instr("Width=") < 0, "no unverified facets")
        end for
        r = page.callFunc("paths", {mode:"collections"})
        t_ok(r.primary.instr("ParentId=lib") > 0 and r.primary.instr("IncludeItemTypes=BoxSet") > 0, "collections stay in library")
        page.library = {id:"",feed:"person",tagId:"person-1",tagTypes:"Series"}
        r = page.callFunc("paths", {mode:"person"})
        t_ok(r.primary.instr("PersonIds=person-1") > 0 and r.primary.instr("IncludeItemTypes=Series") > 0, "More scoped by credit and type")
        t_ok(r.primary.instr("StartIndex=132") > 0 and r.primary.instr("EnableTotalRecordCount=false") > 0, "page beyond 100")
        t_case(adapter + "_progressive")
        r = page.callFunc("filmography", {})
        t_eq(r.first, "Shows", "shows visible before movies")
        t_eq(r.failed, "Retry Movies", "sibling retry")
        t_eq(r.retried, 1, "only movies retried")
        t_eq(r.more, "More Movies", "full page has action")
        t_eq(r.kept, "Show", "successful sibling retained")
        t_eq(r.pending, 0, "duplicate ignored")
    end for
    t_end()
end sub
