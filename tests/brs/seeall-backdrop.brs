' (v1.22.0 A1) The DEPLOYED See All backdrop subs (queueBackdrop, onBackdropTimer, onBackdropLoaded, cancelBackdropLoad),
' run by tests/scripts/v1220-fixes.test.js: focus A -> B -> A leaves A on screen (B's rest timer is cancelled), and
' a B picture still loading when the focus comes back to A fades nothing in.
sub Main()
    t_begin("seeall-backdrop")
    t_case("a_b_a_cancels_the_pending_timer")
    t_sb_setup()
    t_sb_show("https://x.example/A")
    t_sb_queue("https://x.example/B")
    t_eq(m.bdTimer.control, "start", "B waits for the focus to rest")
    t_sb_queue("https://x.example/A")
    t_eq(m.bdTimer.control, "stop", "back on A: B's timer is cancelled")
    m.top.findNode("bdFade").control = ""
    onBackdropTimer()
    t_eq(m.bdUrl, "https://x.example/A", "a late fire of the old timer: A stays")
    t_eq(m.bdFront.uri, "https://x.example/A", "no B picture asked for")
    t_ok(m.top.findNode("bdFade").control <> "start", "nothing fades")
    t_case("b_without_art_cancels_the_pending_timer")
    t_sb_setup()
    t_sb_show("https://x.example/A")
    t_sb_queue("https://x.example/B")
    t_sb_queue("")
    t_eq(m.bdTimer.control, "stop", "a card without art: B's timer is cancelled")
    onBackdropTimer()
    t_eq(m.bdUrl, "https://x.example/A", "a late fire: A stays")
    t_case("b_loading_then_back_to_a_rejects_the_late_b")
    t_sb_setup()
    t_sb_show("https://x.example/A")
    t_sb_queue("https://x.example/B")
    onBackdropTimer()
    t_eq(m.bdUrl, "https://x.example/B", "B asked for")
    t_sb_queue("https://x.example/A")
    t_eq(m.bdUrl, "https://x.example/A", "back on A: the on-screen picture is the reference again")
    m.top.findNode("bdFade").control = ""
    m.bdFront.loadStatus = "ready"
    onBackdropLoaded()
    t_ok(m.top.findNode("bdFade").control <> "start", "B's late completion fades nothing in over A")
    t_end()
end sub

sub t_sb_setup()
    m.global = createObject("roSGNode", "Node")
    m.global.addFields({ backdropStyle: "dim" })
    m.top = createObject("roSGNode", "Group")
    m.bdFront = m.top.createChild("Poster")
    m.bdFront.id = "bdA"
    m.bdBack = m.top.createChild("Poster")
    m.bdBack.id = "bdB"
    for each id in ["bdIn", "bdOut", "bdFade"]
        node = m.top.createChild("Node")
        node.id = id
        node.addFields({ fieldToInterp: "", keyValue: [], control: "" })
    end for
    m.bdTimer = createObject("roSGNode", "Group")
    m.bdTimer.addFields({ control: "" })
    m.bdUrl = ""
    m.bdPending = ""
    m.backdropStyle = "dim"
    m.backdropDirty = false
end sub

sub t_sb_queue(url as string)
    c = createObject("roSGNode", "ContentNode")
    c.addFields({ backdrop: url })
    queueBackdrop(c)
end sub

' url's picture asked for after the focus rested, and loaded
sub t_sb_show(url as string)
    t_sb_queue(url)
    onBackdropTimer()
    m.bdFront.loadStatus = "ready"
    onBackdropLoaded()
end sub
