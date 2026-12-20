const test = require("node:test");
const assert = require("node:assert/strict");
const { runHarness } = require("./component-harness");

test("covered content, crossfades, Details layers and warning recovery", async t => {
    const r = await runHarness(t, {
        stub: "picture-lifecycle.brs",
        parts: [
            { component: "components/MainScene.brs", names: ["holdCards", "collectLists", "restoreHeldCards", "inStack", "clearHiddenBackdrops", "onImageFailed", "reloadHomePictures"], optional: ["setCardsHidden"] },
            { component: "components/details/DetailsScreen.brs", names: ["renderHeaderArt"], optional: ["onHeaderStatus"] },
        ],
    });
    assert.ok(r.checks >= 20);
    for (const line of r.stdout.split("\n").filter(s => s.startsWith("operations "))) t.diagnostic(line);
});
