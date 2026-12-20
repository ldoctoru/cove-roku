const test = require("node:test");
const assert = require("node:assert/strict");
const read = file => require("node:fs").readFileSync("src/components/" + file, "utf8");

test("Connection uses theme tokens and leaves the logo untinted", () => {
    assert.match(read("screens/MenuScreen.bs"), /Theme.mono\(\)/);
    assert.doesNotMatch(read("screens/MenuScreen.xml").match(/<Poster id="logo"[^>]+/)[0], /blendColor/);
});
