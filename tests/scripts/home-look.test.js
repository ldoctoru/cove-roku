// (review19 PR4) Home in the monochrome tvOS look, run on the deployed components (build/staging) through the
// component harness with real SceneGraph nodes: the row cards (HomeCard around the PR2 UiCard), the rows' sizes
// and the hero (the PR2 UiHero), and what OK and Play do on Home (OK opens the details page, never plays; Play
// plays; the hero's Resume / Play pill plays). Other screens keep PosterItem.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { runHarness, runSceneHarness } = require("./component-harness");

const root = path.resolve(__dirname, "../..");
const read = (p) => fs.readFileSync(path.join(root, p), "utf8");
const ui = ["UiCard", "UiHero", "UiPill"].map((n) => `components/ui/${n}`);

test("home cards: content node to the monochrome card, focus, See All, live change", async (t) => {
    const r = await runHarness(t, { component: "components/ui/UiCard.brs", names: [], stub: "home-look-card.brs", nodes: ["components/home/HomeCard", "components/home/HomeRowCard", ...ui] });
    assert.equal(r.cases, 13);
    assert.ok(r.checks >= 120, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

test("home rows: tile sizes, the first row fully visible under the hero, the hero under the bar", async (t) => {
    const r = await runHarness(t, { component: "components/home/HomeScreen.brs", names: ["sizeRows", "placeRows"], stub: "home-look-rows.brs" });
    assert.equal(r.cases, 6);
    assert.ok(r.checks >= 38, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (round 1) The deployed load path in its own component with the real ErrorPanel and a stand-in HomeTask
test("home load: no focusable rows while loading; empty and failed loads reach the panel; Try Again restores focus", async (t) => {
    const home = "components/home/HomeScreen.brs";
    const r = await runSceneHarness(t, {
        main: "home-load.brs",
        nodes: ["components/common/ErrorPanel"],
        components: [
            {
                name: "HomeTask", stub: "home-load-task.brs",
                iface: ["server:assocarray", "timing:boolean", "bannerSource:string", "becauseAge:integer", "becausePlayedId:string", "content:node",
                    "rowsAdded:integer", "error:string", "authFailed:boolean", "heroItems:node", "libraries:array", "shownRows:array", "partial:boolean",
                    "control:string", "state:string"].map((f) => `<field id="${f.split(":")[0]}" type="${f.split(":")[1]}" />`).join(""),
            },
            {
                name: "HomeLoadTestScreen", stub: "home-load-screen.brs",
                iface: '<field id="server" type="assocarray" onChange="load" /><field id="action" type="assocarray" alwaysNotify="true" /><field id="released" type="boolean" /><field id="barActive" type="boolean" onChange="onBarActive" /><field id="suspended" type="boolean" onChange="onSuspended" /><field id="resetHome" type="boolean" alwaysNotify="true" onChange="onResetHome" /><function name="currentTask" /><function name="probe" />',
                parts: [{ component: home, names: ["load", "showError", "hideError", "onErrorChosen", "onContent", "onError", "signalReady", "sizeRows", "placeRows",
                    "onHeroItems", "onResetHome", "onSuspended", "onBarActive", "stopSessionsPush", "buildHeroes", "rowHeroes", "applyHeroes", "enterHero", "enterRows", "goTop", "focusedItem", "isFolderKind", "isUpcomingCard", "becauseRowsOf",
                    "rowIdsOf", "bannerNowSecs"], optional: ["returnHeroLogo", "markUsableRow"] }],
            },
        ],
    });
    assert.equal(r.cases, 6);
    assert.ok(r.checks >= 55, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

test("home rows: the RowList in the monochrome look (80 px in, to the screen's right edge, one focus cue, Inter row titles)", () => {
    const x = read("src/components/home/HomeScreen.xml");
    const rows = /<RowList id="rows"[^>]*>/.exec(x)[0];
    const [, x0] = /translation="\[(\d+),/.exec(rows);
    const [, w] = /itemSize="\[(\d+),/.exec(rows);
    assert.equal(Number(x0) + 20, 80, "the first card 80 px in, after the tile's half gap");
    assert.equal(Number(x0) + Number(w), 1920, "the rows run to the screen's right edge");
    // the whole cards across (paging, HomeLook.spanOf, the picture buffer) are those of the 1728 px rows
    for (const [tile, span] of [[400, 4], [216, 8], [192, 9]]) {
        assert.equal(Math.floor(w / tile), span, `${tile} px tiles`);
        assert.equal(Math.floor(1728 / tile), span, `${tile} px tiles before`);
    }
    assert.match(rows, /rowLabelOffset="\[\[20,0\]\]"/, "row titles in line with the first card");
    assert.match(rows, /drawFocusFeedback="false"/, "the card's lift is the only focus cue");
    assert.match(rows, /rowItemSpacing="\[\[0,0\]\]"/, "the 40 px gap is inside the tiles");
    assert.match(read("src/components/home/HomeScreen.bs"), /rowLabelFont = Theme\.monoFont\("semibold", mono\.type\.rowTitle\)/);
});

test("home hero: UiHero with eyebrow, title, meta, Resume pill, + / check, dots; lit only with the remote", async (t) => {
    const r = await runHarness(t, {
        component: "components/home/HomeScreen.brs", names: ["showHero", "paintButtons", "placeRows", "clockText", "showHeroLogo", "retireHeroLogo", "queueBannerArt", "updateMarquee", "onHeroTimer", "startHeroTimer", "returnHeroLogo", "onBackdropTimer"],
        stub: "home-look-hero.brs", nodes: ui, noHostObserve: true, measure: (text, size) => text.length * size * 0.55,
    });
    assert.equal(r.cases, 7);
    assert.ok(r.checks >= 30, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

test("home hero: the old Glass hero is gone (no fixed logo Poster, GlassButtons or own dots)", () => {
    const x = read("src/components/home/HomeScreen.xml");
    assert.match(x, /<Group id="hero"[^>]*>\s*<UiHero id="heroView" \/>/);
    for (const id of ["heroLogo", "heroTitle", "btnPlay", "btnFav", "btnInfo", "dots", "chip"]) assert.doesNotMatch(x, new RegExp(`id="${id}"`), id);
});

// The hero's logo in its own component (HomeLogoTestScreen) on a real UiHero: the deployed HomeScreen
// hero subs and, when the build has them, the logo's own (so a build without them fails on behaviour)
const logoScreen = [{
    name: "HomeLogoTestScreen", stub: "home-logo-screen.brs",
    iface: ["setup", "setupRow", "rotate", "reapply", "replace", "toRows", "toHero", "focusCard", "upAnimated", "rowTiles", "slideAt", "slideEnd", "heroNode",
        "infoLogoNode", "logoCount", "deliver", "emptyBanner", "probe"].map((f) => `<function name="${f}" />`).join(""),
    parts: [{
        component: "components/home/HomeScreen.brs",
        names: ["showHero", "applyHeroes", "paintButtons", "placeRows", "clockText", "onHeroTimer", "enterHero", "enterRows", "goTop", "animateTo",
            "onItemFocused", "focusedItem", "isSeeAllCard"],
        optional: ["showHeroLogo", "retireHeroLogo", "onHeroLogoStatus", "retargetSlide", "showInfoTitle", "lendHeroLogo", "returnHeroLogo", "touchPicBuffer"],
    }],
}];

test("home hero logo: text while loading, fitted 800 x 92 above the meta line, text fallback, rotation, stale loads, rows focus, mid-slide landing, short-logo cue, the logo above the rows on the banner's card", async (t) => {
    // (the device wraps the long overview onto its 3 lines, 108 px; the interpreter measures no text)
    const measure = (text) => (text.startsWith("Three lines") ? { width: 2460, height: 108 } : 0);
    const r = await runSceneHarness(t, { main: "home-logo.brs", nodes: ui, components: logoScreen, measure });
    assert.equal(r.cases, 13);
    assert.ok(r.checks >= 260, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

test("home hero logo: expanded and lowered show the one loaded Poster (no reload, no blank title); delayed, failed, stale, emptied banner and no logo keep the text title", async (t) => {
    const r = await runSceneHarness(t, { main: "home-logo-reuse.brs", nodes: ui, components: logoScreen });
    assert.equal(r.cases, 8);
    assert.ok(r.checks >= 120, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

test("home hero logo: queued events of a retired load (same URI) reach the callback and change nothing", async (t) => {
    const r = await runSceneHarness(t, { main: "home-logo-stale.brs", nodes: ui, components: logoScreen });
    assert.equal(r.cases, 2);
    assert.ok(r.checks >= 13, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

test("home OK: every card and the hero's info open the details page; the Play key and the hero pill play", async (t) => {
    const r = await runHarness(t, {
        component: "components/home/HomeScreen.brs",
        names: ["onItemSelected", "openAction", "focusedItem", "isSeeAllCard", "isUpcomingCard", "onKeyEvent", "useButton"],
        stub: "home-look-ok.brs",
    });
    assert.equal(r.cases, 11);
    assert.ok(r.checks >= 40, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

test("home cards: Home's rows use HomeRowCard, a library's Recommended shelves HomeCard; the grids LibraryCard and BrowseCard; the rest PosterItem", () => {
    assert.match(read("src/components/home/HomeScreen.xml"), /<RowList id="rows"[^>]*itemComponentName="HomeRowCard"/);
    // (review19 PR5) a library's Recommended shelves are rows of Home's cards; its grid draws LibraryCard, See All's BrowseCard
    assert.match(read("src/components/library/LibraryScreen.xml"), /<RowList id="shelves"[^>]*itemComponentName="HomeCard"/);
    assert.match(read("src/components/library/LibraryScreen.xml"), /<MarkupGrid id="grid"[^>]*itemComponentName="LibraryCard"/);
    assert.match(read("src/components/seeall/SeeAllScreen.xml"), /<MarkupGrid id="grid"[^>]*itemComponentName="BrowseCard"/);
    for (const f of ["src/components/search/SearchScreen.xml", "src/components/favorites/FavoritesScreen.xml"]) {
        assert.doesNotMatch(read(f), /HomeCard|BrowseCard/, `${f} unchanged`);
    }
});

test("home hero: Play first, pause rotation and act on the displayed title", async (t) => {
    const r = await runHarness(t, {
        parts: [{ component: "components/home/HomeScreen.brs", names: ["enterHero", "onHeroTimer", "onKeyEvent", "useButton", "paintButtons", "onItemChosen"], optional: ["returnHeroLogo"] }],
        stub: "home-look-title.brs", nodes: ui,
    });
    assert.equal(r.cases, 8);
    assert.ok(r.checks >= 45, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (round 1) The device's text widths for the Inter weights (px a character = size x factor): the interpreter
// measures nothing, so only this boundary is supplied; a wrong font (the 24 px title's) measures wider
const interWidth = (text, size, uri) => {
    const factor = [["Regular", 0.5], ["Medium", 0.54], ["SemiBold", 0.57], ["Bold", 0.6]].find(([w]) => uri.includes(`Inter-${w}.`));
    return Math.ceil([...text].length * (size || 20) * (factor ? factor[1] : 0.55));
};

test("home cards: Under Picture keeps S:E and the time left on a long resumed episode (HomeTask to HomeCard)", async (t) => {
    const r = await runHarness(t, {
        component: "components/tasks/HomeTask.brs", names: ["addRow", "homeCardsUnder", "markTextUnder"],
        stub: "home-look-subline.brs", nodes: ["components/home/HomeCard", "components/home/HomeRowCard", ...ui], measure: interWidth,
    });
    assert.equal(r.cases, 3);
    assert.ok(r.checks >= 16, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

test("home cards: Card Text On Picture puts the wide cards' caption on the art; Under Picture unchanged", async (t) => {
    const r = await runHarness(t, {
        parts: [
            { component: "components/tasks/HomeTask.brs", names: ["addRow", "homeCardsUnder", "markTextUnder"] },
            { component: "components/home/HomeScreen.brs", names: ["sizeRows", "placeRows"] },
        ],
        stub: "home-look-textlayout.brs", nodes: ["components/home/HomeCard", "components/home/HomeRowCard", ...ui],
    });
    assert.equal(r.cases, 9);
    assert.ok(r.checks >= 60, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

test("Home loads original title art on every graphics platform without a white mask", () => {
    const home = read("src/components/home/HomeScreen.bs");
    const hero = read("src/components/ui/UiHero.bs");
    assert.doesNotMatch(hero, /MaskGroup|logo\.blendColor/i);
    assert.doesNotMatch(home, /whiteArt|m\.textOnly/i);
    assert.match(hero, /logo\.visible = true/);
});
