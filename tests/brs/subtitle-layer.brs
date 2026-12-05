sub Main()
    t_begin("SubtitleLayer")
    m.subLayer = CreateObject("roSGNode", "SubtitleLayer")
    m.sdWall = CreateObject("roTimespan")
    m.sd = { tickAt: -1 }
    m.video = { state: "playing" }
    m.subTimer = {}
    m.clock = 0.0

    deliverCues([{ s: 2.0, e: 3.0, t: "Start" }, { s: 966.5, e: 969.0, t: "Bună!" }])
    onSubTick()
    t_eq(labelText(), "", "blank before the first cue")
    m.clock = 967.0
    onSubTick()
    t_eq(labelText(), "Bună!", "cue drawn at the resume position")
    m.clock = 967.1
    onSubTick()
    t_eq(labelText(), "Bună!", "cue remains on the next 100 ms tick")

    ' The whole track can replace the piece between ticks. A short cue in the new batch
    ' can be active right now and end before the next 100 ms tick.
    deliverCues([{ s: 967.05, e: 967.15, t: "Da." }, { s: 967.25, e: 967.5, t: "Urmează." }])
    t_eq(labelText(), "Da.", "replacement draws the cue active at the latest tick")
    m.clock = 967.2
    onSubTick()
    t_eq(labelText(), "", "expired cue removed")
    m.clock = 967.3
    onSubTick()
    t_eq(labelText(), "Urmează.", "following cue drawn")
    m.clock = 967.6
    onSubTick()
    t_eq(labelText(), "", "blank after the last cue")
    t_end()
end sub

sub deliverCues(cues as object)
    if m.subLayer.hasField("cueSource")
        ' Stand in for the ApiTask's cue field on the v1.9.1 delivery path.
        source = CreateObject("roSGNode", "Node")
        source.addField("cues", "array", false)
        source.cues = cues
        showCues(source)
    else
        showCues(cues)
    end if
end sub

function labelText() as string
    for each child in m.subLayer.getChildren(-1, 0)
        if child.subtype() = "Label" then return child.text
    end for
    return ""
end function

function subClockNow() as float
    return m.clock
end function

sub liftSubs(shown as dynamic)
end sub
