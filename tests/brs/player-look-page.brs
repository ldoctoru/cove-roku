' (review19 PR7) A player page for tests/brs/player-look.brs (component PlayerLookPage). Its children are the
' DEPLOYED PlayerScreen.xml's osd, action, Up Next and still groups, and the deployed PlayerScreen subs run here:
' onKeyEvent and the focus subs (golden keys), the row (UiPill buttons), the title block, the scrubber, the Up Next
' card and "Are you still watching?". Faked here: the actions keys lead to (recorded in m.trace instead of seeking,
' pausing or playing), the Video node (a Group with state / position / duration / control), the timers and the
' Audio Guide's speakControl.

sub init()
    if not m.global.hasField("theme") then m.global.addFields({ theme: Theme_get(), backdropStyle: "on" })
    m.top.item = { id: "i1", title: "", subtitle: "" }
    m.top.server = { url: "https://jf.example.com", userId: "u1", token: "tk", type: "jellyfin" }
    m.video = m.top.createChild("Group")
    m.video.addFields({ state: "playing", position: 0.0, duration: 0.0, control: "" })
    m.keys = m.top.createChild("Group")
    m.keys.focusable = true
    m.errorBox = m.top.createChild("Group")
    m.errorBox.visible = false
    m.hideTimer = fakeTimer()
    m.seekTimer = fakeTimer()
    m.countdown = fakeTimer()
    m.osd = m.top.findNode("osd")
    m.action = m.top.findNode("action")
    m.upNext = m.top.findNode("upNext")
    m.still = m.top.findNode("still")
    m.trace = []
    m.holdKey = ""
    m.seekTarget = -1.0
    m.osdShown = false
    m.area = "row"
    m.idx = 0
    m.rowBack = -1
    m.toolIds = []
    m.rowIds = []
    m.rowSig = ""
    m.rowNodes = invalid
    m.ctlEnd = 88
    m.toolsX = 1832
    m.lineH = 0
    m.tickDur = -1.0
    m.bufEnd = -1.0
    m.picker = invalid
    m.pbInfo = invalid
    m.prev = invalid
    m.next = invalid
    m.episodes = []
    m.epIndex = -1
    m.info = invalid
    m.session = invalid
    m.collection = invalid
    m.tracks = { sourceId: "", audio: [], subs: [] }
    m.opts = { sub: -1, audio: -1, defaultAudio: -1, maxBitrate: 0, sourceId: "" }
    m.deferAudio = -1
    m.speedId = "1"
    m.pf = { jump: 30, skip: 10 }
    m.spokenKey = ""
    m.cardMode = ""
    m.cardLook = "legacy"
    m.cardBtn = 0
    m.cardCount = -1
    m.count = 0
    m.cardTotal = 10
    m.stillBtn = 0
    m.stillKind = ""
    m.thumbs = invalid
    placeUpNextCard()
end sub

function fakeTimer() as object
    t = m.top.createChild("Group")
    t.addFields({ control: "" })
    return t
end function

sub note(name as string)
    m.trace.push(name)
end sub

' ---------------------------------------------------------------- fakes for what the keys lead to

sub holdSeek(key as string)
    note("holdSeek:" + key)
end sub
sub togglePause()
    note("togglePause")
end sub
sub leavePlayer()
    note("leavePlayer")
end sub
sub showMenu()
    note("showMenu")
end sub
sub instantReplay()
    note("instantReplay")
end sub
sub jumpStreakSeek(key as string)
    note("jumpStreakSeek:" + key)
end sub
sub useControl()
    note("useControl:" + m.rowIds[m.idx])
end sub
sub endHold()
    note("endHold")
    m.holdKey = ""
end sub
sub noteInput()
end sub
sub useStill()
    note("useStill:" + Util_toText(m.stillBtn))
end sub
sub playNext()
    m.upNext.visible = false
    note("playNext")
end sub
sub report(path as string, paused as boolean, pos as float)
end sub
sub stopEncoding()
end sub
sub liftSubs(shown as boolean)
end sub
sub sleepExpire(pos as float)
    note("sleep")
end sub
sub askStill(kind as string)
    note("still")
end sub

