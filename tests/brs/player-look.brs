' (review19 PR7) The player overlay in the monochrome look, run by tests/scripts/player-look.test.js on the DEPLOYED
' PlayerScreen subs in a test page whose children are the deployed PlayerScreen.xml groups (player-look-page.brs),
' the real UiPill, SubtitlePanel and Picker:
' - golden keys: every key path with the controls hidden and shown is unchanged (what each key leads to);
' - the row: Play / Pause focused first, Left / Right move one white cue, Up gives it to the scrubber (none on the
'   row), Down returns; dimmed / selected buttons; the caption between the blocks;
' - the title block (title, episode / year / rating / stream facts) with parts missing;
' - the scrubber: played part, buffer, chapter gaps (ends, duplicates, none, another title's), knob, times;
' - Up Next: the episode card (16:9 still, head with the countdown, one focused pill) vs the legacy
'   card for a collection's film and a Shuffle film; a card replaced by the next one; a missing still;
' - "Are you still watching?": two capsules, one focused, keys unchanged;
' - the subtitle panel (choices and keys unchanged, the new look) and the Audio picker's opt-in look.
sub Main()
    t_begin("player-look")
    t_case("golden_keys_controls_hidden")
    t_pl_keys_hidden()
    t_case("golden_keys_controls_shown")
    t_pl_keys_shown()
    t_case("golden_keys_overlays")
    t_pl_keys_overlays()
    t_case("row_play_first_one_cue_left_right_up_down")
    t_pl_row()
    t_case("row_episode_dimmed_selected_caption")
    t_pl_row_episode()
    t_case("title_block_with_parts_missing")
    t_pl_title()
    t_case("title_summary_from_overview_spoilers_and_advance")
    t_pl_summary()
    t_case("title_summary_box_ellipsis_and_playback_info_width")
    t_pl_summary_box()
    t_case("scrubber_fill_buffer_ticks_knob_times")
    t_pl_bar()
    t_case("scrubber_chapters_missing_and_another_title")
    t_pl_bar_stale()
    t_case("up_next_episode_card")
    t_pl_card_episode()
    t_case("credits_to_end")
    t_pl_transition()
    t_case("up_next_collection_and_shuffle_keep_the_legacy_card")
    t_pl_card_legacy()
    t_case("up_next_replaced_and_missing_still")
    t_pl_card_stale()
    t_case("still_watching_two_capsules_one_cue")
    t_pl_still()
    t_case("subtitle_panel_choices_keys_and_look")
    t_pl_subs()
    t_case("the Subtitles menu: a picture subtitle says it converts the video")
    t_pl_subs_hint()
    t_case("audio_picker_opt_in_look")
    t_pl_picker()
    t_case("info_rows_fit_above_transport")
    info = createObject("roSGNode", "PlaybackInfoOverlay")
    facts = [{ k: "Missing", v: "" }]
    for i = 1 to 19
        facts.push({ k: "Fact", v: String(30, "W") + " " + String(30, "M") })
    end for
    info.lines = facts
    t_ok(info.findNode("bg").height + 64 <= 834, "facts stay clear of transport")
    t_ok(info.findNode("rows").getChildCount() >= 38, "long values leave space for remaining facts")
    info.lines = [{ k: "Play method", v: "Direct play" }]
    t_eq(info.findNode("rows").getChildCount(), 2, "stale facts cleared")
    t_case("info_rows_limited_while_controls_or_captions_are_up")
    info.maxRows = 17
    info.lines = [{ k: "A", v: "1" }, { k: "B", v: "2" }, { k: "C", v: "3" }, { k: "D", v: "4" }, { k: "E", v: "5" }, { k: "F", v: "6" }, { k: "G", v: "7" }, { k: "H", v: "8" }, { k: "I", v: "9" }, { k: "J", v: "10" }, { k: "K", v: "11" }, { k: "L", v: "12" }, { k: "M", v: "13" }, { k: "N", v: "14" }, { k: "O", v: "15" }, { k: "P", v: "16" }, { k: "Q", v: "17" }, { k: "R", v: "18" }, { k: "S", v: "19" }]
    t_eq(info.findNode("rows").getChildCount(), 34, "17 facts, one name and one value each")
    t_ok(info.findNode("bg").height <= 90 + 32 * 17, "the panel ends above the bottom block")
    info.maxRows = 21
    t_eq(info.findNode("rows").getChildCount(), 38, "all 19 facts again")
    t_case("card_stills_let_go_with_their_owner")
    t_pl_card_teardown()
    t_case("title_block_from_incomplete_callbacks_never_throws")
    t_pl_title_junk()
    t_case("card_still_loads_belong_to_the_card_shown")
    t_pl_still_owner()
    t_end()
end sub

