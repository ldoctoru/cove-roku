' (v1.22.0 W1) The DEPLOYED SettingsScreen runAct for "Ask who's watching at start", run by tests/scripts/v1220-fixes.test.js
' against the mocked registry: a saved change shows no note; a refused write (or a server that isn't there) shows the
' "Couldn't save" note, and the page is redrawn from what is stored (the switch is back where it was).
sub Main()
    t_begin("settings-ask-who")
    t_case("saved")
    t_aw_fresh()
    runAct({ do: "askWho", on: false })
    t_eq(m.notes.count(), 0, "no note")
    t_eq(Servers_asksWho(Servers_find("abc")), false, "stored off")
    t_eq(m.drawn[m.drawn.count() - 1], false, "drawn from storage: off")
    t_case("refused_write")
    t_aw_fresh()
    CreateObject("roRegistrySection", "__mockFail").write("writes", "1")
    runAct({ do: "askWho", on: false })
    CreateObject("roRegistrySection", "__mockFail").write("writes", "0")
    t_eq(m.notes.count(), 1, "one note")
    if m.notes.count() = 1 then t_eq(m.notes[0], Servers_saveFailedNote(), "the existing failure notice")
    t_eq(Servers_asksWho(Servers_find("abc")), true, "stored still on")
    t_eq(m.drawn.count(), 1, "redrawn")
    t_eq(m.drawn[0], true, "from storage: still on")
    t_case("server_gone")
    t_aw_fresh()
    m.top.server = { id: "nope", name: "Gone" }
    runAct({ do: "askWho", on: false })
    t_eq(m.notes.count(), 1, "a note, not silence")
    t_eq(m.drawn.count(), 1, "redrawn")
    t_end()
end sub

sub t_aw_fresh()
    CreateObject("roRegistrySection", "__mockFail").write("wipe", "1")
    abc = { id: "abc", name: "My NAS", url: "http://nas:8096", type: "emby", version: "4.8", cur: "u1", users: [{ i: "u1", n: "Ann", t: "tok1", a: "" }, { i: "u2", n: "Bob", t: "tok2", a: "" }] }
    Util_writeText("servers", FormatJson([abc]))
    Util_writeText("active", "abc")
    m.top = createObject("roSGNode", "Group")
    m.top.addFields({ server: { id: "abc" } })
    m.notes = []
    m.drawn = []
end sub

function currentServer() as dynamic
    s = Servers_find(Util_toText(m.top.server.id))
    if s = invalid then s = m.top.server
    return s
end function

sub notice(text as string)
    m.notes.push(text)
end sub

sub draw()
    s = Servers_find("abc")
    m.drawn.push(Servers_asksWho(s))
end sub
