' (review19 PR4) Home's hero as the PR2 UiHero, run by tests/scripts/home-look.test.js: the deployed HomeScreen
' showHero, paintButtons, placeRows and clockText on a real UiHero node (with its real UiPills); the page around them
' is stubbed. The eyebrow, the 84 px title, the meta line, the overview, the Resume 41:12 / Play pill, + (a check
' for a favourite), the dots banner (rotation index), the hero placed 96 px in above the first row; the buttons
' drawn focused only while the hero has the remote.
sub Main()
    t_begin("home-look-hero")
    t_case("resumable_episode_continue_watching_resume_pill")
    t_hlh_resume()
    t_case("movie_play_pill_and_kind_eyebrow")
    t_hlh_movie()
    t_case("favourite_shows_a_check_on_plus")
    t_hlh_favourite()
    t_case("dots_follow_the_rotation")
    t_hlh_dots()
    t_case("long_title_two_lines_hero_stays_under_the_bar")
    t_hlh_long()
    t_case("buttons_lit_only_while_the_hero_has_the_remote")
    t_hlh_focus()
    t_case("first_row_marquee_actions_and_generation")
    t_hlh_marquee()
    t_end()
end sub

function t_hlh_card(f as object) as object
    c = createObject("roSGNode", "ContentNode")
    c.addFields({ itemId: "", itemType: "Movie", title: "", heroMeta: "", overview: "", backdrop: "", resumeAt: 0.0, favorite: false, episode: "" })
    for each k in f
        c.setField(k, f[k])
    end for
    return c
end function

sub t_hlh_page(cards as object)
    m.hero = createObject("roSGNode", "UiHero")
    m.heroGroup = createObject("roSGNode", "Group")
    m.rows = createObject("roSGNode", "Group")
    m.heroes = cards
    m.heroIndex = 0
    m.btn = 0
    m.state = "hero"
    m.firstTileH = HomeLook_homeTile(true).h
    m.rowsTop = 400
    ' (the slide Animation, idle)
    m.slide = { state: "stopped" }
    ' (heroKeys: on = it has the remote; the function's m is the fake node itself)
    keys = { on: true, isInFocusChain: function() as boolean
        return m.on
    end function }
    m.top = { findNode: function(id as string) as object
        return m.keys
    end function, keys: keys }
    m.backdropShown = ""
end sub

' (the hero's pills, by position: UiHero > eyebrow, title, meta, overview, buttons, dots)
function t_hlh_pill(i as integer) as object
    return m.hero.getChild(4).getChild(i)
end function

sub t_hlh_resume()
    ep = t_hlh_card({ itemId: "e1", itemType: "Episode", title: "Northern Lights", heroMeta: "S2:E4  ·  The Harbour  ·  Drama  ·  2025", overview: "A cartographer returns.", resumeAt: 2472.0, backdrop: "http://srv/bd.jpg" })
    t_hlh_page([ep])
    showHero(0)
    t_eq(m.hero.eyebrow, "Continue Watching", "eyebrow")
    t_eq(m.hero.title, "Northern Lights", "the title (84 px, UiHero)")
    t_eq(m.hero.year, "S2:E4  ·  The Harbour  ·  Drama  ·  2025", "the meta line")
    t_eq(m.hero.overview, "A cartographer returns.", "the overview")
    t_eq(m.hero.resumeText, "Resume 41:12", "the Resume pill with the time")
    t_eq(t_hlh_pill(0).text, "Resume 41:12", "drawn on the pill")
    t_eq(m.backdropShown, "http://srv/bd.jpg", "its backdrop")
end sub

