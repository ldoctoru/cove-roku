sub Main()
    t_begin("discovery")
    m.srv = {id:"srv",userId:"child",maxRating:"PG",hideUnrated:true}
    m.because = {before:{}}
    safe = {Id:"ok",Name:"Allowed",Type:"Movie",OfficialRating:"G"}
    blocked = {Id:"no",Name:"Blocked",Type:"Movie",OfficialRating:"R"}
    child = {Id:"visible",Type:"Movie",Name:"Visible",OfficialRating:"PG"}
    m.played = [blocked,safe]
    m.rec = [{RecommendationType:"BecauseYouWatched",BaselineItemName:"Blocked",Items:[child]}, {RecommendationType:"SimilarToRecentlyPlayed",BaselineItemName:"Allowed",CategoryId:"opaque",Items:[blocked,child,child]}]
    m.similar = []
    t_case("permitted_history_and_children_only")
    root = t_discover()
    t_eq(root.getChildCount(),1,"one permitted group")
    t_eq(root.getChild(0).rowId,"because:ok","verified item id")
    t_eq(root.getChild(0).title,"Because You Watched Allowed","no restricted heading")
    t_eq(root.getChild(0).getChildCount(),1,"unique allowed cards")
    t_eq(root.getChild(0).getChild(0).title,"Visible","no blocked art or text input")
    t_eq(m.calls,0,"no similar")
    t_case("malformed_falls_back_to_checked_seed")
    m.rec = [{RecommendationType:"BecauseYouWatched",BaselineItemName:"Blocked",Items:["malformed"]}]
    m.similar = [child,blocked]
    root = t_discover()
    t_eq(m.calls,1,"one fallback")
    t_ok(m.lastPath.instr("/Items/ok/Similar?")=0,"safe id")
    t_eq(root.getChild(0).rowId,"because:ok","stable fallback id")
    t_eq(root.getChild(0).getChildCount(),1,"fallback filtered")
    m.similar = []
    t_eq(t_discover().getChildCount(),0,"empty Similar omitted")
    m.recDenied = true
    m.similar = [child]
    t_eq(t_discover().getChildCount(),0,"denied")
    t_eq(m.calls,0,"no fallback on denial")
    m.recDenied = false
    m.played = [blocked]
    t_eq(t_discover().getChildCount(),0,"blocked history")
    t_eq(m.calls,0,"no fallback for blocked seed")
    m.srv = {id:"srv",userId:"adult"}
    safe.Id = "../invalid"
    m.played = [safe]
    m.rec = [{RecommendationType:"BecauseYouWatched",BaselineItemName:"Allowed",Items:[child]}]
    t_eq(t_discover().getChildCount(),0,"malformed history cannot name a row")
    t_end()
end sub

function t_discover() as object
    m.calls = 0
    m.top = {content:createObject("roSGNode","ContentNode"),becauseAge:-1,authFailed:false,rowsAdded:0}
    loadBecause()
    return m.top.content
end function

function getList(path as string, fallback as string) as string
    return path
end function

sub queueRow(title as string, path as string, wide as boolean)
    list = m.similar
    if title = "rec"
        list = m.rec
    else if title = "played"
        list = m.played
    else
        m.calls = m.calls + 1
        m.lastPath = path
    end if
    m.pendingRows.push({title:title,list:list})
end sub

sub fetchQueued(late as boolean)
end sub

sub addRow(root as object, title as string, list as object, wide as boolean, preset as dynamic)
    if list.count() = 0 then return
    row = root.createChild("ContentNode")
    row.title = title
    for each child in list
        row.createChild("ContentNode").title = child.Name
    end for
end sub
