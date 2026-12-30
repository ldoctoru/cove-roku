// (review19 PR7) The player overlay in the monochrome look, run on the deployed components (build/staging) through
// the component harness: a test page made of the deployed PlayerScreen.xml groups (osd, action, Up Next, still) and
// the deployed PlayerScreen subs (tests/brs/player-look.brs and player-look-page.brs), with the real UiPill,
// SubtitlePanel and Picker. Golden keys (every key path unchanged), one focus cue on the row, the title block, the
// scrubber, the Up Next card (episode vs collection / Shuffle, replaced, missing still), "Are you still watching?",
// the subtitle panel and the Audio picker. Plus the XML / .bs pairing and the licence rule (option A: the look
// reimplemented from the build plan and the mockup, no ported code, no upstream name).
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { runSceneHarness } = require("./component-harness");

const root = path.resolve(__dirname, "../..");
const read = (p) => fs.readFileSync(path.join(root, p), "utf8");
const player = "components/player/PlayerScreen.brs";

// The element <Group id="<id>" ...> ... </Group> of a deployed XML file, nested Groups included
function groupXml(xml, id) {
    const start = xml.indexOf(`<Group id="${id}"`);
    assert.ok(start >= 0, `no <Group id="${id}"> in the deployed PlayerScreen.xml`);
    const re = /<(\/?)Group\b[^>]*?(\/?)>/g;
    re.lastIndex = start;
    let depth = 0;
    for (let m = re.exec(xml); m; m = re.exec(xml)) {
        if (m[1]) depth--;
        else if (!m[2]) depth++;
        if (depth === 0) return xml.slice(start, re.lastIndex);
    }
    throw new Error(`unclosed <Group id="${id}">`);
}

