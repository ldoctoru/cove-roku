const test = require("node:test");
const assert = require("node:assert/strict");
const { runHarness } = require("./component-harness");

test("covered content, crossfades, Details layers and warning recovery", async t => {
    const r = await runHarness(t, {
        stub: "picture-lifecycle.brs",
        parts: [
            { component: "components/MainScene.brs", names: ["holdCards", "collectLists", "restoreHeldCards", "inStack", "setCardsHidden", "clearHiddenBackdrops", "onImageFailed", "reloadHomePictures", "onScreenVisible", "restoreBackdrops"] },
            { component: "components/details/DetailsScreen.brs", names: ["renderHeaderArt", "onHeaderStatus"] },
        ],
    });
    assert.ok(r.checks >= 20);
    for (const line of r.stdout.split("\n").filter(s => s.startsWith("operations "))) t.diagnostic(line);
});

for (const screen of ["home/HomeScreen", "library/LibraryScreen", "seeall/SeeAllScreen"]) {
    test(screen + " completes the pending backdrop after memory recovery", async t => {
        const home = screen.startsWith("home/");
        const r = await runHarness(t, {
            stub: home ? "home-backdrop-recovery.brs" : "backdrop-recovery.brs",
            noHostObserve: true,
            parts: [
                { component: "components/MainScene.brs", names: ["clearHiddenBackdrops"] },
                { component: "components/" + screen + ".brs", names: home
                    ? ["showBackdrop", "onBackdropLoaded", "crossfadeTo"]
                    : ["onBackdropTimer", "onBackdropLoaded"] },
            ],
        });
        assert.ok(r.checks >= 3);
    });
}
