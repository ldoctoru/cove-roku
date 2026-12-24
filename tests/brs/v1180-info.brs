sub Main()
    t_begin("info")
    t_case("wrap_budget")
    m.top = createObject("roSGNode","Group")
    m.top.addFields({panelWidth:800,maxRows:21,lines:[]})
    bg = m.top.createChild("Poster")
    bg.id = "bg"
    hint = m.top.createChild("Label")
    hint.id = "hint"
    m.rows = m.top.createChild("Group")
    for each n in [10,11,21]
        lines = []
        for i = 1 to n
            lines.push({k:"Fact "+i.toStr(),v:"A very long value for a video track with many additional words to exercise wrapping"})
        end for
        m.top.lines = lines
        for each w in [800,940]
            m.top.panelWidth = w
            onLines()
            t_eq(bg.width,w,"width changes")
            t_ok(bg.height <= 762,"maximum height")
            t_ok(m.rows.getChildCount() >= 2*n,"all facts")
            keys = 0
            for each lab in m.rows.getChildren(-1,0)
                if lab.translation[0] = 0 then keys = keys + 1
            end for
            t_eq(keys,n,"every key retained")
            t_ok(hint.width + 352 <= w-28,"header inside")
        end for
    end for
    t_end()
end sub
