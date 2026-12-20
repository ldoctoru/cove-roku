const test = require("node:test");
const assert = require("node:assert/strict");
const read = file => require("node:fs").readFileSync("src/components/" + file, "utf8");

test("Search Clear is reachable below the voice keyboard", () => {
    assert.match(read("search/SearchScreen.xml"), /UiPill id="clearQuery"/);
});
