' (Instant Resume) The scene of tests/scripts/instant-resume.test.js (component ResumeTestScene): MainScene's
' customSuspend, customResume, resumeHome and settingsClosed (when the build has them), pop, stopPlayers, dropTop,
' closeDialog, endLockPass, top, topIs, stopNextAsk and nowSecs taken from the deployed components/MainScene.brs.
' Faked here: the pages (focusable Groups with MainScene's fields: screenId, suspended, reload, released, stopNow),
' detachScreen (as MainScene's: released on a page, stopNow on a player), markStale, the top bar, What's New, the
' live socket and its Settings follow-up, a fresh Home (showHome: the stack replaced by a new Home), the sign-in
' check request and Who's watching? (recorded, not run).

sub init()
    m.screens = m.top.createChild("Group")
    m.screens.id = "screens"
    m.stack = []
    m.homeReady = false
    m.homeStale = false
    m.homeLoadedAt = 0
    m.suspendedAt = 0
    m.suspendReason = ""
    m.server = invalid
    m.lock = invalid
    m.lockPass = false
    m.whatsNewPanel = invalid
    m.avatarMenu = invalid
    m.nextAsk = invalid
    m.nextNotice = invalid
    m.dialogTimer = m.top.createChild("Timer")
    m.wantWho = false
    m.requests = []
    m.whoShown = 0
    m.barSyncs = 0
    m.detached = []
    m.themeDirty = false
    m.navPrint = ""
    m.liveAfter = 0
    m.homesShown = 0
end sub

function t_page(kind as string) as object
    p = createObject("roSGNode", "Group")
    p.focusable = true
    p.addField("screenId", "string", false)
    p.screenId = kind
    for each f in ["suspended", "reload", "released", "stopNow"]
        p.addField(f, "boolean", false)
    end for
    return p
end function

' Interface: { kinds: ["home", "details", "player"], server, homeReady, lockPass, homeStale, themeDirty (a colour
' changed in Settings), navPrint ("same": Settings opened with the menu and rows as now; any other text: they
' changed since) }: the stack, the top page focused
function setup(args as object) as object
    m.server = args.server
    m.homeReady = args.homeReady = true
    m.lockPass = args.lockPass = true
    m.homeStale = args.homeStale = true
    m.themeDirty = args.themeDirty = true
    if args.navPrint = "same"
        m.navPrint = NavPrefs_fingerprint(Util_toText(args.server.id))
    else if args.navPrint <> invalid
        m.navPrint = args.navPrint
    end if
    if args.wantWho = true then m.wantWho = true
    for each k in args.kinds
        p = t_page(k)
        if m.stack.count() > 0 then m.stack.peek().visible = false
        m.screens.appendChild(p)
        m.stack.push(p)
    end for
    if m.stack.count() > 0 then m.stack.peek().setFocus(true)
    return invalid
end function

' Interface: the stack's nodes (bottom first)
function nodes(x = invalid as dynamic) as object
    return m.stack
end function

' Interface: a dialog open over the page (MainScene's m.top.dialog)
function openDialog(x = invalid as dynamic) as object
    d = createObject("roSGNode", "Group")
    d.addField("close", "boolean", false)
    m.top.dialog = d
    return d
end function

' Interface: Roku sends the app to the background / brings it back (the handlers MainScene.xml names)
function suspend(args as dynamic) as object
    customSuspend(args)
    return invalid
end function

function resume(args as dynamic) as object
    customResume(args)
    return invalid
end function

' Interface: Back on the top page (MainScene's pop)
function back(x = invalid as dynamic) as object
    pop()
    return invalid
end function

' Interface: { kinds, focus (the focused page's kind), visible (the top page's), requests (tags' kinds), who,
' lockPass, homeStale, server, deepLink, barSyncs, themeDirty, navPrint, liveAfter (Settings' live follow-ups),
' homesShown (fresh Homes), suspendReason }
function probe(x = invalid as dynamic) as object
    kinds = []
    focus = ""
    for each s in m.stack
        kinds.push(s.screenId)
        if s.hasFocus() then focus = s.screenId
    end for
    vis = false
    if m.stack.count() > 0 then vis = m.stack.peek().visible
    return { kinds: kinds.join(","), focus: focus, visible: vis, requests: m.requests.join(","), who: m.whoShown, lockPass: m.lockPass, homeStale: m.homeStale, server: m.server, deepLink: m.top.deepLink, barSyncs: m.barSyncs, beacons: Util_toText(m.beacons), themeDirty: m.themeDirty, navPrint: m.navPrint, liveAfter: m.liveAfter, homesShown: m.homesShown, suspendReason: m.suspendReason }
end function

sub liveAfterSettings()
    m.liveAfter = m.liveAfter + 1
end sub

' (as MainScene's: a new Home replaces the whole stack, released the old pages)
sub showHome(server as object)
    m.homesShown = m.homesShown + 1
    for each old in m.stack
        detachScreen(old)
        m.screens.removeChild(old)
    end for
    h = t_page("home")
    m.screens.appendChild(h)
    m.stack = [h]
    h.setFocus(true)
end sub

' ---- fakes for what the MainScene subs call
sub detachScreen(s as dynamic)
    if s = invalid then return
    m.detached.push(s.screenId)
    if s.released <> true then s.released = true
    if s.screenId = "player" and s.stopNow <> true
        s.stopNow = true
        markStale()
    end if
end sub

sub markStale(except = invalid as dynamic, own = true as boolean)
    m.homeStale = true
end sub

sub syncTopBar()
    m.barSyncs = m.barSyncs + 1
end sub

sub closeWhatsNew(refocus as boolean)
    m.whatsNewPanel = invalid
end sub

sub stopQuickConnect()
end sub

sub liveSuspend()
end sub

sub liveResume()
end sub

sub reloadHomePictures(why as string)
end sub

function whoOnResume(s as object) as boolean
    return m.wantWho
end function

sub showWho(server as object, status as string, asPush as boolean)
    m.whoShown = m.whoShown + 1
end sub

sub request(method as string, server as object, path as string, withToken as boolean, body as string, tag as object)
    m.requests.push(Util_toText(tag.kind))
end sub

sub validate(s as dynamic)
end sub

sub resumeBeacon()
    m.beacons = Util_toText(m.beacons) + "AppResumeComplete;"
end sub

sub showSignInItems(note as string)
end sub
