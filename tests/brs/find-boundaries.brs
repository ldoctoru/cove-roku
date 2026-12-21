' Real ItemsTask.work with fixture transport. No request leaves this interpreter.
sub Main()
    t_begin("find-boundaries")
    for each adapter in ["emby", "jellyfin"]
        t_case(adapter + "_scoped_fallback")
        setupList(adapter)
        m.answers = [{code:404}, {code:200,json:{Items:[
            {Id:"ok",Name:"Allowed",Type:"Movie",OfficialRating:"G"},
            {Id:"blocked",Name:"Blocked",Type:"Movie",OfficialRating:"R",CommunityRating:10,ImageTags:{Primary:"private"}},
            {Id:"orphan",Name:"Orphan",Type:"Episode"}
        ]}}]
        work()
        t_eq(m.paths.count(), 2, "one fallback after 404")
        for each path in m.paths
            t_ok(path.instr("ParentId=lib") >= 0 and path.instr("MaxOfficialRating=PG") >= 0, "scope and limit retained")
        end for
        t_eq(m.top.error, "", "valid envelope")
        if m.top.result <> invalid
            t_eq(m.top.result.served, 3, "offset before local checks")
            t_ok(m.top.result.unknownTotal, "no invented total")
            cards = m.top.result.nodes
            t_eq(cards.getChildCount(), 1, "no restricted cards or art")
            t_eq(Speak_card(cards.getChild(0)), "Allowed", "only permitted speech")
        end if
        t_case(adapter + "_denial_or_malformed")
        for each reply in [{code:401},{code:403},{code:200,json:{}},{code:200,json:{Items:"wrong"}},{code:200,json:{Items:[{}]}},{code:-1,error:"timeout"}]
            setupList(adapter)
            m.answers = [reply]
            work()
            t_eq(m.paths.count(), 1, "never widen a refusal or malformed response")
            t_ok(Util_field(m.top.result, "nodes") = invalid and m.top.error <> "", "distinct from empty success")
        end for
        setupList(adapter)
        m.answers = [{code:200,json:{Items:[]}}]
        work()
        t_ok(m.top.error = "" and m.top.result <> invalid, "empty success")
        for each directory in ["person", "names"]
            setupList(adapter)
            m.top.kind = directory
            work()
            t_eq(m.paths.count(), 0, "no directory probe under limit")
        end for
    end for
    t_end()
end sub

sub setupList(adapter as string)
    m.paths = []
    m.top = createObject("roSGNode", "Node")
    m.top.addFields({server:{type:adapter,userId:"u",id:"s",maxRating:"PG"},path:"/Users/u/Items?ParentId=lib",fallback:"/Items?userId=u&ParentId=lib",kind:"",gen:1,startIndex:0,viewGen:1,error:"",paged:true})
    m.top.addField("result", "assocarray", false)
end sub

function getList(srv as object, path as string) as object
    m.paths.push(path)
    return m.answers.shift()
end function
