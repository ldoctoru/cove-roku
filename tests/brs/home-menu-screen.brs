' (Instant Resume) Home's * menu on a card, the component HomeMenuTestScreen of tests/scripts/instant-resume.test.js:
' the deployed HomeScreen itemMenu, closeItemMenu, restoreFocus, onFocusChanged, isFolderKind, isUpcomingCard and
' clockText (and onDismissMenus when the build has it), so the menu is the real Picker, a child of this Home, and
' Home taking the focus back hands it to that Picker as on the device. ResumeTestScene stacks it as Home (its kind
' "menuhome"). Faked here: the rows (a focusable Group), the hero's keys, the error panel, the timers and what
' onFocusChanged calls for the hero, the sessions, the banner and the focused card.

sub init()
    m.heroes = []
    if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get() })
    m.rows = m.top.createChild("Group")
    m.rows.id = "rows"
    m.rows.focusable = true
    heroKeys = m.top.createChild("Group")
    heroKeys.id = "heroKeys"
    heroKeys.focusable = true
    m.errorPanel = m.top.createChild("Group")
    m.errorPanel.visible = false
    for each t in ["heroTimer", "sessionsTimer", "backdropTimer", "bannerTick"]
        m[t] = m.top.createChild("Timer")
    end for
    m.picker = invalid
    m.menuItem = invalid
    m.state = "rows"
    m.timersPaused = false
    m.heroHeld = false
    m.spokenRow = -1
    m.top.observeField("focusedChild", "onFocusChanged")
end sub

' Interface: * on a focused Continue Watching card (the deployed itemMenu opens the Picker)
function openMenu(x = invalid as dynamic) as object
    c = createObject("roSGNode", "ContentNode")
    c.title = "Arrival"
    c.addFields({ itemId: "m1", itemType: "Movie", resumeAt: 600.0, played: false, favorite: false, episode: "" })
    itemMenu(c)
    return invalid
end function

' Interface: { picker (the menu open), pickerChildren (Pickers among Home's children), pickerFocused, rowsFocused }
function menuProbe(x = invalid as dynamic) as object
    n = 0
    for i = 0 to m.top.getChildCount() - 1
        if m.top.getChild(i).subtype() = "Picker" then n = n + 1
    end for
    pf = false
    if m.picker <> invalid then pf = m.picker.isInFocusChain()
    return { picker: m.picker <> invalid, pickerChildren: n, pickerFocused: pf, rowsFocused: m.rows.hasFocus() }
end function

' ---- fakes for what the HomeScreen subs call
sub paintButtons()
end sub

sub stopSessionsPush()
end sub

sub loadSessions()
end sub

sub startBannerTick()
end sub

sub startHeroTimer()
end sub

sub onItemFocused()
end sub

sub speakHero(withTitle as boolean)
end sub

function focusedRowTitle() as string
    return "Continue Watching"
end function
