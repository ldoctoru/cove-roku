' The player's error box (component ErrorBoxPage in status-panel.test.js): the deployed placeErrorBox around a real
' ErrorPanel, wired as PlayerScreen's init does; and the title page's spinner (the deployed onStatusText).
sub init()
    m.errorPanel = m.top.createChild("ErrorPanel")
    m.errorPanel.width = 1600
    m.errorPanel.translation = [160, 400]
    m.errorGlass = m.top.createChild("Poster")
    m.errorPanel.observeField("drawnHeight", "placeErrorBox")
    m.status = m.top.createChild("Label")
    m.status.observeField("text", "onStatusText")
    m.loader = m.top.createChild("StatusPanel")
    m.loader.compact = true
    m.item = invalid
end sub

function fail(text as string) as object
    m.errorPanel.buttons = [{ id: "retry", label: "Try Again" }]
    m.errorPanel.message = text
    return [m.errorGlass.height, m.errorGlass.translation[1], m.errorPanel.translation[1]]
end function

' The title page's status line says text, with (or without) a title already on the page: is the spinner on?
function say(text as string, hasItem as boolean) as boolean
    m.item = invalid
    if hasItem then m.item = { Id: "x" }
    m.status.text = text
    return m.loader.busy
end function
