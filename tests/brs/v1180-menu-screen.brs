function choices(f as object) as string
    m.heroes = [{}]
    root = createObject("roSGNode","ContentNode")
    row = root.createChild("ContentNode")
    row.title = "Continue Watching"
    row.addFields({rowId:f.row})
    c = row.createChild("ContentNode")
    c.title = "Test"
    c.addFields({itemId:"m1",itemType:f.kind,episode:"",played:false,favorite:true,resumeAt:f.at,progress:f.progress,playedKnown:f.known,favoriteKnown:f.known,upcoming:f.upcoming})
    m.rows = {content:root,rowItemFocused:[0,0]}
    itemMenu(c)
    ids = []
    for each option in m.picker.options
        ids.push(option.id)
    end for
    m.top.removeChild(m.picker)
    return ids.join(",")
end function
