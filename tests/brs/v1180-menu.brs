sub Main()
    t_begin("menu")
    t_case("choices")
    screen = createObject("roSGNode","MenuFixture")
    d = {row:"resume",kind:"Episode",at:300,progress:0.3,known:true,upcoming:false}
    t_eq(screen.callFunc("choices",d),"resume,start,watched,unresume,fav,open,banners,more","resume")
    d.row = "LsameTitle"
    t_eq(screen.callFunc("choices",d),"resume,start,watched,fav,open,banners,more","duplicate heading")
    d.progress = 1
    d.known = false
    t_eq(screen.callFunc("choices",d),"start,open,banners,more","complete and unknown")
    d.known = true
    d.upcoming = true
    t_eq(screen.callFunc("choices",d),"fav,open,banners,more","upcoming")
    d.upcoming = false
    d.kind = "Series"
    t_eq(screen.callFunc("choices",d),"watched,fav,open,banners,more","series")
    d.kind = "CollectionFolder"
    t_eq(screen.callFunc("choices",d),"open,banners,more","folder")
    t_end()
end sub
