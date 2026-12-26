// (review19 PR3 round 1) The tab pages under the top bar with their REAL key handlers: deployed HomeScreen,
// LibraryScreen (a library and Recently Added), NoticesScreen and SearchScreen handlers run in test components
// under a scene running MainScene's deployed shell routing with the real UiTopBar (tests/brs/shell-pages*.brs), keys
// delivered through the focus chain. Up from a page's first row reaches the bar in one press (Home with a banner:
// its hero first, then the bar; without one, the bar); Down returns to the
// last focused item; * reaches the skipped control (Home: * on the bar; library pills / Mark All: * in the page);
// outside the shell Up keeps its local step; the library pages
// make the bar's room themselves (second row's two-line titles action-safe, the shade full screen); New stays in
// the bar after its count clears; Search's error panel comes back after Back to the bar then Down. (round 3) The
// hero buttons, library pills and Mark All are drawn focused only while they have the remote (Up / Back to the bar:
// none; Down: the same one again); a long library name's pills are clipped clear of the count; Settings → Remote
// says so as displayed.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { runSceneHarness } = require("./component-harness");

const root = path.resolve(__dirname, "../..");
const staged = (p) => fs.readFileSync(path.join(root, "build/staging", p), "utf8");

// (round 3) the library pills' deployed renderer and count, run instead of fakes
const libraryRenderer = ["drawBar", "barFocused", "moveBarFocus", "paintPill", "shiftBar", "drawMorePill", "speakBar", "canShuffle", "feed",
    "sortLabel", "orderLabel", "sortDescending", "activeFilters", "groupingOn", "groupApplies", "updateInfo", "filterQuery", "kindNoun",
    // (review19 PR5) the tabs, the views, the alphabet rail and the Play key's card
    "hasSeg", "setupSeg", "relayout", "enterSeg", "paintSeg", "leaveSegDown", "selectSeg", "showView", "speakSeg", "focusContent",
    "buildRail", "paintRail", "paintRailLetter", "isPlaceholder", "realCount", "playCard", "shelfCard", "quickAction"];
const layoutField ='<field id="inShell" type="boolean" value="false" onChange="onShellLayout" />';
// (review19 PR5) Down from the bar on a library page: its tabs (Movies, Series), else where the focus was
const libraryDown = '<field id="shellDown" type="boolean" alwaysNotify="true" onChange="onShellDown" />';
const homeFields = '<field id="barActive" type="boolean" onChange="onBarActive" /><field id="suspended" type="boolean" />'
    + '<field id="inShell" type="boolean" value="false" />'
    + '<field id="shellDown" type="boolean" alwaysNotify="true" onChange="onShellDown" />';

test("deployed pages declare the shell fields MainScene sets", () => {
    for (const [xml, layout] of [["components/home/HomeScreen.xml", false], ["components/library/LibraryScreen.xml", true], ["components/notices/NoticesScreen.xml", true]]) {
        const x = staged(xml);
        const inShell = layout ? /<field id="inShell" type="boolean" value="false" onChange="onShellLayout" \/>/ : /<field id="inShell" type="boolean" value="false" \/>/;
        assert.match(x, inShell, `${xml}: inShell`);
        assert.doesNotMatch(x, /id="shellFocus"/, `${xml}: Down keeps the page's own focus`);
    }
    assert.doesNotMatch(staged("components/home/HomeScreen.xml"), /shellTop.*type=/);
    assert.match(staged("components/home/HomeScreen.xml"), /<field id="shellDown" type="boolean" alwaysNotify="true" onChange="onShellDown" \/>/, "Home: Down from the bar");
    assert.ok(staged("components/library/LibraryScreen.xml").includes(libraryDown), "library: Down from the bar (its tabs)");
    for (const xml of ["components/search/SearchScreen.xml", "components/favorites/FavoritesScreen.xml", "components/nowplaying/NowPlayingScreen.xml"]) {
        assert.doesNotMatch(staged(xml), /id="inShell"/, `${xml}: moved down by MainScene as before`);
    }
    // the library's full-screen parts as LibraryScreen.xml has them: the backdrop group unmoved, its pictures and
    // shade 1920 x 1080; (review19 PR5) the tabs, pills and Browse grid where LibGrid.layout(false, true) puts them
    const lib = staged("components/library/LibraryScreen.xml");
    assert.match(lib, /<Group id="bdGroup">/);
    for (const id of ["bdA", "bdB", "bdScrim", "bdShade"]) assert.match(lib, new RegExp(`id="${id}" width="1920" height="1080"`), id);
    assert.match(lib, /<UiSegTabs id="seg" translation="\[80,116\]" visible="false" \/>/);
    assert.match(lib, /<Group id="bar" translation="\[80,116\]" \/>/);
    assert.match(lib, /<MarkupGrid id="grid" translation="\[60,188\]" itemComponentName="LibraryCard" itemSize="\[300,488\]"/);
    assert.match(lib, /<Skeleton id="skeleton" translation="\[80,200\]" rows="2" cols="6" cardW="260" cardH="390" stepX="300" stepY="488" \/>/);
});

