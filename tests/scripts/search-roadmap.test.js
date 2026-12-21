const test = require("node:test");
const assert = require("node:assert/strict");
const read = file => require("node:fs").readFileSync("src/components/" + file, "utf8");

test("Search Clear is reachable below the voice keyboard", () => {
    assert.match(read("search/SearchScreen.xml"), /UiPill id="clearQuery"/);
});

test("Audio Guide and Search diagnostics omit spoken text and queries", () => {
    const speech = read("../source/Speak.bs").split("sub say(")[1].split("end sub")[0];
    assert.doesNotMatch(speech, /Log\.line|\bprint\b/i);
    assert.doesNotMatch(read("search/SearchScreen.bs"), /Log\.line.*(term|lastError|keyboard|status)/i);
});
