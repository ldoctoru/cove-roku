// (review19 PR5) Movies / Series / other libraries and See All in the monochrome look, run on the deployed
// components (build/staging) through the component harness with real SceneGraph nodes:
// - the grid card (BrowseCard around the PR2 UiCard: 260 x 390, whole-px lift with the outline, no blur, existing
//   data only), the Recommended shelves (existing presets, capped, loading / empty / error), and
// - the global rule: OK on every media card list opens the details page and never plays (library, shelves, See All,
//   the series page's episode cards and extras, Search, Favorites, a person, New); the Play key still plays.
// Plus the XML / .bs pairing and attributes of the screens that draw them (one focus cue: no list focus feedback).
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { runHarness, runSceneHarness } = require("./component-harness");

const root = path.resolve(__dirname, "../..");
const read = (p) => fs.readFileSync(path.join(root, p), "utf8");
const noComments = (x) => x.replace(/<!--[\s\S]*?-->/g, "");

test("browse card: content node to the 260 x 390 monochrome card, fixed outline, long titles, placeholders, live change", async (t) => {
    const r = await runHarness(t, { component: "components/ui/UiCard.brs", names: [], stub: "browse-card.brs", nodes: ["components/library/BrowseCard", "components/library/LibraryCard", "components/ui/UiCard"] });
    assert.equal(r.cases, 10);
    assert.ok(r.checks >= 77, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

test("library panels: the filter panel centred 680 wide with 56 px rows, the sort panel with 57 px rows, in Inter", async (t) => {
    const r = await runHarness(t, { component: "components/ui/UiCard.brs", names: [], stub: "library-panels.brs", nodes: ["components/library/FilterPanel", "components/details/DetailsMenu"] });
    assert.equal(r.cases, 5);
    assert.ok(r.checks >= 32, `checks run: ${r.checks}`);
    const bs = read("src/components/library/LibraryScreen.bs");
    assert.match(bs, /openBarMenu\("sort", "Sort by", o, m\.sort, 460\)/, "Sort 460 wide");
    assert.match(bs, /d\.look = "library"[\s\S]*?d\.options = options/, "its look set before its rows");
});

const lists = (name, component, names) => ({
    name, stub: "ok-rowlists.brs",
    iface: '<field id="action" type="assocarray" alwaysNotify="true" /><field id="server" type="assocarray" /><field id="ask" type="assocarray" alwaysNotify="true" /><function name="choose" />',
    parts: [{ component, names }],
});

test("OK on every card list opens the details page, never playback; the Play key still plays", async (t) => {
    const r = await runSceneHarness(t, {
        main: "ok-cards.brs",
        components: [
            {
                name: "OkLibrary", stub: "ok-library.brs", stubSources: ["Api.brs", "Toasts.brs"],
                iface: '<field id="library" type="assocarray" /><field id="server" type="assocarray" /><field id="stale" type="boolean" /><function name="menuStep" /><field id="action" type="assocarray" alwaysNotify="true" /><field id="inShell" type="boolean" value="true" /><function name="choose" /><function name="shelf" /><function name="press" />',
                parts: [{ component: "components/library/LibraryScreen.brs", names: ["onSelected", "onShelfSelected", "shelfCard", "playCard", "onKeyEvent", "isPlaceholder", "overlayOpen", "feed", "openCardMenu", "adminStillCached", "cardRows", "currentCardTarget", "showCardPicker", "onCardCancel", "closeCardPicker", "onCardChoice", "sendCardChange", "onCardResponse", "focusContent"] }],
            },
            {
                name: "OkSeeAll", stub: "ok-seeall.brs",
                iface: '<field id="action" type="assocarray" alwaysNotify="true" /><function name="choose" /><function name="press" />',
                parts: [{ component: "components/seeall/SeeAllScreen.brs", names: ["onSelected", "isUnairedCard", "onKeyEvent"] }],
            },
            {
                name: "OkDetails", stub: "ok-detailspage.brs",
                iface: '<field id="openItem" type="assocarray" alwaysNotify="true" /><field id="play" type="assocarray" alwaysNotify="true" /><function name="choose" /><function name="press" />',
                // (review19 PR6) cardRef: an episode row's card is its own row (epIndex), the rest by column
                parts: [{ component: "components/details/DetailsScreen.brs", names: ["onRowSelected", "playKey", "episodeOpenAction"], optional: ["cardRef"] }],
            },
            { name: "Picker", stub: "browse-shelves-task.brs", iface: '<field id="look" type="string" /><field id="wide" type="boolean" /><field id="title" type="string" /><field id="options" type="array" /><field id="chosen" type="assocarray" /><field id="cancelled" type="boolean" />' },
            { name: "ApiTask", stub: "browse-shelves-task.brs", iface: '<field id="request" type="assocarray" /><field id="response" type="assocarray" /><field id="control" type="string" />' },
            lists("OkSearch", "components/search/SearchScreen.brs", ["onSelected", "keepTerm"]),
            // (review19 PR8) Favorites: the selected tab's grid (tests/brs/ok-favgrid.brs)
            { ...lists("OkFavorites", "components/favorites/FavoritesScreen.brs", ["onSelected"]), stub: "ok-favgrid.brs" },
            lists("OkPerson", "components/person/PersonScreen.brs", ["onSelected"]),
            lists("OkNotices", "components/notices/NoticesScreen.brs", ["onSelected", "markRead"]),
        ],
    });
    assert.equal(r.cases, 9);
    assert.ok(r.checks >= 120, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

test("Recommended: three existing presets, 20 cards a shelf from a 412-title answer, loading / empty / error / stale, view switches", async (t) => {
    const taskFields = ["server:assocarray", "preset:assocarray", "startIndex:integer", "limit:integer", "gen:integer", "viewGen:integer", "result:assocarray", "error:string", "control:string"];
    const r = await runSceneHarness(t, {
        main: "browse-shelves.brs",
        components: [
            { name: "ShuffleTask", stub: "browse-shelves-task.brs", iface: '<field id="server" type="assocarray" /><field id="query" type="assocarray" /><field id="control" type="string" /><field id="result" type="assocarray" /><field id="error" type="string" />' },
            { name: "SeeAllTask", stub: "browse-shelves-task.brs", iface: taskFields.map((f) => `<field id="${f.split(":")[0]}" type="${f.split(":")[1]}" />`).join("") },
            {
                name: "ShelfTestLibrary", stub: "browse-shelves-page.brs",
                iface: '<field id="library" type="assocarray" /><field id="server" type="assocarray" /><function name="open" /><function name="deliver" /><function name="probe" />',
                parts: [{ component: "components/library/LibraryScreen.brs", names: ["loadShelves", "onShelf", "onShelfError", "shelfAnswered", "buildShelves", "showShelvesPanel"], optional: ["dropShelves", "paintStatus"] }],
            },
            {
                name: "ShelfSwitchLibrary", stub: "browse-shelves-switch.brs", stubSources: ["Toasts.brs"],
                iface: '<field id="library" type="assocarray" /><field id="server" type="assocarray" /><field id="stale" type="boolean" /><field id="action" type="assocarray" alwaysNotify="true" /><function name="open" /><function name="pick" /><function name="deliver" /><function name="deliverPage" /><function name="failPage" /><function name="focusGrid" /><function name="focusShelf" /><function name="rest" /><function name="stale" /><function name="press" /><function name="loaded" /><function name="keys" /><function name="race" /><function name="fireOld" /><function name="probe" />',
                parts: [{
                    component: "components/library/LibraryScreen.brs",
                    names: ["loadShelves", "onShelf", "onShelfError", "shelfAnswered", "buildShelves", "showShelvesPanel", "selectSeg", "showView", "focusContent", "showPanel", "hidePanel", "onErrorChosen", "onError", "onShelfFocused", "shelfCard", "onFocusChanged", "reload", "onRefresh", "refreshPage", "onPage", "pageMore", "realCount", "isPlaceholder", "onFocused", "queueBackdrop", "queueCardBackdrop", "onBackdropTimer",
                        // (regressions) the poster's load, OK on a shelf and the Play key, deployed
                        "onBackdropLoaded", "onShelfSelected", "playCard", "onKeyEvent",
                        // (round 4) the tab switch's abandon / resume of the view's work
                        "startShuffle", "onShuffle", "onShuffleError", "abandonViewWork", "resumeGridWork"],
                    // (round 3) helpers the fix adds: taken when deployed, so a run on the older build fails on behaviour
                    optional: ["paintStatus", "bindViewBackdrop", "dropShelves",
                        // (round 4) the rest timer renewed and the other view's picture dropped on a switch (the
                        // timer itself is the stub's newBackdropTimer)
                        "ownsShuffle", "renewBackdropTimer", "cancelBackdropLoad", "touchPicBuffer"],
                }],
            },
        ],
    });
    assert.equal(r.cases, 21);
    assert.ok(r.checks >= 160, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

test("library and See All components: XML / .bs pairs named as their files", () => {
    for (const dir of ["src/components/library", "src/components/seeall"]) {
        const files = fs.readdirSync(path.join(root, dir));
        const xmls = files.filter((f) => f.endsWith(".xml")).map((f) => f.slice(0, -4)).sort();
        const bss = files.filter((f) => f.endsWith(".bs")).map((f) => f.slice(0, -3)).sort();
        assert.deepEqual(bss, xmls, `${dir}: one .bs per XML`);
        for (const n of xmls) {
            const x = read(`${dir}/${n}.xml`);
            assert.match(x, new RegExp(`<component name="${n}" extends="(Group|Task${n === "LibraryCard" ? "|BrowseCard" : ""})">`), `${n}: component name`);
            assert.match(x, new RegExp(`<script type="text/brightscript" uri="${n}.bs" />`), `${n}: its script`);
        }
    }
    assert.ok(fs.existsSync(path.join(root, "src/source/BrowseLook.bs")), "the pure rules in source/BrowseLook.bs");
});

test("library and See All grids: their card and tile, 6 across, 80 px in, no list focus feedback", () => {
    const lib = noComments(read("src/components/library/LibraryScreen.xml"));
    const grid = /<MarkupGrid id="grid"[^>]*>/.exec(lib)[0];
    assert.match(grid, /itemComponentName="LibraryCard"/);
    assert.match(grid, /itemSize="\[300,488\]"/);
    assert.match(grid, /itemSpacing="\[0,0\]"/);
    assert.match(grid, /numColumns="6"/);
    assert.match(grid, /translation="\[60,/);
    assert.match(grid, /drawFocusFeedback="false"/, "the card's lift is the only focus cue");
    assert.match(lib, /<UiSegTabs id="seg"/, "the Recommended / Browse / Collections tabs");
    const shelves = /<RowList id="shelves"[^>]*>/.exec(lib)[0];
    assert.match(shelves, /itemComponentName="HomeCard"/, "Recommended's shelves: Home's card");
    assert.match(shelves, /drawFocusFeedback="false"/);
    assert.match(shelves, /translation="\[60,/);
    assert.match(lib, /<Group id="rail"/, "the alphabet rail");
    for (const id of ["bdA", "bdB", "bdScrim", "bdShade"]) assert.match(lib, new RegExp(`id="${id}" width="1920" height="1080"`), `${id}: the faint backdrop kept`);
    assert.match(lib, /<Animation id="bdFade"/, "its crossfade kept");
    const sa = noComments(read("src/components/seeall/SeeAllScreen.xml"));
    const sg = /<MarkupGrid id="grid"[^>]*>/.exec(sa)[0];
    assert.match(sg, /itemComponentName="BrowseCard"/);
    assert.match(sg, /itemSize="\[300,488\]"/);
    assert.match(sg, /translation="\[60,320\]"/, "the first card at x 80, y 332");
    assert.match(sa, /<Skeleton id="skeleton" translation="\[80,332\]" rows="2" cols="6" cardW="260" cardH="390" stepX="300" stepY="488" \/>/, "its loading cards where the posters appear");
    assert.match(sa, /<Label id="title" width="1684" height="68" translation="\[156,88\]" vertAlign="center"/);
    assert.match(sa, /<Label id="info" width="1760" height="36" translation="\[80,184\]"/, "the count under the title");
    const saBs = read("src/components/seeall/SeeAllScreen.bs");
    assert.match(saBs, /findNode\("title"\)\.font = Theme\.monoFont\("semibold", 28\)/);
    assert.match(saBs, /findNode\("info"\)\.font = Theme\.monoFont\("medium", 22\)/);
    assert.match(sg, /numColumns="6"/);
    assert.match(sg, /drawFocusFeedback="false"/);
    assert.match(sa, /<Animation id="bdFade"/, "See All's faint backdrop kept");
    const card = read("src/components/library/BrowseCard.xml");
    assert.match(noComments(card), /<UiCard id="card" \/>/, "BrowseCard draws the PR2 UiCard");
    assert.match(card, /<field id="gridHasFocus" type="boolean" onChange="onFocus" \/>/);
});

test("library Back, Dim / Off backdrop and Play: the page keeps its rules", () => {
    const bs = read("src/components/library/LibraryScreen.bs");
    assert.match(bs, /function syncBackdropStyle\(\)/, "Settings → Backdrop Style still followed");
    assert.match(bs, /m\.top\.findNode\("bdGroup"\)\.visible = style <> "off"/, "Off hides the backdrop");
    for (const f of ["src/components/library/BrowseCard.bs", "src/components/library/BrowseCard.xml", "src/source/BrowseLook.bs"]) {
        assert.doesNotMatch(read(f), /52B54B|30D158/i, `${f}: no green literal`);
        assert.doesNotMatch(noComments(read(f)), /\.scale\s*=|scale="/, `${f}: nothing scales`);
    }
});
