sub Main()
    t_begin("credits")
    t_case("speech_and_docking")
    m.top = createObject("roSGNode","Group")
    for each id in ["upNextTitle","upNextEpisode","cardWarning"]
        lab = m.top.createChild("Label")
        lab.id = id
        lab.text = id
    end for
    m.upNext = m.top.createChild("Group")
    m.next = {}
    m.marks = {credits:10}
    m.pf = {upNextSecs:8}
    m.countdown = {}
    m.closing = false
    m.speakOn = true
    m.speakClock = createObject("roTimespan")
    m.speakGuide = {say:t_record_speech,lines:[]}
    m.osdShown = false
    m.still = {visible:false}
    m.errorBox = {visible:false}
    m.subLayer = {visible:true,cueActive:false}
    m.pbInfo = {panelWidth:940}
    for each look in ["episode","legacy"]
        m.cardLook = look
        m.cardCount = -1
        m.speakGuide.lines = []
        showCreditsCard(10)
        t_eq(m.speakGuide.lines.count(),1,"one announcement")
        t_ok(m.speakGuide.lines[0].instr("Back to Credits") >= 0,"Back explained")
        placePlaybackInfo()
        t_eq(m.pbInfo.translation,[96,70],"dock")
        m.subLayer.cueActive = true
        placePlaybackInfo()
        t_ok(not m.pbInfo.visible,"cue takes precedence")
        m.subLayer.cueActive = false
        placePlaybackInfo()
        t_ok(m.pbInfo.visible,"restored")
        onCountdown()
        t_eq(m.count,7,"time retained")
        t_eq(m.speakGuide.lines.count(),1,"silent tick and placement")
        creditsCardKey("right")
        t_eq(m.speakGuide.lines.count(),2,"button spoken")
        t_ok(m.speakGuide.lines[1].instr("Back to Credits") >= 0,"full name")
    end for
    t_end()
end sub

sub t_record_speech(txt as string, flush as boolean, opt as boolean)
    m.lines.push(txt)
end sub

sub hideAction()
end sub

sub setUpNextText(n as object)
end sub

sub showUpNextStill(n as object)
end sub

sub drawUpNextCard()
end sub
