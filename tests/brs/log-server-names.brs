' The deployed DiscoveryTask.broadcastAndListen and HomeTask.load, run by tests/scripts/private-details.test.js
' with a scripted socket: what they log can be posted in a bug report, so no server name and no address.
sub Main()
    t_begin("log-server-names")
    t_case("discovery")
    m.lines = []
    m.sock = { answers: [
        FormatJson({ Id: "a1", Name: "Anna Attic", Address: "http://192.168.7.31:8096" }),
        FormatJson({ Id: "b2", Name: "Bob Basement", Address: "https://media.example.org" })
    ] }
    found = broadcastAndListen(1)
    t_eq(found.count(), 2, "both servers found")
    t_eq(found[0].name, "Anna Attic", "the name still reaches the page")
    t_eq(found[1].address, "https://media.example.org", "the address too")
    t_eq(m.lines, ["Cove: discovered server 1", "Cove: discovered server 2"], "one line per server")

    t_case("home")
    for each kind in ["jellyfin", "emby"]
        m.lines = []
        m.top = { timing: false, authFailed: false, server: { id: "a1", type: kind, name: "Anna Attic", url: "http://192.168.7.31:8096", userId: "u1", token: "t" } }
        load()
        name = "Emby"
        if kind = "jellyfin" then name = "Jellyfin"
        t_eq(m.lines, ["Cove: home loading (" + name + " server)"], kind + ": the kind only")
    end for
    t_end()
end sub

sub t_log(text as string)
    m.lines.push(text)
end sub

function t_event() as dynamic
    return { getSocketID: function() as integer
        return 7
    end function }
end function

function t_address() as object
    return { setHostName: t_one, setPort: t_one }
end function

function t_socket() as object
    s = m.sock
    s.setMessagePort = t_one
    s.setBroadcast = t_one
    s.setSendToAddress = t_one
    s.notifyReadable = t_one
    s.sendStr = t_one
    s.getID = function() as integer
        return 7
    end function
    s.isReadable = function() as boolean
        return m.answers.count() > 0
    end function
    s.receiveStr = function(size as integer) as string
        return m.answers.shift()
    end function
    s.close = function() as void
    end function
    return s
end function

function t_one(x as dynamic) as boolean
    return true
end function

sub readCardText()
end sub

' the libraries request: the sign-in expired, so load ends after its first lines
function fetchList(path as string, other as string, needed as boolean) as object
    m.top.authFailed = true
    return []
end function