function transition(a as object) as object
    m.trace = []
    m.closing = false
    m.progressTimer = fakeTimer()
    m.pf = { autoNext: a.scenario <> "disabled", stillAfter: 1 }
    m.autoCount = 0
    m.sleepMode = ""
    if a.scenario = "still" then m.autoCount = 1
    if a.scenario = "sleep" then m.sleepMode = "episode"
    card({ next: a.next, mode: "credits", count: 1, total: 10 })
    m.info = { Type: "Episode" }
    m.marks = { credits: 150 }
    m.video.duration = 200
    m.osdShown = false
    m.picker = invalid
    m.pf.upNextSecs = 10
    if a.scenario = "zero" then m.pf.upNextSecs = 0
    due = creditsCardDue(150)
    finalSecond = creditsCardDue(199)
    m.marks.credits = 0
    fallback = creditsCardDue(170)
    m.osdShown = true
    covered = creditsCardDue(170)
    m.osdShown = false
    fresh = false
    if a.scenario = "options"
        m.cardCount = m.count
        m.creditsDismissed = false
        onKeyEvent("options", true)
    else if a.scenario = "play"
        onKeyEvent("right", true)
        onKeyEvent("play", true)
    else
        if a.scenario <> "visible" then onKeyEvent("back", true)
        if a.scenario = "missing" then m.next = invalid
        if a.scenario = "zero" then Util_writeText("upNextSecs", "off")
        onFinished()
        if a.scenario = "zero" then Util_writeText("upNextSecs", "")
        fresh = m.cardMode = "end" and m.upNext.visible and m.count > 1
        if a.scenario = "cancel" then onKeyEvent("back", true)
        if a.scenario = "expire" or a.scenario = "still"
            m.count = 1
            onCountdown()
        end if
    end if
    onCountdown()
    return { trace: Util_join(m.trace, ","), fresh: fresh, waiting: not m.upNext.visible and not m.creditsDismissed and m.cardCount = 1 and m.count = 1, due: due, last: finalSecond, fallback: fallback, covered: covered }
end function

sub close(atSec = -1.0 as float)
    m.closing = true
    note("close")
end sub
sub useAction()
    note("useAction")
end sub
sub dismissAction()
    note("dismissAction")
end sub
sub hideAction()
end sub
sub applySeek()
    note("applySeek")
    m.seekTarget = -1
end sub
sub fadeOsd(target as float)
    note("fadeOsd:" + Util_toText(Int(target)))
end sub
sub focusPlayer()
end sub
sub speakControl()
end sub
sub showPreview(atSec as float, x as integer)
end sub
function endsAtClock(remain as float) as string
    return "Ends at 9:41 PM"
end function
function cardMs() as integer
    return 0
end function
function speedSupported() as boolean
    return true
end function
function currentPos() as float
    if m.seekTarget >= 0 then return m.seekTarget
    return m.video.position
end function

' ---------------------------------------------------------------- driven by Main

' a = { episodes, prev, next, chapters, subs, audio, state }: the title's row
function setup(a as object) as object
    m.video.state = "playing"
    if a.state <> invalid then m.video.state = a.state
    m.prev = a.prev
    m.next = a.next
    m.episodes = []
    m.epIndex = -1
    if a.episodes = true
        m.episodes = [{ Id: "e1" }, { Id: "e2" }, { Id: "e3" }]
        m.epIndex = 1
    end if
    chapters = []
    if a.chapters <> invalid then chapters = a.chapters
    m.info = { Id: "i1", Chapters: chapters }
    subs = []
    if a.subs = true then subs = [{ index: 3, label: "English", language: "eng", isText: true }]
    audio = [{ index: 1, label: "English 5.1" }]
    if a.audio = true then audio.push({ index: 2, label: "French" })
    m.tracks = { sourceId: "", audio: audio, subs: subs }
    m.opts.sub = -1
    if a.subOn = true then m.opts.sub = 3
    m.osdShown = false
    m.area = "row"
    m.still.visible = false
    m.upNext.visible = false
    m.seekTarget = -1.0
    m.holdKey = ""
    ' (an earlier case may have closed the page; a closing player takes no keys)
    m.closing = false
    m.trace = []
    buildTools()
    return rowInfo()
end function

function press(a as object) as object
    m.trace = []
    if a.hold <> invalid then m.holdKey = a.hold
    if a.seekTarget <> invalid then m.seekTarget = a.seekTarget
    if a.state <> invalid then m.video.state = a.state
    handled = onKeyEvent(a.key, a.release <> true)
    out = rowInfo()
    out.handled = handled
    return out
end function

