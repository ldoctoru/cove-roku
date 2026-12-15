// (review19 PR3 round 1) The tab pages under the top bar with their REAL key handlers: deployed HomeScreen,
// LibraryScreen (a library and Recently Added), NoticesScreen and SearchScreen handlers run in test components
// under a scene running MainScene's deployed shell routing with the real UiTopBar (tests/brs/shell-pages*.brs), keys
// delivered through the focus chain. Up from a page's first row reaches the bar in one press; Down returns to the
// last focused item; * reaches the skipped control (Home: * on the bar; library pills / Mark All: * in the page);
// outside the shell Up keeps its local step; the library pages
// make the bar's room themselves (second row's two-line titles action-safe, the shade full screen); New stays in
// the bar after its count clears; Search's error panel comes back after Back to the bar then Down.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { runSceneHarness } = require("./component-harness");

const root = path.resolve(__dirname, "../..");
const staged = (p) => fs.readFileSync(path.join(root, "build/staging", p), "utf8");

const layoutField = '<field id="inShell" type="boolean" value="false" onChange="onShellLayout" />';
const homeFields = '<field id="inShell" type="boolean" value="false" /><field id="shellTop" type="boolean" alwaysNotify="true" onChange="onShellTop" />';

test("deployed pages declare the shell fields MainScene sets", () => {
    for (const [xml, layout] of [["components/home/HomeScreen.xml", false], ["components/library/LibraryScreen.xml", true], ["components/notices/NoticesScreen.xml", true]]) {
        const x = staged(xml);
        const inShell = layout ? /<field id="inShell" type="boolean" value="false" onChange="onShellLayout" \/>/ : /<field id="inShell" type="boolean" value="false" \/>/;
        assert.match(x, inShell, `${xml}: inShell`);
        assert.doesNotMatch(x, /id="shellFocus"/, `${xml}: Down keeps the page's own focus`);
    }
    assert.match(staged("components/home/HomeScreen.xml"), /<field id="shellTop" type="boolean" alwaysNotify="true" onChange="onShellTop" \/>/, "Home: * on the bar");
    for (const xml of ["components/search/SearchScreen.xml", "components/favorites/FavoritesScreen.xml", "components/nowplaying/NowPlayingScreen.xml"]) {
        assert.doesNotMatch(staged(xml), /id="inShell"/, `${xml}: moved down by MainScene as before`);
    }
    // the library's full-screen parts as LibraryScreen.xml has them: the backdrop group unmoved, its pictures and
    // shade 1920 x 1080; the grid and pills where LibGrid.layout(false) puts them
    const lib = staged("components/library/LibraryScreen.xml");
    assert.match(lib, /<Group id="bdGroup">/);
    for (const id of ["bdA", "bdB", "bdScrim", "bdShade"]) assert.match(lib, new RegExp(`id="${id}" width="1920" height="1080"`), id);
    assert.match(lib, /<Group id="bar" translation="\[96,116\]" \/>/);
    assert.match(lib, /<MarkupGrid id="grid" translation="\[78,168\]" itemComponentName="PosterItem" itemSize="\[232,432\]"/);
    assert.match(lib, /<Skeleton id="skeleton" translation="\[96,186\]"[^>]* stepY="432" \/>/);
});

test("real page key handlers under the top bar and outside it", async (t) => {
    const scene = "components/MainScene.brs";
    const r = await runSceneHarness(t, {
        main: "shell-pages.brs",
        nodes: ["components/ui/UiTopBar", "components/ui/UiAvatarMenu", "components/ui/UiTab", "components/ui/UiPill", "components/common/ErrorPanel"],
        components: [
            {
                name: "ShellTestScene", stub: "shell-pages-scene.brs",
                iface: '<function name="start" /><function name="homeItems" /><function name="pushPage" /><function name="state" />',
                parts: [{ component: scene, names: ["initTopBar", "syncTopBar", "barBlocked", "barTopIsTab", "topBarKey", "onKeyEvent", "focusTopBar", "leaveTopBar", "onTopBarChosen", "markBarPage", "forgetBarPage", "openAvatarMenu", "closeAvatarMenu", "onAvatarChosen", "top", "topIs"] }],
            },
            {
                name: "ShellTestHome", stub: "shell-pages-home.brs",
                iface: '<field id="screenId" type="string" value="home" /><field id="action" type="assocarray" alwaysNotify="true" /><function name="prime" /><function name="probe" />' + homeFields,
                parts: [{ component: "components/home/HomeScreen.brs", names: ["onKeyEvent", "onFocusChanged", "enterHero", "enterRows"], optional: ["onShellTop"] }],
            },
            {
                name: "ShellTestLibrary", stub: "shell-pages-library.brs",
                iface: '<field id="screenId" type="string" value="library" /><field id="library" type="assocarray" /><field id="stale" type="boolean" /><field id="action" type="assocarray" alwaysNotify="true" /><function name="probe" />' + layoutField,
                parts: [{ component: "components/library/LibraryScreen.brs", names: ["onKeyEvent", "onFocusChanged", "enterBar", "leaveBar", "overlayOpen", "layoutHeader"], optional: ["onShellLayout", "applyLayout"] }],
            },
            {
                name: "ShellTestNotices", stub: "shell-pages-notices.brs",
                iface: '<field id="screenId" type="string" value="notices" /><field id="stale" type="boolean" /><field id="server" type="assocarray" /><field id="action" type="assocarray" alwaysNotify="true" /><field id="ask" type="assocarray" alwaysNotify="true" /><function name="markedAll" /><function name="probe" />' + layoutField,
                parts: [{ component: "components/notices/NoticesScreen.brs", names: ["onKeyEvent", "onFocusChanged", "enterBar", "leaveBar", "showRows", "runTask", "loadList"], optional: ["onShellLayout"] }],
            },
            {
                name: "ShellTestSearch", stub: "shell-pages-search.brs",
                iface: '<field id="screenId" type="string" value="search" /><field id="stale" type="boolean" /><field id="action" type="assocarray" alwaysNotify="true" /><function name="showError" /><function name="dismiss" /><function name="probe" />',
                parts: [{ component: "components/search/SearchScreen.brs", names: ["onKeyEvent", "onFocusChanged", "hidePanel", "onErrorChosen", "focusedCard"] }],
            },
        ],
    });
    assert.equal(r.cases, 8);
    assert.ok(r.checks >= 120, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});
