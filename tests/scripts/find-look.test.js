// (review19 PR8) Search, Favorites and Now Playing in the monochrome look, run on the deployed components
// (build/staging) through the component harness with real SceneGraph nodes:
// - Search (tests/brs/find-search.brs): groups Movies, Series, People, then Collections and Episodes; a late answer
//   of an earlier term (A, B, A late) or a second answer of a query changes nothing; the focused card stays while
//   groups arrive; OK opens details and never plays, the Play key plays; empty / no results / error with Try Again;
//   Up / Back left to the scene (the top bar); a page that left the stack drops what is still out; a new term drops
//   the earlier run at once (before the debounce), its cards hidden and not choosable; the status names the term
//   the run searched;
// - Favorites (tests/brs/find-fav.brs): the five tabs (UiSegTabs), each tab's grid, a tab switch while loading, a
//   reload during a load, removed favourites and empty tabs, Try Again, OK / Play, Up to the tabs then the bar; a
//   failed first load kept through tab moves, Down to Try Again; the first load keeps a cursor moved without OK;
// - Now Playing (tests/brs/find-np.brs): a refresh while moving between cards keeps the session (by its server
//   Id: reorder, next episode, identical twins), slow polls let go, a released page draws nothing;
// - the cards (tests/brs/find-tile.brs): CatalogTile around the PR2 UiCard and the round person tile, the session
//   card; long titles, missing posters, late photos (each request its own Poster), one focus cue.
// Plus the XML / .bs pairing, the markup of one focus cue, and option A (the look reimplemented from the build plan
// and the mockup: no ported code, no attribution line, no "silo" name; tests/scripts/licence-gate.test.js).
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { runSceneHarness } = require("./component-harness");

const root = path.resolve(__dirname, "../..");
const read = (p) => fs.readFileSync(path.join(root, p), "utf8");
const noComments = (x) => x.replace(/<!--[\s\S]*?-->/g, "");
const field = (spec) => spec.map((f) => {
    const [id, type, extra] = f.split(":");
    return `<field id="${id}" type="${type}"${extra ? " " + extra : ""} />`;
}).join("");
const itemsTask = { name: "ItemsTask", stub: "find-task.brs", iface: field(["server:assocarray", "path:string", "fallback:string", "startIndex:integer", "gen:integer", "viewGen:integer", "kind:string", "result:assocarray", "error:string", "control:string"]) };
const apiTask = { name: "ApiTask", stub: "find-task.brs", iface: field(["request:assocarray", "response:assocarray", "control:string"]) };
const fns = (names) => names.map((n) => `<function name="${n}" />`).join("");