sub t_hlh_movie()
    mv = t_hlh_card({ itemId: "m1", itemType: "Movie", title: "Arrival", heroMeta: "Movie  ·  Drama  ·  2016" })
    t_hlh_page([mv])
    showHero(0)
    t_eq(m.hero.resumeText, "Play", "not started: Play")
    t_eq(m.hero.eyebrow, "Movie", "the kind as the eyebrow")
    t_eq(m.hero.year, "Drama  ·  2016", "not said twice on the meta line")
    sr = t_hlh_card({ itemId: "s1", itemType: "Series", title: "Severance", heroMeta: "TV Show  ·  Drama  ·  2022" })
    t_hlh_page([sr])
    showHero(0)
    t_eq(m.hero.eyebrow, "TV Show", "a series")
    t_eq(m.hero.year, "Drama  ·  2022", "the rest of the line")
end sub

sub t_hlh_favourite()
    mv = t_hlh_card({ itemId: "m1", title: "Arrival", favorite: true })
    t_hlh_page([mv])
    showHero(0)
    t_ok(m.hero.added, "in Favorites")
    t_eq(t_hlh_pill(1).glyph, "pkg:/images/ui/icon_check_48.png", "+ shows a check")
    mv.favorite = false
    paintButtons()
    t_ok(not m.hero.added, "removed")
    t_eq(t_hlh_pill(1).glyph, "pkg:/images/ui/icon_plus_48.png", "back to +")
end sub

sub t_hlh_dots()
    cards = []
    for i = 0 to 4
        cards.push(t_hlh_card({ itemId: "m" + i.toStr(), title: "Title " + i.toStr() }))
    end for
    t_hlh_page(cards)
    showHero(0)
    t_eq(m.hero.dotCount, 5, "one dot per banner title")
    t_eq(m.hero.dotIndex, 0, "the first")
    showHero(6)
    t_eq(m.heroIndex, 1, "wraps around")
    t_eq(m.hero.dotIndex, 1, "the current dot follows")
    t_eq(m.hero.title, "Title 1", "and the title")
    t_hlh_page([cards[0]])
    showHero(0)
    t_eq(m.hero.dotCount, 0, "a single title: no dots")
end sub

sub t_hlh_long()
    long = "An Extraordinarily Long Film Title That Needs Two Lines On The Hero"
    mv = t_hlh_card({ itemId: "m1", title: long, overview: "Line one. Line two. Line three." })
    t_hlh_page([mv])
    m.firstTileH = HomeLook_homeTile(false).h
    showHero(0)
    t_eq(m.hero.getChild(1).font.size, 60, "two-line title font")
    t_eq(m.hero.getChild(3).maxLines, 1, "shorter synopsis")
    t_eq(m.hero.getChild(4).translation[1], 302, "fixed buttons")
    t_eq(m.hero.title, long, "the whole title (UiHero wraps it, 2 lines at most)")
    t_eq(m.heroGroup.translation[0], 96, "96 px in")
    t_ok(m.heroGroup.translation[1] >= HomeLook_contentTop(), "under the top bar")
    t_ok(m.heroGroup.translation[1] + m.hero.controlHeight <= m.rows.translation[1], "above the first row")
end sub

sub t_hlh_focus()
    mv = t_hlh_card({ itemId: "m1", title: "Arrival" })
    t_hlh_page([mv])
    showHero(0)
    t_eq(m.hero.focusIndex, 0, "the hero has the remote: the pill lit")
    t_ok(t_hlh_pill(0).focused, "drawn focused")
    m.btn = 2
    paintButtons()
    t_eq(m.hero.focusIndex, 2, "info lit")
    t_ok(not t_hlh_pill(0).focused, "the pill back at rest")
    m.top.keys.on = false
    paintButtons()
    t_eq(m.hero.focusIndex, -1, "the bar has the remote: nothing lit")
    m.top.keys.on = true
    paintButtons()
    t_eq(m.hero.focusIndex, 2, "back from the bar: the same button lit again")
    m.state = "rows"
    paintButtons()
    t_eq(m.hero.focusIndex, -1, "on the rows: nothing lit")
end sub

' ---- fakes for what the hero code calls
sub showBackdrop(url as string)
    m.backdropShown = url
end sub