' (round 1) Each card owner (the next title's still) loads into its own Poster; a replaced card's late load (ready or
' failed) never shows on, or uncovers, the card shown now; a missing still keeps the placeholder; after teardown
' nothing shows. The loads end through the real loadStatus observer (stillDone sets the field as the Roku does).
sub t_pl_still_owner()
    p = t_pl_page()
    a = p.callFunc("cardStill", { next: t_pl_episode("e3", "The Long Table", 3), mode: "credits", count: 8, total: 10 })
    t_ok(Instr(1, a.uri, "/Items/e3/") > 0, "e3's still loading")
    t_ok(a.placeholder and not a.shown, "the placeholder until it loads")
    same = p.callFunc("cardStill", { next: t_pl_episode("e3", "The Long Table", 3), mode: "end", count: 10, total: 10 })
    t_eq(same.index, a.index, "the same next title again (the end card): the same load")
    b = p.callFunc("cardStill", { next: t_pl_episode("e4", "Salt", 4), mode: "credits", count: 8, total: 10 })
    t_ok(b.index <> a.index, "a new card owner: its own Poster")
    t_ok(Instr(1, b.uri, "/Items/e4/") > 0, "loading e4's still")
    r = p.callFunc("stillDone", { index: a.index, status: "ready" })
    t_eq(r.doneUri, "", "the replaced Poster let its picture go")
    t_ok(r.placeholder and not r.shown, "its late load: e4's card unchanged")
    t_ok(Instr(1, r.uri, "/Items/e4/") > 0, "still e4's")
    r = p.callFunc("stillDone", { index: b.index, status: "ready" })
    t_ok(r.shown and not r.placeholder, "e4's own load shows it")
    c = p.callFunc("cardStill", { next: { Id: "e5", Type: "Episode", Name: "", SeriesName: "" }, mode: "credits", count: 8, total: 10 })
    t_eq(c.uri, "", "the next card has no still")
    t_ok(c.placeholder and not c.shown, "the placeholder, not e4's picture")
    r = p.callFunc("stillDone", { index: b.index, status: "ready" })
    t_ok(r.placeholder and not r.shown, "e4's load ending again: the missing still stays missing")
    d = p.callFunc("cardStill", { next: t_pl_episode("e6", "Tide", 6), mode: "credits", count: 8, total: 10 })
    r = p.callFunc("stillDone", { index: d.index, status: "failed" })
    t_ok(r.placeholder and not r.shown, "a failed load: the placeholder")
    e = p.callFunc("cardStill", { next: t_pl_episode("e7", "Fog", 7), mode: "credits", count: 8, total: 10 })
    r = p.callFunc("stillTeardown", invalid)
    t_eq(r.uri, "", "teardown: no still")
    r = p.callFunc("stillDone", { index: e.index, status: "ready" })
    t_ok(r.placeholder and not r.shown, "a load ending after teardown shows nothing")
    t_eq(r.doneUri, "", "and has no picture")
    f = p.callFunc("cardStill", { next: { Id: "f2", Type: "Movie", Name: "Film", ImageTags: { Primary: "t" } }, collection: { id: "c1", name: "Box", index: 0, count: 2 }, mode: "end", count: 5, total: 5 })
    t_eq(f.look, "legacy", "a collection's film keeps the legacy card")
    t_eq(f.uri, "", "no episode still under it")
end sub

' One page for every case (findNode in the interpreter can reach into another instance of the same component)
function t_pl_page() as object
    if m.plPage = invalid then m.plPage = createObject("roSGNode", "PlayerLookPage")
    return m.plPage
end function

sub t_pl_keys_hidden()
    p = t_pl_page()
    p.callFunc("setup", {})
    t_eq(p.callFunc("press", { key: "OK" }).trace, "togglePause", "hidden: OK pauses / plays")
    t_eq(p.callFunc("press", { key: "left" }).trace, "holdSeek:left", "hidden: Left seeks back")
    t_eq(p.callFunc("press", { key: "right" }).trace, "holdSeek:right", "hidden: Right seeks on")
    t_eq(p.callFunc("press", { key: "back" }).trace, "leavePlayer", "hidden: Back leaves")
    t_eq(p.callFunc("press", { key: "options" }).trace, "showMenu", "* : the menu")
    t_eq(p.callFunc("press", { key: "replay" }).trace, "instantReplay", "Instant replay")
    t_eq(p.callFunc("press", { key: "rewind" }).trace, "jumpStreakSeek:rewind", "Rewind")
    t_eq(p.callFunc("press", { key: "fastforward" }).trace, "jumpStreakSeek:fastforward", "Fast forward")
    t_eq(p.callFunc("press", { key: "play" }).trace, "togglePause", "Play / Pause")
    t_eq(p.callFunc("press", { key: "left", hold: "left", release: true }).trace, "endHold", "a held Left released")
    r = p.callFunc("press", { key: "right", hold: "left" })
    t_eq(r.trace, "endHold,holdSeek:right", "another key ends a hold first")
    r = p.callFunc("press", { key: "down" })
    t_eq(r.trace, "fadeOsd:1", "Down shows the controls")
    t_ok(r.osd and r.area = "row", "on the row")
    t_eq(r.focused, "play", "Play / Pause focused first")
    p.callFunc("setup", {})
    r = p.callFunc("press", { key: "up" })
    t_ok(r.osd and r.focused = "play", "Up shows them the same way")