test("search: grouped results, late and repeated answers, focus, OK / Play, empty / error / Try Again, keys, released", async (t) => {
    const r = await runSceneHarness(t, {
        main: "find-search.brs", nodes: ["components/ui/UiPill"],
        components: [itemsTask, {
            name: "FindSearch", stub: "find-search-page.brs",
            iface: field(["screenId:string:value=\"search\"", "server:assocarray", "action:assocarray:alwaysNotify=\"true\"", "stale:boolean", "released:boolean:onChange=\"onReleased\""])
                + fns(["typed", "typing", "setText", "fire", "deliver", "fail", "focusResults", "focusKeyboard", "press", "choose", "retry", "backStale", "release", "probe"]),
            parts: [{
                component: "components/search/SearchScreen.brs",
                names: ["onText", "search", "searchRequests", "runSearch", "onResult", "onError", "showResults", "undim", "onSelected", "onKeyEvent", "hidePanel", "onErrorChosen", "onFocusChanged", "focusedCard", "keepTerm", "onServer", "drawActions", "focusAction", "actionKey", "expandGroups"],
                optional: ["onReleased", "ownsTask", "dropRun", "hideResults", "showEmpty"],
            }],
        }],
    });
    assert.equal(r.cases, 14);
    assert.ok(r.checks >= 135, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

test("favorites: five tabs, tab switch while loading, reloads, removed / empty, Try Again, OK / Play, keys, released", async (t) => {
    const r = await runSceneHarness(t, {
        main: "find-fav.brs",
        nodes: ["components/ui/UiSegTabs"],
        components: [itemsTask, {
            name: "FindFavorites", stub: "find-fav-page.brs",
            iface: field(["screenId:string:value=\"favorites\"", "server:assocarray", "action:assocarray:alwaysNotify=\"true\"", "stale:boolean", "released:boolean:onChange=\"onReleased\""])
                + fns(["open", "deliver", "fail", "focusGrid", "press", "choose", "retry", "backStale", "barAndBack", "release", "probe"]),
            parts: [{
                component: "components/favorites/FavoritesScreen.brs",
                names: ["loadFavorites", "loadFavoritesRequests", "startList", "onList", "onListError", "listDone", "onSelected", "onFocusChanged", "onErrorChosen", "onKeyEvent", "focusedCard"],
                optional: ["buildRows", "buildGroups", "showTab", "selectTab", "enterSeg", "leaveSegDown", "paintSeg", "speakSeg", "onReleased", "ownsList", "onCardFocused"],
            }],
        }],
    });
    assert.equal(r.cases, 13);
    assert.ok(r.checks >= 113, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

test("now playing: refresh while navigating keeps the session, slow polls let go, released page, OK", async (t) => {
    const r = await runSceneHarness(t, {
        main: "find-np.brs",
        components: [apiTask, {
            name: "FindNowPlaying", stub: "find-np-page.brs",
            iface: field(["screenId:string:value=\"nowplaying\"", "server:assocarray", "action:assocarray:alwaysNotify=\"true\"", "suspended:boolean", "released:boolean:onChange=\"onReleased\""])
                + fns(["poll", "answer", "answerList", "focusCard", "choose", "release", "probe"]),
            parts: [{
                component: "components/nowplaying/NowPlayingScreen.brs",
                names: ["refresh", "startPoll", "onSessions", "showSessions", "fillCard", "onSelected", "onReleased", "wantLive", "observeLive", "onLiveSessions", "nowSecs", "onCardFocused"],
                optional: ["dropOldPolls"],
            }],
        }],
    });
    assert.equal(r.cases, 6);
    assert.ok(r.checks >= 28, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

// (FindGlobal: Main has no m.global, the helper node arms and reads the picture-failure report)
test("cards: poster / library / wide / person tiles, long titles, missing posters, late photos, focus; the session card", async (t) => {
    const r = await runSceneHarness(t, {
        main: "find-tile.brs",
        nodes: ["components/search/CatalogTile", "components/ui/UiCard", "components/nowplaying/SessionItem"],
        components: [{ name: "FindGlobal", stub: "find-global.brs", iface: fns(["arm", "lastFail"]) }],
    });
    assert.equal(r.cases, 8);
    assert.ok(r.checks >= 76, `checks run: ${r.checks}`);
    t.diagnostic(`${r.checks} checks passed`);
});

test("search, favorites and now playing components: XML / .bs pairs named as their files", () => {
    for (const dir of ["src/components/search", "src/components/favorites", "src/components/nowplaying"]) {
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
    assert.ok(fs.existsSync(path.join(root, "src/source/SearchLook.bs")), "the pure rules in source/SearchLook.bs");
});

test("search, favorites and now playing markup: the cards, one focus cue, the kept controls", () => {
    const search = noComments(read("src/components/search/SearchScreen.xml"));
    const rows = /<RowList id="grid"[^>]*>/.exec(search)[0];
    assert.match(rows, /itemComponentName="CatalogTile"/, "Search's results: the catalog tiles");
    assert.match(rows, /translation="\[740,44\]"/, "the first card at x 760");
    assert.match(rows, /itemSize="\[1180,510\]" rowHeights="\[510\]" rowItemSize="\[\[280,458\]\]"/, "SearchLook.resultsList and the poster row");
    assert.match(search, /<Label id="emptyTitle" width="1080" height="36" translation="\[760,560\]" horizAlign="center"/, "the heading centred in the results area");
    assert.match(search, /<Label id="emptyLine" width="1080" height="28" translation="\[760,608\]" horizAlign="center"/, "with its line under it");
    assert.match(rows, /drawFocusFeedback="false"/, "the card's lift is the only focus cue");
    assert.match(search, /<DynamicMiniKeyboard id="keyboard"/, "the voice-capable keyboard kept (restyled)");
    assert.match(search, /<Timer id="debounce" duration="0\.45" repeat="false" \/>/, "the debounce kept");
    assert.match(search, /<StatusPanel id="errorPanel"/, "Try Again kept");
    assert.match(search, /<field id="released" type="boolean" onChange="onReleased" \/>/, "told when it leaves the stack");
    assert.match(read("src/components/search/SearchScreen.bs"), /voiceEnabled = true/, "voice entry kept");
    const fav = noComments(read("src/components/favorites/FavoritesScreen.xml"));
    assert.match(fav, /<UiSegTabs id="seg"/, "the Favorites tabs");
    const grid = /<MarkupGrid id="grid"[^>]*>/.exec(fav)[0];
    assert.match(grid, /itemComponentName="CatalogTile"/, "Favorites' grid: the catalog tiles");
    assert.match(grid, /translation="\[60,120\]"/);
    assert.match(grid, /itemSize="\[300,488\]"/, "the library's tile");
    assert.match(fav, /<UiSegTabs id="seg" translation="\[80,44\]" \/>/, "the tabs at y 140 under the top bar, as a library's");
    assert.match(fav, /<Skeleton id="skeleton" translation="\[80,132\]" rows="2" cols="6" cardW="260" cardH="390" stepX="300" stepY="488" \/>/, "loading cards where the posters appear");
    assert.match(fav, /<StatusPanel id="status"[^>]*horizAlign="center"/);
    assert.match(grid, /vertFocusAnimationStyle="fixedFocus"/, "favorites_scroll_second_row");
    assert.match(grid, /drawFocusFeedback="false"/);
    assert.match(fav, /<StatusPanel id="errorPanel"/, "Try Again kept");
    assert.match(fav, /<field id="released" type="boolean" onChange="onReleased" \/>/);
    const np = noComments(read("src/components/nowplaying/NowPlayingScreen.xml"));
    const npGrid = /<MarkupGrid id="grid"[^>]*>/.exec(np)[0];
    assert.match(npGrid, /itemComponentName="SessionItem"/);
    assert.match(npGrid, /drawFocusFeedback="false"/);
    assert.match(np, /<field id="released" type="boolean" onChange="onReleased" \/>/, "released kept");
    assert.match(np, /<Timer id="timer" duration="5" repeat="true" \/>/, "the 5 s poll kept");
    const tile = read("src/components/search/CatalogTile.xml");
    assert.match(noComments(tile), /<UiCard id="card" visible="false" \/>/, "CatalogTile draws the PR2 UiCard (shown for titles)");
    for (const f of ["rowListHasFocus", "gridHasFocus"]) assert.match(tile, new RegExp(`<field id="${f}" type="boolean" onChange="onFocus" />`), `${f}: lit by its list`);
    for (const xml of ["src/components/search/SearchScreen.xml", "src/components/favorites/FavoritesScreen.xml", "src/components/nowplaying/NowPlayingScreen.xml"]) {
        assert.doesNotMatch(read(xml), /id="inShell"/, `${xml}: moved under the bar by MainScene as before`);
    }
});

test("search, favorites and now playing: monochrome, nothing scaled, option A (no ported code)", () => {
    const files = ["src/components/search/SearchScreen.xml", "src/components/search/SearchScreen.bs", "src/components/search/CatalogTile.xml", "src/components/search/CatalogTile.bs",
        "src/components/favorites/FavoritesScreen.xml", "src/components/favorites/FavoritesScreen.bs", "src/components/nowplaying/NowPlayingScreen.xml", "src/components/nowplaying/NowPlayingScreen.bs",
        "src/components/nowplaying/SessionItem.xml", "src/components/nowplaying/SessionItem.bs", "src/source/SearchLook.bs"];
    for (const f of files) {
        const x = read(f);
        assert.doesNotMatch(x, /52B54B|30D158/i, `${f}: no green literal`);
        assert.doesNotMatch(noComments(x), /\.scale\s*=|scale="/, `${f}: nothing scales`);
        assert.doesNotMatch(x, /silo/i, `${f}: no reference name`);
        assert.doesNotMatch(x, /Adapted from|AGPL/i, `${f}: option A, nothing ported`);
    }
});

test("Find scoped browse requests and progressive credits on both adapters", async (t) => {
    const task = { ...itemsTask, iface: itemsTask.iface + field(["paged:boolean"]) };
    const r = await runSceneHarness(t, {
        main: "find-requests.brs",
        components: [task, {
            name: "FindRequests", stub: "find-requests-page.brs",
            iface: field(["library:assocarray", "person:assocarray", "server:assocarray", "released:boolean"]) + fns(["paths", "filmography"]),
            parts: [
                { component: "components/library/LibraryScreen.brs", names: ["loadPage", "loadGenres", "sortQuery", "sortDescending", "filterQuery", "feed", "groupApplies"] },
                { component: "components/person/PersonScreen.brs", names: ["requestCredits", "onTitles", "onTitlesError", "finishCredits", "buildRows", "onSelected"] },
            ],
        }],
    });
    assert.equal(r.cases, 4);
    t.diagnostic(`${r.checks} checks passed`);
});
