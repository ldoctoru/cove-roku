' (review19 PR3 round 1) Search in tests/scripts/shell-pages.test.js (component ShellTestSearch): the deployed
' SearchScreen onKeyEvent, onFocusChanged, hidePanel, onErrorChosen and focusedCard run on this page with the real
' ErrorPanel; faked here: the keyboard (a focusable Group with its text), the results list (empty) and search().

sub init()
    m.keyboard = m.top.createChild("Group")
    m.keyboard.id = "keyboard"
    m.keyboard.focusable = true
    m.keyboard.addFields({ text: "matrix" })
    m.grid = m.top.createChild("Group")
    m.grid.id = "grid"
    m.grid.focusable = true
    m.grid.addFields({ rowItemFocused: [0, 0] })
    m.grid.addField("content", "node", false)
    m.status = m.top.createChild("Label")
    m.errorPanel = m.top.createChild("ErrorPanel")
    m.errorPanel.id = "errorPanel"
    m.errorPanel.icon = "info"
    m.errorPanel.visible = false
    m.errorPanel.observeField("chosen", "onErrorChosen")
    m.inGrid = false
    m.inPanel = false
    m.dimmed = false
    m.shownKeys = []
    m.speakRow = -1
    m.keepFocus = invalid
    m.searched = 0
    m.top.observeField("focusedChild", "onFocusChanged")
end sub

' Interface: every search request failed (SearchScreen.showResults with m.failed > 0): the panel shows, the focus
' stays on the keyboard
function showError(x = invalid as dynamic) as boolean
    m.errorPanel.message = "Couldn't search Movies & Shows."
    m.errorPanel.index = 0
    m.errorPanel.visible = true
    m.keyboard.setFocus(true)
    return true
end function

' Interface: the panel goes while the focus is elsewhere (a new search starting: SearchScreen.search -> hidePanel)
function dismiss(x = invalid as dynamic) as boolean
    hidePanel()
    return true
end function

function probe(x = invalid as dynamic) as object
    f = ""
    if m.keyboard.hasFocus() then f = "keyboard"
    if m.errorPanel.hasFocus() then f = "panel"
    if m.grid.hasFocus() then f = "grid"
    if m.top.hasFocus() then f = "page"
    return { focus: f, index: m.errorPanel.index, panelShown: m.errorPanel.visible }
end function

sub search()
    m.searched = m.searched + 1
end sub
