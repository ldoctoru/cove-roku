// (review19 PR6) The details and person pages in the monochrome look, run on the deployed components
// (build/staging) through the component harness with real SceneGraph nodes (tests/brs/details-look.brs and its
// test pages): stops and keys, the choice lists, the logo, long text, stale answers, the rows, the resume line and
// the cards. (fix round) The season bar's control kept by id, stale list events and choices, another title loaded
// on the page, and the page's cue while the summoned top bar has the remote (Details and Person). (round 3) Up into the
// header brings it back with one cue; the title's ⋯ More menu across seasons and replaced menus. Plus the XML / .bs pairing, the markup that makes one focus cue, and the licence rule (option A: the
// look reimplemented from the build plan and the mockup, no ported code, no "silo" name).
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { runSceneHarness } = require("./component-harness");

const root = path.resolve(__dirname, "../..");
const read = (p) => fs.readFileSync(path.join(root, p), "utf8");
const noComments = (x) => x.replace(/<!--[\s\S]*?-->/g, "");
const details = "components/details/DetailsScreen.brs";

test("details page: keys, choice lists, logo, long text, stale answers, rows, resume line, cards", async (t) => {
    const r = await runSceneHarness(t, {
        main: "details-look.brs",
        nodes: ["components/details/DetailsMenu", "components/details/DetailsCard", "components/ui/UiCard",
            "components/details/AboutPanel", "components/details/TextPanel", "components/ui/UiPill", "components/ui/UiSegTabs"],
        // (the device's text widths: half the font size a character)
        measure: (text, size) => Math.round(String(text).length * size * 0.5),
        components: [
            {
                name: "DetailsKeysPage", stub: "details-keys-page.brs",
                iface: '<field id="stale" type="boolean" /><field id="shellDown" type="boolean" alwaysNotify="true" onChange="onShellDown" />'
                    + '<function name="setup" /><function name="press" /><function name="openList" /><function name="pickerInfo" /><function name="choose" /><function name="bump" /><function name="shell" />'
                    + '<function name="pickerNode" /><function name="lateEvent" />'
                    + '<function name="openMore" /><function name="menuInfo" /><function name="chooseMenu" /><function name="lateMenu" />',
                parts: [{ component: details, names: ["onKeyEvent", "stopsHave", "goStop", "openPicker", "pickerAnchor", "onPicked", "onPickerCancelled", "closePicker", "moreAnchor", "onShellDown", "onFocusChanged",
                    "isPickerEvent", "onPickerCancelEvent", "pickerChoiceFits",
                    // (round 3) the title's ⋯ More menu
                    "openMenu", "closeMenu", "leaveMenu", "onMenuChosen", "onMenuCancelled", "useMore"], optional: ["isMenuEvent"] }],
            },
            {
                // (fix round) the season bar's control kept by id across redraws
                name: "DetailsSeasonPage", stub: "details-season-page.brs",
                iface: '<field id="server" type="assocarray" /><function name="seasonReply" /><field id="seasonId" type="string" /><function name="lateSeason" /><function name="episodes" /><function name="redraw" /><function name="press" /><function name="bar" />',
                parts: [{ component: details, names: ["validSeasons", "onResponse", "onSeasons", "defaultSeasonIndex", "rowAnswered", "onKeyEvent", "onEpisodes", "episodesAnswerWanted", "onSeasonTimer", "cancelSeasonMove", "drawSeasonBar", "onSeasonCounts", "selectSeason", "clearEpisodes", "loadEpisodes", "measureTabs", "seasonNameOf", "unwatchedIn", "canFilterWatched", "seasonName", "onNextUp", "applyNextSeason", "listOf", "seasonIndexOf", "seasonBarKey", "useBar", "useSeasonMenu"] }],
            },
            {
                // (fix round) the page's cue while the summoned top bar has the remote (a real focus move)
                name: "DetailsCuePage", stub: "details-cue-page.brs",
                iface: '<field id="stale" type="boolean" /><field id="shellDown" type="boolean" alwaysNotify="true" onChange="onShellDown" />'
                    + '<function name="setup" /><function name="press" /><function name="cues" />',
                parts: [{ component: details, names: ["onKeyEvent", "stopsHave", "goStop", "onFocusChanged", "onShellDown", "drawButtons", "buildButtonNodes", "drawOverviewFocus", "enterButtons", "enterOverview", "focusPlayButton",
                    // (round 3) the stops below the buttons, the header's fade and About's
                    "enterMedia", "enterSeason", "enterRows", "enterAbout", "animate", "hideAbout", "fadeAbout"] }],
            },
            {
                name: "PersonCuePage", stubSources: ["Toasts.brs"], stub: "person-cue-page.brs",
                iface: '<field id="person" type="assocarray" /><field id="released" type="boolean" /><field id="server" type="assocarray" /><function name="personReply" /><field id="stale" type="boolean" /><field id="action" type="assocarray" alwaysNotify="true" />'
                    + '<function name="credits" /><function name="addRows" /><function name="press" /><function name="heart" /><function name="bio" /><function name="bioPanel" />',
                parts: [{ component: "components/person/PersonScreen.brs", names: ["onResponse", "toggleFavourite", "onFavourite", "onKeyEvent", "onFocusChanged", "drawFav", "enterHead", "leaveHead", "focusedCard", "buildRows", "leaveAutoHead", "onSelected", "drawBio", "drawBioFocus", "enterBio", "leaveBio", "openBio", "onBioClosed"] }],
            },
            {
                name: "DetailsLogoPage", stub: "details-logo-page.brs",
                iface: '<function name="logo" /><function name="clear" /><function name="deliver" /><function name="deliverOld" /><function name="probe" /><function name="overview" />',
                parts: [{ component: details, names: ["applyLogo", "clearLogo", "onLogoLoaded", "swapLogo", "showLogo", "wrapOverview", "placeMore"] }],
            },
            {
                // (v1.22.0 summaries) the full text from MORE, an episode's summary from its Options list
                name: "DetailsSummaryPage", stub: "details-summary-page.brs",
                iface: '<function name="setPage" /><function name="setEpisodes" /><function name="openMore" /><function name="options" /><function name="readSummary" /><function name="close" />',
                parts: [{ component: details, names: ["openFullText", "onTextClosed", "openEpisodeSummary", "onEpisodeSummaryClosed", "episodeMenu"] }],
            },
            {
                name: "DetailsReplyPage", stub: "details-reply-page.brs",
                iface: '<field id="server" type="assocarray" /><field id="openItem" type="assocarray" alwaysNotify="true" /><field id="released" type="boolean" />'
                    + '<field id="itemId" type="string" /><field id="preview" type="assocarray" />'
                    + '<function name="answer" /><function name="setPage" /><function name="release" /><function name="lists" /><function name="build" /><function name="focusAt" /><function name="ref" /><function name="choose" /><function name="playOn" /><function name="buttons" />'
                    + '<function name="episodeFocus" /><function name="openTitle" /><function name="panelFit" /><function name="mediaFit" /><function name="dress" /><function name="snap" />',
                parts: [{
                    component: details,
                    names: ["validSeasons", "onResponse", "listOf", "episodesAnswerWanted", "onReleased", "dropPending", "buildRowsContent", "appendEpisodeNodes", "cardRef", "addRowSpec", "newRow", "shownEpisodes", "canFilterWatched",
                        "onRowSelected", "playKey", "episodeOpenAction", "buildButtons", "playTarget", "seriesTarget", "boxTarget", "targetPending", "showProgress",
                        // (fix round) another title on the page
                        "load", "get", "beginItem", "clearHeader", "askAccount", "clearLogo", "layoutHeader", "setCredit", "drawInfoRow", "infoLabel", "criticIcon", "drawOverviewSkeleton", "skeletonColor",
                        "buildButtonNodes", "buildMediaRow", "mediaValue", "setSummary", "updateSeriesSummary", "defaultSubPick", "buttonSpeech", "effectiveAudio", "openTrackList", "openQualityList", "openVersionList", "mediaParts", "mediaPill", "paintMedia", "drawMediaSkeleton", "drawButtonSkeleton", "closeListName"],
                }],
            },
        ],
    });
    assert.equal(r.cases, 29);
    assert.ok(r.checks >= 600, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

test("details and person components: XML / .bs pairs named as their files", () => {
    for (const dir of ["src/components/details", "src/components/person"]) {
        const files = fs.readdirSync(path.join(root, dir));
        const xmls = files.filter((f) => f.endsWith(".xml")).map((f) => f.slice(0, -4)).sort();
        const bss = files.filter((f) => f.endsWith(".bs")).map((f) => f.slice(0, -3)).sort();
        assert.deepEqual(bss, xmls, `${dir}: one .bs per XML`);
        for (const n of xmls) {
            const x = read(`${dir}/${n}.xml`);
            assert.match(x, new RegExp(`<component name="${n}" extends="Group">`), `${n}: component name`);
            assert.match(x, new RegExp(`<script type="text/brightscript" uri="${n}.bs" />`), `${n}: its script`);
        }
    }
    assert.ok(fs.existsSync(path.join(root, "src/source/DetailsLook.bs")), "the pure rules in source/DetailsLook.bs");
});

test("details and person markup: monochrome parts, one focus cue (no list focus feedback)", () => {
    const d = noComments(read("src/components/details/DetailsScreen.xml"));
    const rows = /<RowList id="rows"[^>]*>/.exec(d)[0];
    assert.match(rows, /itemComponentName="DetailsCard"/, "the rows draw DetailsCard");
    assert.match(rows, /drawFocusFeedback="false"/, "the card's own cue is the only one");
    assert.match(d, /<UiSegTabs id="seasonTabs"/, "the season tabs");
    assert.match(d, /<Poster id="logoNext"/, "the spare logo (no flicker)");
    assert.match(d, /<field id="released" type="boolean" onChange="onReleased" \/>/, "MainScene's release reaches the page");
    assert.match(d, /<Group id="art" visible="false" translation="\[100,110\]">/, "the artwork 100 px in");
    assert.doesNotMatch(d, /<Font role=/, "no system fonts: Inter from Theme.monoFont");
    const bs = read("src/components/details/DetailsScreen.bs");
    assert.match(bs, /createChild\("UiPill"\)/, "the buttons are UiPill capsules");
    assert.doesNotMatch(bs, /GlassButton/, "no Glass3D buttons left");
    assert.doesNotMatch(bs, /createObject\("roSGNode", "Picker"\)/, "choice lists in place, not the side Picker");
    const card = noComments(read("src/components/details/DetailsCard.xml"));
    assert.match(card, /<UiCard id="card" visible="false" \/>/, "title cards: the PR2 UiCard");
    const p = noComments(read("src/components/person/PersonScreen.xml"));
    const prow = /<RowList id="rows"[^>]*>/.exec(p)[0];
    assert.match(prow, /itemComponentName="HomeCard"/, "the filmography in the library's cards");
    assert.match(prow, /drawFocusFeedback="false"/);
    assert.match(p, /<UiPill id="favBtn"/, "the heart a UiPill");
    assert.doesNotMatch(p, /<Font role=/, "no system fonts");
    for (const n of ["AboutPanel", "TextPanel"]) {
        assert.doesNotMatch(noComments(read(`src/components/details/${n}.xml`)), /<Font role=/, `${n}: no system fonts`);
        assert.doesNotMatch(read(`src/components/details/${n}.bs`), /SystemFontFile|m\.global\.theme/, `${n}: Inter and the mono tokens`);
    }
    const menu = read("src/components/details/DetailsMenu.xml");
    assert.match(menu, /<field id="look" type="string" \/>/, "the menu's mono look is opt-in (library pages unchanged)");
});

test("the text panel's tagline line sits between the heading and the text, hidden until set", () => {
    const xml = noComments(read("src/components/details/TextPanel.xml"));
    const at = (id) => {
        const m = xml.match(new RegExp(`<(?:Label|Group|Poster|Rectangle) id="${id}"[^>]*?translation="\\[(\\d+),(\\d+)\\]"[^>]*?(?:height="(\\d+)")?[^>]*/?>`));
        assert.ok(m, `${id} placed`);
        return { y: Number(m[2]), tag: m[0] };
    };
    const heading = at("heading"), tagline = at("tagline"), body = at("body");
    const h = (tag) => Number((tag.match(/height="(\d+)"/) || [])[1]);
    assert.ok(tagline.y >= heading.y + 40 && tagline.y < body.y, "under the heading, over the text");
    assert.ok(tagline.y + h(tagline.tag) <= body.y, "ends before the text starts");
    assert.match(tagline.tag, /visible="false"/, "no tagline: no line");
    assert.match(xml, /<field id="tagline" type="string" onChange="onTagline" \/>/);
});

test("details look: option A (reimplemented, no ported code, no trademark)", () => {
    const files = ["src/source/DetailsLook.bs", "src/components/details/DetailsCard.xml", "src/components/details/DetailsCard.bs",
        "src/components/details/DetailsScreen.xml", "src/components/details/DetailsScreen.bs", "src/components/details/DetailsMenu.bs",
        "src/components/person/PersonScreen.xml", "src/components/person/PersonScreen.bs",
        "src/components/details/AboutPanel.xml", "src/components/details/AboutPanel.bs",
        "src/components/details/TextPanel.xml", "src/components/details/TextPanel.bs"];
    for (const f of files) {
        const x = read(f);
        assert.doesNotMatch(x, /silo/i, `${f}: no "silo"`);
        assert.doesNotMatch(x, /AGPL|Adapted from/, `${f}: original code, no ported (AGPL) header`);
    }
    assert.match(read("src/source/DetailsLook.bs"), /Reimplemented from the review19 build plan/, "says where the look comes from");
});

test("Details OK and Play deliver the selected episode or movie to the player", async (t) => {
    const r = await runSceneHarness(t, {
        main: "details-play.brs", nodes: ["components/ui/UiSegTabs"],
        components: [{
            name: "DetailsPlayScene", stub: "details-play-scene.brs",
            iface: '<function name="watch" />',
            parts: [{ component: "components/MainScene.brs", names: ["onPlay", "isTopScreen", "top", "startPlayer", "openPlayer"], optional: ["releasePicBuffers", "setPicGate"] }],
        }, {
            name: "PlayerScreen", stub: "details-play-player.brs",
            parts: [{ component: "components/player/PlayerScreen.brs",
                names: ["requestInfo", "onResponse", "startWhenReady", "onWatchdog"] }],
            iface: '<function name="reply" /><field id="server" type="assocarray" /><field id="item" type="assocarray" />'
                + '<field id="info" type="assocarray" /><field id="done" type="boolean" />',
        }, {
            name: "DetailsPlayPage", stub: "details-play-page.brs",
            iface: '<field id="server" type="assocarray" /><function name="prepare" /><field id="play" type="assocarray" alwaysNotify="true" />',
            parts: [{ component: details, names: ["onKeyEvent", "useButton", "playKey", "playTarget", "seriesTarget",
                "onNextUp", "applyNextSeason", "listOf", "seasonIndexOf", "requestPlay", "buildButtons", "targetPending", "seasonClockMs", "cancelSeasonMove", "seasonBarKey", "stopsHave", "goStop", "enterButtons", "enterSeason"] }],
        }],
    });
    assert.equal(r.cases, 9);
    assert.equal(r.checks, 52);
    t.diagnostic(`${r.checks} checks passed`);
});

test("the header title and episode line sit directly over the fades", () => {
    const xml = noComments(read("src/components/details/DetailsScreen.xml"));
    assert.doesNotMatch(xml, /id="controlBack"/);
    assert.match(xml, /id="title"[^>]*>\s*<Label id="epLine"/);
});
