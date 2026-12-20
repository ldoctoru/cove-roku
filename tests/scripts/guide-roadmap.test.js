const test = require("node:test");
const assert = require("node:assert/strict");
const read = file => require("node:fs").readFileSync("src/components/" + file, "utf8");

test("Detailed season guide retains segmented tabs and empty state", () => {
    const xml = read("details/DetailsScreen.xml");
    for (const id of ["episodeGuide", "seasonTabs", "episodeStatus"]) assert.ok(xml.includes('id="' + id + '"'));
});