test("real page key handlers under the top bar and outside it", async (t) => {
    const scene = "components/MainScene.brs";
    const r = await runSceneHarness(t, {
        main: "shell-pages.brs",
        nodes: ["components/ui/UiTopBar", "components/ui/UiAvatarMenu", "components/ui/UiTab", "components/ui/UiPill", "components/ui/UiHero", "components/ui/UiSegTabs", "components/common/ErrorPanel", "components/ui/UiToggle", "components/ui/UiSettingsRow"],
        components: [
            {
                name: "ShellTestScene", stub: "shell-pages-scene.brs",
                iface: '<function name="start" /><function name="focusTopBar" /><function name="homeItems" /><function name="pushPage" /><function name="state" />',
                parts: [{ component: scene, names: ["initTopBar", "syncTopBar", "barBlocked", "barTopIsTab", "topBarKey", "onKeyEvent", "focusTopBar", "leaveTopBar", "onTopBarChosen", "markBarPage", "forgetBarPage", "openAvatarMenu", "closeAvatarMenu", "onAvatarChosen", "top", "topIs", "restoreCaller", "cancelPreview", "onBarMovement", "onPreview", "chooseRoot", "resetContent", "barCurrent"] }],
            },
            {
                name: "Picker", stub: "browse-shelves-task.brs",
                iface: '<field id="purpose" type="string" /><field id="title" type="string" /><field id="options" type="array" /><field id="chosen" type="assocarray" /><field id="cancelled" type="boolean" />',
            },
            {
                name: "ShellTestHome", stub: "shell-pages-home.brs",
                iface: '<field id="screenId" type="string" value="home" /><field id="server" type="assocarray" /><field id="action" type="assocarray" alwaysNotify="true" /><function name="prime" /><function name="probe" />' + homeFields,
                parts: [{ component: "components/home/HomeScreen.brs", names: ["onKeyEvent", "onFocusChanged", "enterHero", "enterRows", "paintButtons", "focusedItem", "isSeeAllCard", "itemMenu", "isFolderKind", "isUpcomingCard", "onItemChosen", "closeItemMenu"], optional: ["onShellDown", "returnHeroLogo", "onBarActive"] }],
            },
            {
                name: "ShellTestLibrary", stub: "shell-pages-library.brs",
                iface: '<field id="screenId" type="string" value="library" /><field id="library" type="assocarray" /><field id="stale" type="boolean" /><field id="action" type="assocarray" alwaysNotify="true" /><function name="probe" />' + layoutField + libraryDown + '<field id="shellSections" type="boolean" alwaysNotify="true" onChange="enterSeg" />',
                parts: [{ component: "components/library/LibraryScreen.brs", names: ["onKeyEvent", "onFocusChanged", "enterBar", "leaveBar", "overlayOpen", "layoutHeader", "onShellDown", ...libraryRenderer], optional: ["onShellLayout", "applyLayout", "paintBarFocus", "paintStatus", "dropShelves"] }],
            },
            {
                name: "ShellTestNotices", stub: "shell-pages-notices.brs",
                iface: '<field id="screenId" type="string" value="notices" /><field id="stale" type="boolean" /><field id="server" type="assocarray" /><field id="action" type="assocarray" alwaysNotify="true" /><field id="ask" type="assocarray" alwaysNotify="true" /><function name="markedAll" /><function name="probe" />' + layoutField + libraryDown,
                parts: [{ component: "components/notices/NoticesScreen.brs", names: ["onShellDown", "onKeyEvent", "onFocusChanged", "enterBar", "leaveBar", "showRows", "runTask", "loadList"], optional: ["onShellLayout"] }],
            },
            {
                name: "ShellTestSearch", stub: "shell-pages-search.brs",
                iface: '<field id="screenId" type="string" value="search" /><field id="stale" type="boolean" /><field id="action" type="assocarray" alwaysNotify="true" /><function name="showError" /><function name="dismiss" /><function name="probe" />',
                parts: [{ component: "components/search/SearchScreen.brs", names: ["onKeyEvent", "onFocusChanged", "hidePanel", "onErrorChosen", "focusedCard"] }],
            },
        ],
    });
    assert.equal(r.cases, 13);
    assert.ok(r.checks >= 280, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (round 3) Settings → Remote as the Settings page draws it: the deployed SettingsPages rows (remoteRows) laid out by
// the deployed SettingsScreen makeRow into Labels; the text on screen says Up from Home's first row reaches the
// banner, then the top bar (without a banner, the bar), * on the bar (Home) gives the banner, * on a tab-opened library or New gives its buttons,
// and how a library opened from Home's rows differs
test("Settings → Remote: the shell's keys as displayed", async (t) => {
    const r = await runSceneHarness(t, {
        main: "shell-help.brs",
        nodes: [],
        components: [
            {
                name: "ShellTestRemoteHelp", stub: "shell-help-settings.brs",
                iface: '<function name="shown" />',
                parts: [
                    { component: "components/settings/SettingsPages.brs", names: ["remoteRows", "keyRows", "rHead"] },
                    { component: "components/settings/SettingsScreen.brs", names: ["makeRow", "addLabel", "addPoster", "paintRow", "contentX", "contentW", "libColX"] },
                ],
            },
        ],
    });
    assert.equal(r.cases, 1);
    assert.ok(r.checks >= 14, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});