end sub

sub t_pl_keys_shown()
    p = t_pl_page()
    p.callFunc("setup", {})
    p.callFunc("press", { key: "down" })
    t_eq(p.callFunc("press", { key: "OK" }).trace, "useControl:play", "OK uses the focused button")
    t_eq(p.callFunc("press", { key: "play" }).trace, "togglePause", "Play / Pause on the row")
    t_eq(p.callFunc("press", { key: "options" }).trace, "showMenu", "* on the row")
    r = p.callFunc("press", { key: "up" })
    t_ok(r.area = "bar" and r.trace = "", "Up: the scrubber")
    t_eq(p.callFunc("press", { key: "left" }).trace, "holdSeek:left", "on the scrubber Left seeks")
    t_eq(p.callFunc("press", { key: "right" }).trace, "holdSeek:right", "and Right")
    r = p.callFunc("press", { key: "OK", seekTarget: 40.0 })
    t_eq(r.trace, "applySeek", "OK jumps there now")
    t_ok(r.area = "row" and r.focused = "play", "and returns to the button left from")
    p.callFunc("press", { key: "up" })
    r = p.callFunc("press", { key: "down" })
    t_ok(r.area = "row" and r.trace = "", "Down returns without a jump")
    r = p.callFunc("press", { key: "back", seekTarget: 40.0 })
    t_eq(r.trace, "", "Back cancels a pending jump")
    t_ok(r.osd, "and keeps the controls")
    r = p.callFunc("press", { key: "back", state: "paused" })
    t_eq(r.trace, "leavePlayer", "Back while paused leaves")
    r = p.callFunc("press", { key: "back", state: "playing" })
    t_eq(r.trace, "fadeOsd:0", "Back while playing hides the controls")
    t_ok(not r.osd, "hidden")
end sub

sub t_pl_keys_overlays()
    p = t_pl_page()
    p.callFunc("setup", {})
    p.callFunc("overlay", { still: true })
    t_eq(p.callFunc("press", { key: "OK" }).trace, "useStill:0", "still watching: OK uses its button")
    p.callFunc("overlay", { still: true })
    t_eq(p.callFunc("press", { key: "back" }).trace, "useStill:1", "still watching: Back leaves")
    p.callFunc("overlay", { upNext: true, cardMode: "end" })
    t_eq(p.callFunc("press", { key: "OK" }).trace, "playNext", "Up Next after the end: OK plays")
    p.callFunc("overlay", { upNext: true, cardMode: "end" })
    t_eq(p.callFunc("press", { key: "back" }).trace, "close", "Up Next after the end: Back stops")
    p.callFunc("overlay", { upNext: true, cardMode: "end" })
    t_eq(p.callFunc("press", { key: "left" }).trace, "", "Up Next after the end: other keys wait")
end sub

sub t_pl_row()
    p = t_pl_page()
    r = p.callFunc("setup", { chapters: [] })
    t_eq(r.ids, "jumpBack,play,jumpFwd,quality,speed,info", "a film's row")
    t_eq(r.focused, "", "no cue while the controls are hidden")
    t_eq(r.xs, [88, 184, 280, 1564, 1660, 1756], "76 px circles 20 apart, tools on the right inset")
    t_eq(r.glyphs.play, "pkg:/images/ui/icon_pause_48.png", "playing: the pause glyph")
    t_eq(r.glyphs.jumpBack, "pkg:/images/ui/icon_back30_36.png", "the jump length on the glyph")
    t_eq(r.glyphs.quality, "pkg:/images/ui/icon_quality_36.png", "tool glyph")
    r = p.callFunc("press", { key: "down" })
    t_eq(r.focused, "play", "one cue: Play / Pause")
    t_eq(r.knob, 28, "the knob at rest")
    r = p.callFunc("press", { key: "right" })
    t_eq(r.focused, "jumpFwd", "Right moves the cue")
    r = p.callFunc("press", { key: "right" })
    t_eq(r.focused, "quality", "into the tools")
    t_ok(r.captionOn and r.caption <> "", "the caption names it")
    for i = 1 to 5
        r = p.callFunc("press", { key: "right" })
    end for
    t_eq(r.focused, "info", "stops at the end")
    r = p.callFunc("press", { key: "up" })
    t_eq(r.focused, "", "Up: no button keeps a cue")
    t_eq(r.knob, 36, "the scrubber's knob grows instead")
    t_ok(not r.captionOn, "no caption on the scrubber")
    r = p.callFunc("press", { key: "down" })
    t_eq(r.focused, "info", "Down: back on the button left from")
    t_eq(r.knob, 28, "knob back to rest")
    r = p.callFunc("setup", { state: "paused" })
    t_eq(r.glyphs.play, "pkg:/images/ui/icon_play_48.png", "paused: the play glyph")
