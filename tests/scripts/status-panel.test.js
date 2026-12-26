const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const read = file => fs.readFileSync("src/components/" + file, "utf8");

test("loading and empty copy uses passive panels, with a separate actionable recovery panel", () => {
    for (const page of ["library/Library", "seeall/SeeAll", "favorites/Favorites", "search/Search", "details/Details", "nowplaying/NowPlaying"]) {
        const xml = read(page + "Screen.xml");
        assert.match(xml, /<StatusPanel id="status" compact="true"/, page);
        assert.match(xml, /<StatusPanel id="errorPanel"/, page);
    }
    assert.doesNotMatch(read("library/LibraryScreen.bs"), /addPlaceholders\(/);
    assert.doesNotMatch(read("details/DetailsScreen.bs"), /m.epState = "loading" or m.epState = "error"/);
});

test("the deployed panels: error, empty, buttons, loading and the player's error box", async t => {
    const { runSceneHarness } = require("./component-harness");
    const result = await runSceneHarness(t, {
        main: "status-panel.brs", nodes: ["components/common/ErrorPanel", "components/common/StatusPanel"],
        measure: (text, size) => text.length * size / 2,
        components: [
            { name: "BusySpinner", stub: "busy-spinner.brs", iface: '<field id="poster" type="node" /><field id="control" type="string" /><field id="spinInterval" type="float" />' },
            { name: "ErrorBoxPage", stub: "status-error-box.brs", iface: '<function name="fail" /><function name="say" />', parts: [{ component: "components/player/PlayerScreen.brs", names: ["placeErrorBox"] }, { component: "components/details/DetailsScreen.brs", names: ["onStatusText"] }] },
        ],
    });
    assert.equal(result.cases, 8);
    assert.equal(result.checks, 47);
});

test("a spinner where a page showed only a loading line; pages with placeholder cards keep them", () => {
    const status = page => /<StatusPanel id="status"[^>]*>/.exec(read(page + ".xml"))[0];
    for (const page of ["home/HomeScreen", "nowplaying/NowPlayingScreen", "notices/NoticesScreen"]) {
        assert.match(status(page), / busy="true"/, page);
        assert.match(status(page), / horizAlign="center"/, page);
    }
    for (const page of ["seeall/SeeAllScreen", "favorites/FavoritesScreen", "library/LibraryScreen"]) {
        assert.doesNotMatch(status(page), /busy=/, page);
        assert.match(read(page + ".xml"), /<Skeleton id="skeleton"/, page);
    }
    // Recommended has no placeholder cards, the grid has
    assert.match(read("library/LibraryScreen.bs"), /m\.status\.busy = m\.view = "recommended"/);
    assert.match(read("nowplaying/NowPlayingScreen.bs"), /m\.status\.text = "Loading\.\.\."\n    m\.status\.busy = true/, "Try Again");
    // the title page only when no preview fills it
    assert.match(read("details/DetailsScreen.xml"), /<StatusPanel id="loader" compact="true" width="1920" height="44" translation="\[0,628\]" \/>/);
    assert.match(read("details/DetailsScreen.bs"), /m\.loader\.busy = m\.item = invalid and m\.status\.text = "Loading\.\.\."/);
});

test("toast and hint: Inter SemiBold 26 on a flat pill, painted from the tokens", () => {
    for (const [name, height] of [["Toast", 66], ["HintBar", 60]]) {
        const xml = read(`common/${name}.xml`), code = read(`common/${name}.bs`);
        assert.match(xml, /<Font role="font" uri="pkg:\/fonts\/Inter-SemiBold\.ttf" size="26" \/>/, name);
        assert.doesNotMatch(xml, /Inter-Bold/, name);
        assert.match(xml, new RegExp(`id="bg" uri="pkg:/images/ui/flat_pill_60\\.9\\.png" height="${height}"`), name);
        assert.match(code, /\["bg", tn\.panel\]/, name);
    }
    assert.match(read("common/Toast.bs"), /\["icon", tn\.title\], \["text", tn\.title\]/, "icon and text in one white");
    assert.match(read("common/HintBar.bs"), /\["keyCap", mono\.white\], \["star", mono\.black\]/);
});
