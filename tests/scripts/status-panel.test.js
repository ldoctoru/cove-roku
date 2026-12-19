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

test("the deployed panel keeps passive text out of focus and exposes recovery actions", async t => {
    const { runSceneHarness } = require("./component-harness");
    const result = await runSceneHarness(t, {
        main: "status-panel.brs", components: [], nodes: ["components/common/ErrorPanel", "components/common/StatusPanel"],
    });
    assert.equal(result.checks, 5);
});