end sub

sub t_pl_row_episode()
    p = t_pl_page()
    r = p.callFunc("setup", { episodes: true, prev: invalid, next: { Id: "e3" }, chapters: [{ Name: "A", StartPositionTicks: 0 }, { Name: "B", StartPositionTicks: 6000000000 }], subs: true, subOn: true, audio: true })
    t_eq(r.ids, "prev,jumpBack,play,jumpFwd,next,episodes,chapters,chapPrev,chapNext,subs,audio,quality,speed,info", "every button of an episode")
    t_eq(r.dimmed, "prev", "no previous episode: dimmed")
    t_eq(r.selected, "subs", "subtitles on: selected")
    r = p.callFunc("press", { key: "down" })
    t_eq(r.focused, "play", "Play / Pause first")
    t_eq(r.captionX, 572, "the caption after the five controls")
    r = p.callFunc("press", { key: "left" })
    r = p.callFunc("press", { key: "left" })
    t_eq(r.focused, "prev", "a dimmed button still takes the cue")
    t_eq(r.dimmed, "", "full white while focused")
    t_eq(r.caption, "No Previous Episode", "its caption")
    t_eq(p.callFunc("press", { key: "OK" }).trace, "useControl:prev", "OK goes to the same control")
end sub

sub t_pl_title()
    p = t_pl_page()
    src = { Id: "s1", MediaStreams: [{ Type: "Video", Width: 3840, Height: 2160, VideoRangeType: "DOVI" }] }
    r = p.callFunc("title", { item: { id: "m1", title: "Northern Lights", subtitle: "" }, info: { ProductionYear: 2025, MediaSources: [src] }, session: { method: "DirectPlay" }, sourceId: "s1" })
    t_eq(r.title, "Northern Lights", "the title")
    t_eq(r.meta, "2025 · 4K · Dolby Vision · Direct play", "year, stream facts, method")
    r = p.callFunc("title", { item: { id: "e1", title: "Harbour Lights", subtitle: "S2:E3  ·  The Long Table" }, info: { ProductionYear: 2024, OfficialRating: "TV-14" }, session: invalid })
    t_eq(r.meta, "S2:E3  ·  The Long Table · 2024 · TV-14", "an episode, no stream yet")
    r = p.callFunc("title", { item: { id: "x", title: "", subtitle: "" }, info: invalid, session: invalid })
    t_eq(r.title, "", "no title")
    t_eq(r.meta, "", "nothing known yet")
end sub

' (v1.22.0) The short plot summary under the meta line: the item's Overview, nothing for a hidden spoiler or when
' there is none, and the next title's own after an advance
sub t_pl_summary()
    p = t_pl_page()
    film = { id: "m1", title: "Northern Lights", subtitle: "" }
    r = p.callFunc("title", { item: film, info: { Type: "Movie", Overview: "  A ferry leaves late.  " }, session: invalid })
    t_eq(r.summary, "A ferry leaves late.", "the movie's Overview, trimmed")
    t_ok(r.summaryOn, "shown when there is one")
    ep1 = { Type: "Episode", Overview: "Ray fixes a problem.", UserData: { Played: false } }
    r = p.callFunc("title", { item: { id: "e1", title: "Ray Donovan", subtitle: "S5:E4" }, info: ep1, session: invalid })
    t_eq(r.summary, "Ray fixes a problem.", "an episode's Overview")
    r = p.callFunc("title", { item: { id: "e1", title: "Ray Donovan", subtitle: "S5:E4" }, info: ep1, session: invalid, spoilers: true })
    t_eq(r.summary, "", "Hide spoilers, unwatched: empty")
    t_ok(not r.summaryOn, "and no gap")
    ep1.UserData.Played = true
    r = p.callFunc("title", { item: { id: "e1", title: "Ray Donovan", subtitle: "S5:E4" }, info: ep1, session: invalid, spoilers: true })
    t_eq(r.summary, "Ray fixes a problem.", "a watched episode is shown with Hide spoilers on")
    r = p.callFunc("title", { item: film, info: { Type: "Movie" }, session: invalid })
    t_eq(r.summary, "", "no Overview: empty")
    t_ok(not r.summaryOn, "no Overview: hidden, no gap")
    r = p.callFunc("title", { item: film, info: { Type: "Movie", Overview: 5 }, session: invalid })
    t_eq(r.summary, "", "an odd Overview type draws nothing")
    r = p.callFunc("title", { item: film, info: "not json", session: invalid })
    t_eq(r.summary, "", "details not an object")
    ' the episode advance: the next title's own text, nothing of the last one while its details are on the way
    p.callFunc("title", { item: { id: "e1", title: "Ray Donovan", subtitle: "S5:E4" }, info: ep1, session: invalid })
    r = p.callFunc("title", { item: { id: "e2", title: "Ray Donovan", subtitle: "S5:E5" }, info: invalid, session: invalid })
    t_eq(r.summary, "", "next episode, details not in yet: empty")
    r = p.callFunc("title", { item: { id: "e2", title: "Ray Donovan", subtitle: "S5:E5" }, info: { Type: "Episode", Overview: "A new deal.", UserData: { Played: false } }, session: invalid })
    t_eq(r.summary, "A new deal.", "next episode: its own summary")
