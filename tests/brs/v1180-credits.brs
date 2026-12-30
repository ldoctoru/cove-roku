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
    m.pbInfo = {panelWidth:940,visible:true}
    for each look in ["episode","legacy"]
        m.cardLook = look
        m.cardCount = -1
        m.speakGuide.lines = []
        showCreditsCard(10)
        t_eq(m.speakGuide.lines.count(),1,"one announcement")
        t_ok(m.speakGuide.lines[0].instr("Back to Credits") >= 0,"Back explained")
        placePlaybackInfo()
        t_eq(m.pbInfo.translation,[96,70],"dock")
        t_eq(m.pbInfo.maxRows,26,"all rows")
        m.subLayer.cueActive = true
        placePlaybackInfo()
        t_ok(m.pbInfo.visible,"shown over an active cue")
        t_ok(96 + 800 <= 1184 and m.pbInfo.translation[1] + 90 + 32 * m.pbInfo.maxRows <= 760,"clear of the captions")
        m.subLayer.cueActive = false
        m.osdShown = true
        placePlaybackInfo()
        t_ok(m.pbInfo.visible,"shown the moment the controls are up")
        t_ok(m.pbInfo.translation[1] >= 148 and m.pbInfo.translation[1] + 90 + 32 * m.pbInfo.maxRows <= 590,"under the title, above the seek preview")
        m.subLayer.cueActive = true
        placePlaybackInfo()
        t_ok(m.pbInfo.visible,"controls and cue together")
        m.subLayer.cueActive = false
        m.osdShown = false
        for each modal in ["picker","still","errorBox"]
            if modal = "picker" then m.picker = {}
            if modal = "still" then m.still.visible = true
            if modal = "errorBox" then m.errorBox.visible = true
            placePlaybackInfo()
            t_ok(not m.pbInfo.visible,modal + " hides it")
            m.picker = invalid
            m.still.visible = false
            m.errorBox.visible = false
        end for
        placePlaybackInfo()
        t_ok(m.pbInfo.visible,"restored")
        t_eq(m.pbInfo.maxRows,26,"all rows again")
        m.osdShown = true
        m.upNext.visible = false
        placePlaybackInfo()
        t_eq(m.pbInfo.translation,[892,110],"undocked under the sleep timer")
        t_ok(m.pbInfo.translation[1] + 90 + 32 * m.pbInfo.maxRows <= 760,"above the bottom block")
        m.osdShown = false
        m.upNext.visible = true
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
