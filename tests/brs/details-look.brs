' (review19 PR6) The details page in the monochrome look, run by tests/scripts/details-look.test.js on the DEPLOYED
' DetailsScreen subs in test components (details-keys-page, details-logo-page, details-reply-page) and the real
' DetailsCard (with the PR2 UiCard):
' - the stops and keys: Play focused first, Up from the top stop is the scene's (the top bar), Down / Up through
'   the media pills, season tabs, rows and About, Back from a lower stop to the buttons and from the buttons off;
' - the choice lists: the monochrome DetailsMenu in place, captioned, the current choice checked; a choice made in
'   a list of an earlier title or season is dropped;
' - the logo over the title: loaded behind it, swapped in when ready, never flashing back to the title;
' - a long description cut to three lines with MORE; an empty one without;
' - answers of an earlier title, season or episode, or after the page left, are dropped;
' - the rows: one row per episode (epIndex), titled rows for the rest, OK on any card opens its page, Play plays,
'   the focus kept on the same episode across a rebuild, no rows: the buttons; the white line only on resume;
' - the cards: an episode row without a still, long text, the person's initial, one focus cue.
sub Main()
    t_begin("details-look")
    t_case("keys_play_first_up_to_the_bar_down_through_the_stops")
    t_dl_keys()
    t_case("person_tasks")
    for each back in [false,true]
        p = createObject("roSGNode","PersonCuePage")
        n = 50
        if back then n = 1
        r = p.callFunc("personReply",{loads:n, stress:true, back:back})
        t_eq(r.pending,0,"all tasks retired")
        t_ok(r.clean and p.action.id = "changed","fallback completes and invalidates cache")
        if back then t_ok(r.bio = "" and r.fav,"released GET ignored after accepted POST")
    end for
    t_case("person_tags")
    for each tags in [invalid,"broken",[],{Primary:"art"}]
        p = createObject("roSGNode","PersonCuePage")
        r = p.callFunc("personReply",{loads:1,tags:tags})
        art = Util_isAA(tags)
        t_ok(r.initial <> art and (r.photo <> "") = art,"initial or photo")
        t_ok(r.bio = "Bio" and r.fav and r.lit,"current bio and focused heart survive stale reply")
    end for
    t_case("season_replies")
    special = {Id:"s0",IndexNumber:0}
    regular = {Id:"s1",IndexNumber:1}
    for each bad in [[{Id:" "}],[invalid],[42],[{}],[{Id:1}],[special,invalid,regular],["bad"],[{Id:""}]]
        d = createObject("roSGNode","DetailsSeasonPage")
        r = d.callFunc("seasonReply",{json:{Items:bad},refreshes:[]})
        t_ok(r.size = 0 and r.settled and r.log = "" and r.state = "season","reject entire invalid list and settle waits")
    end for
    d = createObject("roSGNode","DetailsSeasonPage")
    updated = {Id:"s1",IndexNumber:1,UserData:{UnplayedItemCount:4}}
    r = d.callFunc("seasonReply",{json:[special,regular],refreshes:[[special,updated],[regular,special],[special,invalid],[special,{Id:" "},regular]]})
    t_ok(r.selected = 1 and r.log = "load:s1" and r.seasons[0].Id = "s0","preserve Specials order")
    t_eq(r.seasons[1].UserData.UnplayedItemCount,4,"only matching counts accepted")
    r = d.callFunc("press",{page:{gen:1,seasonId:"s0",start:0,Items:[{Id:"old"}]}})
    t_ok(r.episode = "" and r.tabsOn and r.selected = 1,"previous season cannot steal focus")
    t_case("up_to_the_scene_bar_and_shell_down_restore_the_stop")
    t_dl_shell()
    t_case("about_and_full_text_panels_monochrome")
    t_dl_panels()
    t_case("choice_lists_are_the_mono_menu_with_the_choice_checked")
    t_dl_picker()
    page = t_dl_reply_page()
    for each kind in ["Episode", "Movie"]
        panel = t_dl_reply_page().callFunc("panelFit", kind)
        t_ok(panel.clear, kind + " progress clear of rows")
        t_eq(panel.gap, 12, "first line below logo")
        t_eq(panel.x, 100, "left safe inset")
        t_eq(panel.bottom, 114, "progress below actions")
        t_ok(panel.bounded, "long metadata and director stay in the column")
        t_eq(panel.inset, 12, "no gap for missing metadata")
        t_eq(panel.sparse, 640, "short header retains shelf baseline")
        fit = page.callFunc("mediaFit", kind)
        t_eq(fit.hint, "subtitles, French", "focused icon explains its value")
        t_ok(fit.summary.instr("French · 10 Mbit/s (1080p)") > 0, "summary returns after focus leaves")
        t_ok(fit.changed.instr("Off · 10 Mbit/s (1080p)") > 0, "summary follows subtitle change")
        t_eq(fit.action, "Add to Favorites", "round action label")
        t_eq(fit.series, "English 5.1 · Off · Automatic (1080p)", "series uses matching streams")
        t_ok(fit.other.instr("English") < 0, "new target drops stale streams")
        t_ok(fit.hidden, "label leaves with focus")
        t_ok(fit.fits, "media row fits " + kind)
        t_ok(fit.centered and fit.divider and fit.empty, "centered controls and conditional divider")
        t_eq(fit.kept, "version", "track changes preserve Version by id")
        t_eq(fit.version, "Director cut", "Version retains value")
        t_eq(fit.arrow, "pkg:/images/ui/icon_chevron_28.png", "Version retains arrow")
        icons = ["speaker", "subtitles", "tv"]
        titles = ["Audio", "Subtitles", "Quality"]
        labels = ["English descriptive audio surround 7.1", "French", "10 Mbit/s (1080p)"]
        indices = [0, 1, 3]
        for i = 0 to 2
            c = fit.controls[i]
            t_eq(c.count, 2, "background and glyph only")
            t_eq(c.uri, "pkg:/images/ui/icon_" + icons[i] + "_36.png", "correct glyph")
            t_ok(c.w = c.h and c.w = 56, "equal compact controls")
            t_eq(c.speech, lcase(titles[i]) + ", " + labels[i], "full spoken selection")
            t_eq(c.menu.title, titles[i], "menu title")
            t_eq(c.menu.x, 100 + c.x, "menu follows button")
            option = c.menu.options[indices[i]]
            t_ok(option.checked and option.id = c.menu.selected, "current selection checked")
            t_eq(option.label, labels[i], "full option label")
        end for
        t_eq(fit.controls[0].tint, "0xFFFFFFFF", "white resting glyph")
        t_eq(fit.controls[1].tint, Theme_mono().chrome.onFocus, "dark focused glyph")
        t_eq(fit.controls[1].bg, UiKit_capsule(56, "focus"), "white focus")
    end for
    menu = createObject("roSGNode", "DetailsMenu")
    menu.look = "mono"
    menu.mediaChoices = true
    menu.selectedId = "b"
    menu.options = [{ id: "a", label: "English", checked: true }, { id: "b", label: "French" }]
    rows = menu.findNode("rows")
    t_eq(rows.getChild(0).getChild(0).color, "0xFFFFFFFF", "unfocused option is opaque white")
    t_eq(rows.getChild(0).getChild(1).uri, "pkg:/images/ui/icon_check_28.png", "check stays on the choice")
    t_eq(rows.getChild(1).getChild(1).color, Theme_mono().chrome.onFocus, "moving focus gets dark text")
    pill = createObject("roSGNode", "UiPill")
    pill.strongRest = true
    t_eq(pill.findNode("fill").uri, UiKit_capsule(76, "focus"), "stronger action at rest")
    t_eq(pill.findNode("glyphImg").blendColor, "0xFFFFFFFF", "white action glyph")
    t_ok(pill.findNode("fill").opacity > 0.14 and pill.findNode("fill").opacity < 0.3, "brighter translucent rest")
    pill.enabled = false
    t_eq(pill.findNode("fill").uri, UiKit_capsule(76, "rest"), "disabled stays subdued")
    pill.enabled = true
    pill.focused = true
    t_eq(pill.findNode("fill").uri, UiKit_capsule(76, "focus"), "white focus wins")
    t_eq(pill.findNode("fill").opacity, 1.0, "focus restores opaque surface")
    pill.focused = false
    pill.charcoal = true
    t_eq(pill.findNode("fill").blendColor, "0x303034FF", "opaque charcoal")
    pill.focused = true
    t_eq(pill.findNode("fill").blendColor, "0xFFFFFFFF", "white on focus")
    t_case("a_choice_from_a_list_of_an_earlier_title_or_season_is_dropped")
    t_dl_stale_picker()
    t_case("logo_loads_behind_the_title_and_never_flickers")
    t_dl_logo()
    t_case("long_and_empty_descriptions")
    t_dl_overview()
    t_case("answers_for_an_earlier_title_season_or_episode_are_dropped")
    t_dl_replies()
    t_case("rows_one_per_episode_ok_opens_play_plays_focus_kept_empty_rows")
    t_dl_rows()
    t_case("white_resume_line_only_when_play_resumes")
    t_dl_resume()
    t_case("cards_missing_art_long_text_one_focus_cue")
    t_dl_cards()
    t_case("full_text_panel_shows_title_summary_tagline_and_back_returns_to_the_overview")
    t_dl_full_text()
    t_case("episode_options_read_the_whole_summary_not_when_missing_or_hidden")
    t_dl_episode_summary()
    t_case("episode_row_shows_three_lines_and_nothing_when_missing")
    t_dl_episode_row()
    t_case("person_biography_cut_at_four_lines_has_more_and_a_panel")
    t_dl_person_bio()
    t_case("season_bar_keeps_its_control_by_id_ok_never_marks_by_accident")
    t_dl_season_bar()
    t_case("another_title_loaded_clears_the_header_and_asks_the_account_again")
    t_dl_load_another()
    t_case("summoned_bar_takes_the_cue_and_gives_back_only_that_one")
    t_dl_bar_cues()
    t_case("up_into_the_header_brings_it_back_with_one_cue")
    t_dl_header_back()
    t_case("item_more_menu_counts_across_seasons_not_from_a_replaced_menu")
    t_dl_more_menu()
    t_case("season_cursor_and_guide")
    d = createObject("roSGNode", "DetailsSeasonPage")
    r = d.callFunc("redraw", { multi: true })
    for each key in ["right", "right", "left"]
        prev = r.x
        r = d.callFunc("press", { key: key })
        t_ok(r.cursor and not r.band and r.firstRest, "only the cursor highlighted")
        t_ok((key = "right" and r.x > prev) or (key = "left" and r.x < prev), "capsule moves immediately")
        t_ok(r.shift < 0 and r.rightEdge = 260, "cursor scrolled into view")
        t_eq(r.guide, "EPISODE GUIDE     /     SEASON " + (r.cur + 1).toStr(), "guide follows cursor")
        t_ok(r.selected = 0 and r.hidden and r.log = "", "old cards hidden until settled")
    end for
    beforeShift = r.shift
    r = d.callFunc("redraw", { countReply: true })
    t_ok(r.cur = 1 and r.shift < beforeShift and r.rightEdge = 260 and not r.band, "late counts relayout keeps cursor")
    t_eq(r.guide, "EPISODE GUIDE     /     SEASON 2", "redraw keeps guide")
    r = d.callFunc("redraw", { state: "rows" })
    t_ok(r.band and not r.cursor and r.bandX = 0 and r.shift = 0 and r.cur = 0, "leaving restores selection")
    t_eq(r.guide, "EPISODE GUIDE     /     SEASON 1", "rows show selected guide")
    d.callFunc("redraw", { state: "season" })
    d.callFunc("press", { key: "right" })
    r = d.callFunc("press", { key: "OK" })
    t_ok(r.log = "load:s2" and r.episode = "", "OK clears old episodes and loads Season 2 once")
    r = d.callFunc("redraw", { state: "rows" })
    t_ok(r.selected = 1 and r.band and r.bandX > 0 and not r.cursor, "new selection restored")
    t_case("current_season_actions")
    for each pos in [0, 1, 2, -1]
        d = createObject("roSGNode", "DetailsSeasonPage")
        d.callFunc("episodes", { played: [true, false, false], subs: true })
        idx = pos
        if idx < 0 then idx = 0
        d.callFunc("redraw", { multi: (pos >= 0), selected: idx })
        r = d.callFunc("press", { key: "OK" })
        t_ok(r.lit = "filter" and r.log = "" and r.action = "Show All", "OK focuses current season filter")
        for each caption in ["Hide Watched", "Show All"]
            r = d.callFunc("press", { key: "OK" })
            t_ok(r.action = caption and r.lit = "filter" and r.log = "rows" and r.edge <= 1720, "toggle keeps actions visible and focused")
        end for
        for each target in ["markseason", "slang"]
            r = d.callFunc("press", { key: "right" })
            t_eq(r.lit, target, "reach adjacent action")
        end for
        for j = 1 to 3
            d.callFunc("press", { key: "left" })
        end for
        r = d.callFunc("press", { ms: 500 })
        t_ok(r.tabsOn and r.cur = idx and r.selected = idx and r.log = "", "return without a delayed switch")
    end for
    t_case("rapid_season_action")
    for each remaining in [0, 2]
        for each mixed in [true, false]
            d = createObject("roSGNode", "DetailsSeasonPage")
            d.callFunc("episodes", { played: [mixed, false] })
            d.callFunc("redraw", { remaining: remaining })
            d.callFunc("press", { key: "right" })
            r = d.callFunc("press", { key: "right" })
            if r.at = "filter" then d.callFunc("press", { key: "right" })
            r = d.callFunc("press", { key: "OK" })
            t_eq(r.log, "mark:s2:" + Util_toText(remaining > 0), "rapid action targets previewed season")
        end for
    end for
    t_case("automatic_season")
    blocked = []
    for i = 1 to 100
        blocked.push({ Type: "Episode", Id: i.toStr(), OfficialRating: "TV-MA" })
    end for
    for each allowed in [true, false]
        d = createObject("roSGNode", "DetailsSeasonPage")
        d.callFunc("redraw", { multi: true })
        d.callFunc("press", { key: "right" })
        d.callFunc("press", { key: "down" })
        r = d.callFunc("press", { page: { gen: 1, seasonId: "s2", start: 0, Items: blocked, TotalRecordCount: 101 } })
        t_ok(r.offset = 100 and r.state = "loading" and r.waiting and r.episode = "", "filtered page continues without exposing restricted episodes")
        last = [{ Id: "safe", Type: "Episode", OfficialRating: "G" }]
        r = d.callFunc("press", { page: { gen: 0, seasonId: "s2", start: 100, Items: last, TotalRecordCount: 101 } })
        t_eq(r.episode, "", "stale page ignored")
        if not allowed then last = []
        r = d.callFunc("press", { page: { gen: 1, seasonId: "s2", start: 100, Items: last, TotalRecordCount: 101 } })
        t_eq(r.empty, not allowed, "empty state only after exhaustion")
        if allowed then t_ok(r.episode = "safe" and r.waiting, "eligible card ready for deferred Down")
    end for
    d = createObject("roSGNode", "DetailsSeasonPage")
    d.callFunc("redraw", { multi: true })
    d.callFunc("press", { key: "right" })
    r = d.callFunc("press", { key: "left" })
    t_ok(not r.hidden and r.log = "", "reversal restores loaded rows")
    d.callFunc("press", { key: "right" })
    d.callFunc("press", { key: "right", at: 240 })
    r = d.callFunc("press", { ms: 539 })
    t_ok(r.log = "" and r.selected = 0, "earlier timer cannot commit")
    r = d.callFunc("press", { ms: 540 })
    t_ok(r.log = "load:s3" and r.selected = 2 and r.tabsOn, "only final season at 300 ms")
    r = d.callFunc("press", { key: "OK" })
    t_eq(r.log, "", "OK after timeout does not reload")
    d.callFunc("press", { key: "left" })
    r = d.callFunc("press", { key: "down" })
    t_ok(r.waiting and r.log = "load:s2", "early Down flushes and waits")
    r = d.callFunc("press", { key: "left" })
    t_ok(not r.waiting, "moving cancels deferred focus")
    d = createObject("roSGNode", "DetailsSeasonPage")
    d.callFunc("redraw", { multi: true, special: true })
    d.callFunc("press", { key: "left" })
    r = d.callFunc("press", { nextUp: true })
    t_ok(r.log = "" and r.selected = 1 and r.cur = 0, "late Next Up leaves pending Specials alone")
    d.callFunc("press", { key: "left", at: 250 })
    r = d.callFunc("press", { ms: 300 })
    t_ok(r.log = "load:s0" and r.tabsOn, "repeat at left edge does not restart timer")
    d.callFunc("press", { key: "right" })
    d.callFunc("redraw", { state: "buttons" })
    d.callFunc("redraw", { state: "season" })
    r = d.callFunc("press", { ms: 700 })
    t_ok(r.log = "" and r.cur = 0, "stale fire after leaving and returning ignored")
    t_case("confirmed_season_vs_late_next_up")
    for each action in ["left", "OK", "timer", "back"]
        d = createObject("roSGNode", "DetailsSeasonPage")
        d.callFunc("redraw", { multi: true })
        d.callFunc("press", { key: "right" })
        d.callFunc("press", { nextUp: true, third: true })
        if action = "timer" then r = d.callFunc("press", { ms: 300 }) else r = d.callFunc("press", { key: action })
        if action = "left" then t_eq(r.log, "load:s3", "reversal applies deferred Next Up")
        if action = "OK" or action = "timer" then t_eq(r.log, "load:s2", "confirmed season wins")
        if action = "back" then t_eq(r.log, "", "Back does not start another load")
    end for
    for each confirm in [true, false]
        d = createObject("roSGNode", "DetailsSeasonPage")
        r = d.callFunc("lateSeason", confirm)
        t_eq(r.selected = 0, confirm, "only confirmation keeps Season 1")
        t_eq(r.reloads, 0, "no redundant load")
    end for
    for each away in [false, true]
        c = t_dl_reply_page()
        r = c.callFunc("episodeFocus", { tabs: true, left: away, episodes: t_dl_eps() })
        t_eq(r.log.instr("enterRows") >= 0, not away, "Down only enters while still on tabs")
        t_ok(not r.pending, "Down consumed once")
    end for
    c = t_dl_reply_page()
    r = c.callFunc("episodeFocus", { tabs: true, episodes: [] })
    t_ok(not r.pending and r.log.instr("enterRows") < 0, "empty season clears Down")
    t_case("go_to_season_item_focus")
    for each replace in [true, false]
        c = t_dl_reply_page()
        r = c.callFunc("episodeFocus", { replace: replace, episodes: t_dl_eps() })
        t_eq(r.log.instr("enterRows") >= 0, not replace, "only original series takes focus")
        t_eq(r.pending, false, "no pending jump")
    end for
    t_end()
