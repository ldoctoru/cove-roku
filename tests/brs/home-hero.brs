' (v1.10.4 UX-3) The Home hero's buttons, run by tests/scripts/v1104-components.test.js: useButton and speakHero
' from build/staging/components/home/HomeScreen.brs; the page around them is stubbed here (quickAction too: the
' interpreter's nodes aren't roSGNode for QuickPlay.cardAction).
sub Main()
    t_begin("home-hero")
    t_case("play_on_a_series_plays")
    t_hh_series_play()
    t_case("play_on_a_film_resumes")
    t_hh_film_play()
    t_case("more_information_opens")
    t_hh_more()
    t_case("favorite_toggles")
    t_hh_favorite()
    t_case("nothing_to_play_opens")
    t_hh_folder()
    t_case("no_play_action_opens")
    t_hh_no_action()
    t_case("audio_guide_says_play_on_a_series")
    t_hh_speech()
    t_end()
end sub

function t_hh_true() as boolean
    return true
end function

function t_hh_card(id as string, itemType as string, resumeAt as float) as object
    c = createObject("roSGNode", "ContentNode")
    c.addFields({ itemId: id, itemType: itemType, title: "Title " + id, collectionType: "", resumeAt: resumeAt, episode: "", favorite: false, heroMeta: "2024" })
    return c
end function

sub t_hh_page(card as object, btn as integer)
    m.heroes = [card]
    m.heroIndex = 0
    m.btn = btn
    m.toggled = ""
    m.quickAsked = ""
    m.top = { action: invalid, isInFocusChain: t_hh_true }
end sub

' (QuickPlay.cardAction needs a real roSGNode, which the interpreter's nodes aren't: the Play key's action)
function quickAction(card as dynamic) as dynamic
    m.quickAsked = card.itemId
    if card.itemId = "none" then return invalid
    return { id: "quickplay", itemId: card.itemId, itemType: card.itemType, title: card.title }
end function

sub toggleFavourite(it as object)
    m.toggled = it.itemId
end sub

sub t_hh_series_play()
    t_hh_page(t_hh_card("s1", "Series", 0), 0)
    useButton()
    a = m.top.action
    t_ok(Util_isAA(a), "an action")
    if Util_isAA(a)
        t_eq(a.id, "quickplay", "plays its next episode, as the Play key (was open)")
        t_eq(a.itemId, "s1", "the series")
        t_eq(a.itemType, "Series", "its type")
    end if
    t_eq(m.quickAsked, "s1", "through the Play key's action")
end sub

sub t_hh_film_play()
    t_hh_page(t_hh_card("f1", "Movie", 600), 0)
    useButton()
    a = m.top.action
    t_eq(a.id, "play", "a film plays itself (unchanged)")
    t_eq(a.start, 600, "from its resume point")
    t_eq(m.quickAsked, "", "not the Play key's action")
end sub

sub t_hh_more()
    t_hh_page(t_hh_card("s1", "Series", 0), 2)
    useButton()
    t_eq(m.top.action.id, "open", "More Information opens the series")
    t_hh_page(t_hh_card("f1", "Movie", 0), 2)
    useButton()
    t_eq(m.top.action.id, "open", "and the film")
end sub

sub t_hh_favorite()
    t_hh_page(t_hh_card("s1", "Series", 0), 1)
    useButton()
    t_eq(m.toggled, "s1", "toggled")
    t_ok(m.top.action = invalid, "no action")
end sub

sub t_hh_folder()
    t_hh_page(t_hh_card("d1", "Folder", 0), 0)
    useButton()
    t_eq(m.top.action.id, "open", "nothing to play: its page")
end sub

' (the Audio Guide on for 3 s, its speech recorded)
sub t_hh_guide()
    m.speakClock = createObject("roTimespan")
    m.speakOn = true
    m.speakGuide = { said: "", Say: sub(text as string, flush as boolean, dontRepeat as boolean)
        m.said = text
    end sub }
end sub

sub t_hh_no_action()
    t_hh_page(t_hh_card("none", "Series", 0), 0)
    useButton()
    t_eq(m.quickAsked, "none", "the Play key's action asked")
    t_eq(m.top.action.id, "open", "none: its page instead of nothing")
end sub

sub t_hh_speech()
    t_hh_guide()
    t_hh_page(t_hh_card("s1", "Series", 0), 0)
    speakHero(false)
    said = m.speakGuide.said
    t_ok(Instr(1, said, "Play") > 0, "says Play: " + said)
    t_ok(Instr(1, said, "Open") = 0, "not Open")
    t_hh_page(t_hh_card("d1", "Folder", 0), 0)
    speakHero(false)
    t_ok(Instr(1, m.speakGuide.said, "Open") > 0, "nothing to play: Open")
end sub