end sub

sub t_pl_summary_box()
    p = t_pl_page()
    r = p.callFunc("titleBox", { info: false })
    t_eq(r.summaryW, 1300, "same width as the meta line")
    t_eq(r.summaryW, r.metaW, "width follows the meta line")
    t_eq(r.lines, 2, "at most 2 lines")
    t_ok(r.wrap, "wraps")
    t_eq(r.ellipsis, "…", "ellipsised")
    t_ok(r.color <> "", "has a colour")
    t_eq(r.color, r.metaColor, "the secondary text colour")
    r = p.callFunc("titleBox", { info: true })
    t_eq(r.summaryW, 780, "Playback Info on: 780, clear of the panel at x 892")
    t_eq(r.titleW, 780, "title as before")
    t_eq(r.metaW, 780, "meta as before")
    t_ok(88 + r.summaryW <= 892, "ends before the panel")
    r = p.callFunc("titleBox", { info: false })
    t_eq(r.summaryW, 1300, "Playback Info off again: 1300")
end sub

sub t_pl_bar()
    p = t_pl_page()
    p.callFunc("setup", {})
    info = { Id: "i1", Chapters: [{ StartPositionTicks: 0 }, { StartPositionTicks: 250000000 }, { StartPositionTicks: 500000000 }, { StartPositionTicks: 500000000 }, { StartPositionTicks: 750000000 }] }
    r = p.callFunc("bar", { info: info, duration: 100.0, position: 50.0, buffer: 60.0, newTitle: true })
    t_eq(r.ticks, [435, 871, 1307], "chapter gaps: not at 0, a duplicate once")
    t_eq(r.tickW, 3, "3 px gaps")
    t_eq(r.fill, 872, "played half")
    t_eq(r.buffer, 1046, "buffered to 60 s")
    t_eq(r.trackH, 8, "8 px track at rest")
    t_eq(r.knob, 28, "28 px knob")
    t_eq(r.knobX, 858, "on the played edge")
    t_eq(r.elapsed, "0:50 / 1:40", "elapsed")
    t_eq(r.right, "Ends at 9:41 PM  ·  " + Chr(8722) + "0:50", "Ends at, then the negative time left")
    r = p.callFunc("bar", { duration: 100.0, position: 70.0, buffer: 60.0 })
    t_eq(r.buffer, 0, "buffer behind the position: none")
    r = p.callFunc("bar", { duration: 100.0, position: 70.0, area: "bar" })
    t_eq(r.trackH, 12, "focused scrubber: 12 px")
    t_eq(r.knob, 36, "and the bigger knob")
    t_ok(r.halo > 0.3, "with a stronger halo")
    r = p.callFunc("bar", { duration: 0.0, position: 0.0, newTitle: true, info: { Id: "i2" } })
    t_eq(r.fill, 0, "no duration: nothing played")
    t_eq(r.right, "", "no time left")
end sub

sub t_pl_bar_stale()
    p = t_pl_page()
    p.callFunc("setup", {})
    r = p.callFunc("bar", { info: { Id: "i1" }, duration: 100.0, position: 10.0, newTitle: true })
    t_eq(r.ticks, [], "no chapters: no gaps")
    r = p.callFunc("bar", { info: { Id: "i1", Chapters: invalid }, duration: 100.0, position: 10.0, newTitle: true })
    t_eq(r.ticks, [], "chapters invalid: no gaps")
    r = p.callFunc("bar", { info: { Id: "a", Chapters: [{ StartPositionTicks: 250000000 }] }, duration: 100.0, position: 10.0, newTitle: true })
    t_eq(r.ticks, [435], "title A's gap")
    r = p.callFunc("bar", { info: { Id: "b", Chapters: [{ StartPositionTicks: 750000000 }] }, duration: 100.0, position: 10.0, newTitle: true })
    t_eq(r.ticks, [1307], "title B: only its own gap")
    r = p.callFunc("bar", { duration: 100.0, position: 20.0 })
    t_eq(r.ticks, [1307], "the same duration: drawn once, kept")