sub t_hlh_marquee()
    first = t_hlh_card({ itemId: "a", title: "First" })
    second = t_hlh_card({ itemId: "b", title: "Second", resumeAt: 60.0, favorite: true })
    t_hlh_page([first])
    m.state = "rows"
    m.top = createObject("roSGNode", "Group")
    m.top.focusable = true
    m.top.addFields({ inShell: true, released: false })
    for each id in ["heroKeys","hero","info","rowsBg","bdLayer"]
        m.top.createChild("Group").id = id
    end for
    m.top.setFocus(true)
    m.rowsX = HomeLook_homeRowsX()
    m.rows.addFields({ rowItemFocused: [0,0] })
    m.rows.addField("content", "node", false)
    root = createObject("roSGNode", "ContentNode")
    row = root.createChild("ContentNode")
    row.appendChild(first)
    row.appendChild(second)
    m.rows.content = root
    m.artGeneration = 0
    m.backdropTimer = m.top.createChild("Timer")
    m.heroLogoKey = ""
    m.heroLogo = invalid
    m.infoLogoOn = false
    m.rowsTop = 596
    m.bannerPref = { source: "rows" }
    m.heroTimer = m.top.createChild("Timer")
    m.heroTimer.duration = 9
    m.heroTimer.repeat = true
    m.heroHeld = false
    updateMarquee(first)
    old = m.backdropTimer
    t_eq(m.hero.title, "First", "first card")
    t_eq(m.hero.resumeText, "Play", "no progress")
    m.rows.rowItemFocused = [0,1]
    updateMarquee(second)
    t_eq(m.hero.title, "Second", "text follows focus")
    t_eq(m.hero.dotIndex, 1, "indicator follows focus")
    t_eq(m.hero.dotCount, 2, "card count")
    t_ok(m.hero.added, "favorite check")
    t_eq(m.hero.resumeText, "Resume 1:00", "elapsed")
    t_ok(t_hlh_pill(0).controlWidth < 300, "compact resume action")
    t_eq(m.rows.translation, [60,596], "row stays put")
    t_eq(m.heroGroup.translation, [96,136], "copy stays put")
    t_eq(m.backdropTimer.duration, 0.15, "decode delay")
    t_ok(old.token <> m.backdropTimer.token, "new generation")
    ev = { timer: old, getRoSGNode: function() as object
        return m.timer
    end function }
    m.pendingBackdrop = "second"
    onBackdropTimer(ev)
    t_eq(m.backdropShown, "", "stale timer cannot decode")
    t_eq(m.pendingBackdrop, "second", "new request kept")

    m.bannerPref.source = "newest"
    m.marquee = false
    m.heroes = [t_hlh_card({ itemId: "m", title: "Movie", backdrop: "film" }), t_hlh_card({ itemId: "s", title: "Series", backdrop: "show" })]
    updateMarquee(second)
    t_eq(m.hero.title, "Movie", "Newest ignores resume card")
    old = m.backdropTimer
    updateMarquee(first)
    t_eq(m.hero.title, "Movie", "horizontal focus keeps banner")
    t_eq(m.heroTimer.control, "start", "rotation active")
    ev.timer = m.heroTimer
    startHeroTimer()
    onHeroTimer(ev)
    t_eq(m.hero.title, "Movie", "retired rotation cannot advance banner")
    ev.timer = m.heroTimer
    onHeroTimer(ev)
    t_eq(m.hero.title, "Series", "rotation while rows focused")
    t_eq(m.hero.dotIndex, 1, "rotation advances dot")
    ev.timer = old
    onBackdropTimer(ev)
    t_eq(m.pendingBackdrop, "show", "late movie art ignored")
    ev.timer = m.backdropTimer
    onBackdropTimer(ev)
    t_eq(m.backdropShown, "show", "series art displayed")
end sub

function isSeeAllCard(it as object) as boolean
    return false
end function

function focusedItem() as object
    return m.rows.content.getChild(0).getChild(m.rows.rowItemFocused[1])
end function
