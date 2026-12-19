' (review19 PR3 round 3) Settings → Remote in tests/scripts/shell-pages.test.js (component ShellTestRemoteHelp): the
' deployed SettingsPages remoteRows / keyRows / rHead build the page's rows and the deployed SettingsScreen makeRow
' (with addLabel, addPoster, paintRow, contentX, contentW) draws them into Labels, as SettingsScreen.draw does;
' faked here: the page stack (the Remote tab) and the fonts.

sub init()
    if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get() })
    m.stack = [{ id: "remote" }]
    for each f in ["fRow", "fSub", "fHead", "fValue", "fCols"]
        m[f] = createObject("roSGNode", "Font")
    end for
    m.list = m.top.createChild("Group")
end sub

' Interface: the Remote page's key rows as drawn: [{ head, label, shown, sub }] (shown: the Labels of the row's
' second lines, joined; head: the section heading's Label above it)
function shown(x = invalid as dynamic) as object
    rows = []
    remoteRows(rows)
    cw = contentW()
    chars = SetRows_charsFor(cw - 16)
    out = []
    head = ""
    y = 0
    for each r in rows
        h = SetRows_rowHeight(r, chars)
        n = makeRow(m.list, r, y, h, cw, chars)
        y = y + h + SetRows_gapAfter(r)
        if r.kind = "head"
            head = n.grp.getChild(0).text
        else if r.kind = "keys"
            lines = []
            for each s in n.subs
                lines.push(s.text)
            end for
            out.push({ head: head, label: n.lab.text, shown: lines.join(" "), sub: r.sub })
        end if
    end for
    return out
end function