end sub

function t_pl_episode(id as string, name as string, num as integer) as object
    return { Id: id, Type: "Episode", Name: name, IndexNumber: num, ParentIndexNumber: 2, SeriesName: "Iron Orchard", RunTimeTicks: 28200000000, ImageTags: { Primary: "tag" + id } }
end function

sub t_pl_card_episode()
    p = t_pl_page()
    r = p.callFunc("card", { next: t_pl_episode("e3", "The Long Table", 3), mode: "credits", count: 8, total: 10 })
    t_eq(r.look, "episode", "the next episode: the new card")
    t_ok(r.card and not r.legacy, "the new card only")
    t_eq(r.head, "Next episode · 8 s", "the countdown in the head")
    t_eq(r.title, "3. The Long Table", "number and name")
    t_eq(r.meta, "S2 · E3 · 47 min", "season, episode, runtime")
    t_eq(r.series, "Iron Orchard", "the series beside the still")
    t_ok(Instr(1, r.still, "/Items/e3/Images/Primary") > 0, "the episode's still")
    t_eq(r.legacyStill, "", "the legacy still empty")
    t_ok(r.warning, "autoplay warning during credits")
    t_eq(r.artW, 192, "compact still")
    t_eq(r.artH, 108, "16:9")
    t_eq(r.cardX + r.cardW, 1824, "right edge on the inset")
    t_ok(r.playFocus and not r.altFocus, "Play Now has the one cue")
    t_eq(r.playText, "0x000000FF", "black on white")
    t_ok(r.alt and not r.hint, "credits: Back to Credits")
    t_eq(r.altLabel, "Back to Credits", "the existing label")
    t_ok(r.countdown, "the countdown bar")
    t_eq(r.legacyTitle, "Iron Orchard", "the spoken text is unchanged")
    r = p.callFunc("cardKey", { key: "right" })
    t_ok(r.altFocus and not r.playFocus, "Right: Back to Credits has the cue")
    r = p.callFunc("cardKey", { key: "OK" })
    t_ok(r.dismissed, "OK on it: back to the credits")
    p.callFunc("card", { next: t_pl_episode("e3", "The Long Table", 3), mode: "credits", count: 8, total: 10 })
    t_eq(p.callFunc("cardKey", { key: "OK" }).trace, "playNext", "OK on Play Now")
    r = p.callFunc("tick", { count: 3 })
    t_eq(r.head, "Next episode · 3 s", "the countdown ticks")
    r = p.callFunc("card", { next: t_pl_episode("e3", "The Long Table", 3), mode: "end", count: 10, total: 10 })
    t_ok(r.playFocus and not r.alt and r.hint and not r.warning, "after the end: Play Now and the Back hint")
end sub

sub t_pl_card_legacy()
    p = t_pl_page()
    film = { Id: "f2", Type: "Movie", Name: "The Second", ProductionYear: 2002, collectionIndex: 1 }
    r = p.callFunc("card", { next: film, collection: { id: "c1", name: "Box", index: 0, count: 3 }, mode: "credits", count: 8, total: 10 })
    t_eq(r.look, "legacy", "a collection's next film: legacy")
    t_ok(r.legacy and not r.card, "the legacy card only")
    t_eq(r.legacyHead, UCase(Playback_collectionHeading(1, 3)), "its collection heading")
    t_eq(r.legacyTitle, "The Second (2002)", "the film's title")
    t_eq(r.legacyCount, "Play Now  (8)", "the legacy countdown")
    t_eq(r.still, "", "no new-card still")
    r = p.callFunc("card", { next: { Id: "q1", Type: "Movie", Name: "Shuffled" }, mode: "end", count: 5, total: 5 })
    t_eq(r.look, "legacy", "a Shuffle film: legacy")
    t_eq(r.legacyTitle, "Shuffled", "its name")
end sub

sub t_pl_card_stale()
    p = t_pl_page()
    p.callFunc("card", { next: t_pl_episode("e3", "The Long Table", 3), mode: "credits", count: 8, total: 10 })
    r = p.callFunc("card", { next: t_pl_episode("e4", "Salt", 4), mode: "credits", count: 8, total: 10 })
    t_eq(r.title, "4. Salt", "the newer next episode")
    t_ok(Instr(1, r.still, "/Items/e4/") > 0, "its still, not the earlier one")
    r = p.callFunc("card", { next: { Id: "f2", Type: "Movie", Name: "Film" }, collection: { id: "c1", name: "Box", index: 0, count: 2 }, mode: "end", count: 5, total: 5 })
    t_eq(r.still, "", "a legacy card lets the episode still go")
    t_ok(not r.card, "and hides the episode card")
    bare = { Id: "e5", Type: "Episode", Name: "", SeriesName: "" }
    r = p.callFunc("card", { next: bare, mode: "credits", count: 8, total: 10 })
    t_eq(r.look, "episode", "an episode without details")
    t_eq(r.still, "", "no still")
    t_ok(r.placeholder, "the placeholder art shows")
    t_eq(r.title, "Next episode", "no title")
    t_eq(r.series, "", "no series")
    t_eq(r.meta, "", "no meta")
