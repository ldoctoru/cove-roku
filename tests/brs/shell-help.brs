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
    t_ok(sh_has(homeUp, ["From the first row: the banner (on its title), then the top bar", "without a banner, the top bar"]), "Home, Up: the first row reaches the banner, then the top bar: " + homeUp)
    t_ok(not sh_has(homeUp, ["even with the banner"]), "Home, Up: no longer says the banner is skipped: " + homeUp)
    ' (review19 PR4) OK on a Home card or the banner's title opens its details page, never playback; the Play key and
    ' the banner's Resume / Play pill play
    homeOk = sh_text(rows, "HOME", "OK")
    t_ok(sh_has(homeOk, ["On a card: its details page", "never starts playback", "its title (where the banner starts) opens the details page", "Resume / Play plays", "i opens the details page"]), "Home, OK: details, never playback; the banner's pill plays: " + homeOk)
    homePlay = sh_text(rows, "HOME", "Play")
    t_ok(sh_has(homePlay, ["On a card or the banner: play it right away"]), "Home, Play: plays at once: " + homePlay)
    homeStar = sh_text(rows, "HOME", "*")
    t_ok(sh_has(homeStar, ["On the top bar with Home selected: the banner"]), "Home, *: on the bar, the banner: " + homeStar)
    otherUp = sh_text(rows, "OTHER PAGES", "Up")
    t_ok(sh_has(otherUp, ["opened from the top bar", "from the first row, the top bar"]), "Other pages, Up: a tab-opened page's first row reaches the top bar: " + otherUp)
    t_ok(sh_has(otherUp, ["library opened from Home's rows", "Shuffle, Sort, Filters"]), "Other pages, Up: a library opened from Home's rows goes to its buttons first: " + otherUp)
    otherStar = sh_text(rows, "OTHER PAGES", "*")
    t_ok(sh_has(otherStar, ["opened from the top bar", "Shuffle, Sort, Filters", "Mark All as Read"]), "Other pages, *: a tab-opened library or New, its buttons: " + otherStar)
    t_ok(sh_has(otherStar, ["Series page: options for the selected episode"]), "Other pages, *: the series page's options kept: " + otherStar)
    ' (review19 PR5) OK on any card of any list opens its details page, an episode card too; never playback
    otherOk = sh_text(rows, "OTHER PAGES", "OK")
    t_ok(sh_has(otherOk, ["On any card: its details page", "an episode card on a series page too", "never starts playback", "Play / Resume on the details page plays"]), "Other pages, OK: details, never playback: " + otherOk)
    otherPlay = sh_text(rows, "OTHER PAGES", "Play")
    t_ok(sh_has(otherPlay, ["On any card: play it right away"]), "Other pages, Play: still plays: " + otherPlay)
    t_ok(sh_has(otherUp, ["Movies and Series: Down from the top bar reaches the tabs", "from Home's rows: Up from the buttons"]), "Other pages, Up: the tabs reached with Down from the top bar: " + otherUp)
end sub
