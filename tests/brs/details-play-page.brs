function prepare(a as object) as string
    m.item = a.item
    m.nextUp = a.nextUp
    m.seasonList = a.seasons
    m.opts = {}
    m.btns = []
    m.btn = 0
    m.trailers = []
    m.focusPlay = true
    m.state = "buttons"
    if a.seasons <> invalid
        m.seasonIndex = 3
        m.seasonByUser = false
        m.seasonWaiting = false
        onNextUp({ Items: [a.nextUp] })
    else
        buildButtons()
    end if
    m.btnKeys = m.top.createChild("Group")
    m.btnKeys.focusable = true
    m.btnKeys.setFocus(true)
    if a.confirmSeason = true
        m.seasonBar = m.top.createChild("Group")
        m.seasonTabs = m.seasonBar.createChild("UiSegTabs")
        m.seasonTabs.items = ["Season 1", "Season 2"]
        m.seasonIndex = 0
        m.barIdx = 0
        m.seasonList = [{ Id: "s1" }, { Id: "s2" }]
        m.barIds = ["tabs"]
        m.hasMedia = false
        m.mediaPills = []
        m.rows = { visible: false }
        m.seasonTimer = {}
        m.episodeStatus = {}
        m.pushClock = createObject("roTimespan")
        m.restY = 600
    end if
    return m.btns[m.btn].label
end function

sub showProgress(shown as boolean, part as float, remain as string)
end sub

sub drawButtons()
end sub

sub layoutHeader()
end sub

sub drawSeasonBar()
    m.seasonTabs.focused = m.state = "season"
end sub

sub hideAbout()
end sub

sub animate(y as integer, header as float, mini as float, bg as float)
end sub