end sub

sub t_pl_still()
    p = t_pl_page()
    r = p.callFunc("still", { series: true })
    t_eq(r.labels, "Continue watching|Back to the series", "the two buttons")
    t_eq(r.focused, [0], "Continue watching has the one cue")
    t_eq(r.panel, "pkg:/images/ui/white_r18.9.png", "the r18 panel")
    r = p.callFunc("still", { series: true, key: "right" })
    t_eq(r.focused, [1], "Right moves it")
    r = p.callFunc("still", { series: false, key: "left" })
    t_eq(r.labels, "Continue watching|Stop watching", "a film: Stop watching")
    t_eq(r.focused, [0], "Left back")
    r = p.callFunc("still", { series: false, key: "play" })
    t_eq(r.trace, "useStill:0", "Play: Continue")
end sub

sub t_pl_subs()
    s = createObject("roSGNode", "SubtitlePanel")
    s.tracks = [{ id: "-1", label: "Off" }, { id: "3", label: "English" }]
    s.selectedId = "3"
    s.styles = [{ key: "size", label: "Text size", options: [{ id: "s", label: "Small" }, { id: "m", label: "Medium" }], current: "m" }]
    s.bazarr = true
    s.ready = true
    scene = createObject("roSGNode", "PlayerLookScene")
    scene.appendChild(s)
    t_eq(s.getChild(0).uri, "pkg:/images/ui/white_r18.9.png", "the r18 panel")
    t_eq(s.getChild(0).blendColor, "0x15171CF2", "the side panel's dark")
    rows = s.findNode("leftRows")
    labels = []
    for i = 0 to rows.getChildCount() - 1
        labels.push(rows.getChild(i).getChild(rows.getChild(i).getChildCount() - 1).text)
    end for
    t_eq(Util_join(labels, "|"), "Off|English|Search for Subtitles...|Subtitles (Bazarr)...", "the language choices unchanged")
    t_eq(rows.getChild(1).getChild(0).opacity, 1.0, "the current track focused first")
    t_eq(s.findNode("rightRows").getChildCount(), 1, "the style settings")
    s.setFocus(true)
    _brs_.triggerKeyEvent("down", true)
    _brs_.triggerKeyEvent("down", false)
    _brs_.triggerKeyEvent("OK", true)
    _brs_.triggerKeyEvent("OK", false)
    t_eq(rows.getChild(1).getChild(1).uri, "pkg:/images/ui/icon_check_28.png", "active check persists after moving focus")
    t_eq(rows.getChild(2).getChild(0).opacity, 1.0, "focus moves independently")
    t_eq(s.chosen.id, "search", "Down, OK: Search for Subtitles")
    _brs_.triggerKeyEvent("right", true)
    _brs_.triggerKeyEvent("right", false)
    _brs_.triggerKeyEvent("OK", true)
    _brs_.triggerKeyEvent("OK", false)
    _brs_.triggerKeyEvent("up", true)
    _brs_.triggerKeyEvent("up", false)
    _brs_.triggerKeyEvent("OK", true)
    _brs_.triggerKeyEvent("OK", false)
    t_eq(s.chosen.purpose, "subpanel", "a style choice")
    t_eq(s.chosen.id, "s", "Small")
end sub

' (PLAYER-006) A picture subtitle's hint takes the panel's hint line while its row is focused
sub t_pl_subs_hint()
    s = createObject("roSGNode", "SubtitlePanel")
    s.tracks = [{ id: "-1", label: "Off" }, { id: "3", label: "English", hint: "Converts it" }]
    s.selectedId = "-1"
    s.styles = [{ key: "size", label: "Text size", options: [{ id: "s", label: "Small" }], current: "s" }]
    s.ready = true
    scene = createObject("roSGNode", "PlayerLookScene")
    scene.appendChild(s)
    usual = "Check = active   ·   Left / Right to switch columns"
    hint = s.getChild(2)
    t_eq(hint.text, usual, "Off: the usual hint")
    s.setFocus(true)
    _brs_.triggerKeyEvent("down", true)
    _brs_.triggerKeyEvent("down", false)
    t_eq(hint.text, "Converts it", "the picture subtitle focused: its hint")
    _brs_.triggerKeyEvent("right", true)
    _brs_.triggerKeyEvent("right", false)
    t_eq(hint.text, usual, "the Style column: the usual hint")
    _brs_.triggerKeyEvent("left", true)
    _brs_.triggerKeyEvent("left", false)
    t_eq(hint.text, "Converts it", "back on it")
    _brs_.triggerKeyEvent("up", true)
    _brs_.triggerKeyEvent("up", false)
    t_eq(hint.text, usual, "on Off again")