end sub

' (review19 PR6 fix round) The season bar's focused control is kept by id across redraws that add or drop pills
' (Show All appears once a season is part watched, the subtitles pill once its languages are known); a control gone
' moves the focus to the tabs, and OK there (or OK on a control that went before the bar was redrawn) never marks
' the season watched / unwatched
sub t_dl_season_bar()
    d = createObject("roSGNode", "DetailsSeasonPage")
    r = d.callFunc("redraw", invalid)
    t_ok(r.label.instr("1/3 watched") >= 0, "watched count uses the complete permitted season")
    t_eq(r.ids, "tabs,filter,markseason", "a part-watched season: Show All, Mark Season")
    t_ok(r.at = "tabs" and r.tabsOn, "the tabs focused first")
    r = d.callFunc("press", { key: "right" })
    t_ok(r.at = "filter" and r.lit = "filter", "Right: Show All")
    ' the season's episodes answer all unwatched: Show All goes, Mark Season would slide into its place
    d.callFunc("episodes", { played: [false, false, false] })
    r = d.callFunc("redraw", invalid)
    t_eq(r.ids, "tabs,markseason", "Show All gone")
    t_ok(r.at = "tabs" and r.tabsOn and r.lit = "", "the focus on the tabs, not on Mark Season")
    r = d.callFunc("press", { key: "OK" })
    t_eq(r.log, "", "OK: no season marked")
    t_eq(r.lit, "markseason", "OK focuses the first remaining action without activating it")
    d.callFunc("press", { key: "left" })
    ' the same, with no redraw between the answer and OK
    d.callFunc("episodes", { played: [true, false, false] })
    d.callFunc("redraw", invalid)
    r = d.callFunc("press", { key: "right" })
    t_eq(r.at, "filter", "on Show All again")
    d.callFunc("episodes", { played: [false, false, false] })
    r = d.callFunc("press", { key: "OK" })
    t_ok(r.log.instr("mark:") < 0 and r.log.instr("rows") < 0, "OK on a control gone before a redraw: nothing done")
    t_ok(r.at = "tabs" and r.tabsOn, "the focus moved to the tabs")
    r = d.callFunc("press", { key: "OK" })
    t_eq(r.log, "", "and OK there still marks nothing")
    ' a pill added before the focused one: the focus stays on its control
    r = d.callFunc("press", { key: "right" })
    t_eq(r.at, "markseason", "Right: Mark Season")
    d.callFunc("episodes", { played: [true, false, false], subs: true })
    r = d.callFunc("redraw", invalid)
    t_eq(r.ids, "tabs,filter,markseason,slang", "Show All and the subtitles pill added")
    t_ok(r.at = "markseason" and r.lit = "markseason", "still on Mark Season")
    r = d.callFunc("press", { key: "OK" })
    t_eq(r.log, "mark:s1:true", "its own action: the season marked watched")
    ' the focused pill removed (the last one): the tabs
    r = d.callFunc("press", { key: "right" })
    t_eq(r.at, "slang", "Right: the subtitles pill")
    d.callFunc("episodes", { played: [false, false, false], subs: false })
    r = d.callFunc("redraw", invalid)
    t_ok(r.at = "tabs" and r.lit = "", "its pill gone: the tabs")
    r = d.callFunc("press", { key: "OK" })
    t_eq(r.log, "", "OK: nothing marked")
