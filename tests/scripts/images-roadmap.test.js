const test = require("node:test");
const assert = require("node:assert/strict");
const read = file => require("node:fs").readFileSync("src/components/" + file, "utf8");

test("First usable row and device warnings have distinct diagnostic lines", () => {
    assert.ok(read("home/HomeScreen.bs").includes("Cove: first usable row ms="));
    assert.ok(read("MainScene.bs").includes("Cove: PicMem warning"));
});
test("Grid, row, preview and hero decodes have explicit dimensions", () => {
    for (const [file, art] of [["ui/UiCard", "m.art"], ["home/PosterItem", "m.image"], ["details/DetailsScreen", "m.artLow"]]) {
        for (const dim of ["Width", "Height"]) assert.ok(read(file + ".bs").includes(art + ".load" + dim));
    }
    for (const tag of read("home/HomeScreen.xml").match(/<Poster id="bd[AB]"[^>]+/g)) {
        for (const dim of ["Width", "Height"]) {
            const size = field => Number(tag.match(new RegExp(field + '="(\\d+)"'))[1]);
            assert.ok(size("load" + dim) <= size(dim.toLowerCase()));
        }
    }
});
