' (Instant Resume) The scene of tests/scripts/instant-resume.test.js (component ResumeTestScene): MainScene's
' customSuspend, customResume, resumeHome and settingsClosed (when the build has them), pop, stopPlayers, dropTop,
' closeDialog, endLockPass, top, topIs, stopNextAsk and nowSecs taken from the deployed components/MainScene.brs.
' Faked here: the pages (focusable Groups with MainScene's fields: screenId, suspended, reload, released, stopNow),
' detachScreen (as MainScene's: released on a page, stopNow on a player), markStale, the top bar, What's New, the
' live socket and its Settings follow-up, a fresh Home (showHome: the stack replaced by a new Home), the sign-in
' check request and Who's watching? (recorded, not run).
' (Retired continuations) With the Play key, season card, deep link and PIN subs taken too (instant-resume.test.js
' second test): the requests' tags are kept so Main can answer them (dispatchResponse); the player start, a details
' page reached (backTo) and the PIN actions' pages (showServers) are recorded; MainScene's PinFlow is the real one.
' A kind "menuhome" is a HomeMenuTestScreen (home-menu-screen.brs: Home's deployed * menu with the real Picker).

sub init()
    if not m.global.hasField("picGate") then m.global.addFields({ picGate: { epoch: 0, off: false, reason: "" } })
    m.topBar = m.top.createChild("Group")
    m.topBar.focusable = true
    m.topBar.addFields({ cursor: "search", current: "search" })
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
    ' (the Play key, a season card, deep links, the PIN steps)
    m.reqSeq = 0
    m.quickPending = invalid
    m.seasonPending = invalid
    m.linkGen = 0
    m.linkSerial = 0
    m.pinGen = 0
    m.pendingLink = invalid
    m.lastLinkId = ""
    m.lastLinkAt = 0
    m.tags = []
    m.plays = []
    m.opened = []
    m.acts = []
    m.notices = 0
    m.pinFlow = createObject("roSGNode", "PinFlow")
    m.pinFlow.observeField("result", "onPinResult")
    m.top.appendChild(m.pinFlow)
end sub

function t_page(kind as string) as object
    p = createObject("roSGNode", "Group")
    p.focusable = true
    p.addField("screenId", "string", false)
    p.screenId = kind
    if kind = "home" then p.addField("resetHome", "boolean", false)
    for each f in ["suspended", "reload", "released", "stopNow"]
        p.addField(f, "boolean", false)
    end for
    p.addField("openSeason", "string", false)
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
    ' (the server saved, for the PIN steps: its profile u2 has no PIN)
    if args.saved = true then Servers_upsert({ id: args.server.id, name: args.server.name, url: args.server.url, type: "emby", userId: "u2", userName: "Bo", token: "tok2" })
    for each k in args.kinds
        if k = "menuhome"
            p = createObject("roSGNode", "HomeMenuTestScreen")
        else
            p = t_page(k)
        end if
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

' Interface: the Play key on a card of the page on top ({ itemId, itemType, title }: the deployed playFromCard)
function playKey(card as object) as object
    playFromCard(card)
    return invalid
end function

' Interface: a season card without its series chosen on the page on top (the deployed openItem asks the server)
function openSeason(card as object) as object
    openItem(card)
    return invalid
end function

' Interface: the server answers request i (-1 or none: the last one) with { code, json } (deployed dispatchResponse)
function answer(args as object) as object
    i = args.index
    if i = invalid or i < 0 then i = m.tags.count() - 1
    dispatchResponse({ code: args.code, json: args.json, tag: m.tags[i] })
    return invalid
end function

' Interface: the PIN steps for an action ({ q, act }: the deployed askPin, MainScene's own PinFlow)
function askPinFor(args as object) as object
    askPin(args.q, args.act)
    return invalid
end function

' Interface: PinFlow's step timer's control (the interpreter runs no timers: "start" is a step still to come, the
' passed result among them; "stop" after it was cancelled)
function pinTimer(x = invalid as dynamic) as object
    return { control: m.pinFlow.getChild(0).control }
end function

' Interface: PinFlow's passed result for its last request reaches MainScene now (its step timer firing later, or a
' result emitted before the app went to the background with its callback queued until after)
function pinQueued(x = invalid as dynamic) as object
    q = m.pinFlow.request
    m.pinFlow.result = { ok: true, cancelled: false, goal: q.goal, userId: q.userId, message: "", tag: q.tag }
    return invalid
end function

' Interface: { kinds, focus (the focused page's kind), visible (the top page's), requests (tags' kinds), who,
' lockPass, homeStale, server, deepLink, barSyncs, themeDirty, navPrint, liveAfter (Settings' live follow-ups),
' homesShown (fresh Homes), suspendReason, plays (the ids a player started for), opened (details pages reached),
' acts (the PIN actions' pages), quickPending, seasonPending, notices, dialog }
function probe(x = invalid as dynamic) as object
    kinds = []
    focus = ""
    if m.topBar.hasFocus() then focus = "tab:" + m.topBar.cursor
    for each s in m.stack
        kinds.push(s.screenId)
        if s.hasFocus() then focus = s.screenId
    end for
    vis = false
    if m.stack.count() > 0 then vis = m.stack.peek().visible
    return { kinds: kinds.join(","), focus: focus, visible: vis, requests: m.requests.join(","), who: m.whoShown, lockPass: m.lockPass, homeStale: m.homeStale, server: m.server, deepLink: m.top.deepLink, barSyncs: m.barSyncs, beacons: Util_toText(m.beacons), themeDirty: m.themeDirty, navPrint: m.navPrint, liveAfter: m.liveAfter, homesShown: m.homesShown, suspendReason: m.suspendReason, plays: m.plays.join(","), opened: m.opened.join(","), acts: m.acts.join(","), quickPending: m.quickPending <> invalid, seasonPending: m.seasonPending <> invalid, notices: m.notices, dialog: m.top.dialog, held: heldId() }
end function

' (v1.22.0) the id of the deep link held until Home is ready or the sign-in is done ("" when none)
function heldId() as string
    if m.pendingLink = invalid then return ""
    return Util_toText(m.pendingLink.contentId)
end function

' Interface (v1.22.0): MainScene's server replaced (Who's watching? picked another profile, or a limit changed)
function useServer(srv as object) as object
    m.server = srv
    return invalid
end function

' Interface (v1.22.0): the sign-in of MainScene's server gone (signed out, token cleared)
function setToken(token as string) as object
    m.server.token = token
    return invalid
end function

' Interface (v1.22.0): the series rating this server / profile has cached ("none" when it hasn't asked)
function cachedSeries(args as object) as string
    v = Ratings_cachedSeries(args.server, args.id)
    if v = invalid then return "none"
    return "[" + v + "]"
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
    focusTopBar()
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
    m.tags.push(tag)
end sub

sub startPlayer(item as object)
    m.plays.push(Util_toText(item.id))
end sub

' (openItem's details page for the season's series: already in the stack, so back to it, recorded)
function stackIndexOf(kind as string, id as string) as integer
    if kind = "details" then return 0
    return -1
end function

sub backTo(index as integer)
    m.opened.push("details")
end sub

sub showNotice(title as string, text as string)
    m.notices = m.notices + 1
end sub

sub showServers(status as string, asPush = false as boolean)
    m.acts.push("servers")
end sub

sub openSignIn(server as object, note as string)
    m.acts.push("signin")
end sub

sub validate(s as dynamic)
end sub

sub resumeBeacon()
    m.beacons = Util_toText(m.beacons) + "AppResumeComplete;"
end sub

sub showSignInItems(note as string)
end sub
