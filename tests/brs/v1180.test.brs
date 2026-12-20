sub test_progress_without_inventing_a_position()
    it = {UserData:{PlayedPercentage:40}}
    t_ok(Items_showsResume(it), "percentage only draws progress")
    t_eq(Items_resumeAt(it),0,"no play position")
    it.UserData.PlaybackPositionTicks = 300000000
    t_ok(not Items_showsResume(it),"30s boundary")
    it.UserData.PlaybackPositionTicks = 310000000
    it.UserData.Played = true
    t_ok(Items_showsResume(it),"watched replay")
    it.UserData.PlayedPercentage = 100
    t_ok(not Items_showsResume(it),"complete")
end sub

sub test_overlay_clearance()
    for each n in [10,11,21]
        for each x in [1184,1164]
            a = PlayerLook_infoBounds(true,false)
            t_ok(a.x+a.w <= x and a.y+90+32*n <= 1026,"both card styles")
        end for
    end for
    t_ok(not PlayerLook_infoBounds(true,true).visible,"controls")
    t_eq(PlayerLook_infoBounds(false,false).w,940,"undock")
end sub

sub test_home_return()
    rows = [{id:"a",ids:["x"]},{id:"b",ids:["z","x","y"]}]
    t_eq(formatJson(HomeLook_resolve(rows,"b","x",0,0)),"[1,1]","same id in two rows")
    t_eq(formatJson(HomeLook_resolve(rows,"b","gone",0,9)),"[1,2]","predecessor")
    t_eq(formatJson(HomeLook_resolve(rows,"gone","y",0,0)),"[1,2]","row removed")
    t_eq(HomeLook_resolve([],"gone","y",0,0),invalid,"empty")
end sub

sub test_verified_seeds()
    groups = [{name:"Blocked",baseId:"fake",items:[{Id:"x"}]},{name:"Allowed",baseId:"fake",items:[{Id:"y"},{Id:"y"}]}]
    rows = HomeLayout_verifiedGroups(groups,[{id:"ok",name:"Allowed"}])
    t_eq(rows.count(),1,"unverified seed omitted")
    t_eq(rows[0].baseId,"ok","ignore category id")
    t_eq(rows[0].items.count(),1,"duplicate child")
end sub

sub test_editor_draft()
    d = HomeLayout_draft("srv",[])
    first = d.order[0]
    HomeLayout_editRow(d,0,1)
    t_eq(d.order[1],first,"move")
    t_eq(HomeLayout_readState("srv").order.count(),0,"preview writes nothing")
    d.server = true
    HomeLayout_editRow(d,1,-1)
    t_eq(d.order[1],first,"server order locked")
end sub

sub test_editor_commit_and_rollback()
    sec = createObject("roRegistrySection", "Cove")
    sec.write("pscope", "alpha")
    d = HomeLayout_draft("srvA",[{id:"movies",title:"Movies"}])
    d.homeDensity = "9"
    d.homeRotation = "15"
    d.homeAppearance = "Text"
    d.source = "favorites"
    d.refresh = "30"
    d.cardText = "on"
    d.flags.recent = true
    d.flags.Lmovies = false
    HomeLayout_editRow(d,0,1)
    mock = createObject("roRegistrySection", "__mockFail")
    mock.write("flushes","1")
    t_ok(not HomeLayout_saveDraft(d),"interrupted")
    mock.write("flushes","0")
    t_eq(Util_readText("homeDensity"),"","rollback")
    t_ok(not HomeLayout_isOn("srvA","recent"),"row rollback")
    t_ok(HomeLayout_saveDraft(d),"apply")
    fresh = HomeLayout_draft("srvA",[{id:"movies",title:"Movies"}])
    t_eq(fresh.order[0],"nextup","order")
    t_ok(not fresh.flags.Lmovies,"pinned exception")
    t_eq(fresh.refresh,"30","refresh")
    t_eq(fresh.source,"favorites","source")
    t_eq(fresh.homeDensity,"9","density")
    t_eq(fresh.homeRotation,"15","rotation")
    t_eq(fresh.homeAppearance,"Text","appearance")
    t_eq(fresh.cardText,"on","captions")
    t_ok(not HomeLayout_isOn("srvB","recent"),"server isolation")
    sec.write("pscope","beta")
    t_eq(HomeLayout_draft("srvA",[]).homeDensity,"8","profile isolation")
    t_ok(not HomeLayout_saveDraft(fresh),"stale draft")
    t_ok(not HomeLayout_isOn("srvA","recent"),"second profile")
end sub

sub test_scrolled_window_rebases_at_edges()
    w = HomeLook_windowFor(8,4,15,3)
    t_eq(w.first,5,"forward scroll")
    t_eq(w.slot,3,"rightmost slot")
    shifted = HomeLook_windowFor(9,4,16,9-w.slot)
    t_eq(shifted.first,6,"insertion moves leading neighbor")
    t_eq(shifted.slot,3,"slot retained")
    resized = HomeLook_windowFor(9,9,10,6)
    t_eq(resized.first,1,"last window clamped")
    t_eq(resized.slot,8,"last poster visible")
end sub