test("player overlay: golden keys, one cue, title, scrubber, Up Next, still watching, panels", async (t) => {
    const xml = read("build/staging/components/player/PlayerScreen.xml");
    const children = ["osd", "action", "upNext", "still"].map((id) => groupXml(xml, id)).join("\n");
    const r = await runSceneHarness(t, {
        main: "player-look.brs",
        nodes: ["components/ui/UiPill", "components/player/SubtitlePanel", "components/common/Picker", "components/player/PlaybackInfoOverlay"],
        components: [
            {
                name: "PlayerLookPage", stub: "player-look-page.brs", children,
                iface: '<field id="item" type="assocarray" /><field id="server" type="assocarray" />'
                    + '<function name="setup" /><function name="press" /><function name="overlay" /><function name="title" />'
                    + '<function name="titleBox" /><function name="bar" /><function name="transition" /><function name="card" /><function name="cardKey" /><function name="tick" /><function name="still" />'
                    + '<function name="teardown" /><function name="titleJunk" />'
                    + '<function name="cardStill" /><function name="stillDone" /><function name="stillTeardown" />',
                parts: [{
                    component: player,
                    names: [
                        // the keys and the focus (unchanged)
                        "onKeyEvent", "setArea", "areaSize", "playIndex", "centerIds", "hasEpisodes", "rowReturnIndex", "showOsd",
                        "creditsCardKey", "stillKey", "dismissCreditsCard", "pauseCreditsCard", "onFinished",
                        "onCountdown", "autoPlayNext", "nextIsEpisodeItem", "creditsCardDue", "isEpisodeNow",
                        // the row
                        "buildTools", "buildRow", "roundButton", "drawControls", "controlGlyph", "drawCaption", "toolIcon",
                        "toolCaption", "captionWithValue", "effectiveAudio", "chapterEntries",
                        // the title block and the scrubber
                        "drawTitleMeta", "titleMetaParts", "sizeTitleBlock", "updateBar", "drawChapterTicks",
                        // Up Next and still watching
                        "setUpNextText", "collectionNext", "showUpNextStill", "placeUpNextCard", "drawUpNextCard", "drawEpisodeCard",
                        "paintCardButton", "paintFlat", "drawStill", "stillLabels", "seriesKey",
                        // (ownership) the card's stills let go with their owner; (round 1) one Poster per card owner
                        "releaseCardStills", "ownCardStill", "sizeCardStill", "onCardStill",
                    ],
                }],
            },
            { name: "PlayerLookScene", extends: "Scene", stub: "player-look-scene.brs" },
            // (the interpreter has no LabelList: a stand-in with the fields the real Picker sets, as instant-resume)
            {
                name: "LabelList", stub: "labellist-stub.brs",
                iface: ["itemSelected:integer", "itemFocused:integer", "jumpToItem:integer", "numRows:integer", "itemSize:array", "itemSpacing:array",
                    "content:node", "font:node", "focusedFont:node", "focusBitmapUri:string", "color:string", "focusedColor:string"]
                    .map((f) => `<field id="${f.split(":")[0]}" type="${f.split(":")[1]}" />`).join(""),
            },
        ],
    });
    assert.equal(r.cases, 23);
    assert.ok(r.checks >= 175, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (PLAYER-006) Both Subtitles menus (the player's, the details page's) are given the wording for a picture subtitle
test("subtitles menus: a picture subtitle says it converts the video", () => {
    const menu = read(`build/staging/${player}`).match(/^sub openSubsMenu\(\)\n[\s\S]*?^end sub/m);
    assert.ok(menu, "the deployed openSubsMenu");
    assert.match(menu[0], /PlayerLook_trackText\(s, "Converts video"\)/);
    assert.match(menu[0], /Tracks_convertHint\(m\.tracks, s\)/);
    assert.match(read("build/staging/components/details/DetailsScreen.brs"), /label: Tracks_subMenuLabel\(m\.tracks, s\)/);
});

// (review19 PR7) Late seek-thumbnail answers through the real response observer: an earlier load of the same title,
// another title, after Back / a Home reset; rapid scrubs and hiding (tests/brs/player-thumb.brs)
test("player overlay: late thumbnail answers and the preview's picture", async (t) => {
    const xml = read("build/staging/components/player/PlayerScreen.xml");
    const r = await runSceneHarness(t, {
        main: "player-thumb.brs",
        components: [
            {
                name: "PlayerThumbPage", stub: "player-thumb-page.brs", children: groupXml(xml, "osd"),
                iface: '<field id="item" type="assocarray" /><field id="server" type="assocarray" />'
                    + '<function name="load" /><function name="deliver" /><function name="state" /><function name="leave" /><function name="seek" />'
                    + '<function name="newTitle" /><function name="stream" /><function name="blockFrame" /><function name="cachedFrames" />'
                    + '<function name="longBif" /><function name="framesOnDisk" />',
                parts: [{
                    component: player,
                    names: ["loadThumbs", "onResponse", "onBif", "clearThumbFiles", "showPreview", "releasePreview",
                        // (round 1) the stream answer's thumbnail part: same title, another media source
                        "thumbsForStream", "startDeferredThumbs"],
                }],
            },
            // (a stand-in ApiTask: the fields only; the test sets response, as the task does when the server answers)
            {
                name: "ApiTask", stub: "player-look-scene.brs",
                iface: '<field id="request" type="assocarray" /><field id="response" type="assocarray" /><field id="discard" type="boolean" /><field id="control" type="string" />',
            },
        ],
    });
    assert.equal(r.cases, 11);
    assert.ok(r.checks >= 47, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (review19 PR7 round 1) The scrubber's buffer from the Video node's downloadedSegment through the real observer (a
// stand-in Video node whose field set fires it): units, failed / audio / incomplete segments, seeks and stream
// replacement (HLS to Direct Play) with late segments, streamingSegment left to the subtitle diagnostics
test("player overlay: the buffer follows downloaded segments of the stream and position in use", async (t) => {
    const xml = read("build/staging/components/player/PlayerScreen.xml");
    const r = await runSceneHarness(t, {
        main: "player-buffer.brs",
        components: [{
            name: "PlayerBufferPage", stub: "player-buffer-page.brs", children: groupXml(xml, "osd"),
            iface: '<field id="item" type="assocarray" /><field id="server" type="assocarray" /><function name="feed" />',
            parts: [{
                component: player,
                names: ["watchBuffer", "onDownloadedSeg", "ownBuffer", "noteJump", "resetSubSync", "onStreamSeg", "videoNodeObject",
                    "updateBar", "drawChapterTicks", "chapterEntries"],
            }],
        }],
    });
    assert.equal(r.cases, 6);
    assert.ok(r.checks >= 27, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (review19 PR7 round 1) Chapter-bearing replies (the item's details) belong to the visit that asked: A, B, A again;
// Cinema Mode's details asked before the intros; teardown. The real begin runs from the item field's onChange.
test("player overlay: item details replies belong to their visit", async (t) => {
    const r = await runSceneHarness(t, {
        main: "player-visit.brs",
        components: [
            {
                name: "PlayerVisitPage", stub: "player-visit-page.brs",
                iface: '<field id="item" type="assocarray" onChange="begin" /><field id="server" type="assocarray" /><field id="info" type="assocarray" />'
                    + '<function name="askEpisodes" /><function name="visit" /><function name="toFilm" /><function name="answer" /><function name="seen" /><function name="leave" />',
                parts: [{
                    component: player,
                    names: ["requestEpisodes", "useEpisodes", "begin", "requestInfo", "askIntros", "get", "onResponse", "startWhenReady", "takePreInfo", "onIntrosAnswer", "discardPending"],
                }],
            },
            {
                name: "ApiTask", stub: "player-look-scene.brs",
                iface: '<field id="request" type="assocarray" /><field id="response" type="assocarray" /><field id="discard" type="boolean" /><field id="control" type="string" />',
            },
        ],
    });
    assert.equal(r.cases, 6);
    assert.ok(r.checks >= 12, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (round 1) Who owns the buffer and the thumbnails: every new stream and every jump; the media source actually sent;
// the visit generation on the item's details. The subtitle diagnostics on streamingSegment are as before PR7.
test("player overlay: buffer, thumbnail and details owners are wired in the player", () => {
    const bs = read("src/components/player/PlayerScreen.bs");
    const body = (name) => bs.match(new RegExp(`^(sub|function) ${name}\\(.*?^end \\1`, "ms"))[0];
    assert.match(body("init"), /^\s+watchBuffer\(\)$/m, "init observes downloadedSegment");
    assert.match(body("watchBuffer"), /observeField\("downloadedSegment", "onDownloadedSeg"\)/);
    assert.match(body("resetState"), /ownBuffer\(0(\.0)?, false\)/, "a new title: no buffer");
    assert.match(body("start"), /ownBuffer\(startSeconds, false\)/, "a stream asked for: the old one's buffer goes");
    assert.match(body("onStream"), /ownBuffer\(m\.startAt, PlayerLook\.segmented\(Util\.toText\(s\.streamFormat\)\)\)/, "the new stream owns it");
    assert.match(body("noteJump"), /m\.bufEnd = -1\.0\s+m\.bufFrom = t\n/, "a jump restarts it (for the stream in use)");
    assert.ok(!/bufLive/.test(body("noteJump")), "a jump keeps the stream's own segmented / not");
    assert.ok(!/bufEnd|PlayerLook/.test(body("onStreamSeg")), "streamingSegment draws nothing");
    assert.match(body("onStream"), /^\s+thumbsForStream\(s\)$/m, "the stream's media source decides the thumbnails");
    assert.match(body("resetState"), /m\.thumbSource = ""/);
    assert.match(body("begin"), /m\.visitGen = m\.visitGen \+ 1/, "every visit its own generation");
    assert.match(body("requestInfo"), /gen: m\.visitGen/, "the details request carries it");
    assert.match(body("onIntrosAnswer"), /m\.preInfoGen = m\.visitGen/, "Cinema Mode: the film's visit");
});

// The card's stills go with their owner: a new title (resetState) and Back / a Home reset (close) both let them go;
// the title block is the only drawing added to the stream / details callbacks
test("player overlay: owners release the card stills; callbacks only add the title block", () => {
    const bs = read("src/components/player/PlayerScreen.bs");
    const body = (name) => bs.match(new RegExp(`^(sub|function) ${name}\\(.*?^end \\1`, "ms"))[0];
    for (const owner of ["resetState", "close"]) assert.ok(/releaseCardStills\(\)/.test(body(owner)), `${owner} lets the stills go`);
    for (const cb of ["onStream", "onInfo", "onMethodInfo"]) assert.equal((body(cb).match(/drawTitleMeta\(\)/g) || []).length, 1, cb);
});

// (v1.22.0) The short plot summary: its label lives in the osd group (shown and hidden with the controls, paused
// included), Playback Info sizes it with the title block, the item fetch that already runs asks for the Overview
test("player overlay: the summary lives in the osd and rides the existing item fetch", () => {
    const xml = read("src/components/player/PlayerScreen.xml");
    assert.ok(groupXml(xml, "osd").includes('id="summary"'), "the summary label is in the osd group");
    const label = (id) => {
        const el = xml.match(new RegExp(`<Label id="${id}"[^>]*>`))[0];
        const num = (re) => Number(el.match(re)[1]);
        return { x: num(/translation="\[(\d+),\d+\]"/), y: num(/translation="\[\d+,(\d+)\]"/), h: num(/height="(\d+)"/) };
    };
    assert.equal(label("summary").x, label("meta").x, "same left edge as the meta line");
    assert.ok(label("summary").y >= label("meta").y + label("meta").h, "under the meta line, no overlap");
    assert.ok(label("summary").y + label("summary").h <= 260, "inside the top scrim, far above the bottom controls (from y 760)");
    const bs = read("src/components/player/PlayerScreen.bs");
    const body = (name) => bs.match(new RegExp(`^(sub|function) ${name}\\(.*?^end \\1`, "ms"))[0];
    assert.match(body("requestInfo"), /\?Fields=Overview,MediaSources,MediaStreams,Chapters,Trickplay"/, "the existing request asks for it");
    assert.match(body("togglePlaybackInfo"), /^\s+sizeTitleBlock\(\)$/m, "Playback Info sizes the title block");
    assert.equal((body("togglePlaybackInfo").match(/sizeTitleBlock\(\)/g) || []).length, 2, "on and off");
    assert.match(body("drawTitleMeta"), /"summary"/, "drawn with the title block");
});

// Every node the player's code looks up by a literal id on m.top is in its own XML (the overlay restyle moved and renamed
// nodes): PlayerScreen, SubtitlePanel and Picker
test("player overlay: every findNode id is in the component's XML", () => {
    for (const c of ["components/player/PlayerScreen", "components/player/SubtitlePanel", "components/common/Picker"]) {
        const bs = read(`src/${c}.bs`);
        const ids = new Set([...read(`src/${c}.xml`).matchAll(/\bid="([^"]+)"/g)].map((m) => m[1]));
        const used = [...new Set([...bs.matchAll(/m\.top\.findNode\("([^"]+)"\)/g)].map((m) => m[1]))];
        const missing = used.filter((id) => !ids.has(id));
        assert.deepEqual(missing, [], `${c}: findNode ids without a node`);
    }
    // the list of ids the panel loop in init paints in the page colour
    const init = read("src/components/player/PlayerScreen.bs").match(/^sub init\(\)[\s\S]*?^end sub/m)[0];
    assert.ok(!/"stillPanel"/.test(init), "the still-watching panel keeps its own (monochrome) colour");
    // the episode card and its legacy twin both live under upNext, so every Up Next key / focus path is unchanged
    const xml = read("src/components/player/PlayerScreen.xml");
    const upNext = groupXml(xml, "upNext");
    assert.ok(upNext.includes('id="upNextLegacy"') && upNext.includes('id="upNextCard"'), "both cards under upNext");
    assert.ok(!/<Label[^>]*\bid="episode"/.test(xml), "the old bottom episode line is gone (now the meta line)");
});

// Option A: reimplemented from the plan and the mockup; no upstream name and no adapted-from header in the files
// this stage adds or rewrites (the repository-wide gate is tests/scripts/licence-gate.test.js)
test("player overlay: licence rule for the files of this stage", () => {
    const files = ["src/source/PlayerLook.bs", "src/components/player/PlayerScreen.bs", "src/components/player/PlayerScreen.xml",
        "src/components/player/SubtitlePanel.bs", "src/components/player/SubtitlePanel.xml",
        "src/components/common/Picker.bs", "src/components/common/Picker.xml"];
    for (const f of files) {
        const text = read(f);
        assert.ok(!/silo/i.test(text), `${f}: no upstream name`);
        assert.ok(!/Adapted from/i.test(text), `${f}: option A, nothing ported`);
    }
});

test("episode countdown speaks on entry and focus changes only", () => {
    const src = read("src/components/player/PlayerScreen.bs");
    const body = name => src.split("sub " + name + "(")[1].split("end sub")[0];
    for (const name of ["onCountdown", "drawEpisodeCard", "drawUpNextCard"]) {
        assert.doesNotMatch(body(name), /Speak\.say/i);
    }
    assert.match(body("onFinished"), /Back to stop/);
    assert.match(body("showCreditsCard"), /cardWarning/);
    assert.match(read("src/components/player/PlayerScreen.xml"), /Autoplay may still start at the end/);
});
