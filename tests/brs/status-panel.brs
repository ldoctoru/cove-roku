sub Main()
    t_begin("status-panel")
    t_case("passive_and_actionable")
    panel = createObject("roSGNode", "StatusPanel")
    panel.compact = true
    panel.text = "Loading..."
    panel.width = 700
    t_eq(panel.focusable, false, "loading cannot take focus")
    t_eq(panel.findNode("line").text, "Loading...", "line content")
    t_eq(panel.findNode("line").width, 700, "line fits screen slot")
    panel.icon = "info"
    panel.buttons = [{ id: "retry", label: "Try Again" }]
    panel.compact = false
    panel.message = "No titles"
    t_eq(panel.focusable, true, "actions can take focus")
    t_ok(panel.findNode("body").getChildCount() > 0, "actions painted")
    t_end()
end sub
