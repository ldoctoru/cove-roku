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
    t_eq(HomeLook_resolve(rows,"b","x",0,0).join(","),"1,1","same id in two rows")
    t_eq(HomeLook_resolve(rows,"b","gone",0,9).join(","),"1,2","predecessor")
    t_eq(HomeLook_resolve(rows,"gone","y",0,0).join(","),"1,2","row removed")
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
