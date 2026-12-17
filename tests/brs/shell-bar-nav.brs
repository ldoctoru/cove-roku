' (review19 PR3) The top bar shell, run by tests/scripts/shell-bar.test.js: initTopBar, syncTopBar, the key model
' (onKeyEvent, topBarKey, focusTopBar, leaveTopBar), onTopBarChosen, the avatar menu and the tab-page marks from the
' deployed components/MainScene.brs, with the real UiTopBar and UiAvatarMenu, and its dropTop / detachScreen (what a
' page taken off the stack is told). The stack is faked here: push / pop as MainScene's (without the cap, backdrops
' and Settings rebuild), pages are focusable Groups with a screenId, Home's openNavPage (barOpen) pushes the page
' MainScene.onHomeAction would. (review19 PR6) Details and person pages summon the bar with Up from their top. A key goes to the focused
' node first (the bar's / menu's handleKey, a page that keeps nothing), then to the scene's onKeyEvent, as on the
' device; OK on the bar or the menu hands their chosen field to MainScene's observer by hand (no host here).
sub Main()
    t_begin("shell-bar-nav")
    t_case("home_up_and_back_reach_the_bar_on_home")
    t_sb_home()
    t_case("every_bar_entry_opens_and_back_returns_to_the_bar")
    t_sb_every_tab()
    t_case("down_returns_to_the_page_back_on_the_bar_exits")
    t_sb_down_and_exit()
    t_case("details_over_a_tab_page_keeps_back_as_before")
    t_sb_details()
    t_case("details_and_person_up_summons_the_bar_down_and_back_return")
    t_sb_summon()
    t_case("details_bar_entries_reset_to_home_and_drop_the_pages")
    t_sb_summon_reset()
    t_case("details_menu_and_avatar_menu_over_details")
    t_sb_summon_modal()
    t_case("pages_from_home_content_have_no_bar")
    t_sb_content_pages()
    t_case("avatar_menu_actions_and_back")
    t_sb_avatar()
    t_case("hidden_and_reordered_entries")
    t_sb_hidden()
    t_case("bar_paint_dim_selected_focus")
    t_sb_paint()
    t_case("new_stays_while_active_after_its_count_clears")
    t_sb_new_cleared()
    t_case("search_circle_keeps_its_saved_place")
    t_sb_search_order()
    t_end()
end sub

' ---------------------------------------------------------------- fakes of the rest of MainScene

function sb_page(kind as string) as object
    p = createObject("roSGNode", "Group")
    p.addFields({ screenId: kind })
    p.focusable = true
    ' (as the real pages: details takes Down from the bar itself and is told when it leaves; the player stops)
    if kind = "details" then p.addFields({ shellDown: false, released: false })
    if kind = "player" then p.addFields({ stopNow: false })
    return p
end function

sub push(s as object)
    if m.stack.count() > 0 then m.stack.peek().visible = false
    m.screens.appendChild(s)
    m.stack.push(s)
    markBarPage(s)
    s.setFocus(true)
    syncTopBar()
end sub

sub pop()
    s = m.stack.pop()
    m.screens.removeChild(s)
    detachScreen(s)
    t = m.stack.peek()
    t.visible = true
    t.setFocus(true)
    m.pops = m.pops + 1
    syncTopBar()
end sub

sub forgetHeldCards(s as dynamic)
end sub

sub markStale(except = invalid as dynamic, own = true as boolean)
    m.stales = m.stales + 1
end sub

sub stopQuickConnect()
end sub

' HomeScreen.openNavPage -> MainScene.onHomeAction: the page of an entry
sub barOpen(h as object, id as string)
    m.opened.push(id)
    kind = id
    if id.startsWith("lib:") or id = "recent" then kind = "library"
    if id = "new" then kind = "notices"
    push(sb_page(kind))
end sub

sub openSettings()
    m.acts.push("settings")
    push(sb_page("settings"))
end sub

sub showWho(server as dynamic, note as string, overHome as boolean)
    m.acts.push("profile")
    push(sb_page("profiles"))
end sub

sub guardedAct(server as dynamic, act as object)
    m.acts.push(act.do)
end sub

' ---------------------------------------------------------------- the scene

function sb_items(tokens as object, newCount = 0 as integer) as object
    libs = [{ id: "m1", title: "Movies", collectionType: "movies" }, { id: "t1", title: "Series", collectionType: "tvshows" }]
    labels = { search: "Search", favorites: "Favorites", nowplaying: "Now Playing", recent: "Recently Added", Lm1: "Movies", Lt1: "Series" }
    entries = []
    for each tk in tokens
        on = tk.left(1) <> "-"
        id = tk
        if not on then id = tk.mid(1)
        entries.push({ id: id, label: labels[id], on: on, isLibrary: id.left(1) = "L", collectionType: "" })
    end for
    return ShellNav_barItems(entries, libs, newCount, 0, "Liviu")
end function

' Home's entries handed to the scene, as HomeScreen.navItems -> MainScene.onHomeNavItems does
sub sb_homeItems(items as object)
    m.barRaw = items
    syncTopBar()
end sub

sub t_sb_scene(tokens as object)
    m.global = createObject("roSGNode", "Node")
    m.top = createObject("roSGNode", "Group")
    m.screens = m.top.createChild("Group")
    m.top.createChild("UiTopBar").id = "topBar"
    m.top.createChild("UiAvatarMenu").id = "avatarMenu"
    m.stack = []
    m.opened = []
    m.acts = []
    m.pops = 0
    m.stales = 0
    m.homeStale = false
    m.server = { userName: "Liviu", name: "Kongflix" }
    initTopBar()
    m.home = sb_page("home")
    push(m.home)
    sb_homeItems(sb_items(tokens))
end sub

sub t_sb_default()
    t_sb_scene(["search", "favorites", "nowplaying", "recent", "Lm1", "Lt1"])
end sub

' One key as the device delivers it: the focused bar / menu first, then the scene (a page keeps no key here).
' Returns what the scene's onKeyEvent returned ("" when the bar / menu used the key).
function sb_key(key as string) as string
    if m.avatarMenu.isInFocusChain()
        if m.avatarMenu.callFunc("handleKey", key)
            if key = "OK" then onAvatarChosen(sb_ev(m.avatarMenu.chosen))
            return ""
        end if
    else if m.topBar.isInFocusChain()
        if m.topBar.callFunc("handleKey", key)
            if key = "OK" then onTopBarChosen(sb_ev(m.topBar.chosen))
            return ""
        end if
    end if
    r = onKeyEvent(key, true)
    onKeyEvent(key, false)
    if r then return "used"
    return "unused"
end function

function sb_ev(data as object) as object
    return { d: data, getData: function() as object
            return m.d
        end function }
end function

' Moves the bar's cursor onto an entry with Left / Right, as a user would
sub sb_walkTo(id as string)
    its = m.topBar.items
    want = -1
    for i = 0 to its.count() - 1
        if its[i].id = id then want = i
    end for
    for n = 0 to 20
        at = -1
        for i = 0 to its.count() - 1
            if its[i].id = m.topBar.cursor then at = i
        end for
        if at = want then return
        if at < want then sb_key("right") else sb_key("left")
    end for
end sub

function sb_kinds() as string
    out = []
    for each s in m.stack
        out.push(s.screenId)
    end for
    return out.join(",")
end function

' ---------------------------------------------------------------- cases

sub t_sb_home()
    t_sb_default()
    t_ok(m.home.hasFocus(), "Home has the focus")
    t_eq(m.topBar.visible, true, "the bar over Home")
    t_eq(m.topBar.current, "home", "Home selected")
    t_eq(m.topBar.dimmed, true, "dimmed while the focus is in the page")
    t_eq(sb_key("up"), "used", "Up from Home's top reaches the bar")
    t_ok(m.topBar.hasFocus(), "the bar has the focus")
    t_eq(m.topBar.cursor, "home", "on the current tab")
    t_eq(m.topBar.dimmed, false, "not dimmed with the focus")
    t_eq(sb_key("down"), "used", "Down")
    t_ok(m.home.hasFocus(), "back on Home's page (its own focus kept)")
    t_eq(sb_key("back"), "used", "Back in Home's page")
    t_ok(m.topBar.hasFocus(), "the bar")
    t_eq(sb_key("back"), "unused", "Back on the bar: not handled, the app's usual exit")
    t_eq(m.pops, 0, "nothing popped")
end sub

sub t_sb_every_tab()
    t_sb_default()
    for each id in ["search", "favorites", "nowplaying", "recent", "lib:0", "lib:1", "home"]
        sb_key("up")
        t_ok(m.topBar.hasFocus(), id + ": Up reaches the bar")
        sb_walkTo(id)
        t_eq(m.topBar.cursor, id, id + ": reached with Left / Right")
        sb_key("OK")
        if id = "home"
            t_eq(sb_kinds(), "home", "home: the tab page closed")
            t_ok(m.home.hasFocus(), "home: Home's page has the focus")
        else
            t_eq(sb_kinds(), "home," + m.stack.peek().screenId, id + ": one page over Home (the previous tab replaced)")
            t_eq(m.opened.peek(), id, id + ": Home opened it")
            t_ok(m.stack.peek().hasFocus(), id + ": the page has the focus")
            t_eq(m.stack.peek().translation, [0, ShellNav_pageInset()], id + ": the page starts under the bar")
        end if
        t_eq(m.topBar.visible, true, id + ": the bar shows")
        t_eq(m.topBar.current, id, id + ": selected")
        t_eq(sb_key("back"), "used", id + ": Back in the page")
        t_ok(m.topBar.hasFocus(), id + ": Back returns to the bar")
        t_eq(m.topBar.cursor, id, id + ": on its tab")
        sb_key("down")
        t_ok(m.stack.peek().hasFocus(), id + ": Down gives the page the focus back")
        t_eq(m.topBar.dimmed, true, id + ": the bar dims again")
    end for
    t_eq(m.pops, 0, "Back never closed a tab page")
end sub

sub t_sb_down_and_exit()
    t_sb_default()
    sb_key("up")
    sb_walkTo("favorites")
    sb_key("OK")
    fav = m.stack.peek()
    sb_key("up")
    t_ok(m.topBar.hasFocus(), "Up from the page's top")
    sb_key("right")
    t_eq(m.topBar.cursor, "nowplaying", "Right moves the cursor only")
    t_eq(sb_kinds(), "home,favorites", "nothing opened")
    t_eq(sb_key("down"), "used", "Down")
    t_ok(fav.hasFocus(), "the same page, not the cursor's")
    t_eq(m.topBar.current, "favorites", "still selected")
    sb_key("up")
    t_eq(m.topBar.cursor, "favorites", "back on the current tab")
    sb_key("OK")
    t_ok(fav.hasFocus(), "OK on the current tab: its page again, not a new one")
    t_eq(m.opened.count(), 1, "opened once")
    sb_key("up")
    t_eq(sb_key("back"), "unused", "Back on the bar over a tab page: the app's usual exit")
    t_eq(sb_kinds(), "home,favorites", "nothing closed")
end sub

sub t_sb_details()
    t_sb_default()
    sb_key("up")
    sb_walkTo("lib:0")
    sb_key("OK")
    d = sb_page("details")
    push(d)
    t_eq(m.topBar.visible, false, "no bar over details while the page has the focus")
    t_eq(sb_key("back"), "used", "Back on details")
    t_eq(m.pops, 1, "pops details as before (not the bar)")
    t_eq(d.released, true, "the page is told it left")
    t_eq(sb_kinds(), "home,library", "back on the tab page")
    t_eq(m.topBar.visible, true, "the bar again")
    t_eq(m.topBar.current, "lib:0", "on its tab")
    push(sb_page("player"))
    push(sb_page("details"))
    sb_key("back")
    t_eq(sb_kinds(), "home,library,player", "player under details")
    t_eq(m.topBar.visible, false, "no bar over the player")
    sb_key("back")
    t_eq(sb_kinds(), "home,library", "Back chain unchanged")
    t_eq(sb_key("back"), "used", "then Back in the tab page")
    t_ok(m.topBar.hasFocus(), "the bar")
end sub

' (review19 PR6) Up from the top stop of details / person summons the bar over it (on the tab under it), Left /
' Right move the cursor only, Down and Back on the bar give the page its focus back (details restores its own stop
' through shellDown), the bar goes again; Back in the page closes it as before
sub t_sb_summon()
    t_sb_default()
    d = sb_page("details")
    push(d)
    t_eq(m.topBar.visible, false, "details over Home: no bar at first")
    t_eq(sb_key("up"), "used", "Up from the page's top stop reaches the scene")
    t_eq(m.topBar.visible, true, "the bar over details")
    t_ok(m.topBar.hasFocus(), "with the focus")
    t_eq(m.topBar.current, "home", "Home, the tab under details")
    t_eq(m.topBar.cursor, "home", "the cursor on it")
    t_eq(m.topBar.dimmed, false, "not dimmed with the focus")
    sb_key("right")
    t_eq(m.topBar.cursor, "favorites", "Right moves the cursor only")
    t_eq(sb_kinds(), "home,details", "nothing opened")
    t_eq(sb_key("down"), "used", "Down from the bar")
    t_eq(d.shellDown, true, "details told to take its own stop back")
    ' (the page's onShellDown focuses its stop: here the page itself; the scene's focus observer runs syncTopBar)
    d.setFocus(true)
    syncTopBar()
    t_eq(m.topBar.visible, false, "the bar goes with the focus")
    t_eq(sb_kinds(), "home,details", "the same page")
    d.shellDown = false
    sb_key("up")
    t_eq(m.topBar.cursor, "home", "Up again: on the current tab")
    t_eq(sb_key("back"), "used", "Back on the bar")
    t_eq(d.shellDown, true, "the page again, not the app's exit")
    d.setFocus(true)
    syncTopBar()
    t_eq(m.topBar.visible, false, "the bar goes")
    t_eq(m.pops, 0, "nothing closed")
    t_eq(sb_key("back"), "used", "Back in the page")
    t_eq(m.pops, 1, "closes it, as before")
    t_eq(sb_kinds(), "home", "Home")
    t_eq(m.topBar.visible, true, "the bar over Home")
    t_ok(m.home.hasFocus(), "Home has the focus")
    ' a person over a tab page: the tab's entry current; Down hands the page its focus (it keeps its own)
    sb_key("up")
    sb_walkTo("lib:1")
    sb_key("OK")
    lib = m.stack.peek()
    p = sb_page("person")
    push(p)
    t_eq(m.topBar.visible, false, "person over a tab page: no bar at first")
    t_eq(sb_key("up"), "used", "Up from the heart")
    t_eq(m.topBar.visible, true, "the bar over the person")
    t_eq(m.topBar.current, "lib:1", "the tab under it current")
    t_eq(m.topBar.cursor, "lib:1", "the cursor on it")
    t_eq(sb_key("down"), "used", "Down")
    t_ok(p.hasFocus(), "the person page has the focus again")
    t_eq(m.topBar.visible, false, "the bar goes")
    sb_key("up")
    sb_key("back")
    t_ok(p.hasFocus(), "Back on the bar: the page again")
    t_eq(sb_key("back"), "used", "Back in the person page")
    t_eq(sb_kinds(), "home,library", "closes it, as before")
    t_ok(lib.hasFocus(), "the tab page has the focus")
    t_eq(m.topBar.visible, true, "its bar again")
    t_eq(m.topBar.dimmed, true, "dimmed (the focus in the page)")
    ' deeper: details over a person over details (each still over Home)
    push(sb_page("details"))
    push(sb_page("person"))
    push(sb_page("details"))
    t_eq(sb_key("up"), "used", "Up on a deeper details page")
    t_eq(m.topBar.current, "lib:1", "the tab at the bottom current")
    sb_key("down")
    m.stack.peek().setFocus(true)
    syncTopBar()
    for n = 1 to 3
        sb_key("back")
    end for
    t_eq(sb_kinds(), "home,library", "the Back chain unchanged")
end sub

' (review19 PR6) OK on an entry of the bar over details: the stack goes back to Home (every page over it dropped
' and told it left, a player under it stopped), then the entry opens; the current tab over details keeps its page
sub t_sb_summon_reset()
    t_sb_default()
    d = sb_page("details")
    push(d)
    p = sb_page("person")
    push(p)
    sb_key("up")
    sb_walkTo("favorites")
    sb_key("OK")
    t_eq(sb_kinds(), "home,favorites", "Favorites right over Home")
    t_eq(d.released, true, "the details page under it dropped and told")
    t_ok(not isTopScreen(p) and not isTopScreen(d), "a late action of the dropped pages isn't the top screen's")
    t_eq(m.topBar.current, "favorites", "Favorites current")
    t_ok(m.stack.peek().hasFocus(), "its page has the focus")
    ' Home from details: Home itself, not "the current tab, back to the page"
    t_sb_default()
    d = sb_page("details")
    push(d)
    sb_key("up")
    t_eq(m.topBar.cursor, "home", "on Home")
    sb_key("OK")
    t_eq(sb_kinds(), "home", "OK on Home: back to Home")
    t_eq(d.released, true, "details dropped and told")
    t_ok(m.home.hasFocus(), "Home has the focus")
    t_eq(m.topBar.visible, true, "the bar over Home")
    ' the tab under details: its page kept as it was (not opened again), the pages over it dropped
    t_sb_default()
    sb_key("up")
    sb_walkTo("lib:0")
    sb_key("OK")
    lib = m.stack.peek()
    opened = m.opened.count()
    pl = sb_page("player")
    push(pl)
    d = sb_page("details")
    push(d)
    sb_key("up")
    t_eq(m.topBar.cursor, "lib:0", "on the tab under details")
    sb_key("OK")
    t_eq(sb_kinds(), "home,library", "back on the tab page")
    t_ok(m.stack.peek().isSameNode(lib), "the same page")
    t_eq(m.opened.count(), opened, "not opened again")
    t_ok(lib.hasFocus(), "it has the focus")
    t_eq(d.released, true, "details dropped and told")
    t_eq(pl.stopNow, true, "the player under it stopped")
    t_eq(m.topBar.current, "lib:0", "its tab current")
    t_eq(m.topBar.dimmed, true, "the bar dimmed over it")
    ' another tab from there: the tab page replaced, as from the tab page itself
    push(sb_page("details"))
    sb_key("up")
    sb_walkTo("nowplaying")
    sb_key("OK")
    t_eq(sb_kinds(), "home,nowplaying", "the new tab right over Home")
    t_eq(m.topBar.current, "nowplaying", "current")
end sub

' (review19 PR6) A choice list open on details blocks the bar (as a picker on a tab page); the avatar menu over
' details keeps its actions and Back; Settings over details has no bar, Back returns to details without it
sub t_sb_summon_modal()
    t_sb_default()
    d = sb_page("details")
    push(d)
    menu = d.createChild("DetailsMenu")
    menu.focusable = true
    menu.setFocus(true)
    t_eq(sb_key("up"), "unused", "a choice list open: Up isn't the bar's")
    t_eq(m.topBar.visible, false, "no bar over the list")
    t_eq(sb_kinds(), "home,details", "nothing closed")
    t_sb_default()
    d = sb_page("details")
    push(d)
    sb_key("up")
    sb_walkTo("profile")
    sb_key("OK")
    t_eq(m.avatarMenu.visible, true, "the avatar menu over details")
    t_eq(m.topBar.visible, true, "the bar stays")
    t_eq(sb_key("back"), "used", "Back in the menu")
    t_eq(m.avatarMenu.visible, false, "closes it")
    t_ok(m.topBar.hasFocus(), "the bar, on the avatar")
    sb_key("OK")
    sb_key("OK")
    t_eq(m.acts.peek(), "settings", "Settings from the menu")
    t_eq(sb_kinds(), "home,details,settings", "over details")
    t_eq(m.topBar.visible, false, "no bar over Settings")
    sb_key("back")
    t_eq(sb_kinds(), "home,details", "Back: details")
    t_ok(d.hasFocus(), "details has the focus")
    t_eq(m.topBar.visible, false, "no bar until Up summons it")
end sub

sub t_sb_content_pages()
    t_sb_default()
    push(sb_page("seeall"))
    t_eq(m.topBar.visible, false, "See All from a Home row: no bar")
    t_eq(m.stack.peek().translation, [0, 0], "and not moved down")
    t_eq(sb_key("back"), "used", "Back")
    t_eq(sb_kinds(), "home", "pops it as before")
    push(sb_page("library"))
    t_eq(m.topBar.visible, false, "a My Media tile's library: no bar")
    push(sb_page("settings"))
    t_eq(m.topBar.visible, false, "Settings: no bar")
    sb_key("back")
    sb_key("back")
    t_eq(sb_kinds(), "home", "Back chain unchanged")
    t_eq(m.topBar.visible, true, "the bar over Home again")
end sub

sub t_sb_avatar()
    t_sb_default()
    sb_key("up")
    sb_walkTo("profile")
    t_eq(m.topBar.cursor, "profile", "the avatar is the last entry")
    sb_key("OK")
    t_eq(m.avatarMenu.visible, true, "OK on the avatar opens the menu")
    t_ok(m.avatarMenu.hasFocus(), "with the focus")
    t_eq(m.avatarMenu.title, "Liviu", "the profile")
    t_eq(m.avatarMenu.subtitle, "Kongflix", "the server")
    t_eq(sb_kinds(), "home", "no page opened")
    t_eq(m.topBar.visible, true, "the bar stays")
    sb_key("left")
    t_ok(m.avatarMenu.hasFocus(), "Left stays in the menu")
    t_eq(sb_key("back"), "used", "Back")
    t_eq(m.avatarMenu.visible, false, "closes the menu")
    t_ok(m.topBar.hasFocus(), "the bar")
    t_eq(m.topBar.cursor, "profile", "on the avatar")
    expect = [["settings", "settings", "home,settings"], ["profile", "profile", "home,profiles"], ["switch", "servers", "home"], ["signout", "signout", "home"]]
    for k = 0 to expect.count() - 1
        t_sb_default()
        sb_key("up")
        sb_walkTo("profile")
        sb_key("OK")
        for d = 1 to k
            sb_key("down")
        end for
        sb_key("OK")
        t_eq(m.avatarMenu.visible, false, expect[k][0] + ": the menu closes")
        t_eq(m.acts.peek(), expect[k][1], expect[k][0] + ": its action")
        t_eq(sb_kinds(), expect[k][2], expect[k][0] + ": the stack")
        t_ok(not m.topBar.isInFocusChain(), expect[k][0] + ": the focus left the bar")
        t_eq(m.avatarMenu.focused, false, expect[k][0] + ": the menu unfocused")
        t_eq(m.topBar.dimmed, true, expect[k][0] + ": the bar dimmed (or hidden)")
    end for
    ' from a tab page: Settings over it, Back returns to the page (MainScene pop), the bar again
    t_sb_default()
    sb_key("up")
    sb_walkTo("favorites")
    sb_key("OK")
    sb_key("up")
    sb_walkTo("profile")
    sb_key("OK")
    sb_key("OK")
    t_eq(sb_kinds(), "home,favorites,settings", "Settings over the tab page")
    t_eq(m.topBar.visible, false, "no bar over Settings")
    sb_key("back")
    t_eq(sb_kinds(), "home,favorites", "Back from Settings")
    t_eq(m.topBar.visible, true, "the bar again")
    t_eq(m.topBar.current, "favorites", "on the tab page's tab")
end sub

sub t_sb_hidden()
    t_sb_scene(["Lt1", "-search", "-favorites", "nowplaying", "Lm1", "-recent"])
    ids = []
    for each it in m.topBar.items
        ids.push(it.id)
    end for
    t_eq(ids, ["home", "lib:1", "nowplaying", "lib:0", "profile"], "the user's order, hidden entries out")
    sb_key("up")
    sb_key("left")
    t_eq(m.topBar.cursor, "home", "no Search circle: Left stops on Home")
    for each id in ["lib:1", "nowplaying", "lib:0", "home"]
        sb_walkTo(id)
        sb_key("OK")
        t_eq(m.topBar.current, id, id + ": opens")
        sb_key("back")
        t_eq(m.topBar.cursor, id, id + ": Back on its tab")
    end for
    for n = 1 to 8
        sb_key("right")
    end for
    t_eq(m.topBar.cursor, "profile", "Right stops on the avatar")
    ' the list changes under an open bar (Settings, a new library): the cursor stays on its entry
    m.topBar.items = sb_items(["search", "Lt1", "nowplaying"])
    t_eq(m.topBar.cursor, "profile", "the same entry kept")
    m.topBar.cursor = "nowplaying"
    t_eq(m.topBar.cursor, "nowplaying", "the cursor on an entry shown")
    m.topBar.items = sb_items(["Lt1"])
    t_eq(m.topBar.cursor, "home", "its entry gone: Home")
end sub

function sb_ids() as object
    ids = []
    for each it in m.topBar.items
        ids.push(it.id)
    end for
    return ids
end function

' (review19 PR3 round 1) Mark All as Read on New's page while New is the current tab: Home's list comes back without
' New (no unread left), the bar keeps New selected and visible, Back lands on it, OK there acts on it
sub t_sb_new_cleared()
    tokens = ["search", "favorites", "nowplaying", "recent", "Lm1", "Lt1"]
    t_sb_default()
    sb_homeItems(sb_items(tokens, 2))
    t_eq(sb_ids(), ["search", "home", "new", "favorites", "nowplaying", "recent", "lib:0", "lib:1", "profile"], "New after Home with 2 unread")
    sb_key("up")
    sb_walkTo("new")
    sb_key("OK")
    t_eq(sb_kinds(), "home,notices", "New's page over Home")
    t_eq(m.topBar.current, "new", "New selected")
    ' the count clears (Mark All as Read): Home builds its list without New
    sb_homeItems(sb_items(tokens, 0))
    t_eq(sb_ids(), ["search", "home", "new", "favorites", "nowplaying", "recent", "lib:0", "lib:1", "profile"], "count 0: New stays while it is the current tab")
    t_eq(ShellNav_tabText(m.topBar.items[2]), "New", "without a count")
    st = m.topBar.callFunc("paintState")
    t_eq(st.current, "new", "still the current tab")
    t_eq(st.new.fill, UiKit_capsule(56, "sel"), "drawn selected")
    t_eq(sb_key("back"), "used", "Back in New's page")
    t_ok(m.topBar.hasFocus(), "the bar has the focus")
    st = m.topBar.callFunc("paintState")
    t_eq(st.focusId, "new", "the cursor on New")
    t_eq(st.new.focused, true, "New drawn focused")
    t_eq(st.new.fill, UiKit_capsule(56, "focus"), "white capsule on New")
    opened = m.opened.count()
    notices = m.stack.peek()
    sb_key("OK")
    t_eq(m.topBar.chosen.id, st.focusId, "OK chose the entry shown focused")
    t_eq(m.opened.count(), opened, "the current tab: nothing opened again")
    t_eq(sb_kinds(), "home,notices", "New's page kept")
    t_ok(notices.hasFocus(), "the focus back in New's page")
    ' another tab current: New goes (nothing unread)
    sb_key("up")
    sb_walkTo("home")
    sb_key("OK")
    t_eq(sb_ids(), ["search", "home", "favorites", "nowplaying", "recent", "lib:0", "lib:1", "profile"], "Home current: no New")
    ' (the bar's own fallback: a cursor set on an entry it doesn't show)
    m.topBar.cursor = "new"
    t_eq(m.topBar.cursor, "home", "a cursor on an entry not shown: the current tab's")
end sub

' (review19 PR3 round 1) Settings → General → Top Bar → Change Order moved Search: the circle is drawn and focused in
' that place; first in the list (the default), it stays before Home
sub t_sb_search_order()
    t_sb_scene(["favorites", "search", "nowplaying", "recent", "Lm1", "Lt1"])
    t_eq(sb_ids(), ["home", "favorites", "search", "nowplaying", "recent", "lib:0", "lib:1", "profile"], "Search after Favorites, as saved")
    st = m.topBar.callFunc("paintState")
    t_ok(st.home.x < st.favorites.x, "drawn: Home, then Favorites")
    t_ok(st.favorites.x < st.search.x, "then the Search circle")
    t_ok(st.search.x < st.nowplaying.x, "then Now Playing")
    sb_key("up")
    t_eq(m.topBar.cursor, "home", "Up: on Home")
    walk = []
    for n = 1 to 3
        sb_key("right")
        walk.push(m.topBar.cursor)
    end for
    t_eq(walk, ["favorites", "search", "nowplaying"], "Right: Favorites, Search, Now Playing")
    sb_key("left")
    t_eq(m.topBar.cursor, "search", "Left: back on Search")
    st = m.topBar.callFunc("paintState")
    t_eq(st.search.focused, true, "the circle drawn focused")
    sb_key("OK")
    t_eq(m.opened.peek(), "search", "OK opens Search")
    t_eq(m.topBar.current, "search", "Search current")
    sb_key("back")
    t_eq(m.topBar.cursor, "search", "Back: on Search, in its place")
    for n = 1 to 8
        sb_key("left")
    end for
    t_eq(m.topBar.cursor, "home", "Left stops on Home (nothing before it)")
    t_sb_scene(["favorites", "nowplaying", "recent", "Lm1", "Lt1", "search"])
    t_eq(sb_ids(), ["home", "favorites", "nowplaying", "recent", "lib:0", "lib:1", "search", "profile"], "moved last: after the libraries, before the avatar")
    st = m.topBar.callFunc("paintState")
    t_ok(st["lib:1"].x < st.search.x, "drawn after the last library")
    t_sb_scene(["-favorites", "search", "nowplaying"])
    t_eq(sb_ids()[0], "search", "only hidden entries before it: before Home")
    t_sb_default()
    t_eq(sb_ids(), ["search", "home", "favorites", "nowplaying", "recent", "lib:0", "lib:1", "profile"], "the default: before Home")
end sub

sub t_sb_paint()
    t_sb_default()
    bar = m.topBar
    t_eq(bar.opacity, 0.7, "dimmed to 70 % in the page")
    sb_key("up")
    t_eq(bar.opacity, 1.0, "full with the focus")
    t_eq(bar.translation, [88, 56], "88 from the sides, 56 from the top")
    t_eq(bar.controlWidth, 1744, "1920 - 2 x 88")
    t_eq(bar.controlHeight, 64, "64 high")
    st = bar.callFunc("paintState")
    t_eq(st.wordmark, "Cove", "plain Cove wordmark")
    t_eq(st.current, "home", "Home selected")
    t_eq(st.focusId, "home", "Home focused")
    t_eq(st.home.fill, UiKit_capsule(56, "focus"), "focused tab: white capsule")
    t_eq(st.home.text, "0x000000FF", "black label")
    sb_key("right")
    st = bar.callFunc("paintState")
    t_eq(st.home.fill, UiKit_capsule(56, "sel"), "selected tab: 14 % capsule")
    t_eq(st.home.text, "0xFFFFFFFF", "white label")
    t_eq(st.favorites.fill, UiKit_capsule(56, "focus"), "the cursor's tab white")
    t_eq(st.nowplaying.fill, "", "a tab at rest: no fill")
    sb_walkTo("profile")
    st = bar.callFunc("paintState")
    t_eq(st.profile.fill, UiKit_capsule(56, "focus"), "focused avatar: white circle")
    t_eq(st.profile.text, "0x000000FF", "black initial")
    sb_walkTo("search")
    st = bar.callFunc("paintState")
    t_eq(st.search.focused, true, "the Search circle focused")
end sub
