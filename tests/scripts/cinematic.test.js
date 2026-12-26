const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const read = file => fs.readFileSync("src/components/" + file, "utf8");

test("cinematic headers spend no texture on hidden posters or panel", () => {
    const xml = read("details/DetailsScreen.xml");
    assert.doesNotMatch(xml, /controlBack/);
    assert.match(xml, /id="backdrop".*loadWidth="1280" loadHeight="720"/);
    assert.match(read("details/DetailsScreen.bs"), /if not m.cinematic and m.top.visible/);
    assert.equal((xml.match(/loadWidth="620"/g) || []).length, 2);
});

test("Home keeps two bounded buffers and clears the bar and hero", () => {
    const xml = read("home/HomeScreen.xml");
    assert.equal((xml.match(/loadWidth="1920" loadHeight="704"/g) || []).length, 2);
    assert.match(xml, /id="hero" translation="\[96,136\]"/);
    assert.match(xml, /id="rows" translation="\[60,596\]"/);
});

test("season navigation keeps the delayed commit and pending Down", () => {
    const page = read("details/DetailsScreen.bs");
    assert.match(page, /m.seasonTimer.duration = 0\.3/);
    assert.match(page, /m.tabDown = true/);
    assert.match(page, /m.episodesSeason = m.seasonIndex and m.shownEps.count\(\) > 0 and rowsMayTakeFocus/);
});