' The row as drawn: ids, which pills show the focus cue, the selected / dimmed ones, the caption
function rowInfo() as object
    focusedIds = []
    selected = []
    dimmed = []
    glyphs = {}
    xs = []
    if m.rowNodes <> invalid
        for each nd in m.rowNodes
            if nd.pill.focused then focusedIds.push(nd.id)
            if nd.pill.selected then selected.push(nd.id)
            if nd.pill.opacity < 1 then dimmed.push(nd.id)
            glyphs[nd.id] = nd.pill.glyph
            xs.push(nd.pill.translation[0])
        end for
    end if
    cap = m.top.findNode("caption")
    return {
        trace: Util_join(m.trace, ","), osd: m.osdShown, area: m.area, ids: Util_join(m.rowIds, ","),
        focused: Util_join(focusedIds, ","), selected: Util_join(selected, ","), dimmed: Util_join(dimmed, ","),
        glyphs: glyphs, xs: xs, caption: cap.text, captionOn: cap.visible, captionX: cap.translation[0],
        knob: m.top.findNode("thumb").width
    }
end function

' The still / Up Next / error state for the key paths that go to them
sub overlay(a as object)
    m.still.visible = a.still = true
    m.upNext.visible = a.upNext = true
    if a.cardMode <> invalid then m.cardMode = a.cardMode
    m.osdShown = a.osd = true
    if a.area <> invalid then m.area = a.area
    m.trace = []
end sub

' ---------------------------------------------------------------- the title block and the scrubber

function title(a as object) as object
    m.top.item = a.item
    m.info = a.info
    m.session = a.session
    m.opts.sourceId = ""
    if a.sourceId <> invalid then m.opts.sourceId = a.sourceId
    Prefs_setFlag("hideSpoilers", a.spoilers = true)
    m.spoilerClock = invalid
    drawTitleMeta()
    sm = m.top.findNode("summary")
    return { title: m.top.findNode("title").text, meta: m.top.findNode("meta").text, summary: sm.text, summaryOn: sm.visible }
end function

' (v1.22.0) The title block's widths with Playback Info on / off, and the summary label's box
function titleBox(a as object) as object
    if a.info = true
        m.pbInfo = m.top.createChild("Group")
    else
        m.pbInfo = invalid
    end if
    sizeTitleBlock()
    sm = m.top.findNode("summary")
    meta = m.top.findNode("meta")
    return {
        titleW: m.top.findNode("title").width, metaW: meta.width, summaryW: sm.width, lines: sm.numLines, wrap: sm.wrap,
        ellipsis: sm.ellipsisText, color: sm.color, metaColor: meta.color
    }
end function

' a = { info (chapters), duration, position, buffer, area, newTitle }
function bar(a as object) as object
    if a.newTitle = true then m.tickDur = -1.0
    if a.info <> invalid then m.info = a.info
    m.video.duration = a.duration
    m.video.position = a.position
    m.bufEnd = -1.0
    if a.buffer <> invalid then m.bufEnd = a.buffer
    m.osdShown = true
    m.area = "row"
    if a.area <> invalid then m.area = a.area
    m.seekTarget = -1
    updateBar(a.position)
    tk = m.top.findNode("ticks")
    ticks = []
    for i = 0 to tk.getChildCount() - 1
        ticks.push(tk.getChild(i).translation[0])
    end for
    th = m.top.findNode("thumb")
    return {
        ticks: ticks, tickW: tickWidth(tk), fill: m.top.findNode("fill").width, buffer: m.top.findNode("buffer").width,
        trackH: m.top.findNode("track").height, knob: th.width, knobX: th.translation[0],
        halo: m.top.findNode("knobHalo").opacity, elapsed: m.top.findNode("elapsed").text,
        right: m.top.findNode("timesRight").text
    }
end function

function tickWidth(tk as object) as integer
    if tk.getChildCount() = 0 then return 0
    return tk.getChild(0).width
end function

' ---------------------------------------------------------------- Up Next and "Are you still watching?"

' a = { next, collection, mode ("credits" / "end"), count, total, btn }
function card(a as object) as object
    m.next = a.next
    m.collection = a.collection
    m.cardMode = a.mode
    m.count = a.count
    m.cardTotal = a.total
    m.cardBtn = 0
    setUpNextText(m.next)
    showUpNextStill(m.next)
    drawUpNextCard()
    m.upNext.visible = true
    return cardInfo()
end function

function cardKey(a as object) as object
    m.trace = []
    handled = creditsCardKey(a.key)
    out = cardInfo()
    out.handled = handled
    out.trace = Util_join(m.trace, ",")
    return out
end function

function tick(a as object) as object
    m.count = a.count
    drawUpNextCard()
    return cardInfo()
end function