end sub

' (review19 PR6 fix round) Title B loaded on a page showing title A, without B's preview: A's header, art, text,
' progress, buttons, pills, About, full-text panel and name keyboard go at once; A's answers that come late (its
' item, its account request) are dropped in any order; the account request A never got an answer for is asked
' again for B; an answered one is reused for the next title
sub t_dl_load_another()
    c = t_dl_reply_page()
    r = c.callFunc("openTitle", { id: "A", fresh: true, preview: { itemType: "Movie", title: "Alpha" } })
    t_eq(r.sent, "item:4", "title A asked for")
    t_eq(r.log, "preview,send:item", "A's card preview drawn")
    r = c.callFunc("answer", { kind: "item", pg: 4, json: { Id: "A", Type: "Movie", Name: "Alpha" } })
    t_ok(r.log.instr("item:A") >= 0 and r.log.instr("send:userAudio") >= 0, "A shown, the account asked for")
    r = c.callFunc("dress", invalid)
    t_ok(r.panel and r.info = 1 and r.buttons = 2 and r.progress and r.moreFocus and r.backdrop <> "", "A drawn in full")
    r = c.callFunc("openTitle", { id: "B" })
    t_eq(r.texts, "", "B without a preview: none of A's text (title, line, tagline, description, credit)")
    t_ok(r.log.instr("preview") < 0, "A's preview, still in the field, not drawn for B")
    t_eq(r.info, 0, "no info line")
    t_ok(not r.progress, "no progress line")
    t_eq(r.buttons, 0, "no buttons of A's")
    t_eq(r.media, 0, "no media pills")
    t_ok(not r.more and not r.moreFocus, "no MORE, no MORE capsule")
    t_eq(r.backdrop, "", "no backdrop of A's")
    t_ok(r.logo = "" and not r.logoShown, "no logo of A's")
    t_ok(r.about = 0 and not r.hasAbout, "About hidden and not reachable")
    t_eq(r.header, 1.0, "the header shown again")
    t_ok(not r.panel, "A's full-text panel closed")
    t_ok(r.keysFocused, "the focus on the page's keys")
    t_ok(r.kbClosed and not r.kbOpen, "the name keyboard for A closed")
    t_ok(not r.isFav, "no favourite state of A's")
    t_eq(r.status, "Loading...", "Loading...")
    t_eq(r.pageGen, 5, "a new generation")
    t_ok(r.sent.instr("item:5") >= 0, "B asked for")
    ' B answers first, A's late answers after it
    r = c.callFunc("answer", { kind: "item", pg: 5, json: { Id: "B", Type: "Movie", Name: "Bravo" } })
    t_ok(r.log.instr("item:B") >= 0, "B shown")
    t_ok(r.log.instr("send:userAudio") >= 0, "A's account request never answered: asked again for B")
    r = c.callFunc("answer", { kind: "userAudio", pg: 4, json: { Id: "u1" } })
    t_eq(r.log, "", "A's account answer, late: dropped")
    r = c.callFunc("answer", { kind: "item", pg: 4, json: { Id: "A", Type: "Movie", Name: "Alpha" } })
    t_eq(r.log, "", "A's item, late: dropped")
    r = c.callFunc("snap", invalid)
    t_eq(r.title, "Bravo", "B stays on the page")
    t_ok(r.sent.instr("userAudio:5") >= 0, "the account asked under B's generation")
    r = c.callFunc("answer", { kind: "userAudio", pg: 5, json: { Id: "u1" } })
    t_eq(r.log, "userAudio", "B's account answer taken")
    ' the account answered: title C reuses it
    r = c.callFunc("openTitle", { id: "C" })
    t_eq(r.texts, "", "C: B's text gone at once")
    t_ok(r.log.instr("preview") < 0, "C without a preview: none drawn")
    r = c.callFunc("answer", { kind: "item", pg: 6, json: { Id: "C", Type: "Movie", Name: "Charlie" } })
    t_ok(r.log.instr("item:C") >= 0, "C shown")
    t_ok(r.log.instr("send:userAudio") < 0, "the account already answered: not asked again")
    ' a preview for the next title still draws at once (after the clear)
    r = c.callFunc("openTitle", { id: "D", preview: { itemType: "Movie", title: "Delta" } })
    t_ok(r.log.instr("preview") >= 0, "D's card preview drawn")
end sub

' (review19 PR6 fix round) Up from the top stop gives the remote to the top bar (a real focus move): the page draws
' no focus cue of its own (Play, the button, or MORE) while the bar has it, and keeps its stop; the remote back (Down
' / Back on the bar: shellDown) draws that one cue again. The person page's heart the same way.
sub t_dl_bar_cues()
    bar = createObject("roSGNode", "Group")
    bar.focusable = true
    d = createObject("roSGNode", "DetailsCuePage")
    d.callFunc("setup", { ovMore: true })
    d.setFocus(true)
    r = d.callFunc("cues", invalid)
    t_ok(r.lit = "play" and not r.more, "the page focused: Play lit")
    r = d.callFunc("press", { key: "up" })
    t_ok(r.state = "overview" and r.more and r.lit = "", "Up: MORE lit, Play not")
    r = d.callFunc("press", { key: "up" })
    t_ok(not r.used, "Up from MORE: the scene's")
    bar.setFocus(true)
    r = d.callFunc("cues", invalid)
    t_ok(not r.more and r.lit = "", "the bar has the remote: no MORE capsule, no button lit")
    t_eq(r.state, "overview", "the stop kept")
    t_ok(r.log.instr("theme:") < 0, "the theme song keeps playing")
    d.shellDown = true
    r = d.callFunc("cues", invalid)
    t_ok(d.isInFocusChain(), "Down on the bar: the page has the remote")
    t_ok(r.more and r.lit = "", "MORE lit again, only it")
    ' from a button other than Play, no MORE above
    d.callFunc("setup", { ovMore: false })
    d.callFunc("press", { key: "down" })
    r = d.callFunc("press", { key: "right" })
    t_eq(r.lit, "watched", "on Watched")
    r = d.callFunc("press", { key: "up" })
    t_ok(not r.used and r.lit = "watched", "Up from it: the scene's (nothing moved yet)")
    bar.setFocus(true)
    r = d.callFunc("cues", invalid)
    t_eq(r.lit, "", "the bar has the remote: no button lit")
    t_eq(r.btn, "watched", "the stop kept")
    d.shellDown = true
    r = d.callFunc("cues", invalid)
    t_eq(r.lit, "watched", "back: Watched lit again, not Play")
    r = d.callFunc("press", { key: "OK" })
    t_eq(r.log, "use:watched", "OK acts on it")
    ' the person page: the heart
    p = createObject("roSGNode", "PersonCuePage")
    p.setFocus(true)
    r = p.callFunc("heart", invalid)
    t_ok(r.lit and r.inHead, "the heart focused")
    r = p.callFunc("press", { key: "up" })
    t_ok(not r.used, "Up from the heart: the scene's")
    bar.setFocus(true)
    r = p.callFunc("heart", invalid)
    t_ok(not r.lit, "the bar has the remote: the heart not lit")
    t_ok(r.inHead, "the heart still the page's stop")
    p.setFocus(true)
    r = p.callFunc("heart", invalid)
    t_ok(r.lit and r.inHead, "back: the heart lit again")
    p.callFunc("addRows", invalid)
    r = p.callFunc("press", { key: "down" })
    t_ok(r.rows and not r.lit, "Down: the rows, the heart unlit")
    bar.setFocus(true)
    p.setFocus(true)
    r = p.callFunc("heart", invalid)
    t_ok(r.rows and not r.lit and not r.inHead, "back from the bar on the rows: still no heart cue")
    r = p.callFunc("credits", {})
    t_eq(r.count, 2, "one working row and its failed sibling")
    t_ok(r.label.instr("selection") > 0, "capped selection")
    t_eq(r.more, "credits", "More opens paged credits")
    t_eq(r.retry, "Retry Shows", "named retry")
end sub

' (review19 PR6 round 3) The season bar, the rows and About fade the header out; Up from them into the media pills
' (part of the header) fades it back in, the rows to their place, About gone, and only the pill drawn focused; Up on
' to Play keeps it so. The animations stepped to their end after each key (DetailsCuePage settle)
sub t_dl_header_back()
    inline = createObject("roSGNode", "DetailsCuePage")
    inline.callFunc("setup", { inlineMedia: true, stops: { media: true, rows: true } })
    for i = 1 to 3
        inline.callFunc("press", { key: "right" })
    end for
    r = inline.callFunc("press", { key: "down" })
    t_ok(r.rows and r.head = 0 and r.n = 1, "inline media collapses directly to rows")
    r = inline.callFunc("press", { key: "up" })
    t_ok(r.media and r.head = 1 and r.rowsY = 640 and r.n = 1, "inline media restores header with one cue")
    r = inline.callFunc("press", { key: "up" })
    t_ok(not r.used, "media yields to shell without MORE")
    bar = createObject("roSGNode", "Group")
    bar.focusable = true
    bar.setFocus(true)
    t_eq(inline.callFunc("cues", invalid).n, 0, "bar owns the cue")
    inline.shellDown = true
    r = inline.callFunc("cues", invalid)
    t_ok(r.media and r.n = 1, "shell returns to media")
    d = createObject("roSGNode", "DetailsCuePage")
    ' Rows → Media → Play
    d.callFunc("setup", { stops: { media: true, rows: true } })
    r = d.callFunc("press", { key: "down" })
    t_ok(r.state = "media" and r.media and r.n = 1 and r.head = 1, "Down: the pills, the header shown")
    r = d.callFunc("press", { key: "down" })
    t_ok(r.state = "rows" and r.rows and r.n = 1, "Down: the rows, their cue only")
    t_ok(not r.guide, "non-series rows have no episode guide")
    t_ok(r.head = 0 and r.headTo = 0 and r.rowsY = 150, "the header faded out, the rows up")
    r = d.callFunc("press", { key: "up" })
    t_eq(r.state, "media", "Up from the rows: the pills")
    t_eq(r.headTo, 1.0, "rows → media: the header's fade back to 1")
    t_eq(r.head, 1.0, "rows → media: the header shown")
    t_ok(r.mini = 0 and r.bg = 0 and r.rowsY = 640, "rows → media: the small title and the backdrop gone, the rows at rest")
    t_ok(r.media and not r.rows and r.n = 1, "rows → media: one cue, the pill")
    r = d.callFunc("press", { key: "up" })
    t_eq(r.state, "buttons", "Up again: Play")
    t_eq(r.head, 1.0, "media → Play: the header shown")
    t_ok(r.lit = "play" and r.n = 1, "media → Play: one cue, Play")
    ' Season → Media
    d.callFunc("setup", { stops: { media: true, season: true, rows: true } })
    d.callFunc("press", { key: "down" })
    r = d.callFunc("press", { key: "down" })
    t_ok(r.guide and r.rowsY = 178, "season tabs below the guide title")
    t_ok(r.state = "season" and r.season and r.n = 1 and r.head = 0, "Down: the season bar, the header faded out")
    r = d.callFunc("press", { key: "up" })
    t_eq(r.state, "media", "Up from the season bar: the pills")
    t_eq(r.headTo, 1.0, "season → media: the header's fade back to 1")
    t_eq(r.head, 1.0, "season → media: the header shown")
    t_ok(not r.guide, "return to media clears the guide")
    t_ok(r.rowsY = 640 and r.mini = 0, "season → media: the rows at rest")
    t_ok(not r.season, "season → media: the season tabs no longer drawn focused")
    t_ok(r.media and r.n = 1, "season → media: one cue, the pill")
    r = d.callFunc("press", { key: "up" })
    t_ok(r.state = "buttons" and r.head = 1 and r.lit = "play" and r.n = 1, "media → Play: the header shown, one cue")
    ' About → Media (no season, no rows): About goes
    d.callFunc("setup", { stops: { media: true, about: true } })
    d.callFunc("press", { key: "down" })
    r = d.callFunc("press", { key: "down" })
    t_ok(r.state = "about" and r.about = 1 and r.aboutCue and r.head = 0, "Down: About shown, the header faded out")
    r = d.callFunc("press", { key: "up" })
    t_eq(r.state, "media", "Up from About: the pills")
    t_eq(r.about, 0.0, "about → media: About faded out")
    t_ok(not r.aboutCue, "about → media: no genre pill lit")
    t_eq(r.head, 1.0, "about → media: the header shown")
    t_ok(r.media and r.n = 1, "about → media: one cue, the pill")
end sub

' (review19 PR6 round 3) The title's ⋯ More menu is the title's: a season picked while it is open (the first one,
' from none: index -1 → 0, or another) leaves its choice standing; another title drops it. A late choice or Back
' from a menu already replaced neither acts nor closes the one open now; Back on the open one closes it
sub t_dl_more_menu()
    d = createObject("roSGNode", "DetailsKeysPage")
    d.callFunc("setup", t_dl_has({ season: true, rows: true, state: "buttons" }))
    d.setFocus(true)
    d.callFunc("bump", { seasonIndex: -1 })
    r = d.callFunc("openMore", invalid)
    t_ok(r.open and r.focused, "⋯ More open, focused")
    d.callFunc("bump", { seasonIndex: 0, season: true })
    c = d.callFunc("chooseMenu", { id: "fav" })
    t_ok(c.log.instr("fav") >= 0, "Favourite after the first season was picked (-1 → 0): it counts")
    t_ok(not c.open and c.state = "buttons", "the menu closed, Play focused")
    d.callFunc("openMore", invalid)
    d.callFunc("bump", { seasonIndex: 1, season: true })
    c = d.callFunc("chooseMenu", { id: "watched" })
    t_ok(c.log.instr("watched") >= 0, "Watched after another season was picked: it counts")
    d.callFunc("openMore", invalid)
    d.callFunc("bump", { page: true })
    c = d.callFunc("chooseMenu", { id: "fav" })
    t_ok(c.log.instr("fav") < 0, "a menu of the earlier title: its choice dropped")
    t_ok(not c.open, "and the menu closed")
    ' a menu replaced by another: its late choice and Back do nothing to the one open now
    old = d.callFunc("openMore", invalid).node
    now = d.callFunc("openMore", invalid).node
    t_ok(not old.isSameNode(now), "(a new menu)")
    c = d.callFunc("lateMenu", { node: old, id: "fav" })
    t_ok(c.log.instr("fav") < 0, "a late choice from the replaced menu: no Favourite")
    t_ok(c.open and c.node.isSameNode(now) and c.focused, "the open menu stays, with its focus")
    c = d.callFunc("chooseMenu", { id: "fav" })
    t_ok(c.log.instr("fav") >= 0 and not c.open, "the open menu's own choice counts")
    old = d.callFunc("openMore", invalid).node
    now = d.callFunc("openMore", invalid).node
    c = d.callFunc("lateMenu", { node: old, cancel: true })
    t_ok(c.open and c.node.isSameNode(now) and c.focused and c.log = "", "a late Back from the replaced menu: the open one stays")
    c = d.callFunc("chooseMenu", { cancel: true })
    t_ok(not c.open and c.state = "buttons", "Back on the open menu: closed, Play focused")
end sub

' (review19 PR6) Up from the top stop leaves the focus to the scene's bar: the theme song keeps playing; Down /
' Back on the bar (shellDown) bring back the stop Up left (MORE stays MORE), never Play by default; back from
' another page over it (covered): Play, as before
sub t_dl_shell()
    d = createObject("roSGNode", "DetailsKeysPage")
    away = createObject("roSGNode", "Group")
    away.focusable = true
    d.callFunc("setup", t_dl_has({ ovMore: true, rows: true, state: "buttons" }))
    d.setFocus(true)
    d.callFunc("press", { key: "up" })
    r = d.callFunc("press", { key: "up" })
    t_ok(not r.used and r.state = "overview", "Up from MORE: the scene's")
    away.setFocus(true)
    r = d.callFunc("shell", {})
    t_ok(not r.focused, "the bar has the focus")
    t_ok(r.log.instr("theme:page left") < 0, "the theme song keeps playing under the summoned bar")
    d.shellDown = true
    t_ok(d.isInFocusChain(), "shellDown: the page takes the focus back")
    r = d.callFunc("shell", {})
    t_eq(r.state, "overview", "on MORE, where Up left")
    t_ok(r.log.instr("buttons") < 0, "not moved to Play")
    ' from Play (no MORE): Play again; then a page over it and back: Play, as before
    d.callFunc("setup", t_dl_has({ rows: true, state: "buttons" }))
    r = d.callFunc("press", { key: "up" })
    t_ok(not r.used, "Up from Play: the scene's")
    away.setFocus(true)
    d.callFunc("shell", {})
    d.shellDown = true
    r = d.callFunc("shell", {})
    t_eq(r.state, "buttons", "Play again")
    d.callFunc("press", { key: "down" })
    away.setFocus(true)
    r = d.callFunc("shell", { covered: true })
    t_ok(r.log.instr("theme:page left") >= 0, "another page over it: the theme song stops")
    d.setFocus(true)
    r = d.callFunc("shell", {})
    t_eq(r.state, "buttons", "back from that page: Play (the rows left)")
end sub

' (review19 PR6) About and the full-text panel (the description, Playback Info) in the monochrome look: Inter, the
' page's text colours, About's genre / studio pills as the PR2 small capsules (the focused one pure white with black
' text), the full text on the raised surface
sub t_dl_panels()
    mono = Theme_mono()
    a = createObject("roSGNode", "AboutPanel")
    a.info = { left: [{ k: "", v: "2025 · 2h 8m" }, { k: "Tagline", v: "Under the ice" }, { k: "Genres", pills: ["Drama", "Thriller"] }], right: [{ k: "Video", v: "4K HDR" }] }
    a.focusIndex = 1
    t_eq(a.getChild(0).font.uri, Theme_monoFontUri("bold"), "About: Inter Bold")
    t_eq(a.getChild(0).font.size, mono.type.section, "at the section size")
    t_eq(a.getChild(0).color, mono.text, "in the page's white")
    t_eq(a.getChild(2).font.uri, Theme_monoFontUri("semibold"), "Media Info: Inter SemiBold")
    t_ok(a.getChild(2).visible, "Media Info shown with its rows")
    col = a.getChild(1)
    facts = col.getChild(0)
    t_eq(facts.color, mono.text2, "the key-facts line: secondary text")
    t_eq(facts.font.uri, Theme_monoFontUri("regular"), "Inter Regular")
    head = col.getChild(1)
    t_eq(head.text, "Tagline", "a row's name")
    t_eq(head.color, mono.text, "the name in white")
    t_eq(head.font.uri, Theme_monoFontUri("semibold"), "SemiBold")
    t_eq(col.getChild(2).color, mono.text2, "its text secondary")
    drama = col.getChild(4)
    thriller = col.getChild(5)
    t_eq(drama.getChild(0).uri, UiKit_capsule(56, "rest"), "a pill at rest: the rest capsule")
    t_eq(drama.getChild(1).color, mono.text, "white text")
    t_eq(thriller.getChild(0).uri, UiKit_capsule(56, "focus"), "the focused pill: the white capsule")
    t_eq(thriller.getChild(1).color, mono.chrome.onFocus, "black text")
    t_eq(thriller.getChild(0).height, 56, "56 high, as the page's small pills")
    t_eq(thriller.getChild(1).font.uri, Theme_monoFontUri("medium"), "Inter Medium")
    a.focusIndex = -1
    t_eq(col.getChild(5).getChild(0).uri, UiKit_capsule(56, "rest"), "no focus: every pill at rest")
    p = createObject("roSGNode", "TextPanel")
    p.heading = "Northern Lights"
    p.text = "A cartographer returns to a fishing village."
    t_eq(p.getChild(1).uri, "pkg:/images/ui/white_r18.9.png", "the panel: the flyout shape")
    t_eq(p.getChild(1).blendColor, mono.surfaceRaised, "on the raised surface")
    t_eq(p.getChild(2).text, "Northern Lights", "its heading")
    t_eq(p.getChild(2).font.uri, Theme_monoFontUri("bold"), "the heading in Inter Bold")
    t_eq(p.getChild(2).color, mono.text, "white")
    line = p.getChild(3).getChild(0)
    t_eq(line.text, "A cartographer returns to a fishing village.", "the text")
    t_eq(line.font.uri, Theme_monoFontUri("regular"), "in Inter Regular")
    t_eq(line.color, mono.text, "the page's white")
    t_eq(p.getChild(6).color, mono.text2, "the hint: secondary text")
    t_eq(p.getChild(6).font.uri, Theme_monoFontUri("medium"), "Inter Medium")
    t_eq(p.getChild(5).color, mono.text, "the scroll thumb white")
    tg = p.getChild(7)
    t_eq(tg.id, "tagline", "(v1.22.0) the tagline line")
    t_ok(not tg.visible and tg.text = "", "no tagline: nothing shown, no gap")
    p.tagline = "Under the ice"
    t_ok(tg.visible and tg.text = "Under the ice", "a tagline: shown under the title")
    t_eq(tg.color, mono.text2, "in secondary text")
    t_eq(tg.font.uri, Theme_monoFontUri("medium"), "Inter Medium")
    p.tagline = ""
    t_ok(not tg.visible, "the tagline taken away: gone")
end sub

function t_dl_has(o as object) as object
    return { ovMore: Util_flag(o, "ovMore"), media: Util_flag(o, "media"), season: Util_flag(o, "season"), rows: Util_flag(o, "rows"), about: Util_flag(o, "about"), state: o.state }
end function

sub t_dl_keys()
    row = createObject("roSGNode", "DetailsKeysPage")
    row.callFunc("setup", { inlineMedia: true, media: true, rows: true, ovMore: true, state: "buttons" })
    for i = 1 to 3
        row.callFunc("press", { key: "right" })
    end for
    t_eq(row.callFunc("press", { key: "OK" }).log, "track:audio", "right crosses divider")
    row.callFunc("press", { key: "left" })
    t_eq(row.callFunc("press", { key: "OK" }).log, "use:more", "left returns to last action")
    row.callFunc("press", { key: "right" })
    row.callFunc("press", { key: "right" })
    row.callFunc("press", { key: "right" })
    row.callFunc("openMore", invalid)
    row.callFunc("chooseMenu", { cancel: true })
    t_eq(row.callFunc("press", { key: "OK" }).log, "track:subs", "outer edge and menu cancel keep exact media")
    t_eq(row.callFunc("press", { key: "down" }).state, "rows", "down collapses header")
    row.callFunc("press", { key: "up" })
    t_eq(row.callFunc("press", { key: "OK" }).log, "track:subs", "restore exact control")
    t_eq(row.callFunc("press", { key: "up" }).state, "overview", "no phantom stop")
    row.callFunc("press", { key: "down" })
    t_eq(row.callFunc("press", { key: "OK" }).log, "track:subs", "return from overview")
    t_eq(row.callFunc("press", { key: "back" }).state, "buttons", "media Back preserved")
    row.callFunc("openMore", invalid)
    row.callFunc("chooseMenu", { cancel: true })
    t_eq(row.callFunc("press", { key: "OK" }).log, "use:more", "cancel returns to More")
    t_eq(row.callFunc("press", { key: "down" }).state, "rows", "actions skip media vertically")
    row.callFunc("setup", { inlineMedia: true, rows: true, state: "buttons" })
    t_eq(row.callFunc("press", { key: "right" }).state, "buttons", "no media leaves right edge in place")
    t_eq(row.callFunc("press", { key: "down" }).state, "rows", "no media stop when absent")
    d = createObject("roSGNode", "DetailsKeysPage")
    d.callFunc("setup", t_dl_has({ ovMore: true, media: true, season: true, rows: true, about: true, state: "buttons" }))
    r = d.callFunc("press", { key: "OK" })
    t_eq(r.log, "use:play", "OK on the page's first focus: Play")
    r = d.callFunc("press", { key: "up" })
    t_ok(r.used and r.state = "overview", "Up from Play: MORE (the cut description above)")
    r = d.callFunc("press", { key: "up" })
    t_ok(not r.used, "Up from MORE, the top stop: not the page's (the scene's top bar)")
    t_eq(r.state, "overview", "the page's focus stays put")
    r = d.callFunc("press", { key: "back" })
    t_ok(r.used and r.state = "buttons", "Back from MORE: the buttons, the page stays")
    r = d.callFunc("press", { key: "down" })
    t_eq(r.state, "media", "Down from the buttons: the media pills")
    r = d.callFunc("press", { key: "OK" })
    t_eq(r.log, "track:audio", "OK on a pill: its list")
    r = d.callFunc("press", { key: "down" })
    t_eq(r.state, "season", "Down: the season tabs")
    r = d.callFunc("press", { key: "right" })
    t_eq(r.log, "bar:right", "Left / Right on the season bar: its tabs and pills")
    r = d.callFunc("press", { key: "options" })
    t_eq(r.log, "seasonMenu", "* on the season bar: mark the season")
    r = d.callFunc("press", { key: "down" })
    t_eq(r.state, "rows", "Down: the rows")
    r = d.callFunc("press", { key: "play" })
    t_ok(r.used and r.log = "playKey", "the Play key: the focused card plays")
    r = d.callFunc("press", { key: "up" })
    t_eq(r.state, "season", "Up from the first row: the season tabs")
    d.callFunc("press", { key: "down" })
    r = d.callFunc("press", { key: "down" })
    t_eq(r.state, "about", "Down from the last row: About")
    r = d.callFunc("press", { key: "back" })
    t_ok(r.used and r.state = "buttons", "Back from About: the buttons")
    r = d.callFunc("press", { key: "back" })
    t_ok(not r.used, "Back on the buttons: the page goes (MainScene)")
    t_eq(r.log, "theme:back", "its theme song stops")
    ' a film without a cut description: Up from Play reaches the bar
    d.callFunc("setup", t_dl_has({ media: true, rows: true, state: "buttons" }))
    r = d.callFunc("press", { key: "up" })
    t_ok(not r.used and r.state = "buttons" and r.log = "", "no MORE: Up from Play is the top bar's")
    r = d.callFunc("press", { key: "down" })
    t_eq(r.state, "media", "a film: Down to the pills")
    r = d.callFunc("press", { key: "down" })
    t_eq(r.state, "rows", "then the rows (no season tabs)")
    r = d.callFunc("press", { key: "down" })
    t_ok(r.used and r.state = "rows", "the last row without About keeps the focus")
    ' a series: Down from Play to the tabs
    d.callFunc("setup", t_dl_has({ season: true, rows: true, state: "buttons" }))
    r = d.callFunc("press", { key: "down" })
    t_eq(r.state, "season", "a series: Down from Play to the season tabs")
    r = d.callFunc("press", { key: "up" })
    t_eq(r.state, "buttons", "Up from the tabs: Play")
    ' a page with no rows at all
    d.callFunc("setup", t_dl_has({ state: "buttons" }))
    r = d.callFunc("press", { key: "down" })
    t_ok(r.used and r.state = "buttons", "no rows, no About: Down stays on the buttons")
    r = d.callFunc("press", { key: "right" })
    t_ok(r.used, "Right along the buttons is the page's")
end sub

sub t_dl_picker()
    d = createObject("roSGNode", "DetailsKeysPage")
    d.setFocus(true)
    o = [{ id: "resume", label: "Resume from 10:00" }, { id: "start", label: "Play from the Beginning" }, { id: "page", label: "Episode Details" }]
    r = d.callFunc("openList", { state: "rows", purpose: "epmenu", title: "S2:E2", options: o, selected: "" })
    t_ok(r.open, "the list opens")
    t_eq(r.subtype, "DetailsMenu", "in place, not the side Picker")
    t_eq(r.look, "mono", "the monochrome panel")
    t_eq(r.caption, "S2:E2", "captioned with what it is for")
    t_eq(r.options.count(), 3, "every entry kept")
    t_ok(not r.options[0].checked and not r.options[1].checked, "nothing chosen: nothing checked")
    t_ok(r.focused, "the list has the remote")
    t_ok(r.anchor[1] < 400, "over the rows, near the episode")
    c = d.callFunc("choose", { id: "start" })
    t_eq(c.log, "play:ep7@0", "Play from the Beginning plays the episode")
    t_ok(not c.open and c.state = "rows", "the list closed, the rows keep the focus")
    s = [{ id: "", label: "Automatic" }, { id: "off", label: "Off" }, { id: "ro", label: "Romanian" }]
    r = d.callFunc("openList", { state: "season", purpose: "slang", title: "Subtitles for this series", options: s, selected: "" })
    t_ok(r.options[0].checked, "the series' subtitles on Automatic: Automatic checked")
    t_ok(not r.options[1].checked and not r.options[2].checked, "only that one")
    c = d.callFunc("choose", { id: "ro" })
    t_ok(not c.open and c.state = "season", "chosen: back on the season bar")
    tr = [{ id: "0", label: "Trailer 1" }, { id: "1", label: "Teaser" }]
    r = d.callFunc("openList", { state: "buttons", purpose: "trailer", title: "Trailers", options: tr, selected: "1" })
    t_ok(r.options[1].checked and not r.options[0].checked, "the current choice checked")
    t_ok(r.anchor[1] > 300, "under the buttons")
    c = d.callFunc("choose", { id: "0" })
    t_eq(c.log, "buttons,trailer:0", "a trailer: Play's row again, then it plays")
    sm = [{ id: "swatched", label: "Mark Season as Watched" }]
    d.callFunc("openList", { state: "season", purpose: "seasonmenu", title: "Season 2", options: sm, selected: "" })
    c = d.callFunc("choose", { id: "swatched" })
    t_eq(c.log, "season,season:swatched", "mark the season watched")
end sub

sub t_dl_stale_picker()
    d = createObject("roSGNode", "DetailsKeysPage")
    d.setFocus(true)
    o = [{ id: "start", label: "Play from the Beginning" }]
    d.callFunc("openList", { state: "rows", purpose: "epmenu", title: "S2:E2", options: o, selected: "" })
    d.callFunc("bump", { page: true })
    c = d.callFunc("choose", { id: "start" })
    t_ok(c.log.instr("play:") < 0, "a list of the earlier title: its choice dropped")
    t_ok(not c.open, "and the list closed")
    d.callFunc("openList", { state: "rows", purpose: "epmenu", title: "S2:E2", options: o, selected: "" })
    b = d.callFunc("bump", { season: true })
    t_eq(b.seasonIndex, 0, "(the same season index: the same season loaded again)")
    c = d.callFunc("choose", { id: "start" })
    t_ok(c.log.instr("play:") < 0, "a list of an earlier load of the same season: dropped")
    t_ok(not c.open and c.state = "rows", "the list closed, the rows keep the focus")
    d.callFunc("openList", { state: "rows", purpose: "epmenu", title: "S2:E2", options: o, selected: "" })
    c = d.callFunc("choose", { id: "start" })
    t_eq(c.log, "play:ep7@0", "a list of the page as it is: its choice counts")
    ' (review19 PR6) watched / unwatched never go to an episode the menu wasn't opened for
    w = [{ id: "watched", label: "Mark as Watched" }]
    d.callFunc("openList", { state: "rows", purpose: "epmenu", title: "S2:E2", options: w, selected: "" })
    d.callFunc("bump", { ep: "ep9" })
    c = d.callFunc("choose", { id: "watched" })
    t_ok(c.log.instr("mark:") < 0, "the menu's episode changed under it: nothing marked")
    d.callFunc("bump", { back: true })
    d.callFunc("openList", { state: "rows", purpose: "epmenu", title: "S2:E2", options: w, selected: "" })
    d.callFunc("bump", { gone: true })
    c = d.callFunc("choose", { id: "watched" })
    t_ok(c.log.instr("mark:") < 0, "its episode no longer in the season: nothing marked")
    d.callFunc("bump", { back: true })
    d.callFunc("openList", { state: "rows", purpose: "epmenu", title: "S2:E2", options: w, selected: "" })
    c = d.callFunc("choose", { id: "watched" })
    t_eq(c.log, "mark:ep7:true", "unchanged: the episode marked")
    ' a season's own menu after a reload of the same season: no bulk mark
    sm = [{ id: "swatched", label: "Mark Season as Watched" }]
    d.callFunc("openList", { state: "season", purpose: "seasonmenu", title: "Season 1", options: sm, selected: "" })
    d.callFunc("bump", { season: true })
    c = d.callFunc("choose", { id: "swatched" })
    t_ok(c.log.instr("season:swatched") < 0, "Mark Season from before the reload: dropped")
    ' (review19 PR6) a late event of a list already replaced: nothing done, the open list neither closed nor refocused
    d.callFunc("openList", { state: "rows", purpose: "epmenu", title: "S2:E2", options: w, selected: "" })
    old = d.callFunc("pickerNode", invalid).node
    d.callFunc("openList", { state: "season", purpose: "seasonmenu", title: "Season 1", options: sm, selected: "" })
    c = d.callFunc("lateEvent", { node: old, id: "watched" })
    t_eq(c.log, "", "the replaced list's choice: nothing marked or focused")
    r = d.callFunc("pickerInfo", invalid)
    t_ok(r.open and r.purpose = "seasonmenu" and r.focused, "the new list stays open with the remote")
    c = d.callFunc("lateEvent", { node: old, cancel: true })
    t_eq(c.log, "", "the replaced list's Back: nothing")
    r = d.callFunc("pickerInfo", invalid)
    t_ok(r.open and r.purpose = "seasonmenu" and r.focused, "the new list still open and focused")
    t_eq(c.state, "season", "the page's stop unchanged")
    c = d.callFunc("choose", { id: "swatched" })
    t_eq(c.log, "season,season:swatched", "the open list's own choice counts")
end sub

sub t_dl_logo()
    p = createObject("roSGNode", "DetailsLogoPage")
    r = p.callFunc("logo", { uri: "u1" })
    t_ok(r.titleVisible, "the logo loading: the title in its place")
    t_eq(r.spare, "u1", "loaded into the spare logo")
    t_ok(not r.shownVisible, "nothing drawn yet")
    r = p.callFunc("deliver", { which: "spare", status: "ready", w: 1400, h: 300 })
    t_eq(r.shown, "u1", "ready: it becomes the drawn logo")
    t_ok(r.shownVisible and not r.titleVisible, "the logo replaces the title")
    t_eq(r.w * 1000 + r.h, 620132, "fitted into 620 x 150, aspect kept")
    r = p.callFunc("logo", { uri: "u1" })
    t_ok(r.shownVisible and r.spare = "", "the item answers with the same logo: nothing reloads")
    r = p.callFunc("logo", { uri: "" })
    t_ok(r.shownVisible and not r.titleVisible, "an answer without a logo: the drawn one stays (no flash)")
    r = p.callFunc("logo", { uri: "u2" })
    t_eq(r.spare, "u2", "another logo loads behind")
    t_ok(r.shownVisible and r.shown = "u1" and not r.titleVisible, "the drawn one stays meanwhile")
    r = p.callFunc("deliver", { which: "spare", status: "failed", w: 0, h: 0 })
    t_ok(r.shownVisible and r.shown = "u1" and not r.titleVisible, "it failed: the drawn one still stays")
    p.callFunc("logo", { uri: "u3" })
    r = p.callFunc("deliver", { which: "spare", status: "ready", w: 400, h: 400 })
    t_eq(r.shown, "u3", "the new logo swapped in")
    t_eq(r.w * 1000 + r.h, 150150, "a square logo fills the height")
    t_ok(not r.spareVisible and r.spare = "", "the old one hidden, its picture let go")
    r = p.callFunc("deliverOld", invalid)
    t_eq(r.shown, "u3", "a late ready of the let-go node changes nothing")
    r = p.callFunc("clear", invalid)
    t_ok(r.titleVisible and r.shown = "" and not r.ready, "another title on the page: back to its title")
    p.callFunc("logo", { uri: "u9" })
    p.callFunc("deliver", { which: "spare", status: "failed", w: 0, h: 0 })
    r = p.callFunc("logo", { uri: "" })
    t_ok(r.titleVisible and r.spare = "", "the preview's guess failed and the item has no logo: the title")
end sub

sub t_dl_overview()
    p = createObject("roSGNode", "DetailsLogoPage")
    long = ""
    for i = 1 to 40
        long = long + "The crew of the station receives a transmission. "
    end for
    r = p.callFunc("overview", { text: long })
    t_eq(r.lines.count(), 3, "a long description: three lines")
    t_eq(Right(r.lines[2], 3), "...", "the last one cut with ...")
    t_ok(r.more and r.moreVisible, "MORE after it")
    t_eq(r.moreY, 72, "on the third line")
    t_ok(r.moreW > 0, "MORE measured for its focus capsule")
    r = p.callFunc("overview", { text: "A short one." })
    t_eq(r.lines.count(), 1, "a short description: one line")
    t_ok(not r.more and not r.moreVisible, "no MORE")
    r = p.callFunc("overview", { text: "" })
    t_eq(r.lines.count(), 0, "no description: no lines")
    t_ok(not r.more, "no MORE")
    ' (v1.22.0) the edge: a text of exactly three lines is whole (no MORE), one word more is cut
    word = "abcdefghi "
    three = ""
    for i = 1 to 27
        three = three + word
    end for
    r = p.callFunc("overview", { text: three.trim() })
    t_eq(r.lines.count(), 3, "exactly three lines")
    t_ok(Right(r.lines[2], 3) <> "..." and not r.more and not r.moreVisible, "nothing cut: no MORE")
    r = p.callFunc("overview", { text: three + "abcdefghi" })
    t_ok(Right(r.lines[2], 3) = "..." and r.more and r.moreVisible, "one word more: cut, MORE")
    ' a cut description of a title whose text is hidden (Settings -> Hide spoilers, unwatched episode): no MORE
    r = p.callFunc("overview", { text: three + "abcdefghi", type: "Episode", played: false, spoilers: true })
    t_ok(not r.more and not r.moreVisible, "spoiler hidden: no MORE, nothing to open")
    r = p.callFunc("overview", { text: three + "abcdefghi", type: "Episode", played: true, spoilers: true })
    t_ok(r.more, "watched: MORE as any title")
    ' (a season or a collection reads as the others)
    for each kind in ["Season", "BoxSet", "Series", "Movie"]
        r = p.callFunc("overview", { text: three + "abcdefghi", type: kind })
        t_ok(r.more and r.moreVisible, kind + ": MORE")
    end for
end sub

function t_dl_reply_page() as object
    c = createObject("roSGNode", "DetailsReplyPage")
    c.server = { id: "s1", url: "http://srv", userId: "u1", type: "emby" }
    return c
end function

sub t_dl_replies()
    c = t_dl_reply_page()
    sim = [{ Id: "m1", Type: "Movie", Name: "Heat" }]
    r = c.callFunc("answer", { kind: "similar", pg: 3, json: sim })
    t_ok(r.log.instr("rows:similar:1") >= 0, "More Like This of the title on the page: shown")
    r = c.callFunc("answer", { kind: "similar", pg: 2, json: sim })
    t_eq(r.log, "", "More Like This of the earlier title: dropped")
    r = c.callFunc("answer", { kind: "similar", json: sim })
    t_eq(r.log, "", "an answer without a generation: dropped")
    eps = { Items: [{ Id: "e1", Type: "Episode", Name: "Pilot" }] }
    r = c.callFunc("answer", { kind: "episodes", pg: 3, gen: 3, seasonId: "sA", start: 0, json: eps })
    t_eq(r.log, "", "the episodes of the season shown before: dropped")
    r = c.callFunc("answer", { kind: "episodes", pg: 3, gen: 4, seasonId: "sA", start: 0, json: eps })
    t_eq(r.log, "", "the newest request but another season's id: dropped")
    r = c.callFunc("answer", { kind: "episodes", pg: 3, gen: 4, seasonId: "sB", start: 0, json: eps })
    t_eq(r.log, "episodes:1", "the shown season's episodes: taken")
    r = c.callFunc("answer", { kind: "episodes", pg: 3, gen: 2, seasonId: "sB", start: 0, json: eps })
    t_eq(r.log, "", "late success after returning to same season dropped")
    r = c.callFunc("answer", { kind: "episodes", pg: 3, gen: 3, seasonId: "sA", start: 0, code: 500 })
    t_ok(r.log.instr("episodesFailed") < 0, "an old season's failure: no error row")
    r = c.callFunc("answer", { kind: "episodes", pg: 3, gen: 4, seasonId: "sB", start: 0, code: 500 })
    t_ok(r.log.instr("episodesFailed") >= 0, "the shown season's failure: the error row")
    r = c.callFunc("answer", { kind: "episodes", pg: 2, gen: 4, seasonId: "sB", start: 0, json: eps })
    t_eq(r.log, "", "the right season id but the earlier title: dropped")
    r = c.callFunc("answer", { kind: "epStreams", pg: 3, epId: "ep1", json: {} })
    t_eq(r.log, "", "the subtitle languages of an episode no longer asked: dropped")
    r = c.callFunc("answer", { kind: "epStreams", pg: 3, epId: "ep2", json: {} })
    t_eq(r.log, "streams", "the episode asked last: taken")
    r = c.callFunc("answer", { kind: "item", pg: 2, json: { Id: "old" } })
    t_eq(r.log, "", "the earlier title's item: dropped")
    r = c.callFunc("release", invalid)
    t_ok(r.released, "the page left the stack")
    r = c.callFunc("answer", { kind: "similar", pg: 3, json: sim })
    t_eq(r.log, "", "an answer after the page left: dropped")
end sub

function t_dl_eps() as object
    return [
        { Id: "ep1", Type: "Episode", Name: "Departures", SeriesId: "ser1", IndexNumber: 1, ParentIndexNumber: 1, RunTimeTicks: 28800000000, UserData: { Played: false } },
        { Id: "ep2", Type: "Episode", Name: "Static", SeriesId: "ser1", IndexNumber: 2, ParentIndexNumber: 1, RunTimeTicks: 31200000000, UserData: { Played: false, PlaybackPositionTicks: 12000000000 } },
        { Id: "ep3", Type: "Episode", Name: "The Long Table", SeriesId: "ser1", IndexNumber: 3, ParentIndexNumber: 1, RunTimeTicks: 28200000000, UserData: { Played: false } }
    ]
end function

sub t_dl_rows()
    c = t_dl_reply_page()
    cast = [{ Id: "p1", Name: "Mara Voss", Role: "Ingrid", Type: "Actor" }, { Id: "p2", Name: "Tomas Reed", Role: "Captain Holt", Type: "Actor" }]
    c.callFunc("lists", { episodes: t_dl_eps(), cast: cast, similar: [{ Id: "m1", Type: "Movie", Name: "Heat" }] })
    b = c.callFunc("build", invalid)
    t_ok(b.visible, "the rows show")
    t_eq(b.rows, 5, "three episode rows, Cast & Crew, More Like This")
    t_eq(Util_join(b.kinds, ","), "episodes,episodes,episodes,cast,similar", "episodes first, one row each")
    t_eq(b.epIndex[2], 2, "each episode row knows its episode")
    t_eq(b.children[0], 1, "one card in an episode row")
    t_eq(b.sizes[0][0] * 1000 + b.sizes[0][1], 1340209, "the episode row's tile")
    t_eq(b.sizes[3][0] * 1000 + b.sizes[3][1], 190234, "the cast tile")
    t_eq(b.sizes[4][0], 216, "More Like This: the library's poster tile")
    t_ok(not b.labels[0] and b.labels[3] and b.labels[4], "no title over the episodes, titled rows below")
    r = c.callFunc("ref", { row: 2, col: 0 })
    t_ok(r.found and r.kind = "episodes" and r.index = 2, "an episode row: its episode")
    r = c.callFunc("ref", { row: 3, col: 1 })
    t_ok(r.found and r.kind = "cast" and r.index = 1, "a card in a row: its column")
    o = c.callFunc("choose", { row: 1, col: 0 })
    t_ok(o.open <> invalid and o.open.itemId = "ep2" and o.open.itemType = "Episode", "OK on an episode: its details page")
    t_eq(o.log, "", "never playback")
    o = c.callFunc("choose", { row: 3, col: 0 })
    t_ok(o.open <> invalid and o.open.itemType = "Person" and o.open.itemId = "p1", "OK on a person: their page")
    o = c.callFunc("choose", { row: 4, col: 0 })
    t_ok(o.open <> invalid and o.open.itemId = "m1", "OK on More Like This: its page")
    p = c.callFunc("playOn", { row: 1, col: 0 })
    t_eq(p.log, "play:ep2@1200", "the Play key on an episode: plays from its resume point")
    p = c.callFunc("playOn", { row: 0, col: 0 })
    t_eq(p.log, "play:ep1@0", "an episode not started: from the start")
    ' a rebuild (new answers) keeps the focus on the same episode
    c.callFunc("focusAt", { row: 2, col: 0 })
    c.callFunc("lists", { episodes: t_dl_eps(), cast: cast })
    b = c.callFunc("build", invalid)
    t_eq(b.jump[0] * 10 + b.jump[1], 20, "the same episode keeps the focus")
    upcoming = [{ Id: "future", Name: "Next", Type: "Episode", LocationType: "Virtual", PremiereDate: "2099-12-01T00:00:00Z" }]
    c.callFunc("lists", { episodes: upcoming })
    c.callFunc("build", invalid)
    t_eq(c.callFunc("ref", { row: 0, col: 0 }).caption, "Airs " + MediaInfo_dateText(upcoming[0].PremiereDate, false), "upcoming air date")
    t_eq(c.callFunc("ref", { row: 0, col: 0 }).badge, "Coming soon", "future virtual listing")
    t_eq(c.callFunc("playOn", { row: 0, col: 0 }).log, "", "Play cannot start a virtual listing")
    t_eq(c.callFunc("choose", { row: 0, col: 0 }).open.itemId, "future", "OK preserves episode context")
    c.callFunc("lists", { episodes: [{ Id: "missing", Type: "Episode", LocationType: "Virtual" }] })
    c.callFunc("build", invalid)
    t_eq(c.callFunc("ref", { row: 0, col: 0 }).caption, "Unavailable", "undated virtual episode")
    ' a film with nothing below: no rows, the focus back on the buttons
    e = t_dl_reply_page()
    e.callFunc("setPage", { item: { Id: "mv1", Type: "Movie", Name: "Alone" }, state: "rows" })
    e.callFunc("lists", {})
    b = e.callFunc("build", invalid)
    t_ok(not b.visible, "no lists: no rows")
    t_eq(b.log, "enterButtons", "the focus goes back to the buttons")
end sub

sub t_dl_resume()
    c = t_dl_reply_page()
    c.callFunc("setPage", { item: { Id: "mv1", Type: "Movie", Name: "Northern Lights", RunTimeTicks: 36000000000, UserData: { PlaybackPositionTicks: 6000000000 } } })
    r = c.callFunc("buttons", invalid)
    t_eq(r.focused, "play", "Play focused first")
    t_eq(r.label, "Resume", "a resume point: Resume")
    t_ok(r.progress, "the white line under the buttons")
    t_eq(r.remain, "50m remaining", "and the time left")
    c.callFunc("setPage", { item: { Id: "mv2", Type: "Movie", Name: "Short Look", RunTimeTicks: 36000000000, UserData: { PlaybackPositionTicks: 200000000 } } })
    r = c.callFunc("buttons", invalid)
    t_eq(r.label, "Play", "20 s in: Play, from the start")
    t_ok(not r.progress, "no white line when Play doesn't resume")
    c.callFunc("setPage", { item: { Id: "mv3", Type: "Movie", Name: "Seen", RunTimeTicks: 36000000000, UserData: { Played: true } } })
    r = c.callFunc("buttons", invalid)
    t_ok(not r.progress and r.focused = "play", "watched: Play focused, no line")
    s = t_dl_reply_page()
    nu = { Id: "ep2", Type: "Episode", Name: "Static", SeriesId: "ser1", ParentIndexNumber: 1, IndexNumber: 2, RunTimeTicks: 31200000000, UserData: { PlaybackPositionTicks: 12000000000 } }
    s.callFunc("setPage", { item: { Id: "ser1", Type: "Series", Name: "Station Eleven Nine", UserData: {} }, nextUp: nu })
    r = s.callFunc("buttons", invalid)
    t_eq(r.focused, "play", "a series: Play focused")
    t_ok(r.label.instr("Resume") = 0, "Resume the next episode")
    t_ok(r.progress, "its white line")
    t_eq(r.remain, "S1:E2 · 32m left", "resume identifies target")
end sub

sub t_dl_cards()
    mono = Theme_mono()
    c = createObject("roSGNode", "DetailsCard")
    c.width = 1340
    c.height = 209
    n = createObject("roSGNode", "ContentNode")
    n.addFields({ epRow: true, epBadge: "TV-PG", epSub: "48m · In progress", overview: "", progress: 0.4, resumable: true, played: false })
    longTitle = "12. A very long episode title that goes on and on past the width of the row and then some more"
    n.title = longTitle
    ov = ""
    for i = 1 to 20
        ov = ov + "A long description of the episode. "
    end for
    n.overview = ov
    n.hdPosterUrl = ""
    c.itemContent = n
    t_eq(c.look, "episode", "an episode row")
    ep = c.getChild(2)
    t_ok(ep.visible, "drawn as the episode row")
    t_ok(ep.getChild(12).visible and ep.getChild(12).text = "TV-PG", "server rating on the still")
    ph = ep.getChild(1)
    still = ep.getChild(2)
    t_ok(ph.visible and still.uri = "", "no still: the raised placeholder, no picture")
    t_eq(ph.color, mono.surfaceRaised, "the raised surface")
    title = ep.getChild(7)
    ovl = ep.getChild(9)
    t_eq(title.text, longTitle, "the long title kept (the Label cuts it)")
    t_ok(title.width > 0 and title.translation[0] + title.width <= 1300, "inside the row")
    t_eq(ovl.maxLines, 3, "the description at most three lines")
    t_ok(ep.getChild(5).visible, "in progress: the inset bar on the still's place")
    t_ok(not ep.getChild(6).visible, "not watched: no check")
    ring = ep.getChild(10)
    t_ok(not ring.visible, "the rows without the remote: no focus cue")
    c.rowListHasFocus = true
    c.focusPercent = 1.0
    t_ok(ring.visible and ep.getChild(0).visible, "the focused row: the white outline and fill")
    c.focusPercent = 0.3
    t_ok(not ring.visible, "half way while the list moves: not lit")
    st = createObject("roSGNode", "ContentNode")
    st.addFields({ epRow: true, statusCard: true, epSub: "" })
    st.title = "Loading episodes..."
    c.itemContent = st
    t_ok(not ep.getChild(12).visible and not ep.getChild(11).visible, "recycled status has no badge")
    t_ok(not ep.getChild(2).visible and not ep.getChild(1).visible, "the loading row: no still")
    pc = createObject("roSGNode", "DetailsCard")
    pc.width = 190
    pc.height = 234
    pn = createObject("roSGNode", "ContentNode")
    pn.addFields({ kind: "person" })
    pn.title = "Mara Voss"
    pn.shortDescriptionLine2 = "Ingrid"
    pn.hdPosterUrl = ""
    pc.itemContent = pn
    t_eq(pc.look, "person", "a person")
    person = pc.getChild(1)
    t_ok(person.getChild(1).visible, "no photo: the initial on the raised disc")
    t_eq(person.getChild(1).text, "M", "the name's initial")
    t_eq(person.getChild(0).width, 150, "the 150 px photo")
    pc.rowListHasFocus = true
    pc.focusPercent = 1.0
    t_ok(person.getChild(4).visible, "focused: the white ring")
    big = createObject("roSGNode", "DetailsCard")
    big.width = 230
    big.itemContent = pn
    t_eq(big.getChild(1).getChild(0).width, 190, "Cast & Crew Large: the 190 px photo")
end sub

' (v1.22.0 summaries) MORE opens the title and its whole description, with the tagline when the server has one;
' the text scrolls with Up / Down; Back closes it and the remote returns to MORE
sub t_dl_full_text()
    d = createObject("roSGNode", "DetailsSummaryPage")
    long = ""
    for i = 1 to 60
        long = long + "The crew of the station receives a transmission and answers it, line " + i.toStr() + ". "
    end for
    d.callFunc("setPage", { item: { Id: "mv1", Type: "Movie", Name: "Northern Lights", Overview: long.trim(), Taglines: ["Under the ice"] } })
    r = d.callFunc("openMore", invalid)
    t_ok(r.open and r.panelFocus, "the panel opens with the remote")
    t_eq(r.heading, "Northern Lights", "the title")
    t_eq(r.text, long.trim(), "the whole summary, not the three lines")
    t_eq(r.tagline, "Under the ice", "the server's tagline")
    p = d.getChild(d.getChildCount() - 1)
    t_eq(p.subtype(), "TextPanel", "a TextPanel")
    t_ok(p.getChild(4).visible, "a long text: the scroll track")
    t_eq(p.getChild(6).text, "Up / Down to scroll  ·  Back to close", "says how to scroll")
    first = p.getChild(3).getChild(0).text
    p.callFunc("scrollBy", 3)
    t_ok(p.getChild(3).getChild(0).text <> first, "Down scrolls the text")
    p.callFunc("scrollBy", -3)
    t_eq(p.getChild(3).getChild(0).text, first, "Up scrolls back")
    r = d.callFunc("close", invalid)
    t_ok(not r.open, "Back closes the panel")
    t_eq(r.state, "overview", "the remote is on MORE again")
    t_eq(r.log, "overview", "through the page's own stop")
    ' no tagline on the server: none in the panel, nothing in its place
    d.callFunc("setPage", { item: { Id: "mv2", Type: "Movie", Name: "Plain", Overview: long.trim() } })
    r = d.callFunc("openMore", invalid)
    t_eq(r.tagline, "", "no tagline: none")
    d.callFunc("close", invalid)
    d.callFunc("setPage", { item: { Id: "mv3", Type: "Movie", Name: "Blank", Overview: long.trim(), Taglines: [" "] } })
    r = d.callFunc("openMore", invalid)
    t_eq(r.tagline, "", "a blank tagline: none")
    d.callFunc("close", invalid)
    ' the kinds that reach it: a season, a collection, a series, an episode (watched) read the same way
    for each kind in ["Season", "BoxSet", "Series", "Episode"]
        d.callFunc("setPage", { item: { Id: "x1", Type: kind, Name: kind + " one", Overview: long.trim(), UserData: { Played: true } }, spoilers: true })
        r = d.callFunc("openMore", invalid)
        t_ok(r.open and r.heading = kind + " one" and r.text = long.trim(), kind + ": its whole summary")
        d.callFunc("close", invalid)
    end for
end sub

' (v1.22.0 summaries) The episode's Options list gets "Read Summary" when the episode has one to show; Back from
' the panel returns the remote to the row
sub t_dl_episode_summary()
    d = createObject("roSGNode", "DetailsSummaryPage")
    d.callFunc("setPage", { item: { Id: "ser1", Type: "Series", Name: "Harbour Lights" } })
    eps = [
        { Id: "e1", Type: "Episode", Name: "Departures", IndexNumber: 1, ParentIndexNumber: 1, Overview: "A ferry leaves late.", UserData: { Played: false } },
        { Id: "e2", Type: "Episode", Name: "Static", IndexNumber: 2, ParentIndexNumber: 1, UserData: { Played: false } },
        { Id: "e3", Type: "Episode", Name: "The Long Table", IndexNumber: 3, ParentIndexNumber: 1, Overview: "   ", UserData: { Played: true } },
        { Id: "e4", Type: "Episode", Name: "Low Tide", IndexNumber: 4, ParentIndexNumber: 1, Overview: "The harbour empties.", UserData: { Played: true } }
    ]
    d.callFunc("setEpisodes", { eps: eps })
    r = d.callFunc("options", { index: 0 })
    t_ok(r.ids.instr("summary") >= 0, "an episode with a summary: Read Summary")
    t_ok(r.labels.instr("Read Summary") >= 0, "worded so")
    t_ok(r.ids.instr("page") > r.ids.instr("summary"), "before Episode Details")
    r = d.callFunc("options", { index: 1 })
    t_ok(r.ids.instr("summary") < 0, "no summary: no entry (nothing to read)")
    r = d.callFunc("options", { index: 2 })
    t_ok(r.ids.instr("summary") < 0, "a blank summary: no entry")
    r = d.callFunc("readSummary", { index: 0 })
    t_ok(r.open and r.panelFocus, "chosen: the panel opens with the remote")
    t_eq(r.heading, Items_episodeLabel(eps[0]), "the episode's title, as its list")
    t_eq(r.text, "A ferry leaves late.", "its whole summary")
    r = d.callFunc("close", invalid)
    t_ok(not r.open, "Back closes it")
    t_eq(r.state, "rows", "the remote is back on the episodes")
    t_ok(r.rowsFocus, "the row has the focus")
    ' Hide spoilers: an unwatched episode has none to read, a watched one does
    d.callFunc("setPage", { item: { Id: "ser1", Type: "Series", Name: "Harbour Lights" }, spoilers: true })
    r = d.callFunc("options", { index: 0 })
    t_ok(r.ids.instr("summary") < 0, "spoilers hidden: unwatched, no Read Summary")
    r = d.callFunc("readSummary", { index: 0 })
    t_ok(not r.open, "and the panel cannot be opened for it")
    r = d.callFunc("options", { index: 3 })
    t_ok(r.ids.instr("summary") >= 0, "watched: Read Summary stays")
end sub

' (v1.22.0 summaries) The episode row: up to three lines, ellipsised by the label; the block centred on the row; no
' summary: no lines, no gap
sub t_dl_episode_row()
    c = createObject("roSGNode", "DetailsCard")
    c.width = 1340
    c.height = 209
    n = createObject("roSGNode", "ContentNode")
    n.addFields({ epRow: true, epBadge: "", epSub: "48m", overview: "", progress: 0.0, resumable: false, played: false })
    n.title = "1. Departures"
    n.hdPosterUrl = ""
    ov = ""
    for i = 1 to 30
        ov = ov + "A long summary of the episode. "
    end for
    n.overview = ov
    c.itemContent = n
    ep = c.getChild(2)
    ovl = ep.getChild(9)
    t_eq(ovl.maxLines, 3, "three lines, the label ends the cut with an ellipsis")
    t_ok(ovl.wrap, "wrapped")
    t_ok(ovl.height >= 3 * 26, "tall enough for three lines")
    t_ok(ovl.translation[1] + ovl.height <= 193 - 6, "inside the row")
    t_ok(ep.getChild(7).translation[1] >= 12, "the title under the row's top edge")
    withText = ep.getChild(7).translation[1]
    t_eq(ovl.text, ov, "the summary handed to the label whole")
    ' a short one: the same label, its own lines
    n2 = createObject("roSGNode", "ContentNode")
    n2.addFields({ epRow: true, epBadge: "", epSub: "48m", overview: "A ferry leaves late.", progress: 0.0, resumable: false, played: false })
    n2.title = "2. Static"
    n2.hdPosterUrl = ""
    c.itemContent = n2
    t_eq(ep.getChild(9).text, "A ferry leaves late.", "a short one as it is")
    ' none: nothing in the label and the title / sub centred on the row, no empty gap under them
    n3 = createObject("roSGNode", "ContentNode")
    n3.addFields({ epRow: true, epBadge: "", epSub: "48m", overview: "", progress: 0.0, resumable: false, played: false })
    n3.title = "3. Quiet"
    n3.hdPosterUrl = ""
    c.itemContent = n3
    t_eq(ep.getChild(9).text, "", "no summary: no text, no placeholder")
    t_ok(ep.getChild(7).translation[1] > withText, "the title block recentred without the summary lines")
    t_eq(ep.getChild(7).translation[1], Int((193 - 62) / 2), "centred on the row")
end sub

' (v1.22.0 summaries) A person's biography cut at four lines ends in "..." with MORE after it: Down from the heart (or
' Up from the titles) lands on it, OK opens the whole text, Back returns to MORE; a short one has no MORE
sub t_dl_person_bio()
    long = ""
    for i = 1 to 40
        long = long + "She charted the northern coast for thirty winters and never lost a ship. "
    end for
    p = createObject("roSGNode", "PersonCuePage")
    p.setFocus(true)
    p.callFunc("addRows", invalid)
    r = p.callFunc("bio", { text: long })
    t_ok(r.more and r.moreVisible and r.moreX > 290, "a long biography: MORE after the fourth line")
    t_ok(not r.inBio and not r.bioLit, "not focused yet: no capsule")
    r = p.callFunc("press", { key: "down" })
    t_ok(r.used and r.inBio and r.bioLit and not r.lit and not r.inHead, "Down from the heart: MORE, lit, the heart not")
    r = p.callFunc("press", { key: "OK" })
    t_ok(r.used and r.panel and not r.bioLit, "OK: the panel opens, the capsule gone")
    b = p.callFunc("bioPanel", {})
    t_ok(b.open and b.focus, "the panel has the remote")
    t_eq(b.heading, "Pat", "the person's name")
    t_eq(b.text, long.trim(), "the whole biography")
    b = p.callFunc("bioPanel", { close: true })
    r = p.callFunc("heart", invalid)
    t_ok(not r.panel and r.inBio and r.bioLit, "Back: the panel gone, MORE lit again")
    r = p.callFunc("press", { key: "up" })
    t_ok(r.used and r.inHead and r.lit and not r.inBio and not r.bioLit, "Up from MORE: the heart")
    p.callFunc("press", { key: "down" })
    r = p.callFunc("press", { key: "down" })
    t_ok(r.rows and not r.inBio and not r.bioLit, "Down from MORE: the titles")
    r = p.callFunc("press", { key: "up" })
    t_ok(r.used and r.inBio and r.bioLit and not r.rows, "Up from the titles: MORE first")
    ' no heart (the record has not answered): Up from MORE is the scene's
    p2 = createObject("roSGNode", "PersonCuePage")
    p2.setFocus(true)
    p2.callFunc("addRows", invalid)
    p2.callFunc("bio", { text: long, fav: false })
    p2.callFunc("press", { key: "down" })
    r = p2.callFunc("press", { key: "up" })
    t_ok(not r.used, "no heart: Up from MORE is the scene's")
    ' a short biography, or none: no MORE, the heart as before
    p3 = createObject("roSGNode", "PersonCuePage")
    p3.setFocus(true)
    p3.callFunc("addRows", invalid)
    for each text in ["A cartographer.", ""]
        r = p3.callFunc("bio", { text: text })
        t_ok(not r.more and not r.moreVisible, "no MORE for " + Chr(34) + text + Chr(34))
    end for
    p3.callFunc("press", { key: "down" })
    r = p3.callFunc("press", { key: "up" })
    t_ok(r.used and r.inHead and not r.inBio, "Up from the titles: the heart, no MORE stop")
    ' the biography answering again without MORE while MORE has the remote: the remote moves on
    p.callFunc("press", { key: "up" })
    p.callFunc("press", { key: "down" })
    r = p.callFunc("heart", invalid)
    t_ok(r.inBio, "(on MORE)")
    r = p.callFunc("bio", { text: "Short now." })
    t_ok(not r.inBio and not r.more and not r.bioLit and r.lit, "a short text now: MORE gone, the remote on the heart")
end sub