end sub

sub t_pl_picker()
    plain = createObject("roSGNode", "Picker")
    plain.title = "Quality"
    plain.options = [{ id: "0", label: "Auto" }]
    t_eq(plain.getChild(1).uri, "pkg:/images/ui/panel_r27_black.9.png", "a picker elsewhere keeps its look")
    a = createObject("roSGNode", "Picker")
    a.look = "mono"
    a.title = "Audio"
    a.selectedId = "2"
    a.options = [{ id: "1", label: "English 5.1" }, { id: "2", label: "French" }]
    t_eq(a.getChild(1).uri, "pkg:/images/ui/white_r18.9.png", "the Audio panel in the new look")
    t_eq(a.getChild(1).blendColor, "0x15171CF2", "the side panel's dark")
    t_eq(a.getChild(3).content.getChild(1).title, "> French", "the current track marked as before")
    a.look = "player"
    a.options = [{ id: "1", label: "English" }, { id: "2", label: "French" }]
    t_eq(a.getChild(3).content.getChild(1).title, "Active · French", "selection independent of focus")
    t_eq(a.getChild(1).translation[0] + a.getChild(1).width, 1832, "safe edge")
end sub

sub t_pl_card_teardown()
    p = t_pl_page()
    r = p.callFunc("card", { next: t_pl_episode("e3", "The Long Table", 3), mode: "credits", count: 8, total: 10 })
    t_ok(r.still <> "", "the episode card's still")
    r = p.callFunc("teardown", invalid)
    t_eq(r.still, "", "let go when its owner goes")
    t_eq(r.legacyStill, "", "the legacy one too")
    r = p.callFunc("card", { next: { Id: "f2", Type: "Movie", Name: "Film", ImageTags: { Primary: "t" } }, collection: { id: "c1", name: "Box", index: 0, count: 2 }, mode: "end", count: 5, total: 5 })
    t_ok(r.legacyStill <> "", "a later legacy card loads its own")
    t_eq(r.still, "", "never the earlier episode's")
end sub

sub t_pl_title_junk()
    p = t_pl_page()
    r = p.callFunc("titleJunk", { item: {}, info: { MediaSources: [invalid, "x"] }, session: {} })
    t_ok(r.ran, "junk sources: drawn")
    t_eq(r.title, "", "no title")
    t_eq(r.meta, "", "nothing to show")
    r = p.callFunc("titleJunk", { item: { title: "T", subtitle: 5 }, info: { MediaSources: [{ Id: "s1", MediaStreams: [invalid, { Type: "Video", Width: "1920", Height: "1080" }] }] }, session: { method: invalid } })
    t_eq(r.meta, "5 · 1080p", "odd field types tolerated")
    r = p.callFunc("titleJunk", { item: { title: "T" }, info: "not json", session: "x" })
    t_eq(r.title, "T", "details not an object")
    t_eq(r.meta, "", "nothing from them")
end sub

sub t_pl_transition()
    p = t_pl_page()
    for each scenario in ["options", "cancel", "zero", "expire", "visible", "play", "sleep", "disabled", "missing", "still"]
        r = p.callFunc("transition", { scenario: scenario, next: t_pl_episode("e3", "Salt", 3) })
        eligible = scenario <> "sleep" and scenario <> "disabled" and scenario <> "zero"
        t_eq(r.due, eligible, scenario + " marker eligibility")
        t_eq(r.fallback, eligible, scenario + " last 30 seconds")
        t_ok(not r.last and not r.covered, "final second and controls suppress the card")
        if scenario = "options"
            t_eq(r.trace, "showMenu", "star reaches the menu once")
            t_ok(r.waiting, "temporary hide retains time despite a queued tick")
        else if scenario = "cancel"
            t_ok(r.fresh, "credits Back allows a fresh end timer")
            t_eq(r.trace, "close", "Back cancels end even with late tick")
        else if scenario = "sleep"
            t_eq(r.trace, "sleep", "episode sleep wins")
        else if scenario = "disabled" or scenario = "missing"
            t_eq(r.trace, "close", "no autoplay")
        else if scenario = "still"
            t_eq(r.trace, "still", "automatic expiry checks still watching")
        else
            t_eq(r.trace, "playNext", scenario + " advances once including late tick")
        end if
    end for
end sub