function cardInfo() as object
    playFocus = nodeOf("cardPlayBg").uri = UiKit_capsule(56, "focus")
    altFocus = nodeOf("cardAltBg").uri = UiKit_capsule(56, "focus")
    return {
        look: m.cardLook, card: nodeOf("upNextCard").visible, legacy: nodeOf("upNextLegacy").visible,
        head: nodeOf("cardHead").text, title: nodeOf("cardTitle").text, meta: nodeOf("cardMeta").text, series: nodeOf("cardSeries").text,
        still: nodeOf("cardStill").uri, legacyStill: nodeOf("upNextStill").uri, dismissed: m.creditsDismissed, warning: nodeOf("cardWarning").visible, placeholder: nodeOf("cardArtBg").visible,
        playFocus: playFocus, playText: nodeOf("cardPlayLabel").color, altFocus: altFocus, alt: nodeOf("cardAlt").visible,
        altLabel: nodeOf("cardAltLabel").text, hint: nodeOf("cardHint").visible, countdown: nodeOf("cardFill").visible,
        legacyHead: nodeOf("upNextHead").text, legacyTitle: nodeOf("upNextTitle").text, legacyCount: nodeOf("upNextCount").text,
        cardX: nodeOf("upNextCard").translation[0], cardY: nodeOf("upNextCard").translation[1], cardW: nodeOf("cardPanel").width,
        artW: nodeOf("cardStill").width, artH: nodeOf("cardStill").height
    }
end function

function nodeOf(id as string) as object
    return m.top.findNode(id)
end function

' (round 1) The card's still Posters met so far (a reference is kept, so a Poster the card replaced can still finish
' its load late); the index of the one in use
function stillIndex() as integer
    if m.stillNodes = invalid then m.stillNodes = []
    cur = nodeOf("cardStill")
    for i = 0 to m.stillNodes.count() - 1
        if m.stillNodes[i].isSameNode(cur) then return i
    end for
    m.stillNodes.push(cur)
    return m.stillNodes.count() - 1
end function

' (round 1) The card's still as the card shows it: which Poster, its picture, shown or not, the placeholder art
function stillInfo() as object
    st = nodeOf("cardStill")
    return { index: stillIndex(), uri: st.uri, shown: st.visible, placeholder: nodeOf("cardArtBg").visible, look: m.cardLook }
end function

' (round 1) Poster index's load ends now (late or not): its loadStatus set as the Roku does, so the real observer runs
' a = { index, status ("ready" / "failed") }
function stillDone(a as object) as object
    m.stillNodes[a.index].loadStatus = a.status
    out = stillInfo()
    out.doneUri = m.stillNodes[a.index].uri
    return out
end function

' (round 1) A card shown for a = card's argument, then its still as shown
function cardStill(a as object) as object
    card(a)
    return stillInfo()
end function

' (round 1) Its owner goes (releaseCardStills), then the still as shown
function stillTeardown(a as object) as object
    releaseCardStills()
    return stillInfo()
end function

function still(a as object) as object
    m.top.item = { id: "e1", title: "Harbour Lights" }
    m.info = { SeriesId: "", SeriesName: "" }
    if a.series = true then m.info = { SeriesId: "sr1", SeriesName: "Harbour Lights" }
    if a.key <> invalid
        m.trace = []
        stillKey(a.key)
    else
        m.stillBtn = 0
        drawStill()
    end if
    g = m.top.findNode("stillBtns")
    labels = []
    focusedAt = []
    for i = 0 to g.getChildCount() - 1
        b = g.getChild(i)
        labels.push(b.getChild(1).text)
        if b.getChild(0).uri = UiKit_capsule(56, "focus") then focusedAt.push(i)
    end for
    return { labels: Util_join(labels, "|"), focused: focusedAt, trace: Util_join(m.trace, ","), panel: m.top.findNode("stillPanel").uri }
end function

' ---------------------------------------------------------------- (review19 PR7) ownership and incomplete items

' The card's stills after the card's owner went (a new title, Back, a Home reset): releaseCardStills
function teardown(a as object) as object
    releaseCardStills()
    return { still: nodeOf("cardStill").uri, legacyStill: nodeOf("upNextStill").uri }
end function

' The title block drawn from a stream / details callback with incomplete data: it must not stop the callback
function titleJunk(a as object) as object
    m.top.item = a.item
    m.info = a.info
    m.session = a.session
    m.opts.sourceId = "s1"
    drawTitleMeta()
    return { title: nodeOf("title").text, meta: nodeOf("meta").text, ran: true }
end function
