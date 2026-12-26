' Run by tests/scripts/status-panel.test.js: the deployed ErrorPanel / StatusPanel, with a BusySpinner stand-in (the
' interpreter has none) and the player's error box around a real ErrorPanel. Parts are read by child position:
' findNode crosses instances here. Text is measured at 0.5 of its size per letter.
sub Main()
    t_begin("status-panel")
    semibold = "pkg:/fonts/Inter-SemiBold.ttf"
    regular = "pkg:/fonts/Inter-Regular.ttf"
    ui = "pkg:/images/ui/"

    t_case("passive_and_actionable")
    panel = createObject("roSGNode", "StatusPanel")
    panel.compact = true
    panel.text = "Loading..."
    panel.width = 700
    t_eq(panel.focusable, false, "loading cannot take focus")
    t_eq(panel.getChild(1).text, "Loading...", "line content")
    t_eq(panel.getChild(1).width, 700, "line fits screen slot")
    panel.icon = "info"
    panel.buttons = [{ id: "retry", label: "Try Again" }]
    panel.compact = false
    panel.message = "No titles"
    t_eq(panel.focusable, true, "actions can take focus")
    t_ok(panel.getChild(0).getChildCount() > 0, "actions painted")

    t_case("error")
    p = createObject("roSGNode", "ErrorPanel")
    p.width = 1600
    p.buttons = [{ id: "retry", label: "Try Again" }, { id: "more", label: "More" }]
    p.message = "This item isn't available to play. Try again or press Back."
    b = p.getChild(0)
    g = b.getChild(0)
    t_eq([g.uri, g.width, g.height], [ui + "mono_error_56.png", 56, 48], "the triangle")
    t_eq([g.blendColor, g.translation[0]], ["0xFF6961FF", 772], "in the error colour, centred")
    t_eq(line(b.getChild(1)), "This item isn't available to play.|" + semibold + "|36|0xEDEDEDFF", "the first sentence is the title")
    t_eq(line(b.getChild(2)), "Try again or press Back.|" + regular + "|26|0xEDEDED99", "the rest is the text")
    t_eq([b.getChild(1).translation[1], b.getChild(2).translation[1]], [72, 126], "title and text under the triangle")
    t_eq([b.getChild(1).width, b.getChild(1).horizAlign], [1600, "center"], "centred in the panel")

    t_case("buttons")
    t_eq([b.getChild(3).height, b.getChild(3).uri, b.getChild(3).opacity], [76, ui + "mono_capsule_rest_76.9.png", 1], "a 76 px pill at rest")
    t_eq([b.getChild(3).translation[1], b.getChild(3).width], [190, 216], "28 px under the text, 44 px each side of the label")
    t_eq([b.getChild(5).width, b.getChild(5).translation[0] - b.getChild(3).translation[0]], [200, 236], "never narrower than 200, 20 px apart")
    t_eq(line(b.getChild(4)), "Try Again|" + semibold + "|28|0xEDEDEDFF", "its label")
    t_eq(p.drawnHeight, 266, "the height drawn, for a frame around it")
    p.setFocus(true)
    b = p.getChild(0)
    t_eq(b.getChild(3).uri, ui + "mono_capsule_focus_76.9.png", "focused: the white pill")
    t_eq(line(b.getChild(4)), "Try Again|" + semibold + "|28|0x000000FF", "with a black label of the same weight")
    t_eq([b.getChild(3).width, b.getChild(5).uri], [216, ui + "mono_capsule_rest_76.9.png"], "same width; the other one at rest")

    t_case("message_kept_whole")
    p.message = "The server is taking too long to answer."
    b = p.getChild(0)
    t_eq([b.getChildCount(), b.getChild(1).text], [6, "The server is taking too long to answer."], "one sentence: only a title")
    t_eq(b.getChild(2).translation[1], 146, "and the buttons move up")
    p.message = "Search failed (Movies"
    t_eq(p.getChild(0).getChild(1).text, "Search failed (Movies", "no sentence end")
    p.message = "A. "
    t_eq([p.getChild(0).getChildCount(), p.getChild(0).getChild(1).text], [6, "A."], "nothing after the first sentence")
    p.message = "Couldn't load."
    p.detail = "Check the server."
    t_eq([p.getChild(0).getChild(1).text, p.getChild(0).getChild(2).text], ["Couldn't load.", "Check the server."], "a detail is the text")
    p.detail = ""
    p.width = 1080
    p.message = "Search failed - check the connection (Movies, Series, Episodes, People, Collections)."
    b = p.getChild(0)
    t_ok(b.getChild(1).text.len() <= 53 and b.getChild(2).text <> "", "a narrow panel wraps the title sooner")
    t_eq(b.getChild(1).text + " " + b.getChild(2).text, p.message, "and keeps every word")

    t_case("empty")
    p = createObject("roSGNode", "ErrorPanel")
    p.icon = "info"
    p.glyph = "film"
    p.message = "Nothing to show yet"
    p.detail = "The titles so far are above this profile's rating limit."
    b = p.getChild(0)
    t_eq([b.getChild(0).uri, b.getChild(0).width], [ui + "icon_film_96.png", 96], "the glyph stays")
    t_eq(line(b.getChild(1)), "Nothing to show yet|" + semibold + "|28|0xEDEDEDFF", "title")
    t_eq(line(b.getChild(2)), "The titles so far are above this profile's rating limit.|" + regular + "|22|0xEDEDED99", "text")
    t_eq([b.getChild(1).translation[1], b.getChild(2).translation[1]], [120, 164], "under the glyph")
    p.glyph = ""
    p.detail = ""
    p.message = "There is nothing to show on Home yet. Check that this account can see a library on the server."
    b = p.getChild(0)
    t_eq([b.getChild(0).uri, b.getChild(0).blendColor], [ui + "icon_info_48.png", "0xFFFFFFCC"], "without a glyph: the information mark, no triangle")
    t_eq([b.getChild(1).font.size, b.getChild(2).font.size, b.getChild(2).text], [28, 22, "Check that this account can see a library on the server."], "the same type")

    t_case("spinner")
    s = createObject("roSGNode", "StatusPanel")
    s.compact = true
    s.width = 1760
    s.text = "Loading..."
    t_eq(s.getChildCount(), 2, "none until it is needed")
    s.busy = true
    sp = s.getChild(2)
    t_eq([sp.poster.uri, sp.poster.blendColor], [ui + "mono_spinner_128.png", "0xEDEDEDFF"], "the monochrome ring")
    t_eq(sp.translation, [816, -152], "128 px, centred 24 px over the line")
    t_eq([sp.visible, sp.control], [true, "start"], "turning")
    s.visible = false
    t_eq(sp.control, "stop", "a hidden line stops it")
    s.visible = true
    t_eq(sp.control, "start", "and starts it again")
    s.busy = false
    t_eq([sp.visible, sp.control, s.getChildCount()], [false, "stop", 3], "no longer loading")
    s.busy = true
    t_eq([sp.visible, s.getChildCount()], [true, 3], "one spinner, used again")
    s.compact = false
    t_eq(sp.visible, false, "never on a panel with buttons")

    t_case("player_box")
    page = createObject("roSGNode", "ErrorBoxPage")
    r = page.callFunc("fail", "The video stopped before its end. Retry from 12:34.")
    t_eq(r, [362, 359, 407], "the box fits the message, centred")
    r = page.callFunc("fail", "The server didn't start the video.")
    t_eq(r, [318, 381, 429], "a short one gets a lower box")

    t_case("title_page_spinner")
    t_eq(page.callFunc("say", "Loading...", false), true, "an empty page loading")
    t_eq(page.callFunc("say", "", false), false, "a card's preview, an error or the title took over")
    t_eq(page.callFunc("say", "Loading...", true), false, "a title on the page asked for again")
    t_eq(page.callFunc("say", "This title is above this profile's rating limit (PG).", false), false, "a message is not loading")
    t_end()
end sub

function line(l as object) as string
    return l.text + "|" + l.font.uri + "|" + l.font.size.toStr() + "|" + l.color
end function
