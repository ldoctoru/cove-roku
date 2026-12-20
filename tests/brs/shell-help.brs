' (review19 PR3 round 3) Settings → Remote as displayed, run by tests/scripts/shell-pages.test.js: the text on the
' page's Labels explains the shell's keys (Up from the first row to the top bar even with Home's banner, * on Home's
' bar to the banner, * on a tab-opened library or New to its buttons, a library opened from Home's rows unlike it).
sub Main()
    t_begin("shell-help")
    t_case("remote_help_explains_the_shell_keys_as_displayed")
    t_sh_remote()
    t_end()
end sub

' The displayed text of the key rows labelled label under the heading head (several joined with " | ")
function sh_text(rows as object, head as string, label as string) as string
    found = []
    for each r in rows
        if r.head = head and r.label = label then found.push(r.shown)
    end for
    return found.join(" | ")
end function

function sh_has(text as string, parts as object) as boolean
    for each p in parts
        if Instr(1, text, p) = 0 then return false
    end for
    return true
end function

sub t_sh_remote()
    node = createObject("roSGNode", "ShellTestRemoteHelp")
    rows = node.callFunc("shown", {})
    t_ok(rows.count() >= 20, "the Remote page's key rows drawn (" + Util_toText(rows.count()) + ")")
    for each r in rows
        if r.head = "HOME" or r.head = "OTHER PAGES" then t_eq(r.shown, r.sub, r.head + ", " + r.label + ": shown whole on its lines")
    end for
    homeUp = sh_text(rows, "HOME", "Up")
    t_ok(sh_has(homeUp, ["first row", "Play", "selected tab"]), "Up via Play to the tab")
    t_ok(sh_has(sh_text(rows, "HOME", "Down"), ["Play", "rows"]), "Down")
    t_ok(sh_has(sh_text(rows, "HOME", "OK"), ["details page", "active tab"]), "OK")
    t_ok(sh_has(sh_text(rows, "HOME", "Play"), ["resume"]), "Play")
    t_ok(sh_has(sh_text(rows, "HOME", "*"), ["Favorites", "No shortcut"]), "Options")
    t_ok(sh_has(sh_text(rows, "HOME", "Back"), ["Search", "Home tab exits"]), "Back")
    otherUp = sh_text(rows, "OTHER PAGES", "Up")
    t_ok(sh_has(otherUp, ["opened from the top bar", "from the first row, the top bar"]), "Other pages, Up: a tab-opened page's first row reaches the top bar: " + otherUp)
    t_ok(sh_has(otherUp, ["library opened from Home's rows", "Shuffle, Sort, Filters"]), "Other pages, Up: a library opened from Home's rows goes to its buttons first: " + otherUp)
    otherStar = sh_text(rows, "OTHER PAGES", "*")
    t_ok(sh_has(otherStar, ["Movies and Series cards: item actions", "Library Options", "Shuffle, Sort, Filters", "tabs on Recommended", "Mark All as Read"]), "Other pages, *: card menu, toolbar, tabs and New: " + otherStar)
    t_ok(sh_has(otherStar, ["Series page: options for the selected episode"]), "Other pages, *: the series page's options kept: " + otherStar)
    ' (review19 PR5) OK on any card of any list opens its details page, an episode card too; never playback
    otherOk = sh_text(rows, "OTHER PAGES", "OK")
    t_ok(sh_has(otherOk, ["On any card: its details page", "an episode card on a series page too", "never starts playback", "Play / Resume on the details page plays"]), "Other pages, OK: details, never playback: " + otherOk)
    otherPlay = sh_text(rows, "OTHER PAGES", "Play")
    t_ok(sh_has(otherPlay, ["On any card: play it right away"]), "Other pages, Play: still plays: " + otherPlay)
    t_ok(sh_has(otherUp, ["press Down on the bar", "choose a library"]), "Other pages, Up: the tabs reached with Down from the top bar: " + otherUp)
end sub
